#!/usr/bin/env zsh

# `nix develop` drops into bash with a bare PS1: bash knows nothing of this
# zsh config, so the prompt (starship or p10k) is gone. Start zsh inside the
# dev shell instead, unless the caller already chose a command or a phase.
if (( $+commands[nix] )); then
  nix() {
    if [[ $1 == develop ]]; then
      local arg
      for arg in "${@:2}"; do
        case $arg in
          -c|--command|--phase|--unpack|--configure|--build|--check|--install|--installcheck)
            command nix "$@"
            return
            ;;
        esac
      done
      command nix "$@" --command zsh
      return
    fi
    command nix "$@"
  }
fi

# zshenv (env/setpath.sh) prepends ~/.nix-profile/bin, Homebrew and friends,
# so in a zsh started by `nix develop` or `nix shell` they would shadow the
# shell's own packages. Put the /nix/store entries back in front. A plain
# login shell has none of them on PATH, so this changes nothing there.
() {
  local -a store=(${(M)path:#/nix/store/*})
  (( $#store )) && path=($store ${path:#/nix/store/*})
}
