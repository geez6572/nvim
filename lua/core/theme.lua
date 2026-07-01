-- ──────────────────────────────────────────────
--  主题切换器 — 社区流行主题 + Telescope 选择 + 持久化
--  主题列表: habamax(内置) catppuccin tokyonight gruvbox kanagawa
--  持久化: vim.fn.stdpath('state')/theme.txt (单行 = 主题 name)
-- ──────────────────────────────────────────────

local M = {}

-- ── 主题清单 ───────────────────────────────────
--  builtin: true 表示 Neovim 内置, 无需插件 (无 setup 调用)
--  variant:  传入对应插件 setup() 的默认风格
local themes = {
  { name = 'habamax',    builtin = true },
  { name = 'catppuccin', builtin = false, variant = 'macchiato' },
  { name = 'tokyonight', builtin = false, variant = 'night' },
  { name = 'gruvbox',    builtin = false, variant = 'dark' },
  { name = 'kanagawa',   builtin = false, variant = 'dragon' },
}

-- 持久化文件: 单行写当前主题 name
local state_file = vim.fn.stdpath('state') .. '/theme.txt'
local default_theme = 'habamax'

-- ── 应用主题 (含插件 setup + colorscheme) ──────
--  对非内置主题, 先调对应插件 setup 设置 variant, 再 colorscheme
--  pcall 包裹, 失败回退 habamax
function M.apply_theme(name)
  local entry = vim.tbl_filter(function(t) return t.name == name end, themes)
  entry = entry[1]
  if not entry then
    vim.cmd.colorscheme(default_theme)
    return
  end

  if not entry.builtin then
    -- 各插件 setup 幂等, 可安全重复调用
    if entry.name == 'catppuccin' then
      pcall(require('catppuccin').setup, { flavour = entry.variant })
    elseif entry.name == 'tokyonight' then
      pcall(require('tokyonight').setup, { style = entry.variant })
    elseif entry.name == 'gruvbox' then
      -- gruvbox 用 background 切深浅; contrast 控制 bg0 浓淡 (hard/soft/ "")
      -- entry.variant='dark' 仅作语义占位, 真正深浅由 background 驱动
      vim.o.background = 'dark'
      pcall(require('gruvbox').setup, { contrast = 'hard' })
    elseif entry.name == 'kanagawa' then
      pcall(require('kanagawa').setup, { theme = entry.variant })
    end
  end

  local ok = pcall(vim.cmd.colorscheme, entry.name)
  if not ok then
    vim.cmd.colorscheme(default_theme)
  end
end

-- ── 启动期加载: 读 state 文件应用持久化主题 ──
function M.load()
  local name = default_theme
  local f = io.open(state_file, 'r')
  if f then
    local line = f:read('*l')
    f:close()
    if line and line ~= '' then name = vim.trim(line) end
  end
  M.apply_theme(name)
end

-- ── 写入持久化 ─────────────────────────────────
local function save(name)
  local f = io.open(state_file, 'w')
  if f then
    f:write(name .. '\n')
    f:close()
  end
end

-- ── Telescope 选择器 ───────────────────────────
function M.picker()
  local ok, builtin = pcall(require, 'telescope.builtin')
  if not ok then
    vim.notify('theme.picker 需要 telescope.nvim', vim.log.levels.ERROR)
    return
  end

  local pickers      = require('telescope.pickers')
  local finders      = require('telescope.finders')
  local actions      = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local conf         = require('telescope.config').values

  pickers.new({}, {
    prompt_title = '选择主题',
    finder = finders.new_table {
      results = vim.tbl_map(function(t) return t.name end, themes),
    },
    sorter = conf.generic_sorter({}),
    attach_mappings = function(prompt_bufnr, _)
      actions.select_default:replace(function()
        local selection = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if selection then
          local name = selection[1]
          M.apply_theme(name)
          save(name)
          vim.notify('主题已切换: ' .. name, vim.log.levels.INFO)
        end
      end)
      return true
    end,
  }):find()
end

return M