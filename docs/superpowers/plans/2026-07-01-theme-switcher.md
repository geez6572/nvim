# 主题切换器 (Theme Switcher) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为 nvim 增加社区流行主题切换: 4 个插件主题 (catppuccin/tokyonight/gruvbox/kanagawa) + 内置 habamax fallback, Telescope 选择器交互, 选择跨重启持久化。

**Architecture:** 新增 `lua/core/theme.lua` 单模块负责主题列表/持久化 apply/picker。`options.lua` 移除硬编码 colorscheme 交由 theme 模块驱动。`init.lua` 在 options 后加载 theme。`keymaps.lua` 加 `<leader>tt` 快捷键。`config.lua` 加 4 个颜色插件克隆。

**Tech Stack:** Neovim 0.12 原生 API (`vim.cmd.colorscheme`, `vim.fn.stdpath('state')`), Telescope (`telescope.pickers`/`finders`/`actions`/`themes`), 4 个 colorscheme 插件。

## Global Constraints

- 全程严禁 Vimscript (除 `vim.cmd.colorscheme('name')` 因 Neovim 原生 colorscheme 命令无 Lua 等价, 允许此一处)
- 用 `vim.keymap.set`、`vim.api.nvim_create_autocmd`、`vim.opt`/`vim.g` 等现代 Lua API
- 注释使用中文, 代码风格与现有模块对齐 (2 空格缩进, ts=2)
- 持久化路径: `vim.fn.stdpath('state') .. '/theme.txt'` (单行 = 主题 name)
- 默认主题 (首启无 state): habamax
- 不动 `lua/plugins/ui.lua` (状态栏硬编码高亮兼容留后续)

---

### Task 1: 插件列表加入 4 个颜色插件

**Files:**
- Modify: `lua/plugins/config.lua` (M.plugins.start 列表末尾, 在 nvim-treesitter 之前或之后)

**Interfaces:**
- Produces: `pack/plugins/start/{catppuccin,tokyonight,gruvbox,kanagawa}` 四个插件目录 (克隆后即用)

- [ ] **Step 1: 在 config.lua 的 start 列表加入颜色插件**

在 `M.plugins.start` 列表中, `nvim-treesitter` 条目之后追加 4 个条目:

```lua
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
```

说明: 插件目录名沿用仓库名 (如 `tokyonight.nvim`), 这与现有条目风格一致 (plenary.nvim/telescope.nvim 等带 .nvim 后缀)。colorscheme 名在 theme 模块里分别用 `catppuccin`/`tokyonight`/`gruvbox`/`kanagawa` (不带后缀, 见 Task 3 验证)。

- [ ] **Step 2: 启动 nvim 触发克隆**

Run: `nvim --headless "+qa" 2>&1 | tail -10`
Expected: 输出 `nvim-cus: cloning catppuccin …` 等 4 行克隆消息, 末行 `4 plugin(s) cloned` (或 `0 ...` 若已克隆)。

- [ ] **Step 3: 验证插件目录非空**

Run:
```bash
for d in catppuccin tokyonight.nvim gruvbox.nvim kanagawa.nvim; do
  n=$(ls -A /Users/cest/.config/nvim/pack/plugins/start/$d 2>/dev/null | wc -l | tr -d ' ')
  echo "$d -> $n"
done
```
Expected: 每个目录文件数 > 0 (非 0)。

- [ ] **Step 4: 验证各 colorscheme 注册名**

Run:
```bash
nvim --headless "+lua for _,c in ipairs(vim.fn.getcompletion('','color')) do print(c) end" +qa 2>&1 | grep -E '^(catppuccin|tokyonight|gruvbox|kanagawa|habamax)'
```
Expected: 输出包含 `catppuccin`、`tokyonight`、`gruvbox`、`kanagawa`、`habamax` 各至少一行 (catppuccin 可能列出多个 `catppuccin-*` 变体, 取不带后缀的 `catppuccin`)。

- [ ] **Step 5: Commit**

```bash
git add lua/plugins/config.lua
git commit -m "feat(theme): 插件列表加入 catppuccin/tokyonight/gruvbox/kanagawa"
```

---

### Task 2: 创建 theme 模块 + 持久化加载

**Files:**
- Create: `lua/core/theme.lua`

**Interfaces:**
- Produces: `require('core.theme')` 模块, 导出 `load()` (启动期调用应用持久化主题) 和 `picker()` (快捷键调用弹 Telescope)
- Consumes (Task 1): 4 个颜色插件已克隆可 `require`

- [ ] **Step 1: 创建 theme.lua (列表 + apply_theme + load + picker 框架)**

写入 `lua/core/theme.lua`:

```lua
-- ──────────────────────────────────────────────
--  主题切换器 — 社区流行主题 + Telescope 选择 + 持久化
--  主题列表: habamax(内置) catppuccin tokyonight gruvbox kanagawa
--  持久化: vim.fn.stdpath('state')/theme.txt (单行 = 主题 name)
-- ──────────────────────────────────────────────

local M = {}

-- ── 主题清单 ───────────────────────────────────
--  builtin: true 表示 Neovim 内置, 无需插件 (无 setup 调用)
--  variant:  传入对应插件 setup() 的默认风格, 按需调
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
      -- gruvbox 用 background 切深浅; contrast 控制 bg0 浓淡 (hard/soft/"")
      -- 此处 entry.variant='dark' 仅作语义占位, 真正深浅由 background 驱动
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

  -- 自定义 picker: 列出主题 name, 选定后 apply + save
  local pickers   = require('telescope.pickers')
  local finders   = require('telescope.finders')
  local actions   = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local conf      = require('telescope.config').values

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
```

- [ ] **Step 2: 启动 nvim 手动验证 load/apply**

Run:
```bash
nvim --headless "+lua require('core.theme').apply_theme('catppuccin'); print('cs='..vim.g.colors_name)" +qa 2>&1 | tail -5
```
Expected: 输出 `cs=catppuccin` (或其变体名), 无 error。

再验证 tokyonight:
```bash
nvim --headless "+lua require('core.theme').apply_theme('tokyonight'); print('cs='..vim.g.colors_name)" +qa 2>&1 | tail -5
```
Expected: `cs=tokyonight`.

- [ ] **Step 3: 验证持久化 save + load**

Run:
```bash
rm -f ~/.local/state/nvim/theme.txt
nvim --headless "+lua require('core.theme').apply_theme('kanagawa'); local f=io.open(vim.fn.stdpath('state')..'/theme.txt','w'); f:write('kanagawa\n'); f:close()" +qa 2>&1 | tail -3
cat ~/.local/state/nvim/theme.txt
nvim --headless "+lua require('core.theme').load(); print('after_load='..vim.g.colors_name)" +qa 2>&1 | tail -3
rm -f ~/.local/state/nvim/theme.txt
```
Expected: 文件内容为 `kanagawa`; 第二次 nvim 输出 `after_load=kanagawa`。

- [ ] **Step 4: Commit**

```bash
git add lua/core/theme.lua
git commit -m "feat(theme): 新增 core/theme.lua 模块 (apply/load/picker)"
```

---

### Task 3: options.lua 移除硬编码 colorscheme

**Files:**
- Modify: `lua/core/options.lua:14`

**Interfaces:**
- Consumes (Task 2): theme 模块即将 (Task 4) 在 init.lua 驱动 colorscheme, options 不再负责

- [ ] **Step 1: 删除 options.lua 中的 colorscheme 行**

将第 14 行附近的:

```lua
vim.cmd.colorscheme('habamax')            -- Neovim 内置现代暗色主题, 原生 treesitter 支持
```

整行删除 (含注释)。

- [ ] **Step 2: 验证不再硬设 colorscheme**

Run:
```bash
grep -n "colorscheme" /Users/cest/.config/nvim/lua/core/options.lua
```
Expected: 无输出 (已删除)。

Run headless 启动 (此时尚未加载 theme, colorscheme 应为默认 nvim 主题):
```bash
nvim --headless "+lua print('cs='..tostring(vim.g.colors_name))" +qa 2>&1 | tail -3
```
Expected: `cs=nil` (因 theme 模块还未在 init 加载)。

- [ ] **Step 3: Commit**

```bash
git add lua/core/options.lua
git commit -m "refactor(theme): options.lua 移除硬编码 colorscheme (改由 theme 模块驱动)"
```

---

### Task 4: init.lua 加载 theme + 验证完整启动链

**Files:**
- Modify: `init.lua`

**Interfaces:**
- Consumes (Task 2): `require('core.theme').load()`
- Produces: 启动期自动应用持久化主题

- [ ] **Step 1: 在 init.lua 插入 require('core.theme')**

在 `require('core.options')` 行之后、`require('core.keymaps')` 行之前插入:

```lua
-- 主题 (持久化加载, 支持 Telescope 切换)
require('core.theme').load()
```

- [ ] **Step 2: 验证首启默认 habamax (无 state 文件)**

Run:
```bash
rm -f ~/.local/state/nvim/theme.txt
nvim --headless "+lua print('cs='..tostring(vim.g.colors_name))" +qa 2>&1 | tail -3
```
Expected: `cs=habamax` (load 对无 state 用 default_theme=habamax 并 apply)。

- [ ] **Step 3: Commit**

```bash
git add init.lua
git commit -m "feat(theme): init.lua 加载 core.theme (启动应用持久化主题)"
```

---

### Task 5: keymaps.lua 绑定 `<leader>tt` 快捷键

**Files:**
- Modify: `lua/core/keymaps.lua`

**Interfaces:**
- Consumes (Task 2): `require('core.theme').picker()`

- [ ] **Step 1: 在 keymaps.lua 加入主题快捷键**

在文件末尾 (或合适位置) 追加:

```lua

-- ── 主题切换 ───────────────────────────────────
vim.keymap.set('n', '<leader>tt', function() require('core.theme').picker() end, { desc = '选择主题 (Telescope)' })
```

- [ ] **Step 2: 验证快捷键注册**

Run:
```bash
nvim --headless "+lua print(vim.fn.maparg('<leader>tt','n'))" +qa 2>&1 | tail -3
```
Expected: 输出非空字符串 (包含 `core.theme` 或 `require(` 字样)。

- [ ] **Step 3: Commit**

```bash
git add lua/core/keymaps.lua
git commit -m "feat(theme): 绑定 <leader>tt 调出 Telescope 主题选择器"
```

---

### Task 6: 端到端验收

**Files:**
- 无改动, 仅运行验收脚本

- [ ] **Step 1: 完整端到端流程模拟 (headless)**

Run:
```bash
rm -f ~/.local/state/nvim/theme.txt
# 1) 首启应默认 habamax
nvim --headless "+lua print('1 cs='..tostring(vim.g.colors_name))" +qa 2>&1 | tail -2
# 2) 模拟选中 catppuccin: 写 state 后重启应加载 catppuccin
echo 'catppuccin' > ~/.local/state/nvim/theme.txt
nvim --headless "+lua print('2 cs='..tostring(vim.g.colors_name))" +qa 2>&1 | tail -2
# 3) 清理
rm -f ~/.local/state/nvim/theme.txt
```
Expected:
- 步骤 1 输出 `1 cs=habamax`
- 步骤 2 输出 `2 cs=catppuccin`

- [ ] **Step 2: 真实终端人工验收清单**

在真实终端 nvim 中人工检查 (因 noice/telescope 浮窗需 TUI):
1. 启动 nvim → 屏幕配色为 habamax (或上次记录的主题)
2. 按 `<leader>tt` → Telescope 弹出"选择主题"列表, 含 5 项: habamax/catppuccin/tokyonight/gruvbox/kanagawa
3. 选 catppuccin → 即刻变色为柔和暖色
4. 检查 `~/.local/state/nvim/theme.txt` 内容为 `catppuccin`
5. `:qa` 退出, 重新打开 nvim → 仍为 catppuccin
6. 选 gruvbox → 变复古暖色; 选 tokyonight → 变深蓝; 选 kanagawa → 变水墨; 选 habamax → 回 Neovim 默认
7. 每次切换后重启确认持久化生效

- [ ] **Step 3: 如全部通过, 无需 commit (验收无改动)**

如有失败, 回到相应 Task 用 systematic-debugging 修复。