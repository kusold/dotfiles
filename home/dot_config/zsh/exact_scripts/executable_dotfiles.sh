#!/usr/bin/env zsh
autoload command_exists

if command_exists lazygit; then
	# Browse the dotfiles repo in lazygit. The cmd+shift+g rex overlay
	# runs this too. --path, not a positional: lazygit's positional is a
	# panel name (status, branch, log, stash).
	lazygit-dotfiles() {
		lazygit --path "$HOME/code/github.com/kusold/dotfiles" "$@"
	}
fi
