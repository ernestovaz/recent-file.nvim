# recent-file.nvim

Quick-switch to recent files using [which-key.nvim](https://github.com/folke/which-key.nvim) number keys.

Press your trigger key (default `<Tab>`) and a number (1-9) to jump to a recent file, or press the trigger alone and wait for the which-key popup showing file paths.

## Requirements

- Neovim >= 0.9
- [which-key.nvim](https://github.com/folke/which-key.nvim)

## Installation

### lazy.nvim

```lua
{
  "your-username/recent-file.nvim",
  dependencies = { "folke/which-key.nvim" },
  event = "VeryLazy",
  opts = {},
}
```

## Configuration

Default options (pass to `opts` or `require("recent-file").setup()`):

```lua
{
  max_files = 9,       -- number of recent files to track (1-9)
  trigger = "<Tab>",   -- key prefix for the which-key group
}
```
## API

```lua
local rf = require("recent-file")

rf.setup(opts)            -- initialize the plugin
rf.jump_to_recent(n)      -- jump to the Nth recent file
rf.get_recent_files()     -- return the current file list
rf.invalidate()           -- force cache refresh on next access
