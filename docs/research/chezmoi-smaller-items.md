# chezmoi audit: the smaller items, made decision-ready

This follows up `docs/research/chezmoi-best-practices.md`. It covers the items that are still open after commits d2514a1..d561182 (D1, D2, D3, part of U1, I1 and D4 are done), plus the five open questions from the first audit.

**How this was tested:** chezmoi v2.74.2 and rage 0.13.0 from nixpkgs.
- Every run used a scratch copy of the repo and passed `--source`, `--config`, `--persistent-state` and `--destination`.
- `XDG_CONFIG_HOME` and `XDG_CACHE_HOME` pointed at scratch dirs throughout.
- 1Password calls went to a fake `op` that logs its arguments. The real `op`, `$HOME` and `~/.config/chezmoi` were never touched.
- Nothing in the repo was changed except this file. Every change below is a proposal.

## Summary

| Item | What | Recommendation | Effort | Value | Needs user input |
|---|---|---|---|---|---|
| D5 | macOS-only targets on Linux; bootstrap location | **Adopt** | low | medium | yes (Q1, Q2) |
| D6 | `quote` vs `shellQuote` in the run_once script | **Skip** (moot: I3 deletes the script) | – | – | no |
| I3 | `run_once_create-directories` | **Adopt with changes**: delete it, no `.keep` replacement | low | low | yes (Q3) |
| I4 | Fail-closed scope check in secret stubs | **Adopt**, together with I5 | low | medium | no |
| I5 | 1Password account in per-machine config | **Adopt**, together with I4 | low | medium | yes (Q4) |
| I6 | Reference documents by ID | **Skip** | – | – | no |
| I7 | `symlink_` for app-rewritten files | **Adopt for `lazy-lock.json`**; zed optional; skip gh | low | medium | yes (Q5) |
| I8 | `.chezmoiexternal` for tpm and antidote | **Skip** (works, but adds nothing over the self-bootstraps); delete dead `install-vim-plug.vim` | low | low | no |
| U2 | `add.secrets = "error"` | **Adopt** | low | medium | no |
| U3 | Render-both-scopes check | **Adopt**: `scripts/check-render` plus `checks.<system>.render` | low | high | no |
| U4 | Per-scope 1Password SSH `agent.toml` | **Adopt with changes**, but only after Q6 is answered | low | medium | yes (Q6, Q7) |
| U5 | Restore the age key from a `run_` script | **Skip**: keep the README one-liner | – | – | no |
| U6 | Small config settings | **Adopt** diff/status script exclusion and an `[edit]` command; skip autoCommit | low | low | yes (Q8) |
| OQ1 | `op signin --raw` token under app integration | Moot: `prompt = false` never calls `signin` (tested) | – | – | no |
| OQ2 | Does `scriptEnv` reach `age.command`? | **Yes** (tested). Optional: set `AGE_PQC_REQUIRED` | low | low | no |
| OQ3 | Do encrypted externals decrypt once? | Once per command, for the whole archive, even on `managed` (tested) | – | – | no |
| OQ4 | `--error-on-conflict` with `--keep-going` | Applies non-conflicting files and leaves conflicts alone, rc 1 (tested) | – | – | no |
| OQ5 | v2.75.0 drops `age-keygen --pq`/`-y` | Doesn't affect the repo: it only uses `rage-keygen` | – | – | no |

## Questions for the user

1. **Q1 (D5): ergodox.** `home/dot_config/ergodox/` is Input Club configurator output: `.dfu.bin` firmware, `.kll`, build logs and generated headers. It was last changed in 2018 (`153256d`, `173c6f7` on main). It isn't macOS-specific. Is it still used? If not, delete it, or move it out of `home/`.
2. **Q2 (D5): Linux X11 leftovers.** `home/private_dot_ssh/private_dot_xinitrc` is `xset +fp $HOME/.fonts/`, an X11 file that sits in `~/.ssh/`, which looks like a mistake. `home/dot_config/fontconfig/` plus `home/dot_config/fonts/PowerlineSymbols.otf` serve fontconfig on Linux desktops. Keep, move or delete each?
3. **Q3 (I3): terminfo sources.** `home/dot_terminfo/*.terminfo` are uncompiled sources. Nothing runs `tic` on them: yadm's `terminfo.sh` was already commented out on main. This Mac resolves `tmux-256color` from `~/.nix-profile/share/terminfo`. Delete them?
4. **Q4 (I5): 1Password accounts.** What is the sign-in address, email or account ID for each machine's scope? If the personal and work accounts share a sign-in address (both `my.1password.com`), use the email or the account ID, because chezmoi drops ambiguous keys from its lookup map (https://www.chezmoi.io/reference/templates/1password-functions/).
5. **Q5 (I7):** Is the symlink treatment wanted for zed `settings.json` too, or only `lazy-lock.json`?
6. **Q6 (U4): which account holds the `github.com` SSH key used on the work Mac?** `private_config.tmpl` sends `github.com` through the 1Password agent only when `.work` is true. If that key is your personal GitHub key from your personal 1Password account, a work-only `agent.toml` breaks `github.com` on the work machine. Is the personal 1Password account signed in on the work Mac at all?
7. **Q7 (U4):** The account names or IDs to put in `agent.toml`, and whether to also filter by vault.
8. **Q8 (U6):** Which editor should `chezmoi edit` use? `dot_zshenv` sets `VISUAL='code'`, which chezmoi prefers over `$EDITOR`. Without `--wait`, `code` returns immediately.

---

## D5: keep macOS-only targets off Linux, and move the bootstrap out of `home/`

**Recommendation: adopt.** Linux machines currently get a launchd plist, a Hammerspoon config with prebuilt `.app` binaries, and three scripts that only work on macOS.

**Which files are macOS-only:**

| Path | Why | Decision |
|---|---|---|
| `Library/**` (`LaunchAgents/environment.plist`, future `Library/Fonts`) | launchd plist (`launchctl setenv`), and the macOS font dir | ignore on non-darwin |
| `.config/hammerspoon/**` | Hammerspoon is macOS-only; its Spoons ship Mach-O helper `.app` bundles | ignore on non-darwin |
| `bin/tor_osx` | `networksetup` | ignore on non-darwin |
| `bin/trash` | its header says "MacOS only"; uses `osascript` | ignore on non-darwin |
| `bin/timemachine_excludes` | `tmutil` | ignore on non-darwin |
| `.config/zsh/exact_scripts/*_darwin.sh` | each guards itself with `if is_darwin` | leave alone (also, ignoring entries inside `exact_` dirs would make them unmanaged) |
| `bin/focus`, `bin/french-press`, `bin/fclones-hardlink-copies.sh` | grep hits only in comments or strings; portable bash | leave alone |
| `.config/ergodox/` | keyboard firmware artifacts, not OS-specific | Q1 |
| `.ssh/.xinitrc`, `.config/fontconfig/`, `.config/fonts/` | Linux/X11 rather than macOS | Q2 |

**Proposed change: `home/.chezmoiignore`** (append):
```diff
@@ -9,3 +9,13 @@
 # Commercial fonts are age-encrypted to the personal key, macOS only.
 Library/Fonts/**
 {{- end }}
+
+{{- if ne .chezmoi.os "darwin" }}
+# macOS-only: launchd, Hammerspoon, and scripts that call macOS tools
+# (networksetup, osascript, tmutil).
+Library/**
+.config/hammerspoon/**
+bin/tor_osx
+bin/trash
+bin/timemachine_excludes
+{{- end }}
```

**Proposed change: bootstrap.** Run `git mv home/bin/bootstrap scripts/bootstrap`. Everything outside `home/` is repo tooling and never deployed (https://www.chezmoi.io/reference/special-files/chezmoiroot/). Then update `README.md`:
```diff
-curl --fail --silent --output ~/bootstrap https://raw.githubusercontent.com/kusold/dotfiles/main/home/bin/bootstrap && bash ~/bootstrap && rm ~/bootstrap
+curl --fail --silent --output ~/bootstrap https://raw.githubusercontent.com/kusold/dotfiles/main/scripts/bootstrap && bash ~/bootstrap && rm ~/bootstrap
```
The yadm-era `~/bin/bootstrap` is still in `$HOME` on existing machines, so also add `home/.chezmoiremove`. chezmoi removes the targets it lists, and never removes ignored targets (https://www.chezmoi.io/reference/special-files/chezmoiremove/, https://www.chezmoi.io/user-guide/manage-different-types-of-file/#ensure-that-a-target-is-removed):
```
# Left in $HOME by yadm; chezmoi doesn't manage these.
bin/bootstrap
```
Add `.config/yadm` to that list only after granite stops running yadm. See the risks below.

**Tested:**
- `--override-data '{"chezmoi":{"os":"linux"}}'` overrides `.chezmoi.os` for both templates and `.chezmoiignore`. With it, `chezmoi managed` listed no `Library`, `hammerspoon` or the three `bin/` scripts, and `chezmoi ignored` listed `.config/hammerspoon`, `Library`, `bin/timemachine_excludes`, `bin/tor_osx` and `bin/trash`.
- On darwin, 83 of those entries stay managed.
- `Library/**` also matches `Library` itself: doublestar's `**` matches zero or more segments (https://www.chezmoi.io/reference/special-files/chezmoiignore/ links `doublestar.Match`).
- After the `git mv`, `managed` no longer lists `bin/bootstrap`.
- With `.chezmoiremove` listing `bin/bootstrap` and `.config/yadm`, `apply` deleted both a planted `bin/bootstrap` and a planted `.config/yadm/bootstraps/go.sh`.

**Risks and interactions:**
- `.chezmoiremove` deletes whatever is at the path, so check with `chezmoi apply -nv` first, as the docs advise.
- `.config/yadm` holds yadm's config while granite still uses yadm, so hold that entry back until the granite switch.
- The README URL only works once this branch is merged to `main`.
- U3's check renders the `linux` scope, which keeps this block exercised.

## D6: `quote` should be `shellQuote`

**Recommendation: skip.** I3 deletes the only `run_` script. Any future script should use `shellQuote` for shell values (https://www.chezmoi.io/reference/templates/functions/shellQuote/).

## I3: delete `run_once_create-directories.sh.tmpl` outright

**Recommendation: adopt with changes.** Delete the script and don't add `.keep` replacements: both tools create these directories themselves, and having chezmoi manage `~/.cache` would fight its existing permissions.

**Proposed change:** `git rm home/run_once_create-directories.sh.tmpl`. Nothing else.

**Tested and found:**
- **npm creates its own cache dir.** `npm cache verify --cache <scratch>/deep/nested/npmcache` (npm 11.19.1) created the whole nested path. The repo sets `cache=${XDG_CACHE_HOME}/npm` in `modify_npmrc`.
- **node-gyp never used `~/.cache/node-gyp` on macOS.** In node-gyp 12.4.0, as bundled with that npm, the default `devDir` is `envPaths('node-gyp', { suffix: '' }).cache` (`bin/node-gyp.js` line 25). `env-paths` maps that to `~/Library/Caches/node-gyp` on macOS and `$XDG_CACHE_HOME/node-gyp` on Linux. `lib/install.js` creates it with `fs.mkdir(devDir, { recursive: true })`. Nothing in the repo sets `devdir`.
- **The `.keep` route works but has a downside.** `home/dot_cache/npm/.keep` made chezmoi create `.cache` and `.cache/npm` as 0755 (umask 022) without deploying the `.keep`, as documented (https://www.chezmoi.io/user-guide/manage-different-types-of-file/#have-chezmoi-create-a-directory-but-ignore-its-contents). But once `.cache` is a managed dir, a pre-existing `~/.cache` with mode 0700 shows as `MM .cache` in `status`, and `apply` stops to ask "has changed since chezmoi last wrote it?". That is a reason not to manage `~/.cache` at all.
- **The terminfo bootstrap was already disabled.** yadm's bootstrap had `terminfo.sh` commented out on main (`# source $YADM_BOOTSTRAP/terminfo.sh`), so dropping the yadm bootstraps lost nothing active. I checked that a `run_onchange_after_` script running `tic -x -o "$dest/.terminfo"` with an `include … | sha256sum` hash comment would work: it compiled both entries on the first apply and did not rerun on the second. But `tmux-256color` already resolves from `~/.nix-profile/share/terminfo` (`infocmp -D`), so I don't recommend adding it. See Q3.

**Risks:** none known. The script's state stays in `chezmoistate.boltdb` (`scriptState` bucket) and is harmless (https://www.chezmoi.io/user-guide/use-scripts-to-perform-actions/#clear-the-state-of-all-run_onchange_-and-run_once_-scripts).

## I4 + I5: one stub format that fails closed, with the account in per-machine config

**Recommendation: adopt both together.** Each changes the stub format, so doing them in one commit means rewriting stubs once. No stubs are registered yet (`secrets.toml` lists none), so nothing needs migrating today.

**What changes:**
- **I4:** each stub becomes a one-line call to a shared template, `.chezmoitemplates/op-secret` (https://www.chezmoi.io/reference/special-directories/chezmoitemplates/, https://www.chezmoi.io/reference/templates/functions/includeTemplate/). The template refuses to render a secret whose scope isn't this machine's.
- **I5:** the account moves from the repo's `secrets.toml` into the config's `[data]`, filled by `promptStringOnce` (https://www.chezmoi.io/reference/templates/init-functions/promptStringOnce/).

**New file: `home/.chezmoitemplates/op-secret`**
```
{{- /* Renders a 1Password document from this machine's "Dotfiles" vault.
       Called from each secret stub as
         includeTemplate "op-secret" (dict "scope" "work" "target" ".config/x" "data" .)
       Fails, instead of reaching into the other account, when a stub's target
       was never registered in .chezmoidata/secrets.toml (so .chezmoiignore
       didn't skip it). The check runs before 1Password, so it fires under
       --skip-secrets too, which is what scripts/check-render relies on. */ -}}
{{- $here := ternary "work" "personal" .data.work -}}
{{- if ne .scope $here -}}
{{-   fail (printf "%s is a %s secret but this machine is %s: register it in home/.chezmoidata/secrets.toml" .target .scope $here) -}}
{{- end -}}
{{- onepasswordDocument .target "Dotfiles" (index .data "opAccount" | default "") -}}
```

**Stub format**, written by `dotfiles-secret`, for example `home/dot_config/private_x.tmpl`:
```
{{- includeTemplate "op-secret" (dict "scope" "personal" "target" ".config/x" "data" .) -}}
```

**`home/.chezmoi.toml.tmpl`:**
```diff
@@ -7,6 +7,7 @@
 {{- end -}}
 {{- $work := promptBoolOnce . "work" "Is this the semi-trusted work machine" (eq $name "mq-m-mkusold") -}}
 {{- $scope := ternary "work" "personal" $work -}}
+{{- $opAccount := promptStringOnce . "opAccount" (printf "1Password account for this machine's %s secrets (e.g. my.1password.com)" $scope) "" -}}
 # Edit the repo in place instead of a copy under ~/.local/share/chezmoi.
 sourceDir = {{ .chezmoi.workingTree | quote }}
 
@@ -26,3 +27,6 @@
 [data]
   # The work machine is semi-trusted: it gets work secrets only.
   work = {{ $work }}
+  # 1Password account (sign-in address, email or account ID) holding this
+  # scope's "Dotfiles" vault. Each machine knows only its own scope's account.
+  opAccount = {{ $opAccount | quote }}
```

**`home/.chezmoidata/secrets.toml`** (full contents):
```toml
# Secret files rendered from 1Password documents in each account's "Dotfiles" vault.
# Each machine gets exactly one scope: the work machine (.work) gets work,
# every other machine gets personal. The 1Password account is per machine
# (opAccount in the chezmoi config). Manage entries with scripts/dotfiles-secret.

[secrets.personal]
files = [
]

[secrets.work]
files = [
]
```

**`scripts/dotfiles-secret`:**
```diff
@@ -25,23 +25,6 @@
 
 # --- secrets.toml helpers -------------------------------------------------
 
-# Print the value of key $2 in section [secrets.$1].
-toml_get() {
-  awk -v sec="[secrets.$1]" -v key="$2" '
-    $0 == sec { in_sec = 1; next }
-    /^\[/ { in_sec = 0 }
-    in_sec && $1 == key { sub(/^[^"]*"/, ""); sub(/".*/, ""); print; exit }' "$DATA"
-}
-
-toml_set_account() {
-  local tmp; tmp=$(mktemp)
-  awk -v sec="[secrets.$1]" -v val="$2" '
-    $0 == sec { in_sec = 1 }
-    /^\[/ && $0 != sec { in_sec = 0 }
-    in_sec && $1 == "account" { sub(/"[^"]*"/, "\"" val "\"") }
-    { print }' "$DATA" > "$tmp" && mv "$tmp" "$DATA"
-}
-
 toml_has_file() {
@@ -67,14 +50,15 @@
 # chezmoi against a throwaway destination and state, so nothing real is touched.
 cz_tmpdest() { chezmoi --config "$CFG" --persistent-state "$WORK/state.boltdb" --source "$REPO" --destination "$1" "${@:2}"; }
 
+# This machine's 1Password account for <scope>, from its chezmoi config (the
+# opAccount answer to `chezmoi init`). A machine only knows its own scope's
+# account, so adding to the other scope is refused.
 account_for() {
-  local scope=$1 acct
-  acct=$(toml_get "$scope" account)
-  if [ -z "$acct" ]; then
-    read -r -p "1Password sign-in address for the $scope account (e.g. my.1password.com): " acct
-    [ -n "$acct" ] || die "no account given"
-    toml_set_account "$scope" "$acct"
-  fi
+  local scope=$1 here acct
+  here=$(cz_tmpdest "$WORK" execute-template '{{ ternary "work" "personal" .work }}')
+  [ "$scope" = "$here" ] || die "this is a $here machine; run 'add $scope' on a $scope machine"
+  acct=$(cz_tmpdest "$WORK" execute-template '{{ .opAccount }}')
+  [ -n "$acct" ] || die "opAccount is empty in $CFG; set it (chezmoi edit-config) to this scope's 1Password sign-in address"
   echo "$acct"
 }
 
@@ -105,7 +89,7 @@
   stub="$dest/$target"
-  printf '{{- onepasswordDocument %s %s .secrets.%s.account -}}\n' "\"$target\"" "\"$VAULT\"" "$scope" > "$stub"
+  printf '{{- includeTemplate "op-secret" (dict "scope" "%s" "target" "%s" "data" .) -}}\n' "$scope" "$target" > "$stub"
```

**Tested** (fake `op` that answers `account list` with one account whose `url` is `my.1password.com`):
- **Both scopes render.** On a work config, a work stub rendered through `op document get .config/wsecret --vault Dotfiles --account A1`. The registered personal stub showed up in `chezmoi ignored`.
- **A missing registration fails loudly.** On a personal config, a work stub that was never registered failed with `.config/wsecret is a work secret but this machine is personal: register it…`. It fails the same way under `--skip-secrets`, because `fail` runs before `onepasswordDocument`, and that is what lets U3 catch it.
- **Init behaves as intended.**
  - `chezmoi init --promptBool … --promptString "1Password account for this machine's personal secrets (e.g. my.1password.com)=my"` wrote `opAccount = "my"`.
  - Re-running `init` with no flags kept it, because the `…Once` functions read existing data.
  - `chezmoi init --promptDefaults` without the `""` default failed with `could not open a new TTY`. With the `""` default it succeeded, writing `opAccount = ""` and taking `work = true` from ComputerName.
  - `--promptDefaults` is an `init` flag only; `execute-template` rejects it (https://www.chezmoi.io/reference/commands/init/).
- **An empty account is safe.** chezmoi leaves out `--account` when the argument is `""` (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/onepasswordtemplatefuncs.go#L329-L332), so `op` uses its default account.
- **`dotfiles-secret` works end to end** (scratch repo, scratch `XDG_CONFIG_HOME` and `HOME`, fake `op`):
  - `add work` on a personal config was refused with "this is a personal machine".
  - `add personal` ran `op vault get`, `op document get` and `op document create … --account my`.
  - It wrote the new-format stub as `home/dot_config/private_newsecret.tmpl` and registered the target.
  - `bash -n` passes.
- **U3 passes** for all four os×scope combinations with the new format and registered stubs.

**Risks and interactions:**
- An existing machine config has no `opAccount` until `chezmoi init` runs again. The template uses `index … | default ""` so that renders anyway, falling back to op's default account, and `dotfiles-secret` dies with a clear message.
- With `promptStringOnce`, an empty answer sticks: re-init won't ask again. Fix it with `chezmoi edit-config`, or `chezmoi init --promptString '…=…'`, which only applies to prompts that actually run. Deleting the line and re-running `init` also works.
- U4 can't reuse `opAccount`: an empty value would give a meaningless agent filter. Use explicit values there (Q7).
- `migrate-yadm` calls `account_for personal`. It already refuses to run on the work machine, so it keeps working unchanged.

## I6: reference 1Password documents by ID

**Recommendation: skip.**
- `op document get` accepts `{ <itemName> | <itemID> }` (https://www.1password.dev/cli/reference/management-commands/document/), so title lookup is supported.
- The title is the target path. That carries meaning, and `dotfiles-secret`'s `upload_doc` edits an existing title rather than creating a duplicate.
- 1Password's docs don't say how `get` resolves duplicate names. Not creating duplicates sidesteps that question.
- IDs would make stubs unreadable, and would need `create` to return JSON. The doc page says `create` returns "a JSON object that contains the item's ID" but documents no `--format` flag.

## I7: symlink `lazy-lock.json` into the repo checkout

**Recommendation:**
- Adopt for nvim's `lazy-lock.json`.
- zed `settings.json` is optional (Q5).
- Skip gh `config.yml`, which gh rarely rewrites.

This revisits "app-rewritten files stay tracked and get `chezmoi re-add`", but only for this one file. It is the documented recipe for externally modified files (https://www.chezmoi.io/user-guide/manage-different-types-of-file/#handle-configuration-files-which-are-externally-modified).

**Proposed change:**
1. Move the file out of `home/`, so it isn't also a source entry for the same target: `git mv home/dot_config/nvim/lazy-lock.json linked/nvim/lazy-lock.json`. Files outside `home/` aren't in the source state, so no `.chezmoiignore` entry is needed.
2. New file `home/dot_config/nvim/symlink_lazy-lock.json.tmpl`:
   ```
   {{ joinPath .chezmoi.workingTree "linked/nvim/lazy-lock.json" }}
   ```
   Use `.chezmoi.workingTree` (the repo root), not `.chezmoi.sourceDir`, which with `.chezmoiroot` is `…/home`.
3. In `AGENTS.md` and the README, note that files under `linked/` are live: editing `~/.config/nvim/lazy-lock.json` edits the repo.
4. On each existing machine, run `chezmoi re-add ~/.config/nvim/lazy-lock.json` before pulling this change. On the first apply, chezmoi replaces the regular file with the symlink.

**Tested** (copy mode, `sourceDir` = scratch repo checkout):
- `status` before showed ` M .config/nvim/lazy-lock.json`.
- `apply --no-tty` replaced the existing regular file with a symlink to `<repo>/linked/nvim/lazy-lock.json`.
- Writing to the target, as lazy.nvim would, left `chezmoi status` clean and showed ` M linked/nvim/lazy-lock.json` in `git status` in the repo.
- **Caveat:** the existing regular file was replaced without a prompt, because chezmoi had no recorded state for it, and its local edits were lost. Hence step 4.

**Does each app write through the symlink, or replace it?**

| App | How it writes | Keeps the symlink? |
|---|---|---|
| lazy.nvim | `io.open(Config.options.lockfile, "wb")` (`lua/lazy/manage/lock.lua:14`, folke/lazy.nvim@306a055) writes through it | **yes** |
| Zed | settings updates call `fs.canonicalize(settings_path)` and then `atomic_write(resolved_path, …)` (`crates/settings/src/settings_store.rs` ~L575-L590, zed-industries/zed@11f973c), so the symlink is resolved first | **yes**, for UI-driven settings writes. Not verified: hand-editing `settings.json` in a Zed buffer and saving |
| gh | `os.OpenFile(filename, O_RDWR\|O_CREATE\|O_TRUNC, 0600)` (`pkg/config/config.go:353-367`, cli/go-gh@23185de) writes through it | yes, but gh rarely rewrites `config.yml` (`gh config set`, migrations), so `re-add` is fine |

**Risks:**
- Lazy updates make the main checkout dirty. That is the point, but it also lands on whatever branch is checked out, including an agent's branch.
- `re-add` skips symlinks, so nothing changes there.
- In `--source <worktree>` test applies, the symlink points into the worktree. That is harmless in a scratch destination.

## I8: `.chezmoiexternal` for tpm and antidote

**Recommendation: skip.** It works, but `dot_zshrc` and `tmux.conf` already clone these on first use and heal themselves. Externals would add network access to `chezmoi apply` and unmanaged plugin trees for little gain.

**Tested** with this `home/.chezmoiexternal.toml` (https://www.chezmoi.io/reference/special-files/chezmoiexternal-format/):
```toml
[".config/zsh/.antidote"]
  type = "git-repo"
  url = "https://github.com/mattmc3/antidote.git"
  refreshPeriod = "168h"
  clone.args = ["--depth", "1"]
  pull.args = ["--ff-only"]

[".config/tmux/plugins/tpm"]
  type = "git-repo"
  url = "https://github.com/tmux-plugins/tpm.git"
  refreshPeriod = "168h"
  clone.args = ["--depth", "1"]
  pull.args = ["--ff-only"]
```
`apply` cloned both, `managed` listed them, `verify` returned 0, and a second `apply -nv` made no git calls within the refresh period. Keep this config in case you later want chezmoi to own updates.

**Separate cleanup:** `home/dot_config/nvim/install-vim-plug.vim` is unreferenced; `init.lua` uses lazy.nvim. `git rm` it.

## U2: `add.secrets = "error"`

**Recommendation: adopt.** This turns the repo rule "never commit secret content" into a hard failure at `chezmoi add` time. The default is only `warning` (https://www.chezmoi.io/reference/commands/add/#-secrets-ignorewarningerror). chezmoi v2.74.2 scans with betterleaks (`go.mod`: `github.com/betterleaks/betterleaks v1.10.1`; `internal/cmd/addcmd.go:106-110`).

**Proposed change** to `home/.chezmoi.toml.tmpl`, after `[onepassword]`:
```toml
[add]
  # Refuse `chezmoi add` of anything that looks like a credential; real
  # secrets go to 1Password via scripts/dotfiles-secret.
  secrets = "error"
```

**Tested:** `chezmoi add` of a file holding a `ghp_…` token failed with `Uncovered a GitHub Personal Access Token…` (rc 1). `chezmoi add --template` of a new-format secret stub succeeded, so `dotfiles-secret` is unaffected.

**Risks:** false positives on high-entropy config. Override a single add with `chezmoi add --secrets=warning`.

## U3: render every scope on every OS, in a script and as a flake check

**Recommendation: adopt.** This is the highest-value item here. It catches template errors in the scope and OS you aren't sitting on. With I4 it also catches a secret stub that was never registered. It never calls 1Password.

**New file: `scripts/check-render`** (executable):
```bash
#!/usr/bin/env bash
# Render the source state for every scope (work, personal) on every OS
# (darwin, linux) and fail on any template error. 1Password is never called
# (--skip-secrets) and nothing real is touched: config, state, cache and
# destination all live in a temp dir.
#
#   scripts/check-render [<repo>]
set -euo pipefail

SRC=${1:-$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export XDG_CONFIG_HOME="$T/xdg" XDG_CACHE_HOME="$T/cache"

status=0
for os in darwin linux; do
  for work in false true; do
    d="$T/$os-$work"; mkdir -p "$d/dst"
    # Answer the config template's prompts through data, and render it as
    # linux so it doesn't shell out to scutil for the (overridden) default.
    chezmoi execute-template --init --source "$SRC" \
      --override-data "{\"work\":$work,\"opAccount\":\"\",\"chezmoi\":{\"os\":\"linux\"}}" \
      < "$SRC/home/.chezmoi.toml.tmpl" > "$d/chezmoi.toml"
    if chezmoi --source "$SRC" --config "$d/chezmoi.toml" \
         --persistent-state "$d/state.boltdb" --cache "$T/cache" \
         --destination "$d/dst" --override-data "{\"chezmoi\":{\"os\":\"$os\"}}" \
         --skip-secrets --no-tty --no-pager \
         apply --dry-run --exclude=encrypted,externals >"$d/log" 2>&1; then
      echo "ok    os=$os work=$work"
    else
      echo "FAIL  os=$os work=$work"; sed 's/^/      /' "$d/log"; status=1
    fi
  done
done
exit $status
```

**`flake.nix`:**
```diff
@@ -4,7 +4,7 @@
   outputs =
-    { nixpkgs, ... }:
+    { self, nixpkgs, ... }:
     let
@@ -14,6 +14,17 @@
     in
     {
+      # Render every scope on every OS with --skip-secrets; fails on template errors.
+      checks = forAll (pkgs: {
+        render = pkgs.runCommandLocal "dotfiles-check-render"
+          { nativeBuildInputs = [ pkgs.chezmoi ]; }
+          ''
+            export HOME=$TMPDIR
+            bash ${./scripts/check-render} ${self}
+            touch $out
+          '';
+      });
+
       devShells = forAll (pkgs: {
```

**Why it works:**
- `--override-data` is a global flag and also satisfies `promptBoolOnce` and `promptStringOnce`, because they read existing data first (https://www.chezmoi.io/reference/command-line-flags/common/#-override-data-json-data, https://www.chezmoi.io/reference/templates/init-functions/promptBoolOnce/). No prompt ever fires.
- Overriding `chezmoi.os` reaches templates and `.chezmoiignore` (tested under D5).
- The config is rendered as `linux` because the darwin branch runs `scutil`. Go templates evaluate `promptBoolOnce`'s default argument even when the answer is already in data, and `/usr/sbin` isn't on PATH in a nix build.
- `--exclude=encrypted,externals` (https://www.chezmoi.io/reference/command-line-flags/common/#available-entry-types) avoids needing the age key or the network.
- `apply --dry-run` renders every template, including `modify_` and scripts, without writing or running anything.

**Tested:**
- `scripts/check-render` printed `ok` for all four combinations on this branch, plus D5 and I3.
- It failed all four on a deliberately broken `dot_broken.tmpl` (`map has no entry for key "nope"`).
- With I4, it failed only `work=false` for an unregistered work stub.
- `nix flake check -L` in a scratch git copy built `checks.aarch64-darwin.render` and printed the four `ok` lines. It also passes without `pkgs.git`, because chezmoi's built-in git is used, so the flake leaves git out.
- With the broken template committed, `nix flake check` failed with the `FAIL` lines.
- `nix flake check` only builds the current system unless you pass `--all-systems`. Both `os` values are rendered on every host anyway.

**Risks and interactions:**
- The flake check only sees git-tracked files. That is normal flake behaviour, so `git add` new files before running it.
- Dry-run doesn't run `run_` scripts, so script runtime errors aren't caught; template errors are.
- Not tested in a remote Linux builder.

## U4: per-scope 1Password SSH agent config

**Recommendation: adopt with changes, but only once Q6 is answered.**
- Without an `agent.toml`, the agent offers "any SSH key item in your default Personal, Private, or Employee vault". The filters accept `account` (name, sign-in address or ID) and `vault` (https://www.1password.dev/ssh/agent/config/).
- On the work Mac this only matters if the personal 1Password account is signed in there. If it is, restricting to the work account may break `github.com`, which goes through the 1Password agent on the work machine (Q6).

**Proposed new file: `home/dot_config/1Password/ssh/agent.toml.tmpl`.** The location `~/.config/1Password/ssh/agent.toml`, or `$XDG_CONFIG_HOME/1Password/ssh/agent.toml` if set, is from the same page:
```
# Which SSH keys the 1Password agent offers, and in what order.
# https://www.1password.dev/ssh/agent/config/
# The semi-trusted work machine only ever offers work keys; personal machines
# only personal keys. Account values may be a name, sign-in address or ID.
{{- if .work }}

[[ssh-keys]]
account = "WORK_ACCOUNT"
{{- else }}

[[ssh-keys]]
account = "PERSONAL_ACCOUNT"
{{- end }}
```
Replace `WORK_ACCOUNT` and `PERSONAL_ACCOUNT` (Q7). Add `vault = "…"` lines if wanted. 1Password suggests IDs if you'd rather not have account names in plain text in a public repo (same page).

**Tested:** rendered with `work=true` and `work=false`, and both outputs parsed with chezmoi's `fromToml` into `{"ssh-keys":[{"account":…}]}`.

**Risks:**
- A syntax error stops the agent, which reports it in 1Password's Developer settings.
- After creating the file the first time, "you may need to lock and then unlock 1Password" (same page).
- I5's `opAccount` deliberately isn't reused here (see I4 + I5).

## U5: restore the age key from a `run_` script

**Recommendation: skip, and keep the README one-liner** (`op document get "chezmoi age key (personal)" … --out-file ~/.config/chezmoi/key-personal.txt`). The FAQ pattern (https://www.chezmoi.io/user-guide/frequently-asked-questions/encryption/) doesn't fit here, for three reasons:

1. **`--skip-secrets` doesn't stop it.** A `run_onchange_before_` script that calls `op` ran under `chezmoi apply --skip-secrets` (fake `op` log: `document get chezmoi age key (personal) --vault Dotfiles`). `--skip-secrets` only short-circuits template functions (`SkipTemplateIf(c.skipSecrets)`, https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/onepasswordtemplatefuncs.go#L103-L104), not commands a script runs. So the planned non-interactive home-manager activation would trigger 1Password anyway, unless the script added its own guard.
2. **The fonts still need a second apply.** `.chezmoiignore` runs `stat` on the key while reading the source state, before any script runs. On the first apply the fonts stay ignored either way.
3. **The FAQ solves a different problem.** Its key is passphrase-encrypted in the repo. Here the key lives in 1Password and the README step is one command, run once per personal machine.

## U6: small config settings

**Recommendation: adopt the first two; skip autoCommit.**

1. **Hide script bodies from `diff` and `status`** (https://www.chezmoi.io/user-guide/use-scripts-to-perform-actions/#dont-show-scripts-that-would-run-in-chezmoi-diffchezmoi-status). Add to `home/.chezmoi.toml.tmpl`:
   ```toml
   [diff]
     exclude = ["scripts"]
   [status]
     exclude = ["scripts"]
   ```
   Tested: the scripts disappeared from `diff`, and no ` R` line appeared in `status`, while `apply` still ran them. Without the setting, `status` showed ` R .chezmoiscripts/…`. This only matters if any scripts remain after I3.
2. **Pin the editor.** chezmoi uses `edit.command`, then `$VISUAL`, then `$EDITOR`, and warns when the editor returns in under `edit.minDuration` (https://www.chezmoi.io/reference/configuration-file/editor/). `dot_zshenv` sets `VISUAL='code'`, and `code` without `--wait` returns at once. Proposed, pending Q8:
   ```toml
   [edit]
     command = "nvim"
   ```
   Or, keeping VS Code: `command = "code"` with `args = ["--wait"]`. Not tested: no `code` binary in scratch.
3. **`[git] autoCommit` / `autoPush`: skip.** You edit `home/` in a normal checkout and with agent branches, and these fire only on chezmoi-initiated changes (https://www.chezmoi.io/reference/configuration-file/variables/).

## The open questions from the first audit, now settled

**OQ1: does `op signin --raw` put a session token on argv under app integration?** Moot. With `[onepassword] prompt = false`, which is now in the config, chezmoi returns before `signin` (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/onepasswordtemplatefuncs.go#L134-L137). The fake-op log showed only `document get …`, with no `signin` and no `--session`. Whether real `op signin --raw` emits a token under app integration remains untested, because the real `op` was off-limits, but it no longer matters.

**OQ2: does `[scriptEnv]` reach `age.command`?** Yes.
- **How:** chezmoi calls `os.Setenv` for each `scriptEnv` (or `env`) entry on its own process (https://github.com/twpayne/chezmoi/blob/v2.74.2/internal/cmd/config.go#L2925-L2944), so every subprocess inherits them, including `rage`, `op` and `git`.
- **Tested:** a wrapper `age.command` logged `FOO=bar AGE_PQC_REQUIRED=ALLOW_ONLY_DECRYPT` on both `chezmoi encrypt` and `chezmoi decrypt`.
- **The policy takes effect:** `chezmoi encrypt` to a classic (`--pq=false`) recipient failed (rc 1), and still worked without the variable (with rage's quantum warning). PQ recipients encrypted fine with the policy set (https://github.com/str4d/rage#post-quantum-keys).
- **Optional adoption, low value:**
  ```toml
  [scriptEnv]
    # rage refuses to encrypt to non-post-quantum recipients.
    AGE_PQC_REQUIRED = "ALLOW_ONLY_DECRYPT"
  ```
  The docs only mention scripts, hooks and commands (https://www.chezmoi.io/user-guide/use-scripts-to-perform-actions/#set-environment-variables); the age behaviour comes from the source and the test.

**OQ3: does an `encrypted = true` archive external decrypt once per refresh, or on every run?** On every command. A `file://` encrypted `.tar.gz` external (https://www.chezmoi.io/reference/special-files/chezmoiexternal-format/) made one decrypt call per `status`, `diff` and `apply`, and even one on `managed`. One `encrypted_` file made one decrypt per `status` or `diff`. So an archive costs one `rage` call per command however many fonts it holds, while `encrypted_` files cost one call per file. The archive's downsides: any font change re-encrypts and re-commits the whole archive, and the fonts disappear from `managed` as individual files. Not worth changing until the font count makes `status` slow.

**OQ4: how do `--error-on-conflict` and `--keep-going` combine?** Tested with three managed files, two of them changed in the destination since chezmoi last wrote them, and one changed only in the source:
- `--error-on-conflict` alone exited 1, printed nothing, and applied **nothing**, not even the clean file.
- `--error-on-conflict --keep-going` exited 1, printed `chezmoi: .a: exit status 1` and `.b: …`, applied the clean file, and left both conflicting files as they were.

So for granite's activation use `chezmoi apply --no-tty --skip-secrets --error-on-conflict --keep-going`, and treat rc 1 as a warning, for example `|| echo "chezmoi: conflicts; run chezmoi diff/merge"`, so activation itself doesn't fail. `chezmoi merge-all` resolves the conflicts afterwards (https://www.chezmoi.io/reference/commands/merge-all/). The docs don't describe the combination (https://www.chezmoi.io/reference/command-line-flags/global/); this is observed behaviour in v2.74.2.

**OQ5: what about v2.75.0 removing `age-keygen --pq` and `-y`?** No impact. The repo generates keys only with `rage-keygen --pq` and `rage-keygen -y` (`scripts/dotfiles-secret`, `flake.nix` comment), and nothing mentions `chezmoi age-keygen`. That PR also fixes built-in age parsing of a single `age1pq1…` recipient (https://github.com/twpayne/chezmoi/pull/5318). With `useBuiltinAge = false` and `recipientsFile`, neither change matters. When nixpkgs ships v2.75.0, bumping `home/.chezmoiversion` is optional.

## Order and interactions

1. D5, I3, U2, U6 and the vim-plug deletion are independent; land them in any order.
2. I4 and I5 go in one commit, together with the `dotfiles-secret` diff. Then re-run `chezmoi init` on each machine to set `opAccount` (Q4).
3. U3 after the above, so its first run covers the final state. It needs nothing from I4 or I5: its `opAccount` override is harmless without them.
4. I7 needs `chezmoi re-add ~/.config/nvim/lazy-lock.json` on each machine first.
5. U4 after Q6 and Q7.
6. Add the `.config/yadm` entry to `.chezmoiremove` only after granite stops running yadm. Granite's activation can use the OQ4 flags, plus `chezmoi init --no-tty --promptDefaults` when no config exists. With I5 that now succeeds non-interactively, because of the `""` default.
