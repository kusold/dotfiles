-- Rex configuration. Features live in modules beside this file and are
-- pulled in with require; agent-resume resumes the coding agent that
-- was running in a terminal when the Rex server restarts, and overlay
-- registers floating TUI overlays.
require("agent-resume")
local overlay = require("overlay")

overlay.register{
    name = "lazygit",
    bin = "lazygit",
    keywords = "git popup overlay float",
}
overlay.register{
    name = "blazingjj",
    bin = "blazingjj",
    keywords = "jj jujutsu popup overlay float",
}
-- The dotfiles lazygit runs the lazygit-dotfiles shell function from
-- ~/.config/zsh/scripts/dotfiles.sh rather than a binary, so the repo
-- path stays in the zsh config.
overlay.register{
    name = "lazygit_dotfiles", -- rex action names allow no hyphens
    command = "lazygit-dotfiles",
    title = "LazyGit Dotfiles Overlay",
    description = "Toggle a floating lazygit over the dotfiles repo.",
    keywords = "dotfiles git popup overlay float",
}

-- ============================================================
-- Migrated from tmux (~/.config/tmux/tmux.conf); prefix ctrl+b
-- ============================================================

-- ctrl+b>a sends the prefix key itself to the program (bind a send-prefix)
rex.bind("ctrl+b>a", "pane.send_key", { key = "ctrl+b" })

-- ctrl+b>shift+\ splits the pane to the right (bind | split-window -h)
rex.bind("ctrl+b>shift+\\", "pane.split", { direction = "right" })

-- ctrl+b>- splits the pane downward (bind - split-window -v)
rex.bind("ctrl+b>-", "pane.split", { direction = "down" })

-- cmd+g toggles the floating lazygit overlay, cmd+j the floating blazingjj
-- overlay, cmd+shift+g lazygit over the dotfiles repo (overlay.lua)
rex.bind("cmd+g", "lazygit")
rex.bind("cmd+j", "blazingjj")
rex.bind("cmd+shift+g", "lazygit_dotfiles")
