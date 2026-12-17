# Prompt selection. Switch with `prompt-switch` (interactive picker).
# Available prompts; the first is the default. To add one, list it here and
# initialize it at the end of this file.
typeset -ga ZSH_PROMPTS=(starship p10k)
# The choice persists in $XDG_STATE_HOME/zsh/prompt; `ZSH_PROMPT=p10k zsh`
# overrides it for one shell. Unknown values use the default. Falls back to p10k
# if starship isn't installed (warning only when starship was chosen explicitly).
if [[ -z "$ZSH_PROMPT" && -r "${XDG_STATE_HOME:-$HOME/.local/state}/zsh/prompt" ]]; then
  ZSH_PROMPT=$(<"${XDG_STATE_HOME:-$HOME/.local/state}/zsh/prompt")
fi
(( ${ZSH_PROMPTS[(Ie)$ZSH_PROMPT]} )) || ZSH_PROMPT=
if [[ ${ZSH_PROMPT:-$ZSH_PROMPTS[1]} == starship ]] && (( ! $+commands[starship] )); then
  [[ -n $ZSH_PROMPT ]] && print -u2 "zsh: starship is not installed; using powerlevel10k"
  ZSH_PROMPT=p10k
fi
ZSH_PROMPT=${ZSH_PROMPT:-$ZSH_PROMPTS[1]}
# Keep a one-off `ZSH_PROMPT=... zsh` override from leaking into child shells.
typeset +x ZSH_PROMPT
function _prompt_is_p10k { [[ $ZSH_PROMPT == p10k ]] }

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.config/zsh/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if _prompt_is_p10k && [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# load zprof first if we need to profile
[[ ${ZPROFILE:-0} -eq 0 ]] || zmodload zsh/zprof
alias zprofile="ZPROFILE=1 zsh"

# Source functions
fpath=($ZDOTDIR/functions $fpath)

# Source all utilities
for script in $ZDOTDIR/utilities/*.sh; do
  if [ -x "${script}" ]; then
    source ${script}
  fi
done

# Source prescripts (must run before antidote load)
for script in $ZDOTDIR/prescripts/*.sh; do
  if [ -x "${script}" ]; then
    source ${script}
  fi
done

# Install antidote if it is not found
[[ -f $ZDOTDIR/.antidote/antidote.zsh ]] || git clone --depth=1 https://github.com/mattmc3/antidote.git ${ZDOTDIR:-~}/.antidote

source ${ZDOTDIR}/.antidote/antidote.zsh
zstyle ':antidote:bundle' use-friendly-names 'yes'

# Source plugin configurations
for script in $DOTFILES/zsh/plugins/*.zsh; do
  if [ -x "${script}" ]; then
    source ${script}
  fi
done

antidote load

# Source all scripts (after antidote, so zsh-defer is available)
for script in $ZDOTDIR/scripts/*.sh; do
  if [ -x "${script}" ]; then
    source ${script}
  fi
done

# Override zephyr's matcher-list to add boundary matching on . _ -
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'

# Run bashcompinit after zephyr's deferred compinit
function _run_bashcompinit { autoload -Uz bashcompinit && bashcompinit }
post_zshrc_hook+=(_run_bashcompinit)

alias zsh-completions-regen='rm -f ${ZSH_COMPDUMP} && exec zsh'



# Development Directory Shortcut
#if [[ -d "$HOME/Development" ]]; then
#  alias -g dev=$HOME/Development/
#fi

# Use Custom Key Map (Map L Ctrl -> Capslock. Map Capslock -> R Menu)
if [ -f $HOME/.Xmodmap ]; then
  /usr/bin/xmodmap $HOME/.Xmodmap
fi

# CertCanary Go Directory
if [[ -d "$GOPATH/src/gitlab.com/certcanary" ]]; then
  hash -d canary=$GOPATH/src/gitlab.com/certcanary/
  alias -g gocc=$GOPATH/src/gitlab.com/certcanary
fi

# My Github Go Directory
if [[ -d "$GOPATH/src/github.com/kusold" ]]; then
  alias -g gome=$GOPATH/src/github.com/kusold
fi

# Increase the maximum open files. This is useful for filewatcher programs (such as node-dev)
#ulimit -n 10000

## Aliases ##
#alias myip="ifconfig | grep '^[a-z0-1]*:' | cut '-d:' -f1 | xargs -I {} ipconfig getifaddr {}"
alias myip="curl https://icanhazip.com"
alias weather="~/dotfiles/ansiweather/ansiweather"
alias ssh-keygen-strong-rsa='ssh-keygen -t rsa -b 4096 -C "$(whoami)@$(hostname)-$(date +%Y-%m-%dT%H:%M:%S%z)" -f "$HOME/.ssh/$(whoami)@$(hostname)-$(date +%Y-%m-%dT%H:%M:%S%z)"'
alias ssh-keygen-strong-ed25519='ssh-keygen -t ed25519 -C "$(whoami)@$(hostname)-$(date +%Y-%m-%dT%H:%M:%S%z)" -f "$HOME/.ssh/$(whoami)@$(hostname)-$(date +%Y-%m-%dT%H:%M:%S%z)"'
# Post-quantum hybrid (ML-DSA-44 + Ed25519) signature key. Needs OpenSSH >= 10.6:
# 10.4/10.5 only ship the experimental "@openssh.com" variant, whose keys must be
# regenerated after upgrading, so fall back to ed25519 there.
ssh-keygen-strong() {
  local name="$(whoami)@$(hostname)-$(date +%Y-%m-%dT%H:%M:%S%z)" type=mldsa44-ed25519
  if ! ssh -Q key 2>/dev/null | grep -qx 'ssh-mldsa44-ed25519'; then
    echo "ssh-keygen-strong: $(ssh -V 2>&1) lacks ssh-mldsa44-ed25519 (needs OpenSSH >= 10.6); using ed25519" >&2
    type=ed25519
  fi
  mkdir -p -m 700 "$HOME/.ssh" || return
  ssh-keygen -t "$type" -C "$name" -f "$HOME/.ssh/$name" "$@"
}
alias backup-to-nas='rsync --archive --delete --progress --exclude-from="$HOME/dotfiles/rsync_exclude.txt" --verbose $HOME/ admin@coruscant:/share/Backups/$HOST'

# Load private environment files
if [ -f $HOME/.env.private ]; then
  source $HOME/.env.private
fi

# Use gpg-agent instead of ssh-agent if it is configured
if [ -f "${HOME}/.gpg-agent-info" ]; then
  . "${HOME}/.gpg-agent-info"
  export GPG_AGENT_INFO
  export SSH_AUTH_SOCK
fi
export GPG_TTY=$(tty)

# SSH agent socket management is now handled in scripts/ssh.sh



# Emacs tramp fix
if [[ "$TERM" == "dumb" ]]
then
  unsetopt zle
  unsetopt prompt_cr
  unsetopt prompt_subst
  unfunction precmd
  unfunction preexec
  PS1='$ '
fi


[[ ${ZPROFILE:-0} -eq 0 ]] || { unset ZPROFILE && zprof }

if _prompt_is_p10k; then
  # To customize prompt, run `p10k configure` or edit ~/.config/zsh/.p10k.zsh.
  [[ ! -f ~/.config/zsh/.p10k.zsh ]] || source ~/.config/zsh/.p10k.zsh

  # Re-source p10k config when terminal width crosses the narrow/wide threshold
  # (e.g., attaching to tmux from a phone vs desktop).
  _p10k_responsive_last=$COLUMNS
  TRAPWINCH() {
    local threshold=60
    if (( (COLUMNS < threshold) != (_p10k_responsive_last < threshold) )); then
      [[ -f ~/.config/zsh/.p10k.zsh ]] && source ~/.config/zsh/.p10k.zsh
    fi
    _p10k_responsive_last=$COLUMNS
  }
elif [[ $ZSH_PROMPT == starship && "$TERM" != "dumb" ]]; then
  # Uses starship defaults unless ~/.config/starship.toml exists.
  eval "$(starship init zsh)"
fi
