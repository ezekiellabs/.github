# Roadmap

Ezekiel Labs is building a **toolkit** for security teams — practical tools in
the space between offense and defense that make a team faster, smarter, and
better informed about what their stack can actually see.

Not a single product with features bolted on. Separate tools that share a
knowledge base, a design language, and one commitment: they tell you the truth
about coverage, including when the answer is "you can't see this."

This file is the queue. It is deliberately ordered, deliberately honest about
what has not started, and it keeps the ideas we ranked *low* along with the
reason — a roadmap that only lists winners is a marketing page.

Five sections, and the differences matter:

- **Shipped** — released and in use.
- **Next** — committed, and the thing being worked on.
- **Queued** — scoped, and buildable with what exists today.
- **Horizon** — larger bets that would define the org rather than extend it.
  Each is gated on something earlier on this page landing first. Listing them is
  not the same as committing to them, and they are deliberately kept apart so
  the near-term work is not read as vaguer than it is.
- **Considered, ranked low** — declined, with the reasoning kept.

Each entry says what it is, why it sits where it does, what it reuses, and what
the hard part is.

## Shipped

### [opseclint](https://github.com/ezekiellabs/opseclint) — detection-coverage analyzer

Point it at a command, script, or playbook: it resolves each action to the
MITRE ATT&CK technique(s) it implements, the host telemetry it emits, and the
detections that would fire, with a 0–100 detectability score. Linux/auditd,
Windows/Sysmon, macOS/Endpoint Security. Ingests recorded telemetry to check
prediction against what a sensor really logged.

Known gaps are listed under
[Next in its README](https://github.com/ezekiellabs/opseclint#next); bugs and
coverage requests go in [its issues](https://github.com/ezekiellabs/opseclint/issues).

### `opseclint-core` — the knowledge base and evaluator, as a library

The knowledge base, the `match` engine, the parser, the analyzer, the Sigma
evaluator, telemetry ingest, and the EDR mapping, as a consumable crate.
opseclint's binary is now the first *consumer* rather than the owner. A SIEM
enrichment step, a notebook, or anything else can answer "what detects
T1059.001 on Windows, and what would that command emit?" without forking the
knowledge base — which was the whole point, because two copies of a knowledge
base is how a toolkit dies.

The public surface was narrowed *before* publishing rather than after, since
every name in it becomes a semver commitment on release, and every public item
carries documentation with a CI gate holding it. A knowledge-base crate earns
that: a field named `noise` or a variant named `Indeterminate` means something
precise, and a consumer who guesses gets a plausible wrong answer rather than a
compile error.

### `opseclint-mcp` — the same knowledge base, for agents

An MCP server over `opseclint-core`: `analyze_command`, `lookup_technique`,
`evaluate_sigma_rule`, `describe_coverage`. Agents are being pointed at security
work now with no ground truth, and this puts a real knowledge base and a real
evaluator behind the question.

The work that mattered was not the protocol, it was the result shape. Agents
amplify whatever they are given, which turned our abstain-honestly property from
a nice trait into a load-bearing one — so no field in any result is a boolean
about whether something was detected, every result names what it does not
establish, and `describe_coverage` exists so "nothing matched" stays
distinguishable from "not modeled". None of that makes an agent reason well. It
makes the uncertainty impossible to drop *silently*, which was the tractable
version of the problem.

## Next

### Detection feasibility — what your stack can never see

Two inputs: a ruleset (SigmaHQ or your own), and a description of what you
actually collect (a Sysmon config XML, an auditd rules file, an ESF
subscription list, an index-field dump). Output: which rules are dead on
arrival because your sensors never populate the fields they key on.

> 412 of 2,216 rules can never fire here. 180 need script-block logging.
> 96 need file-create events you exclude in `sysmonconfig.xml:214`.

**Status:** in progress. auditd and Sysmon shipped in opseclint 1.6.0 as
`opseclint --feasibility --sigma DIR --audit-rules PATH` and
`--sysmon-config PATH` (design note in `docs/design/detection-feasibility.md`).
Linux `process_creation` rules, read through an auditd execve mapping, shipped
in 1.7.0 behind `--process-creation auditd`
([opseclint#131](https://github.com/ezekiellabs/opseclint/pull/131)). Shipped
in 1.8.0: `--diff` against a saved report (which rules a config edit took
dead, with `--ci` to gate a pull request on it), a `--navigator` layer of the
techniques dead rules darken, and a `check_feasibility` MCP tool. The
index-field dump is in review as `--siem-fields PATH --siem-scope SCOPE`
([opseclint#155](https://github.com/ezekiellabs/opseclint/pull/155)): an
Elastic mapping or Splunk `fieldsummary` export in place of a sensor config,
with a rule `DEAD` when a field it needs was never indexed. ESF is not started. It began as a mode of opseclint, as the
sensor-config auditor entry below suggested, and splits into its own tool only
if people reach for it.

Each rule is `DEAD` (provably cannot fire), `LIVE`, `UNKNOWN` (only filtered
collection could feed it) or `NOT-ANALYZED`, and `DEAD` is a floor. Against the
pinned SigmaHQ ruleset, a stock distribution `audit.rules` leaves 49 of its 53
auditd rules dead. Neo23x0's widely used config leaves one dead: "Suspicious
C2 Activities" keys on `susp_activity`, which that config no longer sets.
On Windows, SwiftOnSecurity's Sysmon config leaves at least 128 of 1,864
Sysmon-fed rules dead (123 because it switches image loads and process access
off) and Neo23x0's leaves at least 9, all by content: "DNS Query Request By
QuickAssist.EXE" sits under both configs' `.microsoft.com` exclusion.

**Why this one:** it unblocks more than anything else on this page. Entry 4 below
is this plus a scheduler, and four of the six Horizon bets — negative-space,
incident replay, the collection compiler, and the Ezekiel Index — are all gated
on it. Nothing else here has that fan-out.

On its own merits it also inverts opseclint. opseclint asks "what would a
defender see?" — this asks "given what you collect, what can't you see, no
matter how many rules you buy?" Same purple thesis, one layer down. Counting
rules is the coverage metric everyone uses and it is close to meaningless; this
replaces it with a harder question.

**Reuses:** the Sigma parser and `sigma_eval`'s three-valued condition logic,
the platform triple, and the render layer, all reachable as a library rather
than locked in a binary. In practice the condition logic mattered more than
`referenced_fields`. A rule that only *mentions* an uncollected field isn't
dead when another branch can still fire, or when the field sits under a `not`.
A Navigator layer of techniques whose every rule is dead shipped in 1.8.0
(`--feasibility --navigator`).

**Evidence it's real:** opseclint's own verification numbers are exactly this
measurement, arrived at accidentally, against its own knowledge base.

**Risk:** Sysmon config semantics were the nasty part — include/exclude
precedence, rule groups, `onmatch` inversion — and Sysmon filters on content,
so the model has to compare filter values against rule values. It does so with
conservative glob containment and disjointness, reads an unstated
`groupRelation` the safe way for each use, and leaves unmentioned event types
`UNKNOWN`, so `DEAD` stays a floor. auditd's lesson carried over: exclude rules
with negated conditions are reported as unmodeled rather than counted. One
assumption is stated rather than modeled: Sysmon is taken to be the only
source of `process_creation` and `registry_*`, which the Security log can also
feed.

**Next for it:** drift, the layer and the MCP tool shipped in 1.8.0. ESF is
deprioritized: 67 of SigmaHQ's 69 macOS rules are `process_creation`, so a
subscription list would move little. The index-field dump is in review
(opseclint#155). After that, drift on a schedule (Queued entry 4).

## Queued

Ordered by what unblocks the most, then by conviction. Detection feasibility
used to head this list and now sits under Next; what remains is ordered behind
it. Entry 3 shipped in opseclint 1.9.0 and entry 2 in 1.10.0, both as flags,
and entry 1 is in review as one; the rest are not started.

### 1. `sigmalint` — static analysis for detection content

opseclint analyzes *commands*. This analyzes *rules*: selections referencing
fields their declared logsource never emits, selections broad enough to be
meaningless, missing ATT&CK tags, duplicated logic across a ruleset,
deprecated modifiers.

**Why here:** the motivating evidence is measured, not assumed.
[opseclint#61](https://github.com/ezekiellabs/opseclint/pull/61) found that on
Windows, 69 of 84 knowledge-base entries cite rules keyed on fields a
process-creation event cannot carry — `ScriptBlockText`, `EventID`, `Payload`,
PE metadata. Those rules are not wrong exactly, but nothing tells a detection
engineer they can never fire against the source they think they are covering.
This is the blue-team counterpart to opseclint's red lean, which makes "purple
by default" structural rather than a slogan.

**Reuses:** `sigma_eval`'s parser and field extraction, wholesale.

**Status:** in review as `opseclint --lint PATH`
([opseclint#161](https://github.com/ezekiellabs/opseclint/pull/161)), a flag
first like entries 2 and 3, and not under this name: an unrelated PyPI project
already installs a `sigmalint` command. It finds rules and branches that can
never fire, filters that do nothing, near-unconditional matches, and rules
another rule duplicates or covers, by comparing what conditions match. Sigma
2.1.0 deprecates no modifiers, so that check became unknown modifiers and
pre-correlation syntax. On the pinned SigmaHQ `rules` it finds no errors, one
unreachable branch and 30 covered rules in 3,141. It complements `sigma check`
rather than replacing it.

### 2. Detection regression harness — CI for detection content

A ruleset plus a labeled corpus of true-positive and known-benign command
lines. Run every rule; report which stopped firing after an edit, and which
started firing on benign input.

**Why here:** detection engineers edit rules constantly with no test suite.
Both hard pieces already exist — an evaluator, and the known-benign corpus
opseclint's own tests use to assert zero false positives. The most defensible
product on this list, because it turns existing assets into something with
recurring use rather than a one-off report.

**Risk:** the corpus is the product. A thin corpus makes a harness that passes
everything.

**Status:** shipped in opseclint 1.10.0 as `opseclint --regression --sigma DIR --cases DIR`
([opseclint#149](https://github.com/ezekiellabs/opseclint/pull/149)), named
after SigmaHQ's own regression tests. Each rule gets a YAML case file of
`match:` and `nomatch:` command lines; every rule also runs against the benign
corpus and the knowledge base's attack commands. Verdicts are pass, fail and
undecided (a field a command line cannot carry), and undecided does not fail
`--ci`. `--init` seeds case files from `--explain`'s confirmed examples (1,032
of 2,686 pinned rules), and `--baseline REPORT.json` reports what stopped or
started firing since an earlier run. The risk above stands: the seeded corpus
is a floor, not a test suite.

### 3. "Explain this rule" — trigger shapes and false-positive surface

Point it at one Sigma rule: what command shapes would trigger it, and what it
hits in the benign corpus.

**Why here:** by far the cheapest thing on this list — probably a weekend,
mostly wiring parts that exist. Solves a real triage annoyance ("why did this
fire?"). Small enough that it should ship as an **opseclint flag first**, and
only become its own tool if people actually reach for it.

**Status:** shipped in opseclint 1.9.0 as `opseclint --explain RULE.yml`
([opseclint#145](https://github.com/ezekiellabs/opseclint/pull/145)), with an
`explain_sigma_rule` MCP tool. It lists each way a rule's condition can fire,
which fields each way needs that a command line cannot carry, and an example
command line the evaluator confirms fires (1,299 of 1,942 ways across the
pinned ruleset's Linux, macOS and Windows `process_creation` rules). Then it
runs the rule against the knowledge base's attack commands and a benign corpus,
built in or your own (`--benign FILE`); `--ci` fails on a benign hit. That
last flag is a first step toward entry 2's regression harness.

### 4. Visibility drift monitor

Snapshot sensor config and ruleset; diff over time; alert when a change
silently reduces coverage — "an exclusion added to `sysmonconfig.xml` took 14
techniques dark."

**Why here:** this is the Next entry with time added, and it is the version with
budget attached. "Prove our detection coverage didn't regress this quarter" is
a compliance sentence. Harder to sell to an individual, much easier to a team.
It should not be built before 1, because it is 1 plus a scheduler.

### 5. Engagement reporter — the deliverable, not the terminal

Consume opseclint's predicted output plus the telemetry captured during a
purple-team engagement; emit a shareable HTML report: what was executed, what
fired, what did not, ranked blind spots, an ATT&CK layer.

**Why here:** a different reader than everything above — the client and the
CISO, not the operator. Purple teams bill real hours assembling these by hand.
It also proves the org can produce a *deliverable*, not only a terminal tool.

### 6. Detection dojo — the teaching artifact

A static site generated from the knowledge base: here is a command, guess what
fires, reveal the techniques, telemetry, detections, and score.

**Why here:** 233 modeled actions is already a curriculum. Cheapest build on
the list and the only one whose value is reach rather than revenue — it makes
the org legible to people who will never install a Rust CLI.

### 7. Cloud / SaaS control plane

The same thesis pointed at CloudTrail, Entra, Okta, Workspace: given an API
call, what does it log and what detects it.

**Why last:** the largest audience and the least crowded, but it shares almost
no code with anything above — a new knowledge base, a new event model, new rule
sources. Closer to a second company than a second tool.

## Horizon

Bigger bets. Each is gated on something earlier on this page landing first —
detection feasibility under Next, or an entry from the queue — and each is
sketched rather than specified. That is the honest state of them. Roughly
ordered by how soon the dependency clears.

### Agent substrate — ground truth for LLM agents doing security work

`opseclint-mcp` now serves the knowledge base to agents. This is the larger
version: a stable, versioned service that answers *what does this action emit,
what detects it, and could **you** see it* across every tool in the toolkit,
not just opseclint.

**Why it matters:** agents are being pointed at security work right now and
they have no ground truth. They hallucinate detections and confidently misjudge
what is observable. An agent grounded in a real knowledge base and a real
evaluator is materially less wrong, and that makes this infrastructure rather
than a tool.

**Depends on:** `opseclint-core` and `opseclint-mcp` — both shipped, so what
remains gating this is breadth from the queue, and the *could you see it* half
specifically needs detection feasibility.

**The hard part, and it is still the whole thing:** agents amplify whatever they
are given. Our abstain-honestly property stops being a nice trait and becomes
load-bearing — an `INDETERMINATE` that an agent silently rounds to "not
detected" is worse than no answer at all. The API has to make uncertainty
impossible to discard, which is an interface design problem more than a
technical one.

`opseclint-mcp` took a first pass: no result field is a boolean about detection,
every result names what it does not establish, and `describe_coverage` keeps
"nothing matched" distinguishable from "not modeled". That is the tractable
version — it makes uncertainty impossible to drop *silently*, which is not the
same as impossible to drop. Whether it actually changes how an agent reports is
unmeasured, and measuring it is the honest next question rather than assuming
the design worked. A versioned service spanning several tools multiplies the
surface where an abstention can be flattened, so this gets harder with breadth,
not easier.

**Timing:** the most time-sensitive item on this page. The window where being
the obvious grounding source is winnable is now, not in three years.

### Negative-space engine — enumerate what is invisible

Every security tool enumerates what you *can* see. Invert it: given a sensor
config and a ruleset, produce the techniques that are invisible in this
environment, ranked by how much an adversary would want them. Not "here are
your alerts" but "here are the 340 things that would leave no trace here."

**Why it matters:** no one can produce this today. It is the single most useful
artifact a defender could hold, and it is the purest expression of the thesis —
absence of a finding, made explicit and enumerable instead of assumed.

**Depends on:** detection feasibility (Next), plus real knowledge-base
breadth.

**The hard part is an honesty trap.** "Invisible" is only meaningful relative
to a technique universe we have modeled, and 233 entries is a floor, not a map.
An incomplete blind-spot list presented as complete is exactly the failure this
org exists to argue against — it would be our own tool telling the lie we
built the org to expose. Any version of this has to lead with what it does not
model, and that framing has to survive contact with marketing.

### Counterfactual incident replay — "would we have seen this?"

Feed in a breach report, an intel writeup, or an emulation plan; get back a
step-by-step verdict with the specific collection gap at each step.

**Why it matters:** every team does this by hand, badly, in a meeting. It turns
threat intel from reading material into a ranked remediation list.

**Depends on:** detection feasibility (Next).

**The hard part:** parsing prose intel into a technique sequence is the
unsolved half. The tractable version takes structured input — an ATT&CK
Navigator layer, a TTP list, an emulation plan — and leaves free-text ingestion
to a later, clearly-labeled, best-effort mode. Whatever assists the parsing,
the *verdict* must stay mechanically derived and checkable; a plausible-sounding
answer here is worse than none.

### Collection compiler — coverage-driven sensor configuration

Today Sysmon configs are hand-written XML copied from a GitHub repo and rarely
audited. Invert the direction: declare the coverage you want and the event
volume you can afford, emit an optimized config.

**Why it matters:** it reframes sensor configuration from folklore into
engineering, and it is the natural inverse of the feasibility checker — same
model, run backwards.

**Depends on:** detection feasibility (Next), whose config parsing this
reuses in reverse.

**The hard part, and it is a different kind of hard:** this is the first tool
whose output people *deploy*. Everything else on this page reports; a bug here
degrades someone's actual security posture rather than misdescribing it. It
also needs an event-volume cost model, and nobody has good public data for
that. Blast radius argues for shipping it as a proposer — emit a diff and an
explanation, never write the live config.

### Detection package manager — dependency resolution for detection content

Signed, versioned detection bundles that **declare their telemetry
dependencies**. Install a technique bundle and it tells you what collection it
requires, and refuses to claim coverage the environment cannot support.

**Why it matters:** detection content today ships the way software did in 1998
— copy a YAML file from a repo, hope. Declared dependencies plus a feasibility
check is the piece that makes "detection-as-code" mean something.

**Depends on:** `sigmalint` (queue 1), the regression harness (queue 2), and
feasibility (Next). Dependency resolution is meaningless without all three.

**The hard part:** package managers are won by distribution and content, not by
design. This is worthless without publishers and adopters, which makes it an
ecosystem play with a long fuse — the right move is probably to make the
*format* excellent and let someone else run a registry.

### The Ezekiel Index — a public, reproducible measurement

A recurring published measurement: across the public SigmaHQ ruleset and the
sensor configs people actually deploy, what percentage of ATT&CK is *provably*
detectable? Methodology open, results reproducible, run on a schedule.

**Why it matters:** the DBIR and the OWASP Top 10 are enormously influential
and largely qualitative. An empirical, reproducible benchmark would be cited
constantly — and it is close to free, because it is existing tooling pointed at
public data.

**Depends on:** detection feasibility (Next). Cheapest item in this section
by a wide margin once that exists.

**The hard part:** publishing a number that grades other people's ecosystems
invites scrutiny, which is fine — provided the methodology is genuinely open
and the number moves when reality does. The failure mode is an index that
becomes marketing, and the guard against it is publishing the code and the
inputs alongside the result, every time.

**Status:** the harness shipped in opseclint 1.8.1
([opseclint#144](https://github.com/ezekiellabs/opseclint/pull/144)).
The monthly run starts on 2027-01-01.
`scripts/ezekiel-index.sh` scores pinned public Sysmon and auditd configs
against a pinned SigmaHQ ruleset and ATT&CK Enterprise 20.1, per technique,
as a range from techniques with a rule that can fire to those that might, plus
the share provably dark. Every result carries its inputs and re-runs exactly
with `--from`. A monthly workflow computes it as a build artifact. No result
has been published yet.

## Considered, ranked low

Kept here so they do not get re-proposed without the reasoning.

### Ruleset coverage mapper

Point it at a whole detection library, get an ATT&CK Navigator layer of real
coverage plus duplicates and orphans.

Cheap — `--navigator` and the technique index already exist, so maybe two
weeks. But DeTT&CT and Sigma's own tooling occupy this space, and it measures
rule *presence*, which is precisely the metric detection feasibility exists to
debunk.
Building it would put us slightly at odds with our own thesis.

### Sensor-config auditor

The config half of the Next entry on its own: given a Sysmon config, which of
opseclint's 233 modeled actions go dark? No ruleset involved.

Smallest scope and ships fastest, but it is a **feature, not a product** — it
belongs as an opseclint flag. It is also the right way to prototype detection
feasibility:
add config parsing behind a flag, see whether the output is compelling, then
split it out.

## How this list changes

Anything here can be argued down or reordered; open a
[discussion](https://github.com/ezekiellabs/opseclint/discussions). What does
not change is the bar: a tool ships when it is honest about its own limits.
Absence of a finding is never proof of stealth, and that applies to the toolkit
as much as to any command it analyzes.
