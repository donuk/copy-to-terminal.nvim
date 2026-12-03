-- Tab-local buffer bookmarks, shared with the terminal sender.
local M = {}

-- Kept as a global for compatibility with existing personal config.
_G.tab_bookmarks = _G.tab_bookmarks or {}

local function bookmarks_for(tabpage)
  local tabnr = tabpage or vim.api.nvim_get_current_tabpage()
  _G.tab_bookmarks[tabnr] = _G.tab_bookmarks[tabnr] or {}
  return _G.tab_bookmarks[tabnr]
end

local function print_bookmarks_table()
  local tbookmarks = bookmarks_for()
  local any = false
  print("Current bookmarks in this tab:")
  for k, v in pairs(tbookmarks) do
    any = true
    print("  [" .. tostring(k) .. "] -> buf " .. tostring(v) .. " (" .. vim.api.nvim_buf_get_name(v) .. ")")
  end
  if not any then
    print("  (none)")
  end
end

function M.setup()
  local augroup = vim.api.nvim_create_augroup("CopyToTerminalBookmarks", { clear = true })

  vim.api.nvim_create_autocmd("TabNewEntered", {
    group = augroup,
    callback = function()
      bookmarks_for()
    end,
  })

  -- Used by the statusline in personal/tabs.lua.
  function _G.get_marks_for_buffer(bufnr)
    local keys = {}
    for key, buf in pairs(bookmarks_for()) do
      if buf == bufnr then
        table.insert(keys, key)
      end
    end
    table.sort(keys)
    if #keys > 0 then
      return table.concat(keys, ",")
    end
    return ""
  end
end

--- Return the buffer bookmarked with `key` in this tab (or `tabpage`).
function M.get(key, tabpage)
  return bookmarks_for(tabpage)[key]
end

--- Bookmark `bufnr` (defaults to the current buffer) with `key`.
function M.set(key, bufnr)
  local buf = bufnr or vim.api.nvim_get_current_buf()
  bookmarks_for()[key] = buf
  print("Bookmark [" .. key .. "] set for buffer: " .. vim.api.nvim_buf_get_name(buf))
end

--- Jump to the buffer bookmarked with `key`, setting the bookmark if absent.
function M.jump(key)
  local bufnr = bookmarks_for()[key]
  if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
    local cur_buf = vim.api.nvim_get_current_buf()
    bookmarks_for()[key] = cur_buf
    print("Bookmark [" .. key .. "] was not set. Now set to current buffer: " .. vim.api.nvim_buf_get_name(cur_buf))
    return
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_buf(win) == bufnr then
      vim.api.nvim_set_current_win(win)
      return
    end
  end

  vim.api.nvim_win_set_buf(vim.api.nvim_get_current_win(), bufnr)
end

function M.list()
  print_bookmarks_table()
end

function M.apply_keymaps(prefixes)
  if type(prefixes) == "string" then
    prefixes = { prefixes }
  end
  prefixes = prefixes or { "<leader>" }

  for _, prefix in ipairs(prefixes) do
    for byte = string.byte("a"), string.byte("z") do
      local char = string.char(byte)
      vim.keymap.set("n", prefix .. "M" .. char, function()
        M.set(char)
      end, { desc = "Set bookmark " .. char })
      vim.keymap.set("n", prefix .. "m" .. char, function()
        M.jump(char)
      end, { desc = "Jump to bookmark " .. char })
    end
    vim.keymap.set("n", prefix .. "m?", M.list, { desc = "List bookmarks in this tab" })
  end
end

return M
