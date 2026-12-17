# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

> This repo is checked out as `$HOME` by yadm, so anything at the repo root lands in `~`. Domain docs therefore live under `.github/` instead of the usual root locations: `.github/GLOSSARY.md` (not `GLOSSARY.md`) and `.github/adr/` (not `docs/adr/`). Never create them at the root.

## Before exploring, read these

- **`.github/GLOSSARY.md`**
- **`.github/adr/`**: read ADRs that touch the area you're about to work in.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates them lazily, at the paths above, when terms or decisions actually get resolved.

## File structure

Single-context:

```
/
└── .github/
    ├── GLOSSARY.md
    └── adr/
        ├── 0001-yadm-as-dotfile-manager.md
        └── 0002-...md
```
## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in `.github/GLOSSARY.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0007 (event-sourced orders), but worth reopening because…_
