# Detection feasibility

The question one layer down from "what would a defender see?": given a ruleset
and the host's **actual sensor configuration** (auditd or Sysmon), which rules
are **dead on arrival** because the sensor never produces the records they key
on?

## auditd

```console
$ opseclint --feasibility --sigma sigma/rules --audit-rules /etc/audit/audit.rules
At least 49 of 53 auditd-fed rule(s) can never fire with this config.
  DEAD 49  LIVE 0  UNKNOWN 4

DEAD · provably cannot fire — what the config never produces
    31  no audit rule produces EXECVE records (needs an execve/execveat syscall rule or a -p x watch)
    11  no audit rule produces PATH records
    10  no audit rule produces SYSCALL records
```

That is a stock distribution `audit.rules` (no rules in it) against SigmaHQ.
`--audit-rules` also takes a directory such as `/etc/audit/rules.d`.

### Verdicts

`DEAD`
:   Provably cannot fire. Every path through its `condition:` needs a record
    type, syscall, or audit key the config never produces, or one an `exclude`
    / `never` rule drops (cited by file and line).

`LIVE`
:   The records it needs are collected without filtering. It *can* fire, not
    that it will.

`UNKNOWN`
:   Only filtered collection could feed it, such as an `auid` filter, a path
    watch, or a user-space record type.

`NOT-ANALYZED`
:   Its log source is not something the config describes, or it is a
    correlation or filter rule.

`DEAD` is a floor: anything the analysis cannot prove lands in `UNKNOWN`. The
condition is evaluated, not just the field list, so `selection_a or
selection_b` stays live when only one branch is dead. auditd's first-match
ordering, `-A`, `-D`, `-a never,task` and `-e 0` are honored.

### Linux `process_creation` rules

These are left out by default, because an audit config cannot say whether your
SIEM maps auditd execve events onto that category. If it does, say so:

```bash
opseclint --feasibility --sigma sigma/rules --audit-rules audit.rules --process-creation auditd
```

They are then read through a fixed mapping (`Image` from `exe`, `CommandLine`
from the `EXECVE` arguments, `CurrentDirectory` from `CWD`, `User` from
`uid`/`auid`). A rule that needs `ParentImage`, which an auditd record does not
carry, reads `UNKNOWN` rather than `DEAD`, since a pipeline such as Laurel can
add it.

## Sysmon

```console
$ opseclint --feasibility --sigma sigma/rules --sysmon-config sysmonconfig-export.xml
At least 128 of 1864 Sysmon-fed rule(s) can never fire with this config.
  DEAD 128  LIVE 1329  UNKNOWN 407

DEAD · provably cannot fire — what the config never produces
   100  ImageLoad is not logged (empty include filter) (sysmonconfig-export.xml:425)
    23  ProcessAccess is not logged (empty include filter) (sysmonconfig-export.xml:472)
     2  RegistryEvent events it needs are excluded (2 config lines, e.g. sysmonconfig-export.xml:738)
     2  no PipeEvent include rule can match (sysmonconfig-export.xml:853)
     1  DnsQuery events it needs are excluded (sysmonconfig-export.xml:937)
```

A Sigma category maps to the Sysmon event that feeds it (`file_event` to
`FileCreate`, `registry_set` to `RegistryEvent`, …). Because Sysmon filters on
the same fields Sigma rules key on, the comparison goes down to content: an
include-only event type is `DEAD` for a rule when no include rule can match
what the rule searches for, and an exclude rule kills a rule only when it drops
*everything* the rule searches for. Negated conditions never prove anything,
and event types the config does not mention read `UNKNOWN`.

## Did a config change take anything dark? (`--diff`)

```console
$ opseclint --feasibility --sigma sigma/rules --sysmon-config sysmonconfig.xml --json > base.json
$ # ...edit the config...
$ opseclint --feasibility --sigma sigma/rules --sysmon-config sysmonconfig.xml --diff base.json --ci
  DEAD 128 → 129  LIVE 1329 → 1328  UNKNOWN 407 → 407

1 rule(s) can no longer fire that could before.

NEWLY DEAD 1 · this change took them dark
  Suspicious WebDav Client Execution Via Rundll32.EXE (windows/process_creation/…)  LIVE → DEAD
      ProcessCreate events it needs are excluded (sysmonconfig.xml:85)
```

Only verdicts that moved are listed, each newly dead rule with the config line
responsible. Rules are matched by Sigma `id`, so the same diff works across a
ruleset update. With `--ci` it exits `1` when any rule is dead now that was not
before, which makes it a pull-request check for a sensor config.

## Which techniques go dark? (`--navigator`)

```bash
opseclint --feasibility --sigma sigma/rules --sysmon-config sysmonconfig.xml --navigator > dark.json
```

Produces an [ATT&CK Navigator](https://mitre-attack.github.io/attack-navigator/)
layer. Each technique is scored by the share of its rules *not* proven dead, so
`0` (red) means every checked rule for it can never fire under this config. A
technique missing from the layer had no rule checked, which is not the same as
covered.

## Gate it

`--json` lists every rule; with `--ci` the run exits non-zero when any rule is
`DEAD`.

## The Ezekiel Index

The same analysis, run across public Sysmon and auditd baselines and counted
per ATT&CK technique, is published as the Ezekiel Index. See its
[methodology](reference/ezekiel-index.md).

Deeper detail: [Detection feasibility (reference)](reference/detection-feasibility.md).
