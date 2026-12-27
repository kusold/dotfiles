#!/usr/bin/env zsh

# Terminfo search path over the nix profiles plus the system fallback.
# home-manager exported TERMINFO_DIRS via hm-session-vars.sh before granite
# conceded the shell files (see the ownership standard in granite's
# AGENTS.md); once nothing sources session vars, dotfiles carries it.
# EDITOR/VISUAL already come from $ZDOTDIR/.zshenv.
if [[ -n ${NIX_PROFILES:-} ]]; then
  terminfo_dirs=""
  for profile in ${(z)NIX_PROFILES}; do
    if [[ -d $profile/share/terminfo ]]; then
      terminfo_dirs+="${terminfo_dirs:+:}$profile/share/terminfo"
    fi
  done
  export TERMINFO_DIRS="${terminfo_dirs:+$terminfo_dirs:}/usr/share/terminfo"
  unset profile terminfo_dirs
fi
