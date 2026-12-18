# AGENTS.md

## Layout

This repo is a [chezmoi](https://www.chezmoi.io) source directory. `.chezmoiroot` points chezmoi at `home/`, so only `home/` maps onto `$HOME`; everything else at the root is repo tooling.

- `home/`: dotfiles under chezmoi source names (`dot_`, `private_`, `executable_`, `.tmpl`). Never edit files in `$HOME` and expect them to reach the repo; edit `home/` or run `chezmoi re-add`.
- `home/.chezmoi.toml.tmpl`: per-machine config. `.work` is true on the semi-trusted work machine.
- `home/.chezmoidata/secrets.toml`: which targets are secrets, by scope. Add secrets with `scripts/dotfiles-secret`, never by committing their content.
- `linked/`: files `$HOME` symlinks to through `symlink_` templates. Editing the target edits the repo.
- `flake.nix`: `nix develop` gives chezmoi, rage, op, gpg, prek and gitleaks, and installs the prek pre-commit hook; `nix flake check` runs `scripts/check-render`.
- Secret scanning: the prek hook runs gitleaks (`.gitleaks.toml`) on every commit, and `.github/workflows/secrets.yml` runs gitleaks and TruffleHog in CI. Never bypass the hook with `--no-verify`; if it flags a real secret, move it to 1Password. `.gitleaksignore` is only for fingerprints of old, already-public history.

## Testing changes

Run `scripts/check-render` (or `nix flake check`) after any change under `home/`. It renders both scopes on darwin and linux with `--skip-secrets`, in a temp dir, and fails on template errors and on secret stubs missing from `secrets.toml`.

Never `chezmoi apply` to, or `chezmoi add` from, the real `$HOME` while testing. To inspect output, isolate the run in a scratch dir:

```
S=$(mktemp -d)
chezmoi execute-template --init --source . --override-data '{"work":false,"opAccount":""}' \
  < home/.chezmoi.toml.tmpl > "$S/chezmoi.toml"
chezmoi --source . --config "$S/chezmoi.toml" --persistent-state "$S/state.boltdb" \
  --destination "$S/dst" --skip-secrets apply
```

- Without `--config`, chezmoi reads this machine's real config. Without `--persistent-state`, it records `run_once_`/`run_onchange_` state in the real `chezmoistate.boltdb`.
- chezmoi finds its config through `XDG_CONFIG_HOME`, so overriding `HOME` alone does not isolate it. Always pass `--config`.
- `--skip-secrets` keeps 1Password out of it. Never call the real `op`.
- Render both scopes: once with `work=false` and once with `work=true`.
- Write `run_` scripts against `.chezmoi.destDir`, not `$HOME`, so they honour `--destination`.

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on kusold/dotfiles via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Uses the five default triage labels (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/`. See `docs/agents/domain.md`.
