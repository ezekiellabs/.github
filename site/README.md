# Docs site

Source for <https://ezekiellabs.g3rt.com>, built with
[Zensical](https://zensical.org) and deployed to GitHub Pages by
[`.github/workflows/docs-site.yml`](../.github/workflows/docs-site.yml).

| Path | What it is |
| ---- | ---------- |
| `zensical.toml` | Site config and navigation |
| `docs/` | Hand-written pages: the home page and the opseclint user guide |
| `scripts/prepare.sh` | Copies in pages that live elsewhere (see below) before a build |

Some pages are **not** kept here, so the site never holds a second copy that can
drift. `scripts/prepare.sh` copies them in at build time and they are gitignored:

- `docs/about/`: this repository's `ROADMAP.md`, `GOVERNANCE.md`,
  `CONTRIBUTING.md`, `SECURITY.md`, `SUPPORT.md` and `CODE_OF_CONDUCT.md`.
- `docs/opseclint/reference/`: opseclint's `docs/design/*.md`, with links into
  its source tree rewritten to GitHub URLs pinned to the commit read.
- `docs/assets/`: the owl, favicon and social card from `profile/assets/`.

Edit those at their source. The workflow rebuilds on a push here and daily, so
a change to opseclint's design notes reaches the site within a day (or run the
workflow by hand).

## Build locally

```bash
python3 -m venv .venv && .venv/bin/pip install -r site/requirements.txt
git clone https://github.com/ezekiellabs/opseclint ../opseclint   # if not already
site/scripts/prepare.sh ../opseclint
cd site && ../.venv/bin/zensical serve        # http://localhost:8000
```

`zensical build --strict` is what CI runs; it fails on a broken link or anchor.

The user guide under `docs/opseclint/` restates the opseclint README in
task-sized pages. When a flag changes there, change it here in the same breath.
