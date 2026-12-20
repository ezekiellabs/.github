#!/usr/bin/env bash
# Copy the pages that live elsewhere into docs/ before a build, so the site
# never carries a second, hand-maintained copy of them.
#
#   scripts/prepare.sh <path-to-opseclint-checkout>
#
# - this repo's root ROADMAP/GOVERNANCE/CONTRIBUTING/SECURITY/SUPPORT/CODE_OF_CONDUCT
#   -> docs/about/
# - profile/assets (owl, favicon, eye mark, social card)      -> docs/assets/
# - opseclint's docs/design/*.md                             -> docs/opseclint/reference/
#   with repo-relative links rewritten to GitHub URLs pinned to the commit read.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"   # site/
root="$(cd "$here/.." && pwd)"             # repository root
ops="${1:?usage: prepare.sh <path-to-opseclint-checkout>}"
ops="$(cd "$ops" && pwd)"
docs="$here/docs"

[ -d "$ops/docs/design" ] || { echo "prepare.sh: $ops has no docs/design" >&2; exit 1; }
sha="$(git -C "$ops" rev-parse HEAD)"
short="${sha:0:7}"
blob="https://github.com/ezekiellabs/opseclint/blob/$sha"

rm -rf "$docs/about" "$docs/assets" "$docs/opseclint/reference"
mkdir -p "$docs/about" "$docs/assets" "$docs/opseclint/reference"

# Org pages. Their links are already absolute GitHub URLs.
while read -r src dst; do
  cp "$root/$src" "$docs/about/$dst"
done <<'LIST'
ROADMAP.md roadmap.md
GOVERNANCE.md governance.md
CONTRIBUTING.md contributing.md
SECURITY.md security.md
SUPPORT.md support.md
CODE_OF_CONDUCT.md code-of-conduct.md
LIST

for f in owl.svg favicon.svg eye-mark.svg og-image.png favicon-180.png; do
  cp "$root/profile/assets/$f" "$docs/assets/$f"
done
cp "$ops/docs/demo.svg" "$docs/opseclint/demo.svg"

# opseclint design notes. A link that climbs out of docs/design/ points at the
# source tree, which the site does not carry: send it to GitHub at this commit.
# Links between design notes stay relative and keep working.
for src in "$ops"/docs/design/*.md; do
  name="$(basename "$src")"
  # shellcheck disable=SC2016  # the backticks are Markdown, not command substitution
  {
    printf '!!! note "Synced from opseclint"\n'
    printf '    This page is copied from [`docs/design/%s`](%s/docs/design/%s) at\n' "$name" "$blob" "$name"
    printf '    commit `%s`. Edit it there; this copy is replaced on every build.\n\n' "$short"
    sed -E "s#\]\(\.\./\.\./([^)]*)\)#](${blob}/\1)#g" "$src"
  } > "$docs/opseclint/reference/$name"
done

cat > "$docs/opseclint/reference/index.md" <<MD
# Reference

The design notes and reference material behind opseclint, copied from the
[opseclint repository](https://github.com/ezekiellabs/opseclint/tree/$sha/docs/design)
at commit \`$short\` each time this site builds. They go deeper than the guide
pages: what each analysis proves, what it deliberately does not, and why.

| Page | What it covers |
| ---- | -------------- |
| [The \`match\` schema](match-schema.md) | How a knowledge-base entry matches a command or an event |
| [Ingesting real telemetry](telemetry-ingest.md) | Sysmon, auditd and ESF ingest, and process correlation |
| [Sigma rule-logic evaluator](rule-logic-evaluator.md) | The three-valued FIRES / NO-FIRE / INDETERMINATE evaluator |
| [Detection feasibility](detection-feasibility.md) | Which rules a sensor config can never feed |
| [Regression tests](regression.md) | Case files, the benign corpus, and baselines |
| [The Ezekiel Index](ezekiel-index.md) | Methodology for scoring public sensor configs |
MD

echo "prepare.sh: docs/ ready (opseclint @ $short)"
