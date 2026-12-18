# Dotfiles

## Install
Managed with [chezmoi](https://www.chezmoi.io); `nix develop` provides chezmoi, rage, the 1Password CLI and gpg for day-to-day work. To set up a fresh machine, no prerequisites beyond curl and git:

```
curl --fail --silent --output ~/bootstrap https://raw.githubusercontent.com/kusold/dotfiles/main/scripts/bootstrap && bash ~/bootstrap && rm ~/bootstrap
```

It installs the [chezmoi binary](https://www.chezmoi.io/install/) via chezmoi's official install script, clones the repo, and applies everything except 1Password secrets and the age-encrypted fonts; on a Mac it also installs [Homebrew](https://brew.sh).

Or by hand:

```
git clone https://github.com/kusold/dotfiles ~/code/github.com/kusold/dotfiles
cd ~/code/github.com/kusold/dotfiles
sh -c "$(curl -fsLS https://get.chezmoi.io)" -- -b /tmp/chezmoi-bin
/tmp/chezmoi-bin/chezmoi init --source . --apply --skip-secrets
```

Then finish with nix and 1Password: install [nix](https://determinate.systems/nix-installer/), install and sign in to the 1Password app, and on personal machines restore the age key that decrypts the fonts:

```
cd ~/code/github.com/kusold/dotfiles
mkdir -p ~/.config/chezmoi && chmod 700 ~/.config/chezmoi
nix develop -c op document get "chezmoi age key (personal)" --vault Dotfiles --out-file ~/.config/chezmoi/key-personal.txt && chmod 600 ~/.config/chezmoi/key-personal.txt
nix develop -c chezmoi apply
```

## Day to day
- Edit files under `home/`, then `chezmoi diff` and `chezmoi apply` (or `chezmoi edit --apply <target>`).
- An app rewrote its config (zed, gh)? `chezmoi re-add` pulls it back into `home/`.
- Files under `linked/` are symlinked into `$HOME` (`~/.config/nvim/lazy-lock.json`), so app updates show up directly in `git diff`.
- Secrets live in 1Password (`Dotfiles` vault, personal and work accounts). Add one with `scripts/dotfiles-secret add <personal|work> <file>`. The work machine only renders work secrets; every other machine only personal ones.
- Large private binaries (fonts) are age-encrypted to a post-quantum key: `chezmoi add --encrypt`.

## Terminal Colors
I use the excellent [base16](https://github.com/chriskempson/base16) package for colors. My favorite theme is [eighties](http://chriskempson.github.io/base16/#eighties)

## Someday:
* Remove nodenv, rbenv, etc... and manage versions with asdf

# Applications
## Firefox
### Enable U2F
Go to `about:config`, set `security.webauth.u2f` to `true`

[Reference](https://www.yubico.com/2017/11/how-to-navigate-fido-u2f-in-firefox-quantum/)
## MacOS
### Key remap
Settings -> Keyboard -> Modifier Keys
Remap caps lock to escape.
### Send text messages through iMessage
[Reference](https://support.apple.com/guide/messages/set-up-to-send-text-messages-ichte16154fb/12.0/mac/10.14)
## iTerm2
### enable clipboard access for tmux
Preferences -> enable Applications in terminal may access clipboard

### Input Icon
Settings -> Keyboard -> Input Sources
Uncheck `Show input menu in menu bar`

