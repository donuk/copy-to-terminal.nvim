# copy-to-terminal.nvim

Send lines, selections and common terminal responses to a terminal buffer in the
current tab. Also includes tab-local bookmarks and optional terminal output
following.

No keymaps are installed when the plugin loads. Call `setup()` from your
personal config to install them:

```lua
require("copy-to-terminal").setup({
  prefix = "<leader>",
})
```

## Installation

[packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use {
  "donuk/copy-to-terminal.nvim",
  config = function()
    require("copy-to-terminal").setup({
      prefix = "<leader>",
      follow_terminals = false,
    })
  end,
}
```

For local development:

```lua
use {
  "/path/to/copy-to-terminal",
  config = function()
    require("copy-to-terminal").setup({
      prefix = "<leader>",
    })
  end,
}
```

[lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "donuk/copy-to-terminal.nvim",
  opts = {
    prefix = "<leader>",
    follow_terminals = false,
  },
}
```

`setup()` is optional for the commands below; they configure the plugin with
defaults on first use, but they do not install keymaps.

## Configuration

```lua
require("copy-to-terminal").setup({
  -- One prefix or a list of prefixes. Every mapping gets created for each
  -- prefix, so you can bind the same actions to several leaders.
  prefix = "<leader>",
  prefixes = { "<localleader>" }, -- additional prefixes

  -- Set to false to install no mappings at all.
  keymaps = true,
  -- Set to false to skip only the <leader>;{a-z} bookmark-terminal mappings.
  bookmark_keymaps = true,
  -- Appended to each prefix for bookmark-terminal mappings.
  bookmark_prefix = ";",

  -- Disabled by default. When true, terminals scroll to new output unless the
  -- terminal is focused, and stop following when you enter the terminal.
  follow_terminals = false,
  -- Delay in ms between Ctrl-D and the follow-up repeat in <leader>rA.
  eof_repeat_delay = 1000,

  -- Terminal target highlight groups. Set highlight_target = false to skip
  -- defining them, or override them with highlights = { ... }.
  highlight_target = true,
  highlights = nil,
})
```

With `keymaps = false` you can call the functions directly or create your own
mappings:

```lua
local ctt = require("copy-to-terminal")
vim.keymap.set("n", "<leader>rr", ctt.terminal.send_current_line)
vim.keymap.set("x", "<leader>rr", function()
  ctt.terminal.send_selection()
end)
```

## Commands

```vim
:SendLineToTerm
:'<,'>SendSelectionToTerm
```

## Default keymaps

Installed only by `setup()`. `<leader>` is whatever `prefix` is set to.

| Key | Action |
| --- | --- |
| `<leader>rr` | Send current line (normal) or selection (visual) |
| `<leader>ra` | Send up-arrow + enter (repeat last command) |
| `<leader>r ` | Send a blank line |
| `<leader>r.` | Send `.` + enter |
| `<leader>ry` | Send `yes` + enter |
| `<leader>rd` | Send Ctrl-D (EOF) |
| `<leader>rA` | Send Ctrl-D, wait, then repeat |
| `<leader>rt` | Open a terminal in a new vertical split |
| `<leader>ri` | Jump to the terminal and enter insert mode |
| `<leader>t` | Open a terminal |
| `<leader>k` | Hide the current window |
| `<leader>M{a-z}` | Set a tab-local bookmark |
| `<leader>m{a-z}` | Jump to a tab-local bookmark |
| `<leader>m?` | List tab-local bookmarks |
| `<leader>;{a-z}{r,a,y,.,space,d}` | Send line/selection, repeat, yes, `.`, blank line or EOF to a bookmarked terminal |

Bookmark-terminal mappings also work with uppercase letters (`<leader>;A...`).

The terminal insert-mode mappings `<ins>` and `<esc>` map to `<C-\><C-n>`.

## Modules

- `require("copy-to-terminal.terminal")` — target selection, sending text,
  opening/jumping to terminals.
- `require("copy-to-terminal.bookmarks")` — tab-local bookmarks
  (`set`, `jump`, `list`, `get`). Keeps `_G.tab_bookmarks` and
  `_G.get_marks_for_buffer` for compatibility with personal config.
- `require("copy-to-terminal.follow")` — terminal output following (`follow`,
  `stop`). Inactive unless `follow_terminals = true`.

## Migrating from personal config

The plugin replaces `lua/personal/copy-to-terminal.lua`,
`lua/personal/tab-bookmarks.lua` and (optionally) `lua/personal/follow-terminals.lua`.
Remove the corresponding `require(...)` lines from `lua/personal/init.lua` and
add the packer entry above. `personal/tabs.lua` can keep its own helpers; the
plugin uses `_G.Don.get_bashrc_terminal_cmd` when it exists.
