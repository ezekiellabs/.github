# Regression tests for a ruleset

Detection engineers edit rules constantly, usually with no test suite.
`--regression` is one: each rule gets command lines it **must** fire on and
lines it **must not**, kept in small YAML case files keyed by the rule's Sigma
`id`, and the whole ruleset is checked against them on every change.

## Write a case file

```yaml
# tests/clear-logs.yml
rule: 80915f59-9b56-4616-9de0-fd0dea6c12fe   # Linux Logs Clearing Attempts
match:
  - "shred -u /var/log/auth.log"
nomatch:
  - "rm -rf target/debug"
```

Write one command per case line. Each command on a compound line is evaluated
with the whole line as its `CommandLine`.

## Run it

```console
$ opseclint --regression --sigma sigma/rules --cases tests/
opseclint · regression
────────────────────────────────────────────────────────────
 2686 rules run, 1 with case files
 36955 pass  7 fail  31080 undecided
 1271 rule(s) could not be decided on any line: they key on fields a command line does not carry, so they were not tested

 ✗ File or Folder Permissions Change
   linux/auditd/execve/lnx_auditd_file_or_folder_permissions.yml · 74c01ace-…
   [benign] chmod 644 index.html  should not fire, did
     benign
 …
```

Every Linux, Windows and macOS detection rule under `--sigma` also runs against
the built-in benign corpus (plus your `--benign FILE`) and the knowledge base's
attack commands for its platform. Each judged line is **PASS**, **FAIL** or
**UNDECIDED**.

!!! warning "UNDECIDED is never a pass"
    A rule keyed on `ParentImage` or `EventID` can't be settled from a command
    line. The summary counts those rules separately, so "0 failures" can't hide
    "0 rules tested". A case file naming a rule the ruleset no longer has is a
    failure too.

## Start from something (`--init`)

```bash
opseclint --regression --sigma sigma/rules --cases tests/ --init
```

Writes a starter case file for every rule that has none, from the example lines
[`--explain`](sigma.md#explain-a-rule-explain) confirms fire and the knowledge
base's attack commands the rule catches, each marked as generated. It never
overwrites a file.

Generated lines prove only that a rule fires *today*: they catch a regression,
not a wrong rule. Add `nomatch:` lines of your own.

## Gate a pull request

```bash
opseclint --regression --sigma rules --cases tests/ --ci
```

`--ci` exits `1` on any failing line or unusable case file.

On a ruleset with known false positives, gate on **change** instead. Save a
report on the base branch, then compare:

```bash
opseclint --regression --sigma base/rules --cases tests/ --json > base.json
opseclint --regression --sigma rules --cases tests/ --baseline base.json --ci
```

`--baseline` lists lines a rule stopped firing on (its own `match:` lines and the
knowledge base's attack commands) and benign lines it started firing on, and
`--ci` then fails only on those. Because the attack commands are included, a
rule with no case file still reports when an edit stops it catching a modeled
attack.

Deeper detail: [Regression tests (reference)](reference/regression.md).
