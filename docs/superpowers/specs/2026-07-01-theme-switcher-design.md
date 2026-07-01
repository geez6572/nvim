# 主题切换器 (Theme Switcher) 设计

日期: 2026-07-01

## 目标

为 nvim 配置增加社区流行主题切换功能: 5 个主题 (含内置 fallback), 通过
Telescope 选择器交互切换, 选择跨重启持久化。

## 范围

- 新增 `lua/core/theme.lua` 模块
- `lua/core/options.lua` 删除硬编码 colorscheme
- `init.lua` 加载顺序调整
- `lua/core/keymaps.lua` 增加快捷键
- `lua/plugins/config.lua` 增 4 个颜色插件
- **不动** `lua/plugins/ui.lua` (状态栏硬编码高亮色兼容问题留后续处理)

## 主题清单

| name        | 来源     | default variant |
|-------------|---------|-----------------|
| habamax     | Neovim 内置 | -           |
| catppuccin  | 插件    | macchiato       |
| tokyonight  | 插件    | night           |
| gruvbox     | 插件    | dark            |
| kanagawa    | 插件    | dragon          |

## 架构

### 新模块 `lua/core/theme.lua`

职责单一: 主题列表 + 持久化加载 + Telescope picker + 切换应用。

#### 数据

```lua
themes = {
  { name = 'habamax',    builtin = true  },
  { name = 'catppuccin', builtin = false, variant = 'macchiato' },
  { name = 'tokyonight', builtin = false, variant = 'night' },
  { name = 'gruvbox',   builtin = false, variant = 'dark' },
  { name = 'kanagawa',  builtin = false, variant = 'dragon' },
}
```

#### 持久化

- 路径: `vim.fn.stdpath('state') .. '/theme.txt'`
- 内容: 单行 = 当前主题 name
- 首次启动无文件 → 默认应用到 habamax, 并写入初始记录

#### 函数 (内部)

- `apply_theme(name)`
  - 非内置主题: colorscheme 调用前置 `vim.g.<plugin>_variant` (或插件对应配置入口)
  - `pcall` 包裹 `vim.cmd.colorscheme(name)`, 失败回退 habamax
- `load()`
  - 读 state 文件; 无则默认 habamax
  - `apply_theme` 记录值
- `picker()`
  - Telescope find_theme 列表: 5 项
  - `<CR>`: `apply_theme` + 写 state

### 改动点

#### `lua/core/options.lua`

删除: `vim.cmd.colorscheme('habamax')` (colorscheme 改由 theme 模块驱动)

#### `init.lua`

`require('core.options')` 之后插入 `require('core.theme')`
(在 keymaps 前加载, 保证启动即应用主题)

#### `lua/core/keymaps.lua`

新增: `<leader>tt` → `require('core.theme').picker()`

#### `lua/plugins/config.lua`

插件 start 列表追加:
- catppuccin (catppuccin/nvim)
- tokyonight (folke/tokyonight.nvim)
- gruvbox (ellisonleao/gruvbox.nvim)
- kanagawa (rebelot/kanagawa.nvim)

无新依赖。

### 不在范围

- 状态栏 (`ui.lua`) 硬编码高亮色兼容 — 切深色主题时状态栏色可能不协调。
  本次不动 ui.lua (surgical changes 原则), 留待后续按需用 `StatusLine` 等
  主题相关高亮组替换硬编码 hex 色。

## 验证标准

1. 启动 nvim → colorscheme = state 记录值 (首启 habamax), 状态栏可见
2. `<leader>tt` → Telescope 弹出 5 项主题列表
3. 选 catppuccin → 即刻变色, `~/.local/state/nvim/theme.txt` 内容变 `catppuccin`
4. 重启 nvim → 仍是 catppuccin