-- ──────────────────────────────────────────────
--  语法高亮引擎 (nvim-treesitter)
--  角色: 纯"编译器与下载器" — 获取/编译解析器
--  高亮: Neovim 0.12 原生 vim.treesitter 引擎自动驱动
--  前置: brew install tree-sitter (CLI), tar/curl, C 编译器
-- ──────────────────────────────────────────────

-- ── 基础配置 ────────────────────────────────────
--  解析器安装到 Neovim data 目录 (默认)
require('nvim-treesitter').setup({
  install_dir = vim.fn.stdpath('data') .. '/site',
})

-- ── 确保核心语言解析器已安装 ──────────────────
--  install() 内置幂等性: 已安装的解析器跳过
local languages = {
  'lua',
  'python',
  'bash',
  'go',
  'rust',
  'c',
  'cpp',
  'java',
  'sql',
  'xml',
  'json',
}

-- 异步安装 (使用 :wait 促使其在当前会话中完成)
require('nvim-treesitter').install(languages):wait(300000)

-- ── 自动安装: 打开陌生文件类型时自动下载解析器 ──
vim.api.nvim_create_autocmd('FileType', {
  desc = 'nvim-treesitter: 自动安装新文件类型的解析器',
  callback = function(ev)
    local lang = ev.match
    -- 跳过已有解析器的类型
    local ok = pcall(vim.treesitter.language.add, lang)
    if ok then return end

    -- 尝试安装 (异步, 不阻塞)
    local available = require('nvim-treesitter').get_available()
    if vim.tbl_contains(available, lang) then
      require('nvim-treesitter').install({ lang })
    end
  end,
})

-- ═══════════════════════════════════════════════
-- 说明
--   highlight: Neovim 0.12 存在解析器即自动高亮, 无需额外配置
--   indent:   后续按需通过 vim.treesitter 原生 API 开启
--   旧版 Vim 正则高亮默认不使用 (treesitter 优先)
-- ═══════════════════════════════════════════════

-- vim: ts=2 sts=2 sw=2 et
