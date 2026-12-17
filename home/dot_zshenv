# Load home-manager session variables when home-manager is installed (optional).
# Sourced first so the dotfiles' own settings below take precedence.
hm_session_vars="$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
[[ -r "$hm_session_vars" ]] && source "$hm_session_vars"
unset hm_session_vars

export ZDOTDIR=${ZDOTDIR:-~/.config/zsh}
source $ZDOTDIR/.zshenv
