-- ──────────────────────────────────────────────
--  UI 体验层 — 极简、高性能、纯原生
--  状态栏: vim.opt.statusline (零插件手写)
--  文件管理: oil.nvim (编辑文件系统如缓冲)
--  Git 标记: gitsigns.nvim (异步行槽 + Hunk 操作)
-- ──────────────────────────────────────────────

-- ═══════════════════════════════════════════════
-- 原生状态栏 — 模式 + 文件名 + Git 分支 + 光标
-- ═══════════════════════════════════════════════

-- ── 模式名映射 (vim.fn.mode() → 可读标签) ─────
--  视觉块模式返回 \22 (CTRL-V), 单独处理
function _G._mode_name()
  local m = vim.fn.mode()
  if m:byte() == 22 then return '-- V-BLOCK --' end  -- CTRL-V
  local map = {
    n  = '',            -- 普通模式不显示
    i  = '-- INSERT --',
    R  = '-- REPLACE --',
    v  = '-- VISUAL --',
    V  = '-- V-LINE --',
    c  = '-- COMMAND --',
    t  = '-- TERMINAL --',
    s  = '-- SELECT --',
    S  = '-- S-LINE --',
  }
  return map[m] or ('-- ' .. m:upper() .. ' --')
end

-- ── Git 分支 (来自 gitsigns buffer 变量) ────────
--  gitsigns 在附着 Git 仓库文件时自动设置 b:gitsigns_head
--  非 Git 文件返回空字符串, 状态栏不显示
function _G._git_branch()
  return vim.b.gitsigns_head or ''
end

-- ── 状态栏融入背景 ─────────────────────────────
--  除文字外无任何颜色块: StatusLine 链接到 Normal, 背景继承编辑区背景
--  主题每次 :colorscheme 都会重设 StatusLine, 故用 ColorScheme autocmd
--  在主题加载之后重新建立 link, 保证任何主题下状态栏始终跟背景融为一体
vim.api.nvim_create_augroup('StatusLineBlend', { clear = true })
vim.api.nvim_create_autocmd('ColorScheme', {
  group = 'StatusLineBlend',
  callback = function()
    vim.api.nvim_set_hl(0, 'StatusLine', { link = 'Normal' })
  end,
})
-- 首次设一次 (启动时若尚未触发 ColorScheme)
vim.api.nvim_set_hl(0, 'StatusLine', { link = 'Normal' })

-- ── 状态栏格式串 ────────────────────────────────
--  左: [模式] 文件路径 修改/只读标记
--  右: Git分支  行:列
--  全程使用默认前景色, 不引入任何自定义色块
vim.opt.statusline = table.concat({
  ' %{v:lua._G._mode_name()}',                             -- 模式徽章 (普通模式为空)
  '%=',                                                    -- ← 左右分割 →
  ' %<%f',                                                 -- 文件路径 (左截断)
  ' %m%r',                                                 -- [+]/[RO] 标记
  '  %{v:lua._G._git_branch()}',                           -- Git 分支
  ' %l:%c ',                                               -- 行:列
})

-- 始终显示状态栏 (单窗口时也显示)
vim.opt.laststatus = 2

-- ═══════════════════════════════════════════════
-- Oil.nvim — 编辑文件系统如缓冲区
-- ═══════════════════════════════════════════════

require('oil').setup({
  -- 接管 netrw 目录浏览 (打开目录时进入 Oil)
  default_file_explorer = true,
  -- 删除文件时移入回收站 (macOS: ~/.Trash, Linux: freedesktop trash)
  delete_to_trash = true,
  -- 跳过简单操作的确认提示 (新建/排序等)
  skip_confirm_for_simple_edits = true,
  -- 视图选项
  view_options = {
    show_hidden = true,        -- 显示隐藏文件 (Ctrl+. 切换)
    natural_order = true,      -- 自然排序 (file10.txt 排在 file2.txt 之后)
  },
})

-- ═══════════════════════════════════════════════
-- Gitsigns.nvim — 异步 Git 行槽标记
-- ═══════════════════════════════════════════════

require('gitsigns').setup({
  signs = {
    add          = { text = '┃' },
    change       = { text = '┃' },
    delete       = { text = '_' },
    topdelete    = { text = '‾' },
    changedelete = { text = '~' },
    untracked    = { text = '┆' },
  },
  -- 已暂存的 Hunk 使用不同颜色 (绿色/橙色底色区分)
  signs_staged_enable = true,
  -- 实时更新 (非 debounced)
  watch_gitdir = { interval = 1000 },
  -- 缓冲区内诊断 (行号列显示 Git blame 虚拟文本, 不影响编辑)
  current_line_blame = false,     -- 按需通过 :Gitsigns blame_line 查看
  current_line_blame_opts = { delay = 1000 },
  -- on_attach 省略 — 所有键位已在 lua/core/keymaps.lua 中定义
})

-- ═══════════════════════════════════════════════
-- UI 打磨 — 边框, 分割线, 命令行
-- ═══════════════════════════════════════════════

-- noice.nvim 接管命令行与消息: `:` 命令变为屏幕顶部居中浮动框 (参考 LazyVim)
-- 搜索浮窗置于底部, 长消息走 split 不挤占状态行
-- 配合 cmdheight=0, 使 statusline 真正贴到屏幕最底部
require('noice').setup({
  lsp = {
    override = {
      ['vim.lsp.util.convert_input_to_markdown_lines'] = true,
      ['vim.lsp.util.stylize_markdown'] = true,
    },
  },
  presets = {
    bottom_search       = false,  -- / 搜索浮窗跟 `:` 一样置于顶部居中
    command_palette     = true,   -- : 命令变为顶部居中命令面板
    long_message_to_split = true, -- 超长消息走 split 不挤占状态栏
    inc_rename          = false,  -- 未用 inc-rename 插件
  },
})

-- 命令行高度归零: 原生命令行让位给 noice 浮窗, 状态栏贴到最底部
vim.opt.cmdheight = 0

-- 浮动窗口默认圆角边框 (LSP 悬停 / 补全文档 / Telescope 等)
-- 注: noice 自行管理其浮窗边框, 此项不影响 noice
vim.opt.winborder = 'rounded'

-- 窗口分割线: 高对比粗线
vim.api.nvim_set_hl(0, 'WinSeparator', {
  fg = '#555555',
  bg = 'NONE',
  bold = true,
})

-- Fillchars: 用粗体 Unicode 字符替代默认虚线, 分割更清晰
vim.opt.fillchars = {
  horiz = '━',
  horizup = '┻',
  horizdown = '┳',
  vert = '┃',
  vertleft = '┫',
  vertright = '┣',
  verthoriz = '╋',
}

-- ═══════════════════════════════════════════════
-- which-key.nvim — 按下中间键 (如 <Leader>) 后弹出后续键位提示
-- 自动读取各处 vim.keymap.set 的 desc 字段, 无需手动逐项注册
-- preset=modern: 浮窗居中极简布局; 顺带接管 marks/registers/拼写
-- ═══════════════════════════════════════════════
require('which-key').setup({
  preset = 'modern',
})

-- vim: ts=2 sts=2 sw=2 et
