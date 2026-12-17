-- LuaSnip's Makefile links jsregexp against a system LuaJIT (on macOS it
-- hardcodes Homebrew's /opt/homebrew/opt/luajit/lib). That breaks when nvim
-- comes from nix/home-manager, where no LuaJIT is on the linker path.
--
-- jsregexp is only ever loaded *by* nvim, which already provides the Lua C API
-- symbols, so don't link against any LuaJIT at all and let the symbols resolve
-- at load time. This works regardless of how nvim was installed
-- (home-manager, Homebrew, distro package, ...).
local function jsregexp_build()
  local ldlibs = ""
  if vim.fn.has("mac") == 1 then
    -- Apple's linker rejects undefined symbols in shared libraries by default.
    ldlibs = "-undefined dynamic_lookup"
  end
  return ('make install_jsregexp LUA_LDLIBS="%s"'):format(ldlibs)
end

return {
  {
    "L3MON4D3/LuaSnip",
    -- follow latest release.
    version = "1.*",
    -- install jsregexp (optional!:).
    build = jsregexp_build(),
  },
}
