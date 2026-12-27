-- Floating tool overlays: a TUI (lazygit, blazingjj, ...) in a floating
-- layer over the active window, tmux display-popup style. One custom
-- action per tool, registered from init.lua. Pressing the key with the
-- overlay open closes it; quitting the tool closes it too, because the
-- block runs with shell = "none" and the terminal closes when its command
-- exits. Either way focus lands back on the pane that opened it.
--
-- The overlay opens in the working directory of the pane that launched it,
-- so it always shows the repo you're looking at.
--
-- Pattern and bounds-margin arg follow the community's quick_lazygit
-- (Rex Beta Discord #feedback, 2026-10-21); margin is the gap kept around
-- the overlay as a fraction of the window, 0 up to below 0.5. Default 0.1
-- centers it at 80% x 80% like a tmux popup.

local TERM = "com.superlogical.terminal"

-- Resolve a binary by path, not by name, once per registration: the
-- overlay runs with shell = "none", whose environment is the server's own
-- bare PATH (rex's CLI dir plus /usr/bin:/bin:... — verified 2026-11-01),
-- so a bare name never resolves there, and the config itself runs on the
-- server, where command -v can't see nix or Homebrew either. io.open works
-- everywhere, so probe the usual install roots, nix first (this machine
-- installs tools at /etc/profiles/per-user/mike/bin via nix-darwin).
local function resolve(bin)
    local home = os.getenv("HOME") or ""
    local user = os.getenv("USER") or "mike"
    local roots = {
        home .. "/.nix-profile/bin",
        "/etc/profiles/per-user/" .. user .. "/bin",
        "/run/current-system/sw/bin",
        "/nix/var/nix/profiles/default/bin",
        "/opt/homebrew/bin",
        "/usr/local/bin",
        home .. "/.local/bin",
        home .. "/bin",
    }
    for _, dir in ipairs(roots) do
        local path = dir .. "/" .. bin
        local fh = io.open(path, "r")
        if fh then
            fh:close()
            return path
        end
    end
    return bin -- let the wrapper's PATH try
end

-- The directory the focused pane is working in. The terminal's pwd method
-- reports nothing until the program in it announces its directory (OSC 7),
-- which many programs never do; the foreground process's cwd always knows.
local function pane_cwd(ctx)
    if ctx.block_id == nil then
        return nil
    end
    local p, _ = rex.block.call(TERM, "process", { block_id = ctx.block_id })
    if p == nil then
        return nil
    end
    local fg, child = p.foreground or {}, p.child or {}
    return fg.cwd or child.cwd or p.home
end

-- The overlay open in the active window, if any: the floating layer holding
-- a block labeled label. Found by looking, not by remembering an ID, so a
-- `rex config reload` (or a second overlay in another window) can't leave
-- the action pointing at a layer that no longer exists.
local function find_overlay(label)
    local view, _ = rex.session.view{}
    for _, win in ipairs(view.windows or {}) do
        if win.window_id == view.active_window_id then
            for _, layer in ipairs(win.layers or {}) do
                if layer.kind ~= "tiled" then
                    for _, block in ipairs(layer.blocks or {}) do
                        if block.label == label then
                            return layer.layer_id
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- Register one toggle action under tool.name. tool.bin names a binary to
-- resolve to an absolute path and run bare; tool.command is a shell snippet
-- to run instead, under an interactive zsh, so it can call functions the
-- user's zsh config defines (lazygit-dotfiles in scripts/dotfiles.sh). title,
-- description, and keywords default from the name.
local overlay = {}
function overlay.register(tool)
    if tool.bin == nil and tool.command == nil then
        error("overlay.register: tool needs bin or command", 0)
    end
    local bin = tool.bin and resolve(tool.bin)
    rex.action{
        name = tool.name,
        title = tool.title or (tool.name .. " Floating Overlay"),
        description = tool.description
            or ("Toggle a floating " .. tool.name
                .. " over the active window, in the focused pane's directory."),
        keywords = tool.keywords or "popup overlay float",
        args = { margin = "number?" },
        run = function(ctx, args)
            local layer_id = find_overlay(tool.name)
            if layer_id ~= nil then
                local _, err = rex.session.close_layer{ layer_id = layer_id }
                if err ~= nil then error(err, 0) end
                return
            end

            local margin = args.margin or 0.1
            if margin < 0 or margin >= 0.5 then
                error("margin must be at least 0 and below 0.5", 0)
            end

            -- The command runs under zsh for sequencing: when the tool
            -- exits, refocus the pane that opened the overlay, because a
            -- layer closed by program exit does NOT restore focus itself
            -- (only session.close_layer does; Rex Beta Discord #feedback,
            -- 2026-11-01). A resolved binary runs under zsh -f (no rc
            -- files): the wrapper's PATH is the bare server PATH, and
            -- sourcing zshenv would reset it again anyway; everything the
            -- line needs is absolute. A command snippet runs under zsh -i
            -- instead, because rc files must run to define the function it
            -- calls — rc files resetting PATH (nix-darwin's set-environment)
            -- can't break the refocus, since the CLI runs by its
            -- REX_BIN_DIR path, which Rex sets in every terminal it opens,
            -- and REX_SESSION is inherited.
            local script = bin or tool.command
            local command = bin and { "zsh", "-f", "-c", script }
                or { "zsh", "-ic", script }
            if ctx.block_id ~= nil then
                command[#command + 1] = '; "${REX_BIN_DIR}/rex" block focus '
                    .. ctx.block_id .. ' -s "$REX_SESSION"'
            end

            local _, err = rex.session.new_layer{
                bounds = { margin, margin, 1 - 2 * margin, 1 - 2 * margin },
                focus = true,
                layout = rex.layout.block{
                    flavor = TERM .. ".shell",
                    label = tool.name,
                    options = {
                        shell = "none",
                        cwd = pane_cwd(ctx),
                        command = command,
                    },
                },
            }
            if err ~= nil then error(err, 0) end
        end,
    }
end

return overlay
