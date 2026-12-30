#!/usr/bin/env zsh

# Prompt AWS context: show the region only around actual CLI use.
#
# starship's built-in $aws module shows whenever credentials exist in
# ~/.aws/credentials (always, for static keys), so starship.toml drops it from
# the format in favour of [custom.aws], which reads the snapshot written here.
# p10k gets the same gating from POWERLEVEL9K_AWS_SHOW_ON_COMMAND.

# (Internal) Print `profile|region` for the context the CLI would use.
_aws_prompt_context() {
  local profile=${AWS_PROFILE:-default}
  # Region precedence as the CLI resolves it: env vars, then the profile's
  # section of ~/.aws/config. Parsed directly; `aws configure get region`
  # costs ~2s of CLI startup on every call.
  local region=${AWS_REGION:-${AWS_DEFAULT_REGION:-$(awk -v p="$profile" '
    $0 ~ "^\\[profile " p "\\]$" || $0 ~ "^\\[" p "\\]$" { in_section = 1; next }
    /^\[/ { in_section = 0 }
    in_section && sub(/^region[ \t]*=[ \t]*/, "") { print; exit }
  ' "$HOME/.aws/config" 2>/dev/null)}}
  print -r -- "${profile}|${region}"
}

# Wrap the CLI so each interactive call refreshes the snapshot; starship's
# [custom.aws] shows it while the file is fresh (-mmin -15 there).
aws() {
  local state="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/aws-context"
  mkdir -p -- "${state:h}" 2>/dev/null
  _aws_prompt_context >| "$state" 2>/dev/null
  command aws "$@"
}
