# Score and internals

## Detectability score

A 0–100 estimate of how strongly an action surfaces in defensive telemetry.
Higher is louder.

| Score  | Severity |
| ------ | -------- |
| 0–24   | LOW      |
| 25–49  | MEDIUM   |
| 50–74  | HIGH     |
| 75–100 | CRITICAL |

A report's headline is its **loudest action**. `--ci` turns that into a gate:
the run exits non-zero when the loudest action meets or exceeds `--threshold`
(default `50`), so a team can fail a pipeline on tradecraft that exceeds an
agreed noise budget. `--min N` hides findings below `N`.

!!! warning "A low score is not stealth"
    The score describes signal the knowledge base models. An action with no
    finding, or a low one, may still be logged and caught by something
    opseclint doesn't know about.

## How it works

1. **Parser.** A quote-aware tokenizer strips comments and `VAR=value`
   assignments, splits on control operators, unwraps `sudo`/`env`/…, and
   resolves each segment to a program and arguments. A preprocessing pass joins
   line continuations, resolves commands hidden in `$(...)` and backtick
   substitutions, and handles here-docs (the body is skipped as data unless it
   feeds a shell interpreter).
2. **Knowledge base.** One per platform. Each entry maps a command (or a raw
   pattern) to ATT&CK techniques, the telemetry it emits, representative
   detections, and a detectability score. See the
   [`match` schema](reference/match-schema.md).
3. **Analyzer.** Matches every action against the knowledge base, deduplicates
   per line, and ranks findings loudest first.
4. **Report.** Terminal, JSON, SARIF or Navigator output, plus the CI gate.

All knowledge bases are embedded at compile time, so opseclint is a single
static binary with no runtime dependencies. Adding coverage is a data change,
not a code change; see
[CONTRIBUTING.md](https://github.com/ezekiellabs/opseclint/blob/main/CONTRIBUTING.md)
in the opseclint repository.

## Detection claims are proven, not asserted

Every Sigma claim in the knowledge base is checked in CI against a real rule
from a pinned SigmaHQ revision. On all three platforms the count of claims no
rule substantiates is zero, and the build fails if that number rises, if a
verdict gets worse, or if a change adds a claim the ruleset refutes. An entry
that cannot reach a real rule makes no claim at all.

## Three-valued verdicts

Rule evaluation everywhere in opseclint is three-valued: **FIRES**,
**NO-FIRE**, **INDETERMINATE**. Indeterminate means the input could not answer
the question, usually because the rule keys on a field a command line cannot
carry. Treat it as its own verdict, never as "not detected". See the
[rule-logic evaluator](reference/rule-logic-evaluator.md).
