-- Sending text to a terminal buffer in the current tab.
local M = {}

local bookmarks = require("copy-to-terminal.bookmarks")

local config = {}

local function warn(message)
  vim.notify("[copy-to-terminal] " .. message, vim.log.levels.WARN)
end

function M.setup(opts)
  config = opts

  if config.highlight_target ~= false then
    local highlights = vim.tbl_deep_extend("force", {
      TerminalTarget = { bg = "#003200", fg = "#ffaaff" },
      TerminalTargetCursorLine = { bg = "#004400" },
    }, config.highlights or {})
    for name, value in pairs(highlights) do
      vim.api.nvim_set_hl(0, name, value)
    end
  end
end

local function get_first_terminal_buf_in_tab(tabpage)
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tabpage or 0)) do
    local bufnr = vim.api.nvim_win_get_buf(win)
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].buftype == "terminal" then
      return bufnr
    end
  end
  return nil
end

--- The bookmarked terminal 'a', or the first terminal visible in this tab.
function M.get_terminal_target()
  local bufnr = bookmarks.get("a")
  if bufnr and vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].buftype == "terminal" then
    return bufnr
  end
  return get_first_terminal_buf_in_tab()
end

--- A terminal bookmarked with `key`, falling back to the default target.
function M.get_terminal_target_for_bookmark(key)
  local bufnr = bookmarks.get(key)
  if bufnr and vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].buftype == "terminal" then
    return bufnr
  end
  return M.get_terminal_target()
end

function M.send_raw(content, term_bufnr_override)
  local term_bufnr = term_bufnr_override or M.get_terminal_target()
  if not term_bufnr then
    warn("No terminal buffer found")
    return
  end
  if not vim.api.nvim_buf_is_valid(term_bufnr) then
    warn("Invalid terminal buffer")
    return
  end

  local ok, job_id = pcall(vim.api.nvim_buf_get_var, term_bufnr, "terminal_job_id")
  if not ok or not job_id then
    warn("No terminal job id for buffer " .. term_bufnr)
    return
  end

  vim.api.nvim_chan_send(job_id, content)

  if type(_G.follow_terminal_output) == "function" then
    _G.follow_terminal_output(term_bufnr)
  end
end

function M.send_lines(lines, term_bufnr_override)
  if #lines == 0 then
    return
  end
  M.send_raw(table.concat(lines, "\n") .. "\n", term_bufnr_override)
end

function M.send_current_line(term_bufnr_override)
  M.send_lines({ vim.api.nvim_get_current_line() }, term_bufnr_override)
end

--- Send a range. `range` is the table passed to a user command, or nil.
function M.send_selection(range, term_bufnr_override)
  local start_line = range and range.line1 or vim.fn.line("'<")
  local end_line = range and range.line2 or vim.fn.line("'>")

  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
  if #lines == 0 then
    return
  end

  -- Trim to the visual selection when the '<,'> marks match this range.
  local _, mark_start_line, start_col = unpack(vim.fn.getpos("'<"))
  local _, mark_end_line, end_col = unpack(vim.fn.getpos("'>"))
  if mark_start_line == start_line and mark_end_line == end_line then
    lines[1] = string.sub(lines[1], start_col)
    lines[#lines] = string.sub(lines[#lines], 1, end_col)
  end

  M.send_lines(lines, term_bufnr_override)
end

function M.send_repeat(term_bufnr_override)
  M.send_raw("\x1b[A\r", term_bufnr_override)
end

function M.send_blank_line(term_bufnr_override)
  M.send_raw("\r", term_bufnr_override)
end

function M.send_full_stop(term_bufnr_override)
  M.send_raw(".\r", term_bufnr_override)
end

function M.send_yes(term_bufnr_override)
  M.send_raw("yes\r", term_bufnr_override)
end

function M.send_eof(term_bufnr_override)
  M.send_raw(string.char(4), term_bufnr_override)
end

function M.send_eof_then_repeat(term_bufnr_override)
  M.send_eof(term_bufnr_override)
  vim.defer_fn(function()
    M.send_repeat(term_bufnr_override)
  end, config.eof_repeat_delay or 1000)
end

function M.send_to_bookmark(key, str)
  M.send_raw(str, M.get_terminal_target_for_bookmark(key))
end

function M.send_line_to_bookmark(key)
  M.send_current_line(M.get_terminal_target_for_bookmark(key))
end

function M.send_selection_to_bookmark(key)
  M.send_selection(nil, M.get_terminal_target_for_bookmark(key))
end

function M.open_terminal()
  vim.cmd("terminal")
end

function M.hide()
  vim.cmd("hide")
end

function M.open_bashrc_terminal()
  if _G.Don and type(_G.Don.get_bashrc_terminal_cmd) == "function" then
    local ok, cmd = pcall(_G.Don.get_bashrc_terminal_cmd)
    if ok and cmd then
      vim.cmd(cmd)
      return
    end
  end
  vim.cmd("vsplit | wincmd r | terminal")
end

function M.goto_terminal()
  local target_buf = M.get_terminal_target()
  if not target_buf then
    return
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_buf(win) == target_buf then
      vim.api.nvim_set_current_win(win)
      vim.cmd("startinsert")
      return
    end
  end
end

function M.clear_terminal_highlight()
  if vim.t.highlighted_win and vim.api.nvim_win_is_valid(vim.t.highlighted_win) then
    vim.wo[vim.t.highlighted_win].winhl = ""
  end
end

function M.highlight_terminal_window()
  M.clear_terminal_highlight()
  local win = vim.api.nvim_get_current_win()
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  vim.t.highlighted_win = win
  vim.wo[win].winhl = "Normal:TerminalTarget,CursorLine:TerminalTargetCursorLine"
end

function M.apply_keymaps(prefixes)
  if type(prefixes) == "string" then
    prefixes = { prefixes }
  end
  prefixes = prefixes or { "<leader>" }

  vim.keymap.set("t", "<ins>", "<c-\\><C-n>")
  vim.keymap.set("t", "<esc>", "<c-\\><C-n>")

  for _, prefix in ipairs(prefixes) do
    vim.keymap.set("t", prefix .. "<Esc>", "<Esc>", { noremap = true, silent = true })

    vim.keymap.set("n", prefix .. "ra", M.send_repeat, { desc = "Send repeat to terminal" })
    vim.keymap.set("n", prefix .. "r ", M.send_blank_line, { desc = "Send blank line to terminal" })
    vim.keymap.set("n", prefix .. "r.", M.send_full_stop, { desc = "Send a full stop line to terminal" })
    vim.keymap.set("n", prefix .. "ry", M.send_yes, { desc = "Send 'yes' to terminal" })
    vim.keymap.set("n", prefix .. "rr", ":SendLineToTerm<CR>", { desc = "Send current line to terminal" })
    vim.keymap.set("v", prefix .. "rr", ":SendSelectionToTerm<CR>", { desc = "Send selection to terminal" })
    vim.keymap.set("n", prefix .. "rd", M.send_eof, { desc = "Send EOF (Ctrl-D) to terminal" })
    vim.keymap.set("n", prefix .. "rA", M.send_eof_then_repeat, { desc = "Send EOF then repeat to terminal" })
    vim.keymap.set("n", prefix .. "rt", M.open_bashrc_terminal, { desc = "Open terminal in a new split" })
    vim.keymap.set({ "n", "i", "v", "t", "x", "c", "s" }, prefix .. "ri", M.goto_terminal)

    vim.keymap.set({ "n", "i", "v" }, prefix .. "t", M.open_terminal, { desc = "Open terminal" })
    vim.keymap.set({ "n", "i", "v" }, prefix .. "k", M.hide, { desc = "Hide current window" })
    vim.keymap.set("t", prefix .. "k", "<ESC>:hide\r", { desc = "Hide current window" })

    if config.bookmark_keymaps ~= false then
      local bookmark_prefix = prefix .. (config.bookmark_prefix or ";")
      for byte = string.byte("a"), string.byte("z") do
        local char = string.char(byte)
        for _, key in ipairs({ char, string.upper(char) }) do
          vim.keymap.set("n", bookmark_prefix .. key .. "r", function()
            M.send_line_to_bookmark(key)
          end, { desc = "Send current line to bookmarked terminal '" .. key .. "'" })
          vim.keymap.set("v", bookmark_prefix .. key .. "r", function()
            M.send_selection_to_bookmark(key)
          end, { desc = "Send selection to bookmarked terminal '" .. key .. "'" })
          vim.keymap.set({ "n", "v" }, bookmark_prefix .. key .. "a", function()
            M.send_to_bookmark(key, "\x1b[A\r")
          end, { desc = "Send repeat to bookmarked terminal '" .. key .. "'" })
          vim.keymap.set({ "n", "v" }, bookmark_prefix .. key .. "y", function()
            M.send_to_bookmark(key, "yes\r")
          end, { desc = "Send 'yes' to bookmarked terminal '" .. key .. "'" })
          vim.keymap.set({ "n", "v" }, bookmark_prefix .. key .. ".", function()
            M.send_to_bookmark(key, ".\r")
          end, { desc = "Send full stop to bookmarked terminal '" .. key .. "'" })
          vim.keymap.set({ "n", "v" }, bookmark_prefix .. key .. " ", function()
            M.send_to_bookmark(key, "\r")
          end, { desc = "Send blank line to bookmarked terminal '" .. key .. "'" })
          vim.keymap.set({ "n", "v" }, bookmark_prefix .. key .. "d", function()
            M.send_to_bookmark(key, string.char(4))
          end, { desc = "Send EOF to bookmarked terminal '" .. key .. "'" })
        end
      end
    end
  end
end

return M
