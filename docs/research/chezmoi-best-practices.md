# chezmoi best-practices audit

Audit of the `chezmoi` branch (the yadm-to-chezmoi conversion) against chezmoi's own docs and source. Tested with chezmoi v2.74.2 from nixpkgs, which `chezmoi doctor` reports is one release behind v2.75.0. Doc URLs point at the live site. Source links are pinned to `v2.74.2` unless marked otherwise. Every command ran against scratch `--source/--destination/--config/--persistent-state` dirs. The real `op` was never called: the 1Password behaviour below comes from a fake `op` shim that logs its arguments.

## 1. Summary

The conversion is mostly idiomatic:
- `.chezmoiroot`, the `.chezmoi.toml.tmpl` config template, `.chezmoidata` combined with a templated `.chezmoiignore` for scoping, the `modify_` template for npmrc, and `onepasswordDocument` stubs are all mechanisms chezmoi documents.
- `scripts/dotfiles-secret` is not reinventing a built-in. chezmoi has no command that uploads to a password manager.

The biggest problems are behaviours that changed when moving from yadm's in-place `$HOME` repo to copy mode, plus two fail-open edges in the scope scheme:

1. **Deleted source files linger in `$HOME` and are still sourced by zsh.** One example is `env/golang.sh`, removed in `bd3d49e`. The fix is `exact_` or `.chezmoiremove`.
2. **`.work` comes from `.chezmoi.hostname`, which on macOS depends on the network.** chezmoi re-evaluates it on every `chezmoi init` or `update --init`, so a hostname change can silently flip the work machine to the personal scope. The fix is `promptBoolOnce`, defaulted from `scutil`.
3. **Secrets are gated on whether `op` is on `$PATH`.** chezmoi has an explicit `--skip-secrets` flag and an `[onepassword] prompt` setting that do this cleanly. They also matter for the planned home-manager activation.
4. **Every `diff`, `status`, `apply` and `verify` calls `op` again for each secret.** chezmoi's cache lasts only for one process.
5. **Built-in age and `rage` are picked implicitly, depending on `$PATH`.** Both handle the PQ keys with `recipientsFile`. v2.74.2's built-in age rejects a single PQ `recipient =`, which v2.75.0 fixes. v2.75.0 also removes `chezmoi age-keygen --pq` and `-y`.

## 2. Findings

Effort and value are each rated low, medium or high. "Revisits" says whether a finding reopens a decision you already made.

### 2.1 Departures from best practice

#### D1. Copy mode leaves deleted files behind, and zsh still sources them
- **Now:** `home/dot_config/zsh/{env,scripts,prescripts,plugins,functions}/` are plain directories. `dot_zshenv` and `dot_zshrc` source every `*.sh`/`*.zsh` file in them (`for script in $ZDOTDIR/env/*.sh`). Commit `bd3d49e` deleted `home/dot_config/zsh/env/executable_golang.sh`. Under yadm, deleting the file from the repo deleted it from `$HOME`. Under chezmoi copy mode the old `~/.config/zsh/env/golang.sh` stays on every existing machine and keeps getting sourced. The same thing happens with any file left over from the yadm era.
- **chezmoi says:** `exact_` means "Remove anything not managed by chezmoi" (https://www.chezmoi.io/reference/source-state-attributes/). `.chezmoiremove` lists targets to delete, and the docs advise checking first with `chezmoi apply --dry-run --verbose` (https://www.chezmoi.io/user-guide/manage-different-types-of-file/#ensure-that-a-target-is-removed, https://www.chezmoi.io/reference/special-files/chezmoiremove/).
- **Change:**
  - Rename those five directories to `exact_env`, `exact_scripts`, `exact_prescripts`, `exact_plugins` and `exact_functions`. Nothing else should write there. Do not apply `exact_` to `.config/zsh` itself, which holds `.antidote`, `.zcompdump` and history.
  - For one-off cleanups elsewhere, add `home/.chezmoiremove` with entries like `.config/zsh/env/golang.sh`.
  - Run `chezmoi apply -nv` first on the real machines.
- **Effort:** low. **Value:** high. **Revisits:** no. It is the documented way to get the yadm behaviour back in copy mode.

#### D2. `.work` relies on a hostname that is unstable on macOS and recomputed on every init
- **Now:** `home/.chezmoi.toml.tmpl` sets `$work := eq .chezmoi.hostname "mq-m-mkusold"`, recomputed each time the config template runs.
- **chezmoi says:**
  - `.chezmoi.hostname` is "the hostname … up to the first `.`" (https://www.chezmoi.io/reference/templates/variables/). It comes from `os.Hostname()` (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/chezmoi/chezmoi.go#L154-L160).
  - The macOS guide says "The result of the `hostname` command on macOS depends on the network that the machine is connected to. For a stable result, use the `scutil` command" (https://www.chezmoi.io/user-guide/machines/macos/#determine-the-hostname).
  - `promptBoolOnce` "returns the value of *map* at *path* if it exists … otherwise it prompts" (https://www.chezmoi.io/reference/templates/init-functions/promptBoolOnce/). `chezmoi init --promptBool` and `--promptDefaults` cover non-interactive runs (https://www.chezmoi.io/reference/commands/init/).
- **Why it matters:** if `chezmoi init` or `chezmoi update --init` runs while the work Mac has a DHCP-assigned name, `.work` becomes false. That one value controls the secret scope, the age identity and the npm registry.
- **Change:**
  ```
  {{- $guess := false -}}
  {{- if eq .chezmoi.os "darwin" -}}
  {{-   $guess = eq (output "scutil" "--get" "LocalHostName" | trim) "mq-m-mkusold" -}}
  {{- end -}}
  {{- $work := promptBoolOnce . "work" "Is this the semi-trusted work machine" $guess -}}
  ```
  After the first init the value is sticky: it is read back from `[data]` and not recomputed.
- **Effort:** low. **Value:** high. **Revisits:** no. It keeps "hostname mq-m-mkusold is work" but makes it a sticky default.

#### D3. Secrets are gated on `lookPath "op"`, and chezmoi has an explicit switch for this
- **Now:** `home/.chezmoiignore` ignores the machine's own scope's secret targets when `op` isn't on `$PATH`. `op` exists only inside `nix develop`, so a plain `chezmoi apply` silently skips all secrets. `chezmoi managed` and `ignored` also change depending on the shell you run them from.
- **chezmoi says:**
  - `--skip-secrets` means "Skip all templates containing secrets" (https://www.chezmoi.io/reference/command-line-flags/global/#-skip-secrets). In the source, every `onepassword*` function calls `SkipTemplateIf(c.skipSecrets)` (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/onepasswordtemplatefuncs.go#L103-L104). A skipped target is left untouched (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/chezmoi/sourcestate.go#L863).
  - I confirmed this in scratch: with `--skip-secrets` an existing target stayed as it was and `op` was never invoked.
  - When `op` fails, chezmoi aborts the whole apply with an error and leaves the file as it was (also tested).
- **Change:**
  - Drop the `lookPath "op"` block from `.chezmoiignore`. Then a missing `op` fails loudly: it is a dev-shell or PATH problem, not a reason to drift.
  - Use `chezmoi apply --skip-secrets` explicitly where secrets aren't wanted: agents, CI, home-manager activation (see U1).
  - Keep the other-scope ignore block. That part is the right tool, because it hides the other scope's targets entirely.
- **Effort:** low. **Value:** medium. **Revisits:** no.

#### D4. Agent and test instructions don't isolate chezmoi's config and state
- **Now:** `AGENTS.md` says to use `--destination <scratch dir>`. Without `--config`, chezmoi reads the real `~/.config/chezmoi/chezmoi.toml`. Without `--persistent-state`, it records `run_onchange_`/`run_once_` and entry state in the real `chezmoistate.boltdb`, which by default sits "in the same directory as its configuration file" (https://www.chezmoi.io/reference/command-line-flags/global/#-persistent-state-filename). A `diff` or `status` against real secrets also triggers `op` and its biometric prompts.
- **Change:** in `AGENTS.md`, require `--config <scratch>/chezmoi.toml --persistent-state <scratch>/state.boltdb --skip-secrets` alongside `--destination`. Generate the config with `chezmoi execute-template --init`. That generated config triggers chezmoi's "config file template has changed" warning, which you can silence with `[warnings] configFileTemplateHasChanged = false` (https://www.chezmoi.io/reference/configuration-file/warnings/).
- **Effort:** low. **Value:** medium. **Revisits:** no.

#### D5. macOS-only targets are deployed on Linux
- **Now:** `home/.chezmoiignore` gates only `Library/Fonts/**`. `Library/LaunchAgents/environment.plist`, `.config/hammerspoon/` (including the prebuilt `.app` helper binaries) and the `Library` directory are all managed on Linux too. `chezmoi managed` in scratch lists `Library` and `Library/LaunchAgents/environment.plist`. `home/bin/bootstrap` also lands in `~/bin/bootstrap` on every machine.
- **chezmoi says:** use templated `.chezmoiignore` for "coarser-grained control of files and entire directories managed on different machines" (https://www.chezmoi.io/user-guide/manage-machine-to-machine-differences/#ignore-files-or-a-directory-on-different-machines).
- **Change:** add `{{ if ne .chezmoi.os "darwin" }}Library/\nLibrary/**\n.config/hammerspoon/**{{ end }}`. Either move `bootstrap` out of `home/` and update the README curl URL, or ignore `bin/bootstrap`.
- **Effort:** low. **Value:** medium. **Revisits:** no.

#### D6. `run_once_create-directories.sh.tmpl` quotes for Go, not for the shell
- **Now:** `dest={{ .chezmoi.destDir | quote }}`. `quote` produces a Go/sprig double-quoted string, so `$` or backticks inside it would still expand in bash.
- **chezmoi says:** `shellQuote` "returns *string* quoted for POSIX shells" (https://www.chezmoi.io/reference/templates/functions/shellQuote/). Using destDir instead of `$HOME` is correct and should stay.
- **Change:** `dest={{ .chezmoi.destDir | shellQuote }}`. Better still, replace the script; see I3.
- **Effort:** low. **Value:** low. **Revisits:** no.

### 2.2 More idiomatic alternatives

#### I1. Pick the age implementation on purpose
- **Now:** `[age] command = "rage"`. With the default `useBuiltinAge = auto`, chezmoi uses its built-in age whenever `rage` isn't on `$PATH`: outside `nix develop`, or inside a home-manager activation script. In the source, `useBuiltinAgeAutoFunc` returns true when `LookPath(age.command)` fails (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/config.go#L3136-L3142). The docs say: "the builtin age if `age.command` cannot be found in `$PATH`" (https://www.chezmoi.io/reference/command-line-flags/global/#-use-builtin-age-bool) and "builtin support for age encryption which is automatically used if the `age` command is not found" (https://www.chezmoi.io/user-guide/encryption/age/#builtin-age-encryption).
- **PQ compatibility, tested in scratch:**
  - v2.74.2 bundles `filippo.io/age v1.3.2`, whose `ParseRecipients` and `ParseIdentities` accept `age1pq1…` and `AGE-SECRET-KEY-PQ-1…` (https://github.com/FiloSottile/age/blob/v1.3.2/parse.go#L59-L62, #L115-L116).
  - With `recipientsFile`, which is what this repo uses, the built-in age encrypted to a rage PQ key and produced an `mlkem768x25519` stanza. rage decrypted it, and the built-in age decrypted a rage-encrypted file. They interoperate.
  - **Caveat:** in v2.74.2 a single `age.recipient = "age1pq1…"` fails under the built-in age with `malformed recipient … invalid type "age1pq"`, because it calls `ParseX25519Recipient` (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/chezmoi/ageencryption.go#L170-L184). v2.75.0 fixes this in "feat: Use post-quantum age encryption by default" (https://github.com/twpayne/chezmoi/pull/5318). Keep `recipientsFile`.
- **Change:** choose one explicitly:
  - Set `useBuiltinAge = false` (top-level key, https://www.chezmoi.io/reference/configuration-file/variables/), so a missing `rage` fails loudly. You keep the rage decision and the behaviour is the same everywhere.
  - Or drop `command = "rage"` and let the built-in age handle encryption. rage would then be needed only for `rage-keygen -y` (see I2). This revisits the decision.

  Also add `home/.chezmoiversion` containing `2.74.2` (https://www.chezmoi.io/reference/special-files/chezmoiversion/).
- **Effort:** low. **Value:** medium. **Revisits:** the first option no; dropping `command = "rage"` yes.

#### I2. Use rage, not `chezmoi age-keygen`, to generate keys
- **Now:** `scripts/dotfiles-secret migrate-yadm` uses `rage-keygen --pq` and `rage-keygen -y`. This is the right choice:
  - v2.74.2 has `chezmoi age-keygen --pq` (https://www.chezmoi.io/reference/commands/age-keygen/), but its `-y` crashes on PQ identities with `internal error: unexpected identity type`, because it only accepts X25519 identities (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/agekeygencmd.go#L72-L76). I reproduced the crash in scratch.
  - v2.75.0 removes both `--pq` and `-y` and makes `chezmoi age-keygen` generate PQ keys by default (https://github.com/twpayne/chezmoi/pull/5318).
  - The rage README says `rage-keygen` generates hybrid post-quantum keys by default, with `--pq` explicit (https://github.com/str4d/rage#post-quantum-keys). nixpkgs ships rage 0.13.0, which the README says is the first version with built-in PQ support.
- **Change:** none, other than not switching the script or README to `chezmoi age-keygen`. Optionally, set `AGE_PQC_REQUIRED=ALLOW_ONLY_DECRYPT` in `[scriptEnv]` or the dev shell, so rage refuses to encrypt to a non-PQ recipient (https://github.com/str4d/rage#post-quantum-keys). Whether that env var reaches the `rage` subprocess chezmoi spawns is not documented; `scriptEnv` is documented for scripts, hooks and commands (https://www.chezmoi.io/user-guide/use-scripts-to-perform-actions/#set-environment-variables).
- **Effort:** low. **Value:** low. **Revisits:** no.

#### I3. Make `run_once_create-directories` declarative, or move it to `.chezmoiscripts/`
- **Now:** `home/run_once_create-directories.sh.tmpl` runs `mkdir -p ~/.cache/npm ~/.cache/node-gyp`.
- **chezmoi says:**
  - "Scripts break chezmoi's declarative approach and should be used sparingly" (https://www.chezmoi.io/user-guide/use-scripts-to-perform-actions/#understand-how-scripts-work).
  - To have chezmoi create a directory, create it in the source state and add a `.keep` file so git keeps it; chezmoi ignores the `.keep` (https://www.chezmoi.io/user-guide/manage-different-types-of-file/#have-chezmoi-create-a-directory-but-ignore-its-contents).
  - Scripts that stay belong in `.chezmoiscripts/`, so they don't need to sit at the root (https://www.chezmoi.io/reference/special-directories/chezmoiscripts/).
- **Change:** replace the script with `home/dot_cache/npm/.keep` and `home/dot_cache/node-gyp/.keep`. Future scripts go under `home/.chezmoiscripts/`, using `run_onchange_` plus a hash comment (`{{ include "x" | sha256sum }}`) when the script must rerun after another file changes (same page, "Run a script when the contents of another file changes"). `run_once_` is right for one-shot, content-keyed jobs. Naming the current script `.tmpl` is right, because it reads `.chezmoi.destDir`.
- **Effort:** low. **Value:** low. **Revisits:** no.

#### I4. Add a fail-closed scope check to secret stubs via `.chezmoitemplates`
- **Now:** each stub is `{{- onepasswordDocument "<target>" "Dotfiles" .secrets.<scope>.account -}}`. Scope enforcement lives only in the `.chezmoiignore` list built from `secrets.toml`. If a stub exists but its `secrets.toml` entry is missing, for example after a hand edit or a botched awk rewrite, it renders on both machine types and tries the other scope's account. That account normally won't be signed in, so apply fails, but nothing asserts it.
- **chezmoi says:** shared templates go in `.chezmoitemplates/` and are called with `template` or `includeTemplate`, with the context passed explicitly (https://www.chezmoi.io/reference/special-directories/chezmoitemplates/, https://www.chezmoi.io/reference/templates/functions/includeTemplate/).
- **Change:** add `home/.chezmoitemplates/op-secret`:
  ```
  {{- $want := ternary "work" "personal" .root.work -}}
  {{- if ne .scope $want }}{{ fail (printf "%s is a %s secret; this machine is %s" .target .scope $want) }}{{ end -}}
  {{- onepasswordDocument .target "Dotfiles" (index .root.secrets .scope).account -}}
  ```
  Then have `dotfiles-secret` write stubs as `{{ includeTemplate "op-secret" (dict "scope" "work" "target" ".config/x" "root" .) }}`. A stub that was never registered now fails loudly instead of trying the other account.
- **Effort:** low. **Value:** medium. **Revisits:** no.

#### I5. Store the 1Password account in per-machine config, not the repo
- **Now:** `secrets.toml` holds `account = ""` for each scope. `dotfiles-secret` prompts for it and writes it into the repo with awk.
- **chezmoi says:** per-machine values belong in the config's `[data]`, filled by `promptStringOnce` in `.chezmoi.toml.tmpl` (https://www.chezmoi.io/user-guide/setup/). The `account` argument accepts a shorthand, sign-in address, email or UUID (https://www.chezmoi.io/reference/templates/1password-functions/).
- **Change:** add `{{ $opAccount := promptStringOnce . "opAccount" "1Password account for this machine's scope" }}` to `[data]`, and have stubs use `.opAccount`. Each machine needs only its own scope's account, so `secrets.toml` reduces to the two `files` lists. That removes `toml_get` and `toml_set_account` from the script. It also keeps the sign-in addresses out of a public repo.
- **Effort:** low. **Value:** low. **Revisits:** no.

#### I6. Reference 1Password documents by ID, not title
- **Now:** the stub passes the target path, which is the document title, to `op document get`.
- **chezmoi says:** the documented argument is a *uuid*. Passing the vault "can significantly improve performance" (https://www.chezmoi.io/reference/templates/1password-functions/onepasswordDocument/). Lookup by title works through `op` but needs titles to be unique. That uniqueness requirement is my reading of `op` behaviour; the chezmoi docs only show UUIDs.
- **Change:** optionally, have `dotfiles-secret` capture the ID from `op document create --format json` and write that into the stub, keeping the vault argument. Titles can then change without breaking anything.
- **Effort:** low. **Value:** low. **Revisits:** no.

#### I7. For lazy-lock.json and similar files, chezmoi's documented answer is a per-file `symlink_`
- **Now:** app-rewritten files (nvim `lazy-lock.json`, zed `settings.json`, gh `config.yml`) are plain copies brought back with `chezmoi re-add`.
- **chezmoi says:** the "Handle configuration files which are externally modified" recipe ignores the real file and makes the target a `symlink_…tmpl` back into the source dir (https://www.chezmoi.io/user-guide/manage-different-types-of-file/#handle-configuration-files-which-are-externally-modified). This is per file and still works in copy mode. Two caveats:
  - `re-add` "will not overwrite templates" (https://www.chezmoi.io/reference/commands/re-add/), so if any of these files later needs a work/personal branch, `re-add` stops working for it.
  - `chezmoi merge` and `merge-all` are the built-in way to reconcile drift (https://www.chezmoi.io/reference/commands/merge-all/).
- **Change:** if you want it, start with `lazy-lock.json`, which lazy.nvim rewrites on every update. Because the source dir is the repo checkout, the app's edits would show up directly in `git diff`.
- **Effort:** low. **Value:** medium. **Revisits:** yes ("stay tracked and get re-add").

#### I8. Fetch tpm and antidote with `.chezmoiexternal`
- **Now:** `dot_zshrc` runs `git clone` for antidote at shell start, and `tmux.conf` runs `git clone` for tpm. Nothing in the repo is vendored any more: the zsh plugin files are local config, the Spoons are your own code, and the nerd-fonts submodule is gone on this branch.
- **chezmoi says:** a `git-repo` external clones the repo if it's missing and pulls at most once per `refreshPeriod`. Caveats: "chezmoi cannot manage any other files in that directory", and the contents show up in `chezmoi unmanaged` (https://www.chezmoi.io/user-guide/include-files-from-elsewhere/#include-a-subdirectory-from-a-git-repository). Fields include `checksum.*`, `refreshPeriod` and `encrypted` (https://www.chezmoi.io/reference/special-files/chezmoiexternal-format/).
- **Change:** optionally, add `home/.chezmoiexternal.toml` with `[".config/zsh/.antidote"]` and `[".config/tmux/plugins/tpm"]`, both `type = "git-repo"` and `refreshPeriod = "168h"`. Keep the in-shell clone as a fallback. `home/dot_config/nvim/install-vim-plug.vim` is unreferenced (init.lua uses lazy.nvim) and can be deleted rather than turned into an external.
- **Effort:** low. **Value:** low. **Revisits:** no.

### 2.3 Unused features worth adopting

#### U1. Non-interactive apply flags for the granite home-manager activation, and `[onepassword] prompt = false`
- **Relevant facts:**
  - An activation has no TTY, so everything must be non-interactive. The flags for that are `--no-tty` ("read [prompts] from stdin"), `--error-on-conflict` ("Exit with an error, rather than prompting"), `--keep-going`, `--force` and `--skip-secrets` (https://www.chezmoi.io/reference/command-line-flags/global/).
  - For init, use `--promptDefaults` or `--promptBool` (https://www.chezmoi.io/reference/commands/init/).
  - A failing `op` aborts the whole apply unless you pass `--keep-going` (tested).
  - `onepassword.prompt` defaults to true, so chezmoi first runs `op signin --raw` for each account in each process. In the test this showed up as `signin --raw` followed by `--session <tok> document get …`. The chezmoi docs warn: "Do not use `prompt` on shared machines. A session token … will be passed to the 1Password CLI through a command line parameter, which is visible to other users". They also say signing in "is not necessary if you are using biometric authentication" (https://www.chezmoi.io/user-guide/password-managers/1password/#sign-in-prompt). With `prompt = false`, the test showed a single `op document get` and no `signin`.
- **Change:**
  - Add `[onepassword] prompt = false` to `.chezmoi.toml.tmpl`, at least for the semi-trusted work machine. Biometric app integration does its own prompting.
  - In granite's activation, clone if the repo is missing, then:
    - `chezmoi init --source <repo> --no-tty --promptDefaults`, only if `~/.config/chezmoi/chezmoi.toml` is absent.
    - `chezmoi apply --no-tty --skip-secrets --error-on-conflict`, using `${pkgs.chezmoi}/bin/chezmoi` and not relying on PATH.
    - Secrets are then applied interactively with a plain `chezmoi apply`.

    `--error-on-conflict` stops activation from overwriting app-rewritten files that haven't been re-added yet. `--force` would silently discard those edits.
  - `rage` won't be on the activation PATH, so the built-in age is used. That works for this repo's `recipientsFile` (I1), or set `useBuiltinAge = false` and add `rage` to the activation PATH.
- **Effort:** medium. **Value:** high. **Revisits:** no.

#### U2. `add.secrets = "error"`
- **chezmoi says:** `chezmoi add --secrets ignore|warning|error` ("Action to take when a secret is found when adding a file. The default is `warning`"), configurable as `add.secrets` (https://www.chezmoi.io/reference/commands/add/#-secrets-ignorewarningerror).
- **Change:** add `[add] secrets = "error"` to the config template. This enforces the repo rule "never commit secret content" at `chezmoi add` time. `dotfiles-secret` adds only stubs, so it still works.
- **Effort:** low. **Value:** medium. **Revisits:** no.

#### U3. A both-scopes render check with `--override-data`
- **chezmoi says:** `--override-data` and `--override-data-file` override template data on any command (https://www.chezmoi.io/reference/command-line-flags/common/#-override-data-json-data). `chezmoi verify` exits 1 if targets differ from the target state (https://www.chezmoi.io/reference/commands/verify/).
- **Change:** add a `nix flake check` or CI step that, for each `work` value in `true` and `false`, runs `chezmoi --override-data '{"work":<v>}' --skip-secrets --exclude=encrypted apply --destination $(mktemp -d) --config … --persistent-state …`. It catches template errors in the scope you aren't sitting on. I checked in scratch that `--override-data '{"work":false}'` flips `.ssh/config` rendering.
- **Effort:** medium. **Value:** medium. **Revisits:** no.

#### U4. Manage the 1Password SSH agent's `agent.toml` per scope
- **Now:** `home/private_dot_ssh/private_config.tmpl` points `github.com` at the 1Password agent socket on the work machine. This is fine.
- **1Password says:** `~/.config/1Password/ssh/agent.toml` (or `$XDG_CONFIG_HOME/1Password/ssh/agent.toml`) selects which keys the agent offers, filtered by `item`, `vault` and/or `account`. It "isn't synced", "you can sync or share it yourself, such as with Git", and you can use IDs if you don't want names stored in plain text (https://www.1password.dev/ssh/agent/config/; developer.1password.com now redirects to 1password.dev).
- **Change:** add `home/dot_config/1Password/ssh/agent.toml.tmpl` with `{{ if .work }}account = "<work>"{{ else }}account = "<personal>"{{ end }}` under `[[ssh-keys]]`. The semi-trusted work machine's agent then never offers personal keys, which is your trust model enforced at the agent too.
- **Effort:** low. **Value:** medium. **Revisits:** no.

#### U5. Restore the age key with a `run_onchange_before_` script instead of the README's manual step
- **chezmoi says:** the encryption FAQ's pattern is a `run_onchange_before_` script that creates `~/.config/chezmoi/key.txt` if it's missing, before files are decrypted (https://www.chezmoi.io/user-guide/frequently-asked-questions/encryption/#how-do-i-configure-chezmoi-to-encrypt-files-but-only-request-a-passphrase-the-first-time-chezmoi-init-is-run). Tooling that must exist before the source state is read goes in `hooks.read-source-state.pre` (https://www.chezmoi.io/user-guide/advanced/install-your-password-manager-on-init/, https://www.chezmoi.io/reference/configuration-file/hooks/).
- **Change:** `home/.chezmoiscripts/run_onchange_before_10-age-key.sh.tmpl`, wrapped in `{{ if not .work }}`, runs `op document get "chezmoi age key (personal)" --vault Dotfiles --out-file …` when the key is absent. Caveat: `.chezmoiignore` runs `stat` on the key while reading the source state, before scripts run. On the very first apply the fonts stay ignored, and the second apply installs them. Hooks aren't needed otherwise, because nix provides the tools.
- **Effort:** low. **Value:** low. **Revisits:** no.

#### U6. Small config-template settings
- `[diff] exclude = ["scripts"]` and `[status] exclude = ["scripts"]` stop `diff` from printing the script bodies on every run (https://www.chezmoi.io/user-guide/use-scripts-to-perform-actions/#dont-show-scripts-that-would-run-in-chezmoi-diffchezmoi-status).
- Set `[edit] command = "nvim"`. `chezmoi doctor` in this environment warned `edit-command code not found`, because it falls back to `$VISUAL`/`$EDITOR` (https://www.chezmoi.io/reference/configuration-file/editor/). Also consider `[edit] apply = true` (https://www.chezmoi.io/reference/configuration-file/variables/).
- Leave `[git] autoCommit` and `autoPush` off. They fire only on chezmoi-initiated source changes (https://www.chezmoi.io/reference/configuration-file/variables/), and you edit `home/` in a normal checkout with agent branches. Turning them on is reasonable only if `re-add` churn becomes annoying.
- `umask` (022, reported by `doctor`) and `mode = "file"` are already the defaults; nothing to set.
- **Effort:** low. **Value:** low. **Revisits:** no.

## 3. Checked and fine

- **`.chezmoiroot = home` with `home/.chezmoi.toml.tmpl` inside the root.** This is required: "you must move all other 'source root' files such as `.chezmoi.$FORMAT.tmpl` into your new root" (https://www.chezmoi.io/reference/special-files/chezmoiroot/). In scratch, `.chezmoi.sourceDir` resolves to `…/home` and `.chezmoi.workingTree` to the repo root.
- **`sourceDir` set in the config.** It is a documented config variable and appears in the config file's own example (https://www.chezmoi.io/reference/configuration-file/). It is also the `--source` flag's config key (https://www.chezmoi.io/reference/command-line-flags/global/#-s-source-directory). Setting it from `.chezmoi.workingTree` is correct, because it has to be the repo root, not `home/`. The docs don't discourage it.
- **`encryption = "age"` before any table.** This is the documented requirement (https://www.chezmoi.io/user-guide/encryption/rage/). `command = "rage"` follows the rage guide.
- **`.chezmoidata/secrets.toml` with a templated `.chezmoiignore` for scope.** This is the documented pattern ("interpreted as a template … different files … ignored on different machines", https://www.chezmoi.io/reference/special-files/chezmoiignore/). Ignoring instead of emitting empty content is also correct, because an empty template result deletes the target (https://www.chezmoi.io/user-guide/manage-machine-to-machine-differences/#use-templates). In scratch, `Library/Fonts/**` also makes `chezmoi ignored` list `Library/Fonts` itself. The `stat` guard on the personal key is a good fail-safe.
- **`scripts/dotfiles-secret` is not a reinvention.** chezmoi has template functions for reading from 1Password and a pass-through `chezmoi secret` command (https://www.chezmoi.io/reference/commands/secret/), but nothing that uploads. Letting `chezmoi add --template` pick the `dot_`/`private_`/`executable_` source name from a placeholder in a scratch destination is a sound use of chezmoi's own naming. The awk TOML editing is the fragile part, and I5 shrinks it.
- **`[onepassword]` mode.** Leaving `mode` at the default, `account`, is right for desktop app integration. `connect` disables `onepasswordDocument`, and both `connect` and `service` reject the `account` parameter and "prevent the CLI from working with multiple accounts" (https://www.chezmoi.io/user-guide/password-managers/1password/#secrets-automation). A service account is only worth considering later for a headless granite host, and it would mean dropping the account argument from the stubs.
- **`modify_npmrc`.** It uses `chezmoi:modify-template`, has no `.tmpl` suffix ("Modify templates **must not** have a `.tmpl` extension"), and handles empty stdin when the file doesn't exist yet (https://www.chezmoi.io/user-guide/manage-different-types-of-file/#manage-part-but-not-all-of-a-file). `create_` wouldn't fit, because the non-auth lines must stay enforced. `create_` would fit a file you want seeded once and then left to the app (https://www.chezmoi.io/reference/commands/add/#-create).
- **`private_dot_ssh/private_config.tmpl` and `dot_config/git/config.os.tmpl`.** These are minimal templates on `.chezmoi.os` and `.work`, the documented approach. The 1Password `IdentityAgent` socket path matches the one 1Password documents (https://www.1password.dev/ssh/agent/config/).
- **`chezmoi doctor`.** All checks pass except `latest-version` (v2.75.0 available) and `edit-command`. `suspicious-entries` is ok. `chezmoi managed` lists 272 entries. `ignored` is empty on the work scope with no secrets registered.
- **Persistent state and caching.** `onepasswordDocument` caches its output only within one process (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/onepasswordtemplatefuncs.go#L201-L229). The fake-op test showed one `op` call per secret per `diff`, `status`, `apply` or `verify`, and zero for `managed` or `re-add`. `onepassword.cache` (default true) turns on `op`'s own daemon cache (https://www.chezmoi.io/reference/configuration-file/variables/), which caches "items, vault information, and account access keys" on UNIX-like systems (https://www.1password.dev/cli/reference/). Desktop authorization lasts "10 minutes of inactivity" with a 12-hour cap, per terminal session, and is revoked when the app locks (https://www.1password.dev/cli/app-integration-security/). So expect at most one biometric prompt per terminal every 10 idle minutes. This is acceptable as is; `--skip-secrets` covers the cases where it isn't.
- **`encrypted_` for fonts.** These are binary, so `chezmoi add --encrypt` is the right tool. chezmoi always ASCII-armors age output, about 33% larger, and there's no option to turn that off (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/chezmoi/ageencryption.go#L212-L218). Every `diff` or `status` decrypts each font (https://www.chezmoi.io/user-guide/encryption/age/#builtin-age-encryption, which explains that chezmoi "needs to decrypt files regularly").
- **The nerd-fonts submodule is gone on this branch.** It survives only in `main:.gitmodules`. No `external_` attribute is needed.

## 4. Open questions

1. **Does `op signin --raw` emit a session token under desktop app integration?** If it does, the `--session <tok>` argv exposure the chezmoi docs warn about applies even with biometrics. Neither chezmoi's nor 1Password's docs say; check with `ps` on a real machine. Either way, U1's `prompt = false` avoids the question.
2. **Do `[scriptEnv]` variables reach the `age.command` subprocess?** This decides whether `AGE_PQC_REQUIRED` can be set through chezmoi (I2). The docs list scripts, hooks and commands only.
3. **Does a `git-repo` or `encrypted = true` archive external decrypt once per `refreshPeriod` or on every run?** This would decide whether packing the fonts as one encrypted archive external would cut the per-`status` decrypt cost. The external-format reference doesn't say.
4. **How does `--error-on-conflict` combine with `--keep-going` in an activation?** It is unclear whether one conflicting file blocks the rest. The flag reference doesn't say; test it before wiring it into granite.
5. **What should happen to v2.74.2 users of `age-keygen --pq` and `-y` when nixpkgs moves to v2.75.0?** The PR removes those flags. This repo doesn't use them, but any README or agent instructions that mention them would break (https://github.com/twpayne/chezmoi/pull/5318).
