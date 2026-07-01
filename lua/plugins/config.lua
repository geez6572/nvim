-- ──────────────────────────────────────────────
--  原生插件管理调度中心 (vim.pack + git clone)
--  无外部依赖, 透传 Neovim 内建 pack 机制
-- ──────────────────────────────────────────────

local M = {}

M.pack_dir = _G._nvim_cus_config_dir .. '/pack/plugins'

-- 插件定义 (仅需 name + url, 可选 requires)
M.plugins = {
  start = {
    {
      name = 'plenary.nvim',
      url  = 'https://github.com/nvim-lua/plenary.nvim',
    },
    {
      name     = 'telescope.nvim',
      url      = 'https://github.com/nvim-telescope/telescope.nvim',
      requires = { 'plenary.nvim' },
    },
    {
      name = 'oil.nvim',
      url  = 'https://github.com/stevearc/oil.nvim',
    },
    {
      name = 'gitsigns.nvim',
      url  = 'https://github.com/lewis6991/gitsigns.nvim',
    },
    {
      name = 'conform.nvim',
      url  = 'https://github.com/stevearc/conform.nvim',
    },
    {
      name = 'nvim-lint',
      url  = 'https://github.com/mfussenegger/nvim-lint',
    },
    {
      name     = 'blink.cmp',
      url      = 'https://github.com/saghen/blink.cmp',
      requires = { 'blink.lib' },
    },
    {
      name = 'blink.lib',
      url  = 'https://github.com/saghen/blink.lib',
    },
    -- noice.nvim 依赖: 浮动命令行 + 消息重定向 (参考 LazyVim)
    {
      name = 'nui.nvim',
      url  = 'https://github.com/MunifTanjim/nui.nvim',
    },
    {
      name     = 'noice.nvim',
      url      = 'https://github.com/folke/noice.nvim',
      requires = { 'nui.nvim' },
    },
    -- which-key.nvim: 按下中间键 (如 <Leader>) 后弹出后续键位/描述提示
    -- 自动读取 vim.keymap.set 的 desc 字段, 无需额外注册
    {
      name = 'which-key.nvim',
      url  = 'https://github.com/folke/which-key.nvim',
    },
    {
      name = 'nvim-treesitter',
      url  = 'https://github.com/nvim-treesitter/nvim-treesitter',
    },
    -- 主题插件 (colorscheme): 4 个社区流行主题
    {
      name = 'catppuccin',
      url  = 'https://github.com/catppuccin/nvim',
    },
    {
      name = 'tokyonight.nvim',
      url  = 'https://github.com/folke/tokyonight.nvim',
    },
    {
      name = 'gruvbox.nvim',
      url  = 'https://github.com/ellisonleao/gruvbox.nvim',
    },
    {
      name = 'kanagawa.nvim',
      url  = 'https://github.com/rebelot/kanagawa.nvim',
    },
  },
  opt = {},
}

-- 在插件列表中查找特定名称的插件
local function find_plugin(name)
  for group, plugins in pairs(M.plugins) do
    for _, p in ipairs(plugins) do
      if p.name == name then
        return p, group
      end
    end
  end
end

-- 克隆单个插件 (含依赖递归)
function M.clone(plugin, group)
  local dest = M.pack_dir .. '/' .. group .. '/' .. plugin.name

  if vim.fn.isdirectory(dest) == 1 then
    return false
  end

  -- 先解决依赖
  if plugin.requires then
    for _, req_name in ipairs(plugin.requires) do
      local dep, dep_group = find_plugin(req_name)
      if dep then
        M.clone(dep, dep_group)
      end
    end
  end

  vim.fn.mkdir(M.pack_dir .. '/' .. group, 'p')
  vim.notify('nvim-cus: cloning ' .. plugin.name .. ' …', vim.log.levels.INFO)
  local output = vim.fn.system { 'git', 'clone', '--depth=1', '--filter=blob:none', plugin.url, dest }
  if vim.v.shell_error ~= 0 then
    vim.notify('nvim-cus: clone failed for ' .. plugin.name .. '\n' .. output, vim.log.levels.ERROR)
    return false
  end

  -- 手动挂载到 rtp, 使当前 Session 即可用 (下次启动由 packpath 自动加载)
  vim.opt.rtp:prepend(dest)
  return true
end

-- 入口: 检测并拉取所有缺失插件
function M.setup()
  vim.fn.mkdir(M.pack_dir .. '/start', 'p')
  vim.fn.mkdir(M.pack_dir .. '/opt', 'p')

  local cloned = 0
  for group, plugins in pairs(M.plugins) do
    for _, plugin in ipairs(plugins) do
      if M.clone(plugin, group) then
        cloned = cloned + 1
      end
    end
  end

  if cloned > 0 then
    vim.notify('nvim-cus: ' .. cloned .. ' plugin(s) cloned. Restart Neovim for clean packpath load.', vim.log.levels.WARN)
  end
end

return M
