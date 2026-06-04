-- ──────────────────────────────────────────────
--  代码补全引擎 (blink.cmp — Rust 核心, 零依赖)
--  源: LSP (智能提示) + Buffer (当前文件词语) + Snippets (代码片段)
--  行为: 输入任意字母即时弹出候选 (show_on_keyword = true)
--  键位: Tab 确认, S-Tab 上一个, Enter 确认
-- ──────────────────────────────────────────────

require('blink.cmp').setup({
  -- ═════════════════════════════════════════════
  -- 键位映射 (super-tab preset + Enter 确认)
  -- ═════════════════════════════════════════════

  keymap = {
    -- super-tab: Tab 确认补全 / 跳 snippet 占位符, S-Tab 上一个候选
    preset = 'super-tab',
    -- 追加: Enter 键也确认补全
    ['<CR>'] = { 'accept', 'fallback' },
  },

  -- ═════════════════════════════════════════════
  -- 补全行为
  -- ═════════════════════════════════════════════

  completion = {
    -- 任意字母/数字/-/_ 即时触发 (默认行为, 显式声明)
    trigger = { show_on_keyword = true },

    -- 自动显示函数签名文档 (延迟 500ms)
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 500,
    },

    -- 菜单外观
    menu = {
      border = 'rounded',
      draw = {
        columns = {
          { 'kind_icon' },            -- 图标 (函数/变量/模块等)
          { 'label', gap = 1 },       -- 候选文字
          { 'kind' },                 -- 来源 (LSP/Buffer/Snippets)
        },
      },
    },
  },

  -- ═════════════════════════════════════════════
  -- 补全数据源 (仅三个, 保持精简)
  -- ═════════════════════════════════════════════

  sources = {
    default = { 'lsp', 'buffer', 'snippets' },
  },

  -- ═════════════════════════════════════════════
  -- 模糊匹配 (Rust fzy 内核, 毫秒级响应)
  -- ═════════════════════════════════════════════

  fuzzy = {
    implementation = 'prefer_rust',   -- 优先使用预编译 Rust 二进制
  },
})

-- vim: ts=2 sts=2 sw=2 et
