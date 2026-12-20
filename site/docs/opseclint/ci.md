# CI and GitHub

## The `--ci` flag

`--ci` turns any analysis into a pass/fail exit code:

| Used with | Exits non-zero when |
| --------- | ------------------- |
| a plain run + `--threshold N` | the loudest action scores `>= N` |
| `--coverage-gaps` | any gap is found |
| `--diff` | the change is louder than the baseline |
| `--coverage-gaps --diff` | coverage regressed |
| `--explain` | the rule fires on any benign line |
| `--regression` | any case line fails (or, with `--baseline`, any line changed for the worse) |
| `--feasibility` | any rule is `DEAD` |
| `--feasibility --diff` | any rule became `DEAD` |

```bash
opseclint script.sh --ci --threshold 70
```

`--threshold` defaults to `50`, so `--ci` on its own fails on any HIGH or
CRITICAL action.

## GitHub Action

A composite action downloads a released binary and analyzes a path (Linux
runners):

```yaml
- uses: ezekiellabs/opseclint@v1
  with:
    path: examples/
    platform: linux-auditd        # or windows-sysmon | macos-es
    fail-threshold: "75"          # optional: fail the job on a loud action
    sarif-file: opseclint.sarif   # optional: emit SARIF...

- uses: github/codeql-action/upload-sarif@v4   # ...then upload it
  with:
    sarif_file: opseclint.sarif
```

`@v1` follows the latest 1.x release. For a reproducible run, pin a full tag
such as `@v1.9.0` and set `version:` to the same tag, since `version` (the
binary the action downloads) defaults to `latest`. The inputs are defined in
[`action.yml`](https://github.com/ezekiellabs/opseclint/blob/main/action.yml).

## Code scanning

Uploading SARIF (above) puts findings in the repository's **Security → Code
scanning** tab, tagged with their ATT&CK technique and a `security-severity`
from the detectability score. opseclint's own
[CI workflow](https://github.com/ezekiellabs/opseclint/blob/main/.github/workflows/ci.yml)
has a working upload job to copy.

## Recipes

Gate a detection-content repository on rule edits:

```yaml
- run: opseclint --regression --sigma rules/ --cases tests/ --ci
```

Gate a Sysmon config change:

```yaml
- run: |
    git show origin/main:sysmonconfig.xml > /tmp/base.xml
    opseclint --feasibility --sigma sigma/rules --sysmon-config /tmp/base.xml --json > base.json
    opseclint --feasibility --sigma sigma/rules --sysmon-config sysmonconfig.xml --diff base.json --ci
```
