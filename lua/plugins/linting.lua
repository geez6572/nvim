-- ──────────────────────────────────────────────
--  静态语法检查层 (nvim-lint)
--  职责: 桥接系统 $PATH 中的 Linter 可执行文件
--  结果: 自动注入 Neovim 原生 vim.diagnostic API
--  所有底层工具通过 brew/pacman 全局安装, Neovim 仅作调度端
-- ──────────────────────────────────────────────

local lint = require('lint')

-- ═══════════════════════════════════════════════
-- 语言 → Linter 映射
-- 键 = 文件类型, 值 = Linter 名称数组
-- ═══════════════════════════════════════════════

lint.linters_by_ft = {

  -- ── Lua ──────────────────────────────────────
  --  macOS: brew install luacheck
  --  Arch:  pacman -S luacheck
  lua = { 'luacheck' },

  -- ── Python ───────────────────────────────────
  --  macOS: brew install ruff
  --  Arch:  pacman -S ruff
  python = { 'ruff' },

  -- ── Shell ────────────────────────────────────
  --  macOS: brew install shellcheck
  --  Arch:  pacman -S shellcheck
  sh   = { 'shellcheck' },
  bash = { 'shellcheck' },
  zsh  = { 'shellcheck' },

  -- ── Go ───────────────────────────────────────
  --  macOS: brew install golangci-lint
  --  Arch:  pacman -S golangci-lint
  go = { 'golangcilint' },

  -- ── Rust ─────────────────────────────────────
  --  rustup component add clippy
  --  注: clippy 已在 rust-analyzer 中通过 check.command 启用,
  --      此处作为 BufWritePost 的额外守卫: 若 LSP 未加载, 仍可独立诊断
  rust = { 'clippy' },
}

-- ═══════════════════════════════════════════════
-- 触发时机 (严格限定, 节省 CPU)
--   BufWritePost  — 保存文件后执行 lint
--   InsertLeave   — 退出插入模式时执行 lint
-- 不在 BufEnter / TextChanged 时触发, 避免频繁开销
-- ═══════════════════════════════════════════════

local lint_au = vim.api.nvim_create_augroup('nvim_lint_user', { clear = true })

-- 保存文件后执行 lint (延迟 200ms 避免与文件写入 IO 竞争)
vim.api.nvim_create_autocmd('BufWritePost', {
  group = lint_au,
  callback = function(ev)
    -- 仅在匹配已配置 linter 的文件类型时触发
    -- nvim-lint 内部会通过 linters_by_ft 判断是否需要执行
    lint.try_lint()
  end,
})

-- 退出插入模式时执行 lint (延迟 200ms, 节流防抖由 nvim-lint 内部处理)
vim.api.nvim_create_autocmd('InsertLeave', {
  group = lint_au,
  callback = function()
    -- 延迟执行, 避免在大型文件中频繁触发
    vim.defer_fn(function()
      lint.try_lint()
    end, 200)
  end,
})

-- vim: ts=2 sts=2 sw=2 et
