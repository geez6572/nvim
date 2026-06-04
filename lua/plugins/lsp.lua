-- ──────────────────────────────────────────────
--  LSP 客户端核心配置 (Neovim 0.12 原生)
--  补全引擎: vim.lsp.completion — 零插件依赖
--  服务器管理: vim.lsp.config() + vim.lsp.enable() — 纯原生 API
-- ──────────────────────────────────────────────

-- ═══════════════════════════════════════════════
-- 跨平台可执行文件路径检测
-- ═══════════════════════════════════════════════

-- 判定运行平台是否为 macOS
local function is_mac()
  return vim.fn.has('mac') == 1 or vim.fn.has('macunix') == 1
end

-- 按优先级检测可执行文件: 先测平台特定路径, 再搜 PATH
-- @param candidates string[] 候选路径列表 (按优先级降序)
-- @return string|nil 第一个找到的可执行文件路径, 或 nil
local function resolve_cmd(candidates)
  for _, cmd in ipairs(candidates) do
    if vim.fn.executable(cmd) == 1 then
      return cmd
    end
  end
  return nil
end

-- ═══════════════════════════════════════════════
-- 诊断 UI 配置 — 图标 + 边框 + 虚拟文本
-- 使用 Nerd Font 图标 (需安装 Nerd Font 否则显示占位符)
-- ═══════════════════════════════════════════════

local signs = {
  Error = '',   -- nf-fa-times_circle
  Warn  = '',   -- nf-fa-warning
  Info  = '',   -- nf-fa-info_circle
  Hint  = '',   -- nf-fa-lightbulb_o
}

-- 为标记列 (sign column) 注册自定义图标
for severity, icon in pairs(signs) do
  local hl = 'DiagnosticSign' .. severity
  vim.fn.sign_define(hl, {
    text   = icon,
    texthl = hl,
    numhl  = hl,    -- 行号列同步高亮底色
  })
end

-- 全局诊断外观 (可按 buffer/namespace 局部覆盖)
vim.diagnostic.config({
  -- 行尾虚拟文本
  virtual_text = {
    prefix  = '',       -- 图标已在 sign column, 不重复
    spacing = 4,        -- 距代码 4 字符缩进
  },
  -- 标记列图标 (复用 sign_define 注册的图标)
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = signs.Error,
      [vim.diagnostic.severity.WARN]  = signs.Warn,
      [vim.diagnostic.severity.INFO]  = signs.Info,
      [vim.diagnostic.severity.HINT]  = signs.Hint,
    },
  },
  -- 浮动诊断窗口 (悬停时 <leader>e / K 触发)
  float = {
    border = 'rounded',          -- 圆角边框
    source = 'if_many',          -- 多 LSP 源时才显示来源
    header = '',                 -- 无顶部标题
    prefix = '',                 -- 无行首图标 (已在 sign column)
  },
  -- 下划线样式
  underline = true,
  -- Insert 模式下不更新 (避免写入时抖动)
  update_in_insert = false,
  -- 按严重度排序
  severity_sort = true,
})

-- ═══════════════════════════════════════════════
-- :LspInfo 命令 — 原生 API 版 (替代 nvim-lspconfig 同名命令)
-- 列出所有已启动的 LSP 客户端及其根目录
-- ═══════════════════════════════════════════════

vim.api.nvim_create_user_command('LspInfo', function()
  local clients = vim.lsp.get_clients()
  if #clients == 0 then
    vim.notify('无 LSP 服务器运行中', vim.log.levels.INFO)
    return
  end

  local lines = {}
  local max_name = 0
  for _, c in ipairs(clients) do
    max_name = math.max(max_name, #c.name)
  end

  for _, c in ipairs(clients) do
    local root = c.root_dir or 'N/A'
    table.insert(lines, string.format(
      '%-' .. max_name .. 's  root: %s',
      c.name, root
    ))
  end

  local sep = string.rep('─', 80)
  table.insert(lines, 1, sep)
  table.insert(lines, sep)

  local msg = table.concat(lines, '\n')
  vim.notify(msg, vim.log.levels.INFO, { title = 'LSP 客户端', timeout = 10000 })
end, {
  desc = '列出所有 LSP 客户端状态',
  force = true,    -- 覆盖任何已有同名命令
})

-- ═══════════════════════════════════════════════
-- LspAttach 自动命令 — 统一 on_attach 回调
-- 优点: 解耦于具体 LSP 服务器, 一次性配置所有服务器的键位与补全
-- ═══════════════════════════════════════════════

vim.api.nvim_create_autocmd('LspAttach', {
  desc = 'LSP 客户端附着时配置补全与键位',
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    local bufnr  = ev.buf
    if not client then return end

    -- ── 内联提示 (inlay hints) ─────────────────
    --  由各 LSP 服务器的 settings 控制具体内容 (类型/参数名/生命周期等)
    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })

    -- ── Buffer-local 键位 ─────────────────────
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, {
        buffer = bufnr,
        silent = true,
        desc   = desc,
      })
    end

    -- 跳转系列
    map('n', 'gd',         vim.lsp.buf.definition,      '跳转到定义')
    map('n', 'gD',         vim.lsp.buf.declaration,     '跳转到声明')
    map('n', 'gr',         vim.lsp.buf.references,      '查找引用')
    map('n', 'gi',         vim.lsp.buf.implementation,  '跳转到实现')
    map('n', 'gy',         vim.lsp.buf.type_definition, '跳转到类型定义')

    -- 信息查阅
    map('n', 'K',          vim.lsp.buf.hover,           '悬停文档')
    map('n', '<leader>si', vim.lsp.buf.signature_help,  '函数签名')

    -- 代码操作
    map('n', '<leader>rn', vim.lsp.buf.rename,          '重命名符号')
    map('n', '<leader>ca', vim.lsp.buf.code_action,     '代码操作 (快速修复/导入)')
    map('n', '<leader>fm', vim.lsp.buf.format,          '格式化当前缓冲区')
    map('v', '<leader>fm', function()
      vim.lsp.buf.format({ range = {
        ['start'] = vim.api.nvim_buf_get_mark(0, '<'),
        ['end']   = vim.api.nvim_buf_get_mark(0, '>'),
      }})
    end, '格式化选中范围')

    -- 诊断跳转
    map('n', '[d', vim.diagnostic.goto_prev, '上一个诊断')
    map('n', ']d', vim.diagnostic.goto_next, '下一个诊断')
    map('n', '<leader>e', vim.diagnostic.open_float, '查看诊断详情')

    -- 符号搜索 (当前缓冲区)
    map('n', '<leader>ss', vim.lsp.buf.document_symbol, '搜索当前文件符号')
  end,
})

-- ═══════════════════════════════════════════════
-- 语言服务器配置 (Neovim 0.12 原生 vim.lsp.config)
--  摒弃 nvim-lspconfig 的 setup() 框架, 直接用内置 API
--  lua_ls 的 settings 中 .luarc.json 优先于 initializationOptions
-- ═══════════════════════════════════════════════

-- ──────────────────────────────────────────────
--  Lua (lua_ls)
--  目标: 消除 vim.* / _G.* 等 Neovim 全局 API 的误报
-- ──────────────────────────────────────────────

if resolve_cmd({ 'lua-language-server' }) then
  vim.lsp.config('lua_ls', {
    cmd = { 'lua-language-server' },
    filetypes = { 'lua' },
    single_file_support = true,               -- 支持打开独立 .lua 文件
    root_markers = {
      { '.luarc.json', '.luarc.jsonc' },        -- 同等优先级: JSON 配置文件
      '.luacheckrc',                             -- 或 luacheck 标记
      '.stylua.toml',                            -- 或 stylua 标记
      '.git',                                    -- 最后回退到 Git 根目录
    },
    settings = {
      Lua = {
        runtime = {
          version = 'LuaJIT',                   -- 识别 ffi 等 LuaJIT 特有 API
        },
        workspace = {
          checkThirdParty = false,              -- 禁止"是否加载第三方库"弹窗
          library = {
            vim.env.VIMRUNTIME,                 -- Neovim 内置 API 定义
          },
        },
        diagnostics = {
          globals = { 'vim' },                  -- 承认 vim 为隐式全局
        },
        hint = {
          enable = true,                        -- 内联提示总开关
          paramName = 'All',                    -- 所有函数参数名提示
          paramType = true,                     -- 参数类型提示
          setType = true,                       -- 赋值类型提示
          arrayIndex = 'Auto',                  -- 数组索引提示 (大数组自动省略)
        },
        format = {
          enable = true,                        -- 启用内置格式化
          defaultConfig = {
            indent_style = 'space',
            indent_size = '2',
            quote_style = 'single',             -- 单引号风格
          },
        },
      },
    },
  })
  vim.lsp.enable('lua_ls')
else
  vim.schedule(function()
    vim.notify(
      '[lsp] lua-language-server 未安装, Lua LSP 已跳过\n'
        .. '  brew install lua-language-server  (macOS)  或  pacman -S lua-language-server  (Arch)',
      vim.log.levels.WARN
    )
  end)
end

-- ──────────────────────────────────────────────
--  Python (pyright)  — 补全 + 类型检查
--  前置: macOS: brew install pyright   Arch: yay -S pyright
-- ──────────────────────────────────────────────

do
  local candidates = is_mac()
    and { '/opt/homebrew/bin/pyright-langserver', 'pyright-langserver' }
    or  { 'pyright-langserver' }

  if resolve_cmd(candidates) then
    vim.lsp.config('pyright', {
      cmd = { 'pyright-langserver', '--stdio' },
      filetypes = { 'python' },
      single_file_support = true,
      root_markers = { 'pyrightconfig.json', 'pyproject.toml', 'setup.py', 'setup.cfg', 'requirements.txt', '.git' },
      settings = {
        python = {
          analysis = {
            typeCheckingMode = 'standard',     -- 标准模式 (可选 off/basic/strict)
            diagnosticMode = 'openFilesOnly',  -- 仅分析打开的文件 (工作区级耗 CPU)
            autoSearchPaths = true,            -- 自动搜索导入路径
            useLibraryCodeForTypes = true,     -- 类型推断深入库代码
          },
        },
      },
    })
    vim.lsp.enable('pyright')
  else
    vim.schedule(function()
      vim.notify(
        '[lsp] pyright 未安装, Python 类型检查/补全已跳过\n  brew install pyright  (macOS)  或  yay -S pyright  (Arch)',
        vim.log.levels.WARN
      )
    end)
  end
end

-- ──────────────────────────────────────────────
--  Python (ruff)  — linting + 格式化 LSP
--  前置: brew install ruff (macOS) 或 pacman -S ruff (Arch)
--  ruff server 从 v0.5.3 起稳定, 取代旧版 ruff-lsp
-- ──────────────────────────────────────────────

do
  local candidates = is_mac()
    and { '/opt/homebrew/bin/ruff', 'ruff' }
    or  { 'ruff' }

  if resolve_cmd(candidates) then
    vim.lsp.config('ruff', {
      cmd = { 'ruff', 'server' },
      filetypes = { 'python' },
      single_file_support = true,
      root_markers = { 'pyproject.toml', 'ruff.toml', '.ruff.toml', '.git' },
      init_options = {
        settings = {
          logLevel = 'info',
          showSyntaxErrors = true,
          lint = { enable = true },
        },
      },
    })
    vim.lsp.enable('ruff')
  else
    vim.schedule(function()
      vim.notify(
        '[lsp] ruff 未安装, Python lint/format 已跳过\n  brew install ruff  (macOS)  或  pacman -S ruff  (Arch)',
        vim.log.levels.WARN
      )
    end)
  end
end

-- ──────────────────────────────────────────────
--  Bash (bash-language-server)
--  前置: npm i -g bash-language-server
--  自动集成 shellcheck + shfmt (若在 $PATH 中)
-- ──────────────────────────────────────────────

do
  local candidates = { 'bash-language-server' }

  if resolve_cmd(candidates) then
    vim.lsp.config('bashls', {
      cmd = { 'bash-language-server', 'start' },
      filetypes = { 'bash', 'sh' },
      single_file_support = true,
      root_markers = { '.git' },
      settings = {
        bashIde = {
          shellcheckPath = 'shellcheck',          -- 自动检测 shellcheck
          shfmt = {
            path = 'shfmt',                       -- 自动检测 shfmt
            caseIndent = true,
            spaceRedirects = true,
          },
          globPattern = '*@(.sh|.inc|.bash|.command)',
        },
      },
    })
    vim.lsp.enable('bashls')
  else
    vim.schedule(function()
      vim.notify(
        '[lsp] bash-language-server 未安装, Bash LSP 已跳过\n  npm i -g bash-language-server',
        vim.log.levels.WARN
      )
    end)
  end
end

-- ──────────────────────────────────────────────
--  Go (gopls)  — 官方 Go LSP
--  前置: brew install gopls (macOS) 或 pacman -S gopls (Arch)
--  或 go install golang.org/x/tools/gopls@latest
--  启用 staticcheck + gofumpt + inlay hints
-- ──────────────────────────────────────────────

do
  local candidates = is_mac()
    and { '/opt/homebrew/bin/gopls', 'gopls' }
    or  { 'gopls' }

  if resolve_cmd(candidates) then
    vim.lsp.config('gopls', {
      cmd = { 'gopls' },
      filetypes = { 'go', 'gomod', 'gowork', 'gotmpl' },
      single_file_support = true,
      root_markers = { 'go.work', 'go.mod', '.git' },
      settings = {
        gopls = {
          gofumpt = true,               -- 使用 gofumpt 替代 gofmt (更严格)
          staticcheck = true,           -- 启用 staticcheck 深度分析
          hints = {
            assignVariableTypes = true,
            compositeLiteralFields = true,
            compositeLiteralTypes = true,
            constantValues = true,
            parameterNames = true,
            rangeVariableTypes = true,
          },
          directoryFilters = { '-**/node_modules' },  -- 排除目录
        },
      },
    })
    vim.lsp.enable('gopls')
  else
    vim.schedule(function()
      vim.notify(
        '[lsp] gopls 未安装, Go LSP 已跳过\n  brew install gopls  (macOS)  或  pacman -S gopls  (Arch)',
        vim.log.levels.WARN
      )
    end)
  end
end

-- ──────────────────────────────────────────────
--  Rust (rust-analyzer)  — 官方 Rust LSP
--  前置: brew install rust-analyzer (macOS) 或 pacman -S rust-analyzer (Arch)
--  或 rustup component add rust-analyzer
--  启用 clippy + 全量 inlay hints + proc macro
-- ──────────────────────────────────────────────

do
  local candidates = is_mac()
    and {
      vim.fn.expand('$HOME/.cargo/bin/rust-analyzer'),
      '/opt/homebrew/bin/rust-analyzer',
      'rust-analyzer',
    }
    or {
      vim.fn.expand('$HOME/.cargo/bin/rust-analyzer'),
      'rust-analyzer',
    }

  if resolve_cmd(candidates) then
    vim.lsp.config('rust_analyzer', {
      cmd = { 'rust-analyzer' },
      filetypes = { 'rust' },
      single_file_support = true,
      root_markers = { 'Cargo.toml', 'rust-project.json', '.git' },
      settings = {
        ['rust-analyzer'] = {
          check = {
            command = 'clippy',           -- 保存时运行 clippy 替代 cargo check
          },
          inlayHints = {
            bindingModeHints = { enable = true },          -- ref/mut 提示
            chainingHints = { enable = true },             -- 链式调用返回类型提示
            closingBraceHints = { enable = true, minLines = 25 },
            closureReturnTypeHints = { enable = 'always' }, -- 闭包返回类型
            discardHints = { enable = 'always' },
            lifetimeElisionHints = { enable = 'always' },   -- 生命周期省略提示
            parameterHints = { enable = true },             -- 参数名提示
            reborrowHints = { enable = 'always' },
            typeHints = { enable = true },                  -- 类型推断提示
          },
          procMacro = { enable = true },                    -- 过程宏展开支持
          diagnostics = { enable = true },
        },
      },
    })
    vim.lsp.enable('rust_analyzer')
  else
    vim.schedule(function()
      vim.notify(
        '[lsp] rust-analyzer 未安装, Rust LSP 已跳过\n'
          .. '  brew install rust-analyzer  (macOS)  或  pacman -S rust-analyzer  (Arch)',
        vim.log.levels.WARN
      )
    end)
  end
end

-- vim: ts=2 sts=2 sw=2 et
