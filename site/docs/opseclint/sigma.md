# Sigma rules

opseclint speaks [Sigma](https://sigmahq.io), the open detection-rule format.
There are three ways to use it: enrich a report with a real ruleset, evaluate
one rule line by line, or explain what a rule catches.

## Enrich a report with a real ruleset (`--sigma`)

By default, detection references in the knowledge base are *representative*.
Point `--sigma` at a checkout of [SigmaHQ/sigma](https://github.com/SigmaHQ/sigma)
(or any directory of Sigma YAML) and opseclint indexes every rule by its ATT&CK
technique tag, then replaces each finding's references with the **genuine rule
titles and UUIDs** that match. Only rules for the selected platform's
`logsource.product` are used.

```bash
git clone --depth 1 https://github.com/SigmaHQ/sigma
opseclint examples/recon.sh --sigma sigma/rules
# ◆ Sigma: Linux Command History Tampering (fdc88d25-…) fires (high)
# ◆ Sigma: Linux Reverse Shell Indicator (83dcd9f6-…) no-fire (critical)
```

Each attached rule is also **evaluated** against the matched command:

| Verdict | Meaning |
| ------- | ------- |
| `fires` | The rule's logic matches this command |
| `no-fire` | The rule's logic does not match it |
| `indeterminate` | The rule needs a field a command line can't carry (`ParentImage`, a hash, …), so opseclint abstains instead of guessing |

!!! tip "`indeterminate` is its own answer"
    It never means "not detected". If you need those rules decided, feed
    recorded events with [`--telemetry`](telemetry.md#evaluate-rules-against-the-real-event).

The parsed index is cached to disk, fingerprinted by the ruleset directory, so
repeat runs against a large checkout skip re-parsing and print `[cached]`. Set
`OPSECLINT_CACHE_DIR` to move the cache; `--no-sigma-cache` bypasses it.

## Evaluate one rule (`--check-rule`)

Run a single rule's actual `detection:` / `condition:` logic against every
command in the input:

```console
$ opseclint script.sh --check-rule docker_socket.yml
sigma rule check: Docker Socket Access Via Curl Or Wget (85f46916-…)
  L1   curl   FIRES
  L2   wget   NO-FIRE
  L7   curl   INDETERMINATE
         (needs ParentImage)
```

## Explain a rule (`--explain`)

Point it at one rule and it answers the two triage questions: *what would make
this fire?* and *what ordinary activity does it catch?*

```console
$ opseclint --explain sigma/rules/windows/process_creation/proc_creation_win_certutil_download.yml
opseclint · explain · Suspicious Download Via Certutil.EXE (19b08b1c-…)
  level medium · status test · logsource windows / process_creation · evaluated as windows-sysmon

CONDITION  all of selection_*

SEARCHES
  selection_flags
      CommandLine contains any of 'urlcache ', 'verifyctl ', 'URL '  [cmdline]
  selection_http
      CommandLine contains 'http'  [cmdline]
  selection_img  (any one of these)
      Image ends with '\certutil.exe'  [partial]
    or
      OriginalFileName is 'CertUtil.exe'  [partial]

TRIGGER SHAPES  1 way to fire
   1. selection_flags + selection_http + selection_img
      e.g. certutil.exe urlcache http
      decidable from a command line

FALSE-POSITIVE SURFACE · built-in benign corpus
  ✓ fires on none of it
  24 evaluated · 0 fire · 24 no-fire · 0 undecided
  rule author expects: Unknown
```

What it does:

1. Rewrites the rule's `condition` as the distinct ways it can be satisfied
   (**trigger shapes**).
2. Marks each field by whether a command line carries it (`[cmdline]`), only
   partly (`[partial]`), or only a host sensor does.
3. Where it can, builds an example command line for each shape and confirms
   with the evaluator that it fires.
4. Runs the rule against the knowledge base's modeled attack commands and a
   built-in corpus of ordinary admin and developer commands.

Options:

- `--benign FILE` adds your own known-benign command lines. This is the corpus
  that actually means something: the built-in one is a smoke test of a few
  dozen commands, not a false-positive rate.
- `--ci` exits `1` when the rule fires on any benign line, so a rule edit can be
  gated on it.
- `--json` gives the whole report.

The platform comes from the rule's `logsource.product`; `--platform` is the
fallback. Undecided lines are counted apart from no-fire ones, because a rule
that needs `ParentImage` has not spared a line it could not decide.

!!! note "Compound lines"
    Each command on a compound line is evaluated with the whole line as its
    `CommandLine`, as every rule check here does. So
    `cd /var/log && rm -rf target/debug` can fire a log-clearing rule even
    though `rm`'s own command line never mentions `/var/log`.

## Check the knowledge base's own claims

```bash
opseclint --sigma ./sigma/rules --verify-detections --platform windows
```

Checks that every Sigma claim in the knowledge base is backed by a real rule
that fires. The project runs this in CI against a pinned SigmaHQ revision.

Deeper detail: [Sigma rule-logic evaluator (reference)](reference/rule-logic-evaluator.md).
