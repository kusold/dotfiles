# AGENTS.md

## Layout

This repo is a [chezmoi](https://www.chezmoi.io) source directory. `.chezmoiroot` points chezmoi at `home/`, so only `home/` maps onto `$HOME`; everything else at the root is repo tooling.

- `home/`: dotfiles under chezmoi source names (`dot_`, `private_`, `executable_`, `.tmpl`). Never edit files in `$HOME` and expect them to reach the repo; edit `home/` or run `chezmoi re-add`.
- `home/.chezmoi.toml.tmpl`: per-machine config. `.work` is true on the semi-trusted work machine.
- `home/.chezmoidata/secrets.toml`: which targets are secrets, by scope. Add secrets with `scripts/dotfiles-secret`, never by committing their content.
- `flake.nix`: `nix develop` gives chezmoi, rage, op and gpg.

Never `chezmoi apply` to the real `$HOME` while testing. Use `--destination <scratch dir>`, and write `run_` scripts against `.chezmoi.destDir`, not `$HOME`.

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on kusold/dotfiles via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Uses the five default triage labels (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/`. See `docs/agents/domain.md`.
