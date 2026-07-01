-- ──────────────────────────────────────────────
--  nvim-cus 全局入口 (Neovim 0.12+ 原生配置)
--  职责: 从自身路径推导配置根目录, 加载核心模块
-- ──────────────────────────────────────────────

-- 从 init.lua 自身路径推导配置根目录, 兼容 -u 及 NVIM_APPNAME 两种启动方式
local init_source = debug.getinfo(1, 'S').source
local init_file   = init_source:match '^@?(.*)'
local config_dir  = vim.fn.fnamemodify(vim.fn.resolve(init_file), ':p:h')

-- 供子模块使用, 避免依赖 stdpath('config') (使用 -u 启动时 stdpath 返回默认路径)
_G._nvim_cus_config_dir = config_dir

-- Lua 模块搜索路径
package.path = config_dir .. '/lua/?.lua;'
  .. config_dir .. '/lua/?/init.lua;'
  .. package.path

-- RuntimePath: 确保 ftplugin / autoload / plugin 等目录也在搜索范围内
vim.opt.rtp:prepend(config_dir)

-- 核心模块按依赖顺序加载
require 'core.options'
-- 主题 (持久化加载, 支持 Telescope 切换)
require('core.theme').load()
require 'core.keymaps'

-- 插件管理: 检测 + 拉取缺失插件
require('plugins.config').setup()

-- Treesitter 语法高亮 (Neovim 0.12 原生驱动)
require 'plugins.treesitter'

-- LSP 客户端 (vim.lsp.config — 纯原生 API)
require 'plugins.lsp'

-- 补全引擎 (blink.cmp — LSP + Buffer + Snippets, 随打随出)
require 'plugins.completion'

-- UI 体验层 (状态栏, 文件管理, Git 行槽标记)
require 'plugins.ui'

-- 格式化层 (conform.nvim — 外部 Formatter 优先, LSP fallback)
require 'plugins.formatting'

-- 静态检查层 (nvim-lint — 外部 Linter, 结果注入 vim.diagnostic)
require 'plugins.linting'
