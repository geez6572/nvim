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
  if m:byte() == 22 then return 'V-BLOCK' end  -- CTRL-V
  local map = {
    n  = 'NORMAL',
    i  = 'INSERT',
    R  = 'REPLACE',
    v  = 'VISUAL',
    V  = 'V-LINE',
    c  = 'COMMAND',
    t  = 'TERMINAL',
    s  = 'SELECT',
    S  = 'S-LINE',
  }
  return map[m] or m:upper()
end

-- ── Git 分支 (来自 gitsigns buffer 变量) ────────
--  gitsigns 在附着 Git 仓库文件时自动设置 b:gitsigns_head
--  非 Git 文件返回空字符串, 状态栏不显示
function _G._git_branch()
  return vim.b.gitsigns_head or ''
end

-- ── 自定义高亮组 ───────────────────────────────
--  StatusLineAccent: 模式徽章 (蓝底白字, 适配多数 dark colorscheme)
vim.api.nvim_set_hl(0, 'StatusLineAccent', {
  fg = '#1a1b26',
  bg = '#7aa2f7',
  bold = true,
})

-- StatusLineGit: Git 分支文字 (低对比, 不抢眼)
vim.api.nvim_set_hl(0, 'StatusLineGit', {
  fg = '#565f89',
  bg = 'NONE',
})

-- ── 状态栏格式串 ────────────────────────────────
--  左: [模式] 文件路径 修改/只读标记
--  右: Git分支  行:列
vim.opt.statusline = table.concat({
  ' %#StatusLineAccent# %{v:lua._G._mode_name()} %*',    -- 模式徽章
  ' %<%f',                                                 -- 文件路径 (左截断)
  ' %m%r',                                                 -- [+]/[RO] 标记
  '%=',                                                    -- ← 左右分割 →
  '%#StatusLineGit#',                                      -- Git 颜色
  ' %{v:lua._G._git_branch()}',                            -- Git 分支
  '%*',                                                    -- 恢复默认高亮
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

-- 命令行高度: 1 (稳定), 激进用户可设为 0 (按 : 时浮动弹出)
vim.opt.cmdheight = 1

-- 浮动窗口默认圆角边框 (LSP 悬停 / 补全文档 / Telescope 等)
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

-- vim: ts=2 sts=2 sw=2 et
