-- ================================================================================================
-- TITLE : treesitter helpers
-- ABOUT : keep installed parsers in sync with nvim-treesitter's pinned revisions
-- ================================================================================================

local M = {}

--- Split installed parsers into those with revision metadata and legacy ones
--- without it. nvim-treesitter.update() asserts when a parser has no parser-info
--- revision file (installs made before that metadata was tracked), so only the
--- former can be passed to update(); the rest are force-reinstalled instead.
---@param langs? string[]
---@return string[] update, string[] legacy
local function classify(langs)
  local ts = require 'nvim-treesitter'
  local info_dir = require('nvim-treesitter.config').get_install_dir 'parser-info'
  local installed = ts.get_installed 'parsers'
  local update, legacy = {}, {}
  for _, lang in ipairs(langs or installed) do
    if vim.tbl_contains(installed, lang) then
      if vim.uv.fs_stat(vim.fs.joinpath(info_dir, lang .. '.revision')) then
        update[#update + 1] = lang
      else
        legacy[#legacy + 1] = lang
      end
    end
  end
  return update, legacy
end

--- Rebuild parsers whose pinned grammar revision changed with the plugin, and
--- force-reinstall legacy parsers that lack revision metadata.
--- Pass wait=true to block until every task has finished (build/headless use).
---@param langs? string[] defaults to every installed parser
---@param wait? boolean
function M.sync(langs, wait)
  local ts = require 'nvim-treesitter'
  local update, legacy = classify(langs)
  local tasks = {}
  if #update > 0 then
    tasks[#tasks + 1] = ts.update(update, { summary = true })
  end
  if #legacy > 0 then
    tasks[#tasks + 1] = ts.install(legacy, { force = true, summary = true })
  end
  if wait then
    for _, task in ipairs(tasks) do
      task:wait()
    end
  end
  return tasks
end

return M
