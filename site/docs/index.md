---
title: Ezekiel Labs
---

# Ezekiel Labs

**Open-source red · blue · purple team tooling.**

Ezekiel Labs builds practical security tools for the space between offense and
defense. They tell you which actions are loud, which detections fire, and
exactly where the blind spots are, including when the honest answer is "you
can't see this."

This site holds the user guides and reference docs for every Ezekiel Labs
tool. Source lives on [GitHub](https://github.com/ezekiellabs).

## Tools

<div class="grid cards" markdown>

-   :material-eye-outline: **[opseclint](opseclint/index.md)**

    ---

    A detection-coverage analyzer. Point it at a command, script, or playbook
    and it resolves each action to the MITRE ATT&CK technique(s) it implements,
    the host telemetry it emits, and the detections that would fire, with a
    0–100 detectability score. *"What would a defender see?"*

    [Get started](opseclint/install.md) · [Usage](opseclint/usage.md) ·
    [GitHub](https://github.com/ezekiellabs/opseclint)

</div>

More are on the way. See the [roadmap](about/roadmap.md) for what is queued,
what is a longer bet, and what was considered and ranked low.

## What we're about

- **Honesty over everything.** Absence of a finding is never proof of stealth.
- **Purple by default.** Red and blue are two readings of the same event.
- **Open and self-contained.** MIT-licensed, and designed to drop into a CI
  pipeline or a purple-team engagement without ceremony.

Written down at greater length in [Governance](about/governance.md).

## Getting help

- Something broken? [Open an issue](https://github.com/ezekiellabs/opseclint/issues/new/choose)
  on the tool's repository.
- A vulnerability? Follow the [security policy](about/security.md); don't open
  a public issue.
- Everything else: see [Support](about/support.md).
