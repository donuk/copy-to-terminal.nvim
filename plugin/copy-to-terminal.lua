if vim.g.loaded_copy_to_terminal then
  return
end
vim.g.loaded_copy_to_terminal = true

local function ensure_configured()
  require("copy-to-terminal").ensure_configured()
end

vim.api.nvim_create_user_command("SendLineToTerm", function()
  ensure_configured()
  require("copy-to-terminal.terminal").send_current_line()
end, { desc = "Send the current line to the terminal" })

vim.api.nvim_create_user_command("SendSelectionToTerm", function(opts)
  ensure_configured()
  require("copy-to-terminal.terminal").send_selection(opts)
end, { range = true, desc = "Send the selected range to the terminal" })
