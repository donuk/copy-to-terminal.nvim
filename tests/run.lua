local function fail(message)
  error(message, 2)
end

local function assert_true(value, message)
  if not value then
    fail(message or "expected a truthy value")
  end
end

local function assert_equal(expected, actual, message)
  if expected ~= actual then
    fail((message or "values differ") .. ": expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual))
  end
end

local function has_mapping(mode, lhs)
  return vim.fn.maparg(lhs, mode) ~= ""
end

-- Commands are registered by plugin/copy-to-terminal.lua, but no keymaps are
-- installed until setup() is called.
assert_equal(2, vim.fn.exists(":SendLineToTerm"), "SendLineToTerm command should exist")
assert_equal(2, vim.fn.exists(":SendSelectionToTerm"), "SendSelectionToTerm command should exist")

local ctt = require("copy-to-terminal")

assert_true(not has_mapping("n", "<leader>rr"), "keymaps must not be installed before setup()")
assert_true(_G.tab_bookmarks ~= nil, "tab_bookmarks compatibility global should exist")
assert_true(_G.follow_terminal_output == nil, "follow should be disabled by default")

vim.g.maplocalleader = ","

ctt.setup({
  prefix = "<leader>",
  prefixes = { "<localleader>" },
  follow_terminals = false,
})

assert_true(has_mapping("n", "<leader>rr"), "SendLineToTerm mapping should be installed")
assert_true(has_mapping("n", ",rr"), "additional prefix mapping should be installed")
assert_true(has_mapping("n", "<leader>Ma"), "bookmark set mapping should be installed")
assert_true(has_mapping("n", "<leader>;ar"), "bookmark terminal mapping should be installed")
assert_true(has_mapping("n", ",;ar"), "bookmark terminal mapping should use additional prefixes")
assert_true(_G.follow_terminal_output == nil, "follow should stay disabled when not requested")

-- Tab-local bookmarks and the statusline compatibility helper.
local buf = vim.api.nvim_create_buf(false, true)
ctt.bookmarks.set("z", buf)
assert_equal(buf, ctt.bookmarks.get("z"), "bookmark lookup should return the buffer")
assert_equal("z", _G.get_marks_for_buffer(buf), "statusline helper should list bookmark keys")

-- Sending goes through nvim_chan_send and targets a terminal in this tab.
vim.api.nvim_cmd({ cmd = "terminal", args = {} }, {})
local terminal_buf = vim.api.nvim_get_current_buf()
assert_equal("terminal", vim.bo[terminal_buf].buftype, "expected a terminal buffer")

local captured = nil
local original_chan_send = vim.api.nvim_chan_send
vim.api.nvim_chan_send = function(_, content)
  captured = content
end

local ok, err = pcall(function()
  ctt.terminal.send_raw("hello\r")
end)
vim.api.nvim_chan_send = original_chan_send
assert_true(ok, err)
assert_equal("hello\r", captured, "send_raw should write to the terminal job")

-- Selections are trimmed to the visual marks.
local source_buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_buf_set_lines(source_buf, 0, -1, false, { "alpha", "bravo", "charlie" })
vim.api.nvim_set_current_buf(source_buf)
vim.fn.setpos("'<", { 0, 1, 2, 0 })
vim.fn.setpos("'>", { 0, 2, 3, 0 })

captured = nil
original_chan_send = vim.api.nvim_chan_send
vim.api.nvim_chan_send = function(_, content)
  captured = content
end
ok, err = pcall(function()
  ctt.terminal.send_selection({ line1 = 1, line2 = 2 }, terminal_buf)
end)
vim.api.nvim_chan_send = original_chan_send
assert_true(ok, err)
assert_equal("lpha\nbra\n", captured, "send_selection should trim to the visual columns")

-- Enabling follow registers the compatibility function and autocmd.
ctt.setup({ follow_terminals = true })
assert_true(type(_G.follow_terminal_output) == "function", "follow global should be defined when enabled")
assert_true(#vim.api.nvim_get_autocmds({ group = "CopyToTerminalFollow", event = "TermEnter" }) == 1,
  "follow should register a TermEnter autocmd")

-- prefix itself may be a list.
ctt.setup({ prefix = { "g" } })
assert_true(has_mapping("n", "grr"), "prefix list should be supported")
assert_true(has_mapping("n", "g;ar"), "bookmark mappings should use a list prefix")

-- Options can turn off keymap groups independently.
vim.keymap.del("n", "g;ar")
ctt.setup({ bookmark_keymaps = false })
assert_true(not has_mapping("n", "g;ar"), "bookmark_keymaps = false should skip bookmark mappings")
assert_true(has_mapping("n", "grr"), "bookmark_keymaps = false should keep normal mappings")

vim.keymap.del("n", "<leader>rr")
ctt.setup({ keymaps = false })
assert_true(not has_mapping("n", "<leader>rr"), "keymaps = false should not install mappings")

print("copy-to-terminal tests passed")
