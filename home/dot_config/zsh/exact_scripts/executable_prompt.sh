#!/usr/bin/env zsh

# Switch the zsh prompt (see ZSH_PROMPTS / ZSH_PROMPT in .zshrc).
# Usage: prompt-switch [name]   (no argument opens a picker: fzf, or a numbered menu)
prompt-switch() {
  local state_file="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/prompt"
  local target=$1 choice
  local -a choices=("${ZSH_PROMPTS[@]}")

  if [[ -z $target ]]; then
    if (( $+commands[fzf] )); then
      target=$(print -l -- "${choices[@]}" |
        fzf --height=~10 --reverse --no-multi \
          --prompt="prompt> " --header="current: $ZSH_PROMPT") || return 1
    else
      local PS3="Switch prompt to (current: $ZSH_PROMPT): "
      select choice in "${choices[@]}"; do
        [[ -n $choice ]] && break
      done
      target=$choice
    fi
    [[ -n $target ]] || return 1
  fi

  if (( ! ${choices[(Ie)$target]} )); then
    print -u2 "usage: prompt-switch [${(j:|:)choices}] (current: $ZSH_PROMPT)"
    return 1
  fi

  if [[ $target == starship ]] && (( ! $+commands[starship] )); then
    print -u2 "prompt-switch: starship is not installed"
    return 1
  fi

  mkdir -p "${state_file:h}" && print -r -- "$target" >| "$state_file" || return 1

  if [[ $target == $ZSH_PROMPT ]]; then
    print "Already using $target"
    return 0
  fi

  print "Switching prompt to $target"
  # The new shell reads the saved choice; drop any inherited one-off override.
  unset ZSH_PROMPT
  exec zsh
}
