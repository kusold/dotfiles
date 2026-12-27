#!/usr/bin/env zsh
autoload command_exists

if command_exists lazygit; then
	# Browse the dotfiles repo in lazygit. The cmd+shift+g rex overlay
	# runs this too.
	lazygit-dotfiles() {
		lazygit "$HOME/code/github.com/kusold/dotfiles" "$@"
	}
fi
