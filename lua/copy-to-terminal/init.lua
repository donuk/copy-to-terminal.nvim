local M = {}

M.config = {
  -- One prefix or a list of prefixes for every mapping the plugin installs.
  prefix = "<leader>",
  prefixes = nil,

  keymaps = true,
  bookmark_keymaps = true,
  bookmark_prefix = ";",

  follow_terminals = false,

  highlight_target = true,
  highlights = nil,

  eof_repeat_delay = 1000,
}

local configured = false

local function collect_prefixes(config)
  local result = {}
  local seen = {}

  local function add(value)
    if type(value) == "string" then
      if value ~= "" and not seen[value] then
        seen[value] = true
        table.insert(result, value)
      end
    elseif type(value) == "table" then
      for _, item in ipairs(value) do
        add(item)
      end
    end
  end

  add(config.prefix)
  add(config.prefixes)

  if #result == 0 then
    table.insert(result, "<leader>")
  end
  return result
end

local function configure(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})
  require("copy-to-terminal.bookmarks").setup(M.config)
  require("copy-to-terminal.terminal").setup(M.config)
  require("copy-to-terminal.follow").setup(M.config)
  configured = true
end

--- Configure the plugin and install the default keymaps.
--- Call this from your personal config, e.g. after/plugin/copy-to-terminal.lua.
function M.setup(opts)
  configure(opts)
  if M.config.keymaps ~= false then
    local prefixes = M.get_prefixes()
    require("copy-to-terminal.bookmarks").apply_keymaps(prefixes)
    require("copy-to-terminal.terminal").apply_keymaps(prefixes)
  end
end

--- Configure defaults for commands used before setup() has run, without keymaps.
function M.ensure_configured()
  if not configured then
    configure()
  end
end

--- The normalised list of keymap prefixes.
function M.get_prefixes()
  return collect_prefixes(M.config)
end

M.terminal = require("copy-to-terminal.terminal")
M.bookmarks = require("copy-to-terminal.bookmarks")
M.follow = require("copy-to-terminal.follow")

return M
