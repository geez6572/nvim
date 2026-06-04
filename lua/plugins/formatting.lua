-- ──────────────────────────────────────────────
--  代码格式化层 (conform.nvim)
--  职责: 桥接系统 $PATH 中的 Formatter 可执行文件
--  策略: 外部 Formatter 优先 → 无配置时 LSP fallback
--  所有底层工具通过 brew/pacman 全局安装, Neovim 仅作调度端
-- ──────────────────────────────────────────────

local conform = require('conform')

conform.setup({
  -- ═════════════════════════════════════════════
  -- 语言 → Formatter 映射
  -- 键 = 文件类型, 值 = Formatter 名称数组 (按优先级尝试)
  -- ═════════════════════════════════════════════

  formatters_by_ft = {

    -- ── Lua ────────────────────────────────────
    --  macOS: brew install stylua
    --  Arch:  pacman -S stylua
    lua = { 'stylua' },

    -- ── Python ─────────────────────────────────
    --  macOS: brew install ruff
    --  Arch:  pacman -S ruff
    python = { 'ruff_format' },

    -- ── Shell ──────────────────────────────────
    --  macOS: brew install shfmt
    --  Arch:  pacman -S shfmt
    sh   = { 'shfmt' },
    bash = { 'shfmt' },
    zsh  = { 'shfmt' },

    -- ── Go ─────────────────────────────────────
    --  macOS: brew install gofumpt goimports
    --  Arch:  pacman -S gofumpt goimports
    --  链式: gofumpt 先格式化, goimports 再整理 import
    go = { 'gofumpt', 'goimports' },

    -- ── Rust ───────────────────────────────────
    --  rustup component add rustfmt
    rust = { 'rustfmt' },

    -- ── 以下语言无外部 Formatter, 自动 fallback 到 LSP ──
    --  java     → jdtls 格式化 (已足够强大)
    --  c/cpp    → clangd 格式化
    --  json/css → LSP 自带格式化
    --  all      → 最终回退: 若 LSP 也不支持, 静默跳过
  },

  -- ═════════════════════════════════════════════
  -- 自定义 Formatter 定义
  -- ═════════════════════════════════════════════

  formatters = {
  },

  -- ═════════════════════════════════════════════
  -- 行为选项
  -- ═════════════════════════════════════════════

  -- 明确关闭"保存时自动格式化"
  -- 原因: 处理庞大遗留企业代码时, 避免意外触发大面积变更
  -- 手动触发: <leader>cf
  format_on_save = false,

  -- 异步执行 (不阻塞 UI)
  async = true,

  -- 日志级别: 仅记录错误
  log_level = vim.log.levels.ERROR,

  -- 通知方式: 仅在出错时弹窗
  notify_on_error = true,
  notify_no_formatters = false,     -- 无 Formatter 时不弹窗 (静默 LSP fallback)

  -- ═════════════════════════════════════════════
  -- 默认格式化选项
  -- ═════════════════════════════════════════════

  default_format_opts = {
    -- LSP 作为后备: 若当前文件类型无外部 Formatter, 使用 LSP
    -- 这对 jdtls (Java) 和 clangd (C/C++) 至关重要
    lsp_format = 'fallback',

    -- 超时 (ms)
    timeout_ms = 5000,
  },
})

-- vim: ts=2 sts=2 sw=2 et
