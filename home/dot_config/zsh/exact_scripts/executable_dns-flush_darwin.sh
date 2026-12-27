#!/usr/bin/env zsh
autoload is_darwin

if is_darwin; then
  # Flush the DNS cache (macOS)
  function dns-flush () {
    sudo dscacheutil -flushcache
    sudo killall -HUP mDNSResponder
  }
fi
