#!/usr/bin/env zsh

# Completions and run-help from the nix profiles. Ported from home-manager's
# generated .zshrc when chezmoi took over the shell bootstrap files (see the
# ownership standard in granite's AGENTS.md). Runs from .zshenv via the env/
# scripts, before .zshrc's antidote/compinit looks at the fpath. NIX_PROFILES
# is space-separated.
if [[ -n ${NIX_PROFILES:-} ]]; then
  for profile in ${(z)NIX_PROFILES}; do
    fpath+=(
      $profile/share/zsh/site-functions
      $profile/share/zsh/$ZSH_VERSION/functions
      $profile/share/zsh/vendor-completions
    )
    if [[ -d $profile/share/zsh/$ZSH_VERSION/help ]]; then
      export HELPDIR=$profile/share/zsh/$ZSH_VERSION/help
    fi
  done
  unset profile
fi
