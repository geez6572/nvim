-- ──────────────────────────────────────────────
--  核心编辑器选项
--  优先级: 原生感官 > 视觉干扰最小化 > 性能
-- ──────────────────────────────────────────────

-- ── 基础 UI ──────────────────────────────────
vim.opt.number = true                      -- 绝对行号
vim.opt.relativenumber = true             -- 相对行号 (便于垂直跳转)
vim.opt.cursorline = true                 -- 高亮当前行
vim.opt.signcolumn = 'yes'                -- 始终保留符号列, 避免文本抖动
vim.opt.colorcolumn = ''                  -- 不显示列宽标尺 (需要时在项目中按需开启)
vim.opt.termguicolors = true              -- 启用 24-bit 真彩色 (现代终端均支持)
vim.opt.background = 'dark'               -- 暗色背景
vim.cmd.colorscheme('habamax')            -- Neovim 内置现代暗色主题, 原生 treesitter 支持
vim.opt.pumblend = 10                     -- 补全弹窗半透明 (需终端支持)
vim.opt.winblend = 0                      -- 浮动窗口不透明
vim.opt.showmode = false                  -- 状态栏已显示模式, 关闭默认提示

-- ── 缩进与格式 ──────────────────────────────
vim.opt.expandtab = true                  -- Tab 转换为空格
vim.opt.tabstop = 2                       -- 视觉上 1 个 Tab = 2 个空格宽度
vim.opt.shiftwidth = 2                    -- 自动缩进 2 空格
vim.opt.softtabstop = 2                   -- 编辑时按 Tab 插入 2 空格
vim.opt.smartindent = true                -- 基于语法的智能缩进
vim.opt.breakindent = true                -- 折行时保持缩进层级
vim.opt.wrap = false                      -- 默认不折行 (代码通常不折)
vim.opt.linebreak = true                  -- 若折行则在单词边界断开
vim.opt.formatoptions = vim.opt.formatoptions
  - 't'                                   -- 不自动硬换行
  + 'c'                                   -- 注释内自动换行
  + 'r'                                   -- 注释继续
  + 'o'                                   -- o/O 时注释继续
  + 'q'                                   -- gq 格式化时允许注释换行
  + 'j'                                   -- 合并行时移除注释 leader

-- ── 搜索 ─────────────────────────────────────
vim.opt.hlsearch = false                  -- 不高亮所有匹配 (按需用 <leader>h 切换)
vim.opt.incsearch = true                  -- 键入即搜索
vim.opt.ignorecase = true                 -- 默认忽略大小写
vim.opt.smartcase = true                  -- 包含大写时自动区分

-- ── 窗口行为 ────────────────────────────────
vim.opt.splitbelow = true                 -- 水平分割时新窗在下方
vim.opt.splitright = true                 -- 垂直分割时新窗在右侧
vim.opt.scrolloff = 8                     -- 光标距上下边界 8 行时开始滚动
vim.opt.sidescrolloff = 8                 -- 光标距左右边界 8 列时开始滚动
vim.opt.splitkeep = 'screen'              -- 分割窗口时保持视觉稳定

-- ── 性能与响应 ──────────────────────────────
vim.opt.updatetime = 250                  -- CursorHold 触发间隔 (ms), 减小提升响应
vim.opt.timeoutlen = 300                  -- 键序列超时 (ms), 降低 Mapping 延迟体感
vim.opt.ttimeoutlen = 50                  -- 终端编码序列超时, 避免 ESC 延迟
vim.opt.lazyredraw = false                -- 宏/脚本中不延迟重绘 (现代终端性能足够)
vim.opt.synmaxcol = 200                   -- 超长行不进行语法高亮, 避免卡顿

-- ── 文件持久化 ──────────────────────────────
vim.opt.swapfile = false                  -- 不使用 swap 文件 (现代 NVMe 磁盘 + 自动保存)
vim.opt.undofile = true                   -- 启用持久化撤销 (跨会话)
local undodir = _G._nvim_cus_config_dir .. '/undo/'
vim.opt.undodir = undodir
vim.fn.mkdir(undodir, 'p')

-- ── 补全行为 ────────────────────────────────
vim.opt.completeopt = { 'menu', 'menuone', 'noselect' } -- 始终显示菜单, 不自动选中
vim.opt.pumheight = 12                    -- 补全菜单最大高度

-- ── 其他 ────────────────────────────────────
vim.opt.mouse = 'a'                       -- 全鼠标支持 (All mode)
vim.opt.grepformat = '%f:%l:%c:%m,%f:%l:%m'
vim.opt.grepprg = 'rg --vimgrep --no-heading --smart-case'

----------------------------------------------------------------------
--  跨平台系统剪贴板同步
--  自动识别 macOS (pbcopy/pbpaste) 与 Arch Linux Wayland (wl-copy/wl-paste)
--  亦兼容 X11 (xclip/xsel) 作为回退
----------------------------------------------------------------------

local g_clipboard = {}                    -- 构建 vim.g.clipboard 表

if vim.fn.has 'mac' == 1 or vim.fn.has 'macunix' == 1 then

  --  macOS: 使用原生 pbcopy / pbpaste (Neovim 内置 Quartz 剪贴板桥接)
  g_clipboard = {
    name = 'macOS Clipboard',
    copy = {
      ['+'] = 'pbcopy',
      ['*'] = 'pbcopy',
    },
    paste = {
      ['+'] = 'pbpaste',
      ['*'] = 'pbpaste',
    },
    cache_enabled = 0,                    -- 每次操作都重新调用, 确保同步最新内容
  }

elseif vim.env.WAYLAND_DISPLAY ~= nil
  and vim.fn.executable 'wl-copy' == 1
  and vim.fn.executable 'wl-paste' == 1 then

  --  Arch Linux / Wayland (Niri, Sway, Hyprland): 使用 wl-copy / wl-paste
  g_clipboard = {
    name = 'Wayland Clipboard (wl-clipboard)',
    copy = {
      ['+'] = 'wl-copy',
      ['*'] = 'wl-copy',
    },
    paste = {
      ['+'] = 'wl-paste --no-newline',
      ['*'] = 'wl-paste --no-newline',
    },
    cache_enabled = 0,
  }

end

-- 仅在检测到有效工具链时覆盖默认剪贴板 provider
if next(g_clipboard) ~= nil then
  vim.g.clipboard = g_clipboard
end

-- 核心: 将 Neovim 无名寄存器 ("") 与系统剪贴板 ("+") 双向同步
-- 这意味着任何 yank/delete/put 操作直接与系统剪贴板互通
vim.opt.clipboard = 'unnamedplus'
