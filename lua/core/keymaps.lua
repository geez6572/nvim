-- ──────────────────────────────────────────────
--  全局快捷键 (Leader 键, 窗口管理, 基础操作)
-- ──────────────────────────────────────────────

-- ── Leader 键 ────────────────────────────────
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- ── 取消高亮 ─────────────────────────────────
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = '清除搜索高亮' })
vim.keymap.set('n', '<leader>h', '<cmd>nohlsearch<CR>', { desc = '清除搜索高亮 (Leader)' })

-- ── 窗口分割 ─────────────────────────────────
vim.keymap.set('n', '<leader>sv', '<C-w>v', { desc = '垂直分割 (右侧)' })
vim.keymap.set('n', '<leader>sh', '<C-w>s', { desc = '水平分割 (下方)' })
vim.keymap.set('n', '<leader>se', '<C-w>=', { desc = '均分窗口尺寸' })
vim.keymap.set('n', '<leader>sx', '<C-w>c', { desc = '关闭当前窗口' })

-- ── 窗口间跳转 ───────────────────────────────
--  C-h/j/k/l 替代 <C-w>h/j/k/l, 无需离开 Home Row
vim.keymap.set('n', '<C-h>', '<C-w>h', { desc = '跳至左侧窗口' })
vim.keymap.set('n', '<C-j>', '<C-w>j', { desc = '跳至下方窗口' })
vim.keymap.set('n', '<C-k>', '<C-w>k', { desc = '跳至上方窗口' })
vim.keymap.set('n', '<C-l>', '<C-w>l', { desc = '跳至右侧窗口' })

-- 也允许在 Terminal 模式下用相同快捷键
vim.keymap.set('t', '<C-h>', '<C-\\><C-n><C-w>h', { desc = '终端: 跳至左侧窗口' })
vim.keymap.set('t', '<C-j>', '<C-\\><C-n><C-w>j', { desc = '终端: 跳至下方窗口' })
vim.keymap.set('t', '<C-k>', '<C-\\><C-n><C-w>k', { desc = '终端: 跳至上方窗口' })
vim.keymap.set('t', '<C-l>', '<C-\\><C-n><C-w>l', { desc = '终端: 跳至右侧窗口' })

-- ── 窗口尺寸调节 ─────────────────────────────
vim.keymap.set('n', '<C-Up>', '<cmd>resize +2<CR>', { desc = '增高窗口' })
vim.keymap.set('n', '<C-Down>', '<cmd>resize -2<CR>', { desc = '降低窗口' })
vim.keymap.set('n', '<C-Left>', '<cmd>vertical resize -2<CR>', { desc = '缩窄窗口' })
vim.keymap.set('n', '<C-Right>', '<cmd>vertical resize +2<CR>', { desc = '拓宽窗口' })

-- ── 窗口交换 / 旋转 ──────────────────────────
vim.keymap.set('n', '<leader>wr', '<C-w>r', { desc = '顺时针旋转窗口' })
vim.keymap.set('n', '<leader>wR', '<C-w>R', { desc = '逆时针旋转窗口' })

-- ── Tab 页管理 ───────────────────────────────
vim.keymap.set('n', '<leader>tn', '<cmd>tabnew<CR>', { desc = '新建 Tab 页' })
vim.keymap.set('n', '<leader>tc', '<cmd>tabclose<CR>', { desc = '关闭当前 Tab 页' })
vim.keymap.set('n', '<leader>tp', '<cmd>tabprevious<CR>', { desc = '上一个 Tab 页' })

-- ── 缓冲区 (Buffer) ──────────────────────────
vim.keymap.set('n', '<leader>bp', '<cmd>bprevious<CR>', { desc = '上一个缓冲' })
vim.keymap.set('n', '<leader>bn', '<cmd>bnext<CR>', { desc = '下一个缓冲' })
vim.keymap.set('n', '<leader>bd', '<cmd>bdelete<CR>', { desc = '删除当前缓冲' })

-- ── 用 K/J 视觉移动（处理折行的长行） ────────
vim.keymap.set('n', 'j', 'gj', { desc = '视觉行下移' })
vim.keymap.set('n', 'k', 'gk', { desc = '视觉行上移' })
vim.keymap.set('n', '0', 'g0', { desc = '视觉行首' })
vim.keymap.set('n', '^', 'g^', { desc = '视觉行首非空字符' })
vim.keymap.set('n', '$', 'g$', { desc = '视觉行尾' })

-- ── 缩进并保持选区 (Visual mode) ─────────────
vim.keymap.set('v', '<', '<gv', { desc = '左缩进并保持选区' })
vim.keymap.set('v', '>', '>gv', { desc = '右缩进并保持选区' })

-- ── Telescope 模糊搜索 ───────────────────────
vim.keymap.set('n', '<leader>ff', function()
  require('telescope.builtin').find_files()
end, { desc = '查找文件' })

vim.keymap.set('n', '<leader>fg', function()
  require('telescope.builtin').live_grep()
end, { desc = '搜索文本' })

vim.keymap.set('n', '<leader>fb', function()
  require('telescope.builtin').buffers()
end, { desc = '切换缓冲' })

vim.keymap.set('n', '<leader>fh', function()
  require('telescope.builtin').help_tags()
end, { desc = '搜索帮助' })

-- ── Oil: 文件系统浏览器 ───────────────────────
--   - 在当前文件的父目录打开 Oil, 编辑文件系统如同编辑缓冲区
vim.keymap.set('n', '-', '<cmd>Oil<CR>', { desc = '打开父目录 (Oil)' })

-- ── Gitsigns: Git Hunk 操作 ───────────────────
--  键位函数惰性加载 require('gitsigns'), 不影响启动速度
vim.keymap.set('n', '<leader>hs', function()
  require('gitsigns').stage_hunk()
end, { desc = '暂存 Hunk' })

vim.keymap.set('n', '<leader>hr', function()
  require('gitsigns').reset_hunk()
end, { desc = '重置 Hunk' })

--  ]c / [c 兼容 diff 模式: diff 中走原生跳转, 普通模式走 gitsigns
vim.keymap.set('n', ']c', function()
  if vim.wo.diff then
    vim.cmd.normal({ ']c', bang = true })
  else
    require('gitsigns').nav_hunk('next')
  end
end, { desc = '下一个 Hunk' })

vim.keymap.set('n', '[c', function()
  if vim.wo.diff then
    vim.cmd.normal({ '[c', bang = true })
  else
    require('gitsigns').nav_hunk('prev')
  end
end, { desc = '上一个 Hunk' })

-- ── 代码格式化 (Conform) ──────────────────────
--  优先使用外部 Formatter, 无配置时 LSP fallback
vim.keymap.set('n', '<leader>cf', function()
  require('conform').format({ async = true, lsp_format = 'fallback' })
end, { desc = '格式化代码 (Conform)' })

-- ── 主题切换 ───────────────────────────────────
vim.keymap.set('n', '<leader>tt', function() require('core.theme').picker() end, { desc = '选择主题 (Telescope)' })
