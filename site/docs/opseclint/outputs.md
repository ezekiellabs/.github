# Output formats

The default is a colored terminal report (color switches off automatically when
output is not a terminal; `--no-color` forces it off). Every analysis can also emit a
machine-readable format.

## JSON (`--json`)

```bash
opseclint script.sh --json > report.json
```

The full report as JSON. A saved JSON report is also the baseline for
[`--diff`](coverage.md#coverage-diff-diff).

## SARIF (`--sarif`)

```bash
opseclint script.sh --sarif > opseclint.sarif
```

[SARIF 2.1.0](https://sarifweb.azurewebsites.net/), so findings surface in a
repository's **Security → Code scanning** tab, tagged with their ATT&CK
technique and a `security-severity` derived from the detectability score. See
[CI and GitHub](ci.md).

## ATT&CK Navigator layer (`--navigator`)

```bash
opseclint script.sh --navigator > layer.json
```

Load the file in the [ATT&CK Navigator](https://mitre-attack.github.io/attack-navigator/)
(**Open Existing Layer → Upload from local**) to see the playbook's techniques
on the matrix. With `--feasibility` it instead shows which techniques a sensor
config takes dark; see [Feasibility](feasibility.md#which-techniques-go-dark-navigator).

## EDR telemetry (`--edr`)

The telemetry line answers "what does the OS record?"; `--edr` answers "what
would my EDR console show?" by mapping each finding to the sensor event or
hunting table the major EDRs surface it as.

```console
$ opseclint -c 'rundll32 comsvcs.dll, MiniDump 660 lsass.dmp full' --platform windows --edr

 ● CRITICAL 84  L1  LSASS memory dump via comsvcs.dll MiniDump — credential access
                ├ T1003.001 OS Credential Dumping: LSASS Memory
                ├ ◈ Sysmon EID 10 (Process Access) targeting lsass.exe
                ├ ◆ Sigma: LSASS dump via comsvcs MiniDump (proc_creation_win) (high)
                ├ ◎ CrowdStrike Falcon: (credential-access detection; ProcessRollup2 of the accessing process)
                ├ ◎ Microsoft Defender for Endpoint: DeviceEvents (ActionType OpenProcessApiCall)
                ├ ◎ SentinelOne: Cross-Process (open process handle)
                └ ◎ Elastic Defend: process (event.action:process_access)
```

Pass a vendor (`crowdstrike`, `defender`, `sentinelone`, `elastic`) or omit
the value for all four.

| Vendor | Values are |
| ------ | ---------- |
| CrowdStrike | `event_simpleName` |
| Microsoft Defender for Endpoint | Advanced Hunting tables |
| SentinelOne | Deep Visibility event types |
| Elastic | ECS `event.category` / `event.type` |

The mappings are **representative**. Validate them against your own sensor
version and telemetry config. A `(…)` value means that sensor has no
first-class event for the class and the activity surfaces indirectly.

## Starter Sigma rules (`--scaffold`)

```bash
opseclint script.sh --scaffold > starter-rules.yml
```

Generates a starter Sigma rule per modeled action, one per log source the
action shows up in (so an action with a network or file footprint also gets a
`network_connection` or `file_event` rule). Combined with
[`--coverage-gaps`](coverage.md), it scaffolds only the blind-spot actions:

```bash
opseclint playbook.sh --sigma sigma/rules --coverage-gaps --scaffold > gap-rules.yml
```
 Where opseclint's own matching has no exact Sigma
equivalent, the rule is made broader rather than narrower and flagged with a
`# NOTE:` comment. Treat the output as a draft to review, not a finished rule.
