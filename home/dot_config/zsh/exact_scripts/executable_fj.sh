#!/usr/bin/env zsh
autoload command_exists

if command_exists fj; then
  # Default to the internal Forgejo instance so we don't have to pass --host each time
  alias fjh='fj --host git.svc.rockymtn.org'
fi
