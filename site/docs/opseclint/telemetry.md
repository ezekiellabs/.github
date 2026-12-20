# Ingest real telemetry

Everything in [Usage](usage.md) is *predictive*: given a command, opseclint
resolves the telemetry a sensor **would** emit. `--telemetry` flips the
direction. It ingests the events a sensor **actually recorded** and maps each
back to techniques, detectability, and coverage: "given what the sensor did
record, which techniques does this represent?"

```bash
opseclint --telemetry sysmon-events.json --platform windows-sysmon
opseclint --telemetry audit.log --format auditd --platform linux-auditd
opseclint --telemetry exec.jsonl --format esf --platform macos-es
```

## Formats

Select with `--format`:

`sysmon` (default)
:   Windows **Sysmon Event ID 1** (Process Create), as a JSON array of events
    or JSONL. Network, file and registry events (EID 3 / 11 / 13) are read too.

`auditd`
:   Linux **auditd** `execve` events, as raw `audit.log` text. The multi-line
    `SYSCALL` / `EXECVE` / `CWD` records of one event are reassembled by their
    `audit(…)` id, argv is rebuilt from the `EXECVE` fields (quoted and
    hex-encoded values decoded), and the program is taken from the `exe` path.
    `SOCKADDR` and `PATH` records supply network and file events.

`esf`
:   macOS **Endpoint Security** `NOTIFY_EXEC` events, as `eslogger exec` JSON
    (array, single object, or JSONL). Image, argv and working directory come
    from `event.exec.target`; the calling process supplies a real
    `ParentImage`. `NOTIFY_OPEN` / `NOTIFY_CREATE` / `NOTIFY_WRITE` /
    `NOTIFY_CONNECT` supply file and network events.

## What you get back

Each record reduces to the same command the analyzer already understands, so
`--json`, `--sarif`, `--navigator` and `--edr` all work on ingested events, and
observed verdicts agree with predicted ones.

Process executions are the units of analysis. A recognized network, file or
registry event is **correlated by process id** back to the execution that
caused it and shown as confirmed secondary telemetry, a green `◉ observed:`
line:

```console
$ opseclint --telemetry audit.log --format auditd --platform linux
● CRITICAL 85  Access to /etc/shadow — password hash exposure   (T1003.008)
               ◉ observed: file opened /etc/shadow
● HIGH     58  Writing to system cron locations — scheduled-task persistence
               ◉ observed: file created /etc/cron.d/backdoor
```

An event with no captured causing execution (a registry Run key set by an
uncaptured process, a LaunchAgent plist written by a service) is matched
directly against the knowledge base and reported on its own, so persistence
written outside a captured command still surfaces.

## Resolve auditd users

```bash
opseclint --telemetry audit.log --format auditd --users /etc/passwd
```

`--users <passwd-file>` resolves numeric uids to names so `User`-keyed
detections can be decided. Without it, a numeric uid is left unresolved rather
than guessed.

## Evaluate rules against the real event

A recorded event carries more than a command line. Pair `--telemetry` with
`--sigma` and each detection is evaluated against the **recorded event**, so a
rule keyed on a field a command line can't supply resolves instead of reading
`indeterminate`:

```bash
opseclint --telemetry sysmon-events.json --platform windows-sysmon --sigma ./sigma/rules
# ◆ Sigma: Certutil Spawned By An Office Application (…) fires (high)
#   — predictive mode would read: indeterminate (needs ParentImage)
```

Deeper detail: [Ingesting real telemetry (reference)](reference/telemetry-ingest.md).
