-- Optional auto-following of terminal output. Disabled unless enabled in setup().
local M = {}

local timers = {}

local function stop(bufnr)
  local timer = timers[bufnr]
  if timer then
    timer:stop()
    timer:close()
    timers[bufnr] = nil
  end
end

--- Scroll all windows showing `bufnr` when the terminal gains output.
function M.follow(bufnr)
  if timers[bufnr] then
    return
  end
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= "terminal" then
    return
  end

  local uv = vim.uv or vim.loop
  local timer = uv.new_timer()
  timers[bufnr] = timer

  local last_line = vim.api.nvim_buf_line_count(bufnr)

  timer:start(100, 100, vim.schedule_wrap(function()
    if not vim.api.nvim_buf_is_valid(bufnr) then
      stop(bufnr)
      return
    end

    local current_line = vim.api.nvim_buf_line_count(bufnr)
    if current_line ~= last_line then
      last_line = current_line

      -- Do not fight the user when the terminal is focused.
      if vim.api.nvim_get_current_buf() ~= bufnr then
        for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
          vim.api.nvim_win_set_cursor(win, { current_line, 0 })
        end
      end
    end
  end))
end

function M.stop(bufnr)
  stop(bufnr)
end

function M.setup(opts)
  local augroup = vim.api.nvim_create_augroup("CopyToTerminalFollow", { clear = true })

  if not opts.follow_terminals then
    for bufnr in pairs(timers) do
      stop(bufnr)
    end
    _G.follow_terminal_output = nil
    return
  end

  -- Kept as a global for compatibility with existing personal config.
  function _G.follow_terminal_output(bufnr)
    M.follow(bufnr)
  end

  vim.api.nvim_create_autocmd("TermEnter", {
    group = augroup,
    callback = function(args)
      stop(args.buf)
    end,
  })

  vim.api.nvim_create_autocmd({ "TermClose", "BufWipeout" }, {
    group = augroup,
    callback = function(args)
      stop(args.buf)
    end,
  })
end

return M
