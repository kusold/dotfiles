#!/usr/bin/env zsh

# Add home bin
if [[ -d "$HOME/.bin/" ]]; then
  export PATH=$HOME/.bin:$PATH
fi
if [[ -d "$HOME/bin/" ]]; then
  export PATH=$HOME/bin:$PATH
fi

if [[ -d "$HOME/.local/bin" ]]; then
  export PATH=$HOME/.local/bin:$PATH
fi

# Add homebrew
if [[ -d "/opt/homebrew/bin/" ]]; then
  export PATH=/opt/homebrew/bin:$PATH
fi
# Add locally bins
if [[ -d "/opt/local/bin/" ]]; then
  export PATH=/opt/local/bin:$PATH
fi

# Add locally bins
if [[ -d "/usr/sbin/" ]]; then
  export PATH=$PATH:/usr/sbin:/sbin
fi

# Add locally bins
if [[ -d "/usr/local/" ]]; then
  export PATH=$PATH:/usr/local
fi

# Add home-manager
if [[ -d "${HOME}/.nix-profile/bin" ]]; then
  export PATH=${HOME}/.nix-profile/bin:$PATH
fi

# App CLIs their installers put on PATH (ported from ~/.zprofile, which stops
# being read once chezmoi's .zshenv sets ZDOTDIR and $ZDOTDIR/.zprofile takes
# over). Guarded so machines without the apps skip them.
if [[ -d "$HOME/Library/Application Support/JetBrains/Toolbox/scripts" ]]; then
  export PATH="$PATH:$HOME/Library/Application Support/JetBrains/Toolbox/scripts"
fi
if [[ -d "/Applications/Obsidian.app/Contents/MacOS" ]]; then
  export PATH="$PATH:/Applications/Obsidian.app/Contents/MacOS"
fi

# granite runs home-manager as a nix-darwin/NixOS module, which links the
# user profile here. Login shells inherit it from the system environment;
# bare-env interactive shells (rex overlays spawn zsh -ic) need it on PATH
# too, or every granite-installed tool looks missing.
if [[ -d "/etc/profiles/per-user/$(id -un)/bin" ]]; then
  export PATH="/etc/profiles/per-user/$(id -un)/bin:$PATH"
fi
