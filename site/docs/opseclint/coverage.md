# Coverage gaps and diffs

## Find blind spots (`--coverage-gaps`)

The headline purple-team feature. Given a playbook and a real `--sigma`
ruleset, report the **blind spots**: actions whose ATT&CK techniques *have*
rules, yet none of those rules fire on the specific command.

```console
$ opseclint examples/recon.sh --sigma sigma/rules --coverage-gaps
opseclint — coverage gaps (linux-auditd) vs 251 rule(s)

  ✓ COVERED  L23  Bash /dev/tcp reverse shell   [T1059.004, T1071]
        fires: Suspicious Reverse Shell Command Line
  ⚠ GAP      L18  Socket / network connection discovery   [T1049]
        rule(s) exist for its technique(s), but none fire
  ? INDET    L6   System owner / current user discovery   [T1033]
        needs host fields to confirm

summary  1 gap(s), 10 covered, 3 indeterminate, 2 no-rules
```

| Status | Meaning |
| ------ | ------- |
| `COVERED` | A rule for the technique fires on this action |
| `GAP` | Rules for the technique exist, but none would trigger on this action |
| `INDET` | A matching rule needs a field a static analyzer can't see |
| `NO-RULES` | The ruleset has nothing for that technique |

With `--ci`, the run exits non-zero when any gap is found.

Close a gap fast with `--scaffold`, which writes a starter Sigma rule for each
action. See [Output formats](outputs.md#starter-sigma-rules-scaffold).

## Coverage diff (`--diff`)

Save a report with `--json`, then compare a later run against it to see what
changed: findings **added**, **removed**, or whose detectability or Sigma
verdict **shifted**. It answers "did this change make me louder or quieter?",
whether the change is to the playbook or to the ruleset.

```console
$ opseclint before.sh --json > baseline.json
$ opseclint after.sh --diff baseline.json

opseclint · coverage diff · linux-auditd
baseline 4 finding(s) · current 2 finding(s)
────────────────────────────────────────────────────────────
 + MEDIUM   35  Running process discovery  T1057
 - CRITICAL 82  Bash /dev/tcp reverse shell — interactive C2 channel  T1059.004, T1071
 - CRITICAL 80  Piping downloaded content directly into a shell interpreter  T1059.004, T1105
 - HIGH     55  Remote file transfer / HTTP client — tool ingress or exfil  T1105
────────────────────────────────────────────────────────────
 summary  +1 · -3 · ~0 · max noise 82 → 45 · quieter
```

The diff is collapsed per rule, not per line, so it survives line-number
shifts. It honors `--json` for a machine-readable delta, and pairs with
`--sigma` to catch a rule flipping a finding from `no-fire` to `fires`. With
`--ci`, it exits non-zero when the change is **louder** (peak detectability
rose above the baseline).

## Diff blind spots between two rulesets

Combine `--coverage-gaps` with `--diff` to see which gaps **closed** and which
**opened**: "did my new rules actually improve coverage, and did anything
regress?"

```console
$ opseclint playbook.sh --sigma old-rules --coverage-gaps --json > gaps.json
$ opseclint playbook.sh --sigma new-rules --coverage-gaps --diff gaps.json

opseclint · coverage-gap diff · linux-auditd
gaps 3 → 1 · covered 5 → 7
────────────────────────────────────────────────────────────
 ✓ CLOSED   Bash /dev/tcp reverse shell — interactive C2 channel  GAP → COVERED [T1059.004, T1071]
 ⚠ OPENED   Socket / network connection discovery  COVERED → GAP [T1049]
────────────────────────────────────────────────────────────
 summary  1 closed · 1 opened · 0 changed · coverage regressed
```

Here `--ci` exits non-zero when coverage **regressed**: a previously covered
action became a blind spot, or the total gap count rose.
