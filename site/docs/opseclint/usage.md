# Usage

opseclint reads a command, a file, or stdin, and reports every action it
recognizes, loudest first.

## Inputs

```bash
opseclint script.sh                    # analyze a file (Linux/auditd by default)
opseclint -c 'sudo cat /etc/shadow'    # analyze a single command
cat playbook.sh | opseclint            # read from stdin
```

The parser is quote-aware: it strips comments and `VAR=value` assignments,
splits on control operators (`;`, `&&`, `|`, …), unwraps `sudo`/`env`, joins
line continuations, and looks inside `$(...)` and backtick substitutions and
here-docs that feed a shell.

## Pick a platform

Select the host telemetry model with `--platform` (default `linux-auditd`):

| Platform         | Telemetry model                                  |
| ---------------- | ------------------------------------------------ |
| `linux-auditd`   | Linux with auditd / EDR syscall events           |
| `windows-sysmon` | Windows with Sysmon (Event IDs) / Security log   |
| `macos-es`       | macOS with Endpoint Security (ESF) / unified log |

```bash
opseclint app.ps1 --platform windows-sysmon
opseclint postex.sh --platform macos-es
```

Each platform has its own embedded knowledge base, so `whoami` resolves to
Linux `execve()` telemetry, a Windows Sysmon EID 1, or a macOS ESF
`NOTIFY_EXEC` depending on the target. Windows program names are normalized
(`C:\…\certutil.exe` → `certutil`).

## Reading a finding

```text
  L1  [CRITICAL 82]  Bash /dev/tcp reverse shell — interactive C2 channel
        technique  T1059.004 Command and Scripting Interpreter: Unix Shell
        telemetry  bash execve() followed by connect() to attacker IP
        detection  Sigma: Reverse shell via /dev/tcp redirection (proc_creation_lnx)
```

| Part | Meaning |
| ---- | ------- |
| `L1` | Line in the input |
| `CRITICAL 82` | [Detectability score](scoring.md) and its band |
| `technique` | ATT&CK technique(s) the action implements |
| `telemetry` | What the host sensor records for it |
| `detection` | Detection logic that targets it. Representative unless you pass `--sigma`; see [Sigma rules](sigma.md) |

## Filter and shape the output

```bash
opseclint script.sh --min 50        # only findings with detectability >= 50
opseclint script.sh --json          # machine-readable output
opseclint script.sh --sarif         # SARIF 2.1.0 for GitHub code scanning
opseclint script.sh --navigator     # ATT&CK Navigator layer (JSON)
opseclint script.sh --edr           # what CrowdStrike/Defender/S1/Elastic would show
opseclint script.sh --scaffold      # starter Sigma rule(s) per action
```

All of these are covered in [Output formats](outputs.md).

## Gate a pipeline

```bash
opseclint script.sh --ci --threshold 70   # exit 1 if the loudest action scores >= 70
```

See [CI and GitHub](ci.md).

## Try it on the examples

The repository ships sample playbooks under
[`examples/`](https://github.com/ezekiellabs/opseclint/tree/main/examples):

```bash
opseclint examples/recon.sh                                      # post-compromise recon (Linux)
opseclint examples/persistence.sh                                # accounts, cron, systemd, ld.so.preload, …
opseclint examples/defense-evasion.sh                            # SELinux/firewall/auditd off, log & history wiping
opseclint examples/windows-postex.ps1 --platform windows-sysmon  # Windows LOLBins, credential access
opseclint examples/macos-postex.sh    --platform macos-es        # keychain, Gatekeeper, launchd
```

## Command map

| Question | Command |
| -------- | ------- |
| What would a defender see if I ran this? | `opseclint script.sh` |
| What does this recorded telemetry represent? | `opseclint --telemetry events.json` → [Telemetry](telemetry.md) |
| Which real Sigma rules match, and do they fire? | `--sigma ./sigma/rules` → [Sigma rules](sigma.md) |
| Does this one rule fire on each line? | `--check-rule r.yml` → [Sigma rules](sigma.md#evaluate-one-rule-check-rule) |
| How can this rule fire, and what benign lines does it hit? | `--explain r.yml` → [Sigma rules](sigma.md#explain-a-rule-explain) |
| Does my ruleset still behave after an edit? | `--regression` → [Regression tests](regression.md) |
| Which actions does no rule catch? | `--coverage-gaps` → [Coverage](coverage.md) |
| Did this change make me louder, or close gaps? | `--diff baseline.json` → [Coverage](coverage.md#coverage-diff-diff) |
| Which rules can never fire on this sensor config or SIEM field list? | `--feasibility` → [Feasibility](feasibility.md) |
| Do the knowledge base's Sigma claims hold? | `--sigma ./sigma --verify-detections --platform windows` |
