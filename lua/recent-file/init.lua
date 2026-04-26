--- recent-file.nvim
--- quick-switch to recent files
---   <trigger> uses which-key to show files, select with number
---   hold <trigger> + number (1-9) to jump to file n

local M = {}

local defaults = {
  max_files = 9,
  trigger = "<Tab>",
}

local config = {}

local file_cache = {
  files = {},
  dirty = true,
}

local function get_recent_files()
  local current_buffer = vim.api.nvim_buf_get_name(0)
  local cwd = vim.fn.getcwd()
  local max_files = config.max_files
  local results = {}

  -- sort recent buffers by most-recently-used
  local buffers = vim.fn.getbufinfo({ buflisted = 1 })
  table.sort(buffers, function(a, b)
    return a.lastused > b.lastused
  end)
  local seen = {}
  for _, buf in ipairs(buffers) do
    local name = buf.name
    if name ~= ""
      and name ~= current_buffer
      and not seen[name]
      and vim.fn.filereadable(name) == 1
    then
      seen[name] = true
      table.insert(results, name)
      if #results >= max_files then
        return results
      end
    end
  end

  -- populate with recent files
  for _, name in ipairs(vim.v.oldfiles) do
    if not name:match("^/") then
      name = cwd .. "/" .. name
    end
    if name ~= current_buffer
      and not seen[name]
      and vim.fn.filereadable(name) == 1
    then
      seen[name] = true
      table.insert(results, name)
      if #results >= max_files then
        return results
      end
    end
  end

  return results
end

local function cached_get_files()
  if file_cache.dirty then
    file_cache.files = get_recent_files()
    file_cache.dirty = false
  end
  return file_cache.files
end

local function simplify_path(filepath)
  local cwd = vim.fn.getcwd()
  if filepath:sub(1, #cwd + 1) == cwd .. "/" then
    return filepath:sub(#cwd + 2)
  end
  local home = vim.fn.expand("~")
  if filepath:sub(1, #home + 1) == home .. "/" then
    return "~/" .. filepath:sub(#home + 2)
  end
  return filepath
end

local function refresh_which_key_descriptions()
  local ok, wk = pcall(require, "which-key")
  if not ok then return end

  local files = cached_get_files()
  local mappings = {}
  for i = 1, config.max_files do
    if i <= #files then
      table.insert(mappings, {
        config.trigger .. i,
        desc = simplify_path(files[i]),
      })
    else
      table.insert(mappings, {
        config.trigger .. i,
        desc = "(empty)",
        hidden = true,
      })
    end
  end

  wk.add(mappings)
end

--- Jump to the Nth most-recent file.
---@param n integer 1-based index into the recent file list
function M.jump_to_recent(n)
  local files = cached_get_files()
  if n > #files then
    vim.notify("Only " .. #files .. " recent files available", vim.log.levels.WARN)
    return
  end
  vim.cmd.edit(files[n])
end

--- Return the current list of recent files
---@return string[]
function M.get_recent_files()
  return cached_get_files()
end

--- Invalidate the file cache
function M.invalidate()
  file_cache.dirty = true
end

---@param opts? { max_files?: integer, trigger?: string }
function M.setup(opts)
  config = vim.tbl_deep_extend("force", defaults, opts or {})

  local wk = require("which-key")

  -- register the trigger group and 1-N keymaps
  local mappings = { { config.trigger, group = "Jump to Recent Files" } }
  for i = 1, config.max_files do
    local n = i
    table.insert(mappings, {
      config.trigger .. n,
      function() M.jump_to_recent(n) end,
      desc = "recent file " .. n,
    })
  end
  wk.add(mappings)

  -- mark cache dirty on buffer changes; refresh descriptions when dirty:
  --  filtered to normal file buffers to skip floating windows, help, quickfix, etc.
  local group = vim.api.nvim_create_augroup("RecentFileRefresh", { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufDelete" }, {
    group = group,
    callback = function()
      if vim.bo.buftype ~= "" then return end
      file_cache.dirty = true
      vim.defer_fn(function()
        if file_cache.dirty then
          refresh_which_key_descriptions()
        end
      end, 50)
    end,
  })

  refresh_which_key_descriptions()
end

return M
