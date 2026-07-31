local frontend_servers = {
  "html",
  "cssls",
  "jsonls",
  "tailwindcss",
  "emmet_language_server",
  "eslint",
  "vue_ls",
}

local ensure_installed_servers = vim.list_extend({ "ts_ls" }, vim.deepcopy(frontend_servers))

-- 温和版提示：显示函数调用里的参数名，避免类型提示铺满屏幕。
local ts_preferences = {
  includeInlayParameterNameHints = "literals",
  includeInlayParameterNameHintsWhenArgumentMatchesName = false,
  includeInlayFunctionParameterTypeHints = false,
  includeInlayVariableTypeHints = false,
  includeInlayVariableTypeHintsWhenTypeMatchesName = false,
  includeInlayPropertyDeclarationTypeHints = false,
  includeInlayFunctionLikeReturnTypeHints = false,
  includeInlayEnumMemberValueHints = false,
}

local function joinpath(...)
  if vim.fs.joinpath then
    return vim.fs.joinpath(...)
  end

  local separator = package.config:sub(1, 1)
  return table.concat({ ... }, separator)
end

local function is_file(path)
  local stat = path and vim.uv.fs_stat(path)
  return stat and stat.type == "file"
end

local function dirname(path)
  return vim.fs.dirname(path:gsub("\\", "/"))
end

local function first_system_line(cmd)
  if vim.fn.executable(cmd[1]) ~= 1 then
    return nil
  end

  local output = vim.fn.systemlist(cmd)
  if vim.v.shell_error ~= 0 then
    return nil
  end

  for _, line in ipairs(output) do
    line = vim.trim(line)
    if line ~= "" then
      return line
    end
  end
end

local function find_workspace_tsserver(root_dir)
  if not root_dir or root_dir == "" then
    root_dir = vim.uv.cwd()
  end

  for _, node_modules in ipairs(vim.fs.find("node_modules", { path = root_dir, upward = true, type = "directory" })) do
    local tsserver = joinpath(node_modules, "typescript", "lib", "tsserver.js")
    if is_file(tsserver) then
      return tsserver
    end
  end

  for _, yarn_dir in ipairs(vim.fs.find(".yarn", { path = root_dir, upward = true, type = "directory" })) do
    local tsserver = joinpath(yarn_dir, "sdks", "typescript", "lib", "tsserver.js")
    if is_file(tsserver) then
      return tsserver
    end
  end
end

local global_tsserver_path
local global_tsserver_searched = false

local function find_global_tsserver()
  if global_tsserver_searched then
    return global_tsserver_path
  end

  global_tsserver_searched = true

  local global_roots = {}

  for _, cmd in ipairs({
    { "npm", "root", "-g" },
    { "pnpm", "root", "-g" },
  }) do
    local root = first_system_line(cmd)
    if root then
      table.insert(global_roots, root)
    end
  end

  local yarn_global_dir = first_system_line({ "yarn", "global", "dir" })
  if yarn_global_dir then
    table.insert(global_roots, joinpath(yarn_global_dir, "node_modules"))
  end

  for _, root in ipairs(global_roots) do
    local tsserver = joinpath(root, "typescript", "lib", "tsserver.js")
    if is_file(tsserver) then
      global_tsserver_path = tsserver
      return global_tsserver_path
    end
  end

  for _, executable in ipairs({ "tsserver", "tsserver.cmd" }) do
    local tsserver_bin = vim.fn.exepath(executable)
    if tsserver_bin ~= "" then
      local bin_dir = dirname(tsserver_bin)
      local candidates = {
        joinpath(bin_dir, "node_modules", "typescript", "lib", "tsserver.js"),
        joinpath(dirname(bin_dir), "lib", "node_modules", "typescript", "lib", "tsserver.js"),
      }

      for _, tsserver in ipairs(candidates) do
        if is_file(tsserver) then
          global_tsserver_path = tsserver
          return global_tsserver_path
        end
      end
    end
  end
end

local function ts_init_options(root_dir)
  local init_options = {
    preferences = ts_preferences,
  }

  local workspace_tsserver = find_workspace_tsserver(root_dir)
  local global_tsserver = find_global_tsserver()
  local tsserver = workspace_tsserver or global_tsserver

  if tsserver then
    init_options.tsserver = {
      path = tsserver,
    }

    if global_tsserver then
      init_options.tsserver.fallbackPath = global_tsserver
    end
  end

  return init_options
end

return {
  {
    "saghen/blink.cmp",
    version = "1.*",
    dependencies = {
      "rafamadriz/friendly-snippets",
    },
    opts = {
      keymap = {
        preset = "default",
        ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<C-@>"] = { "show", "show_documentation", "hide_documentation" },
        ["<Nul>"] = { "show", "show_documentation", "hide_documentation" },
        ["<C-e>"] = { "hide" },
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      },
      appearance = {
        nerd_font_variant = "mono",
      },
      completion = {
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 300,
        },
      },
      sources = {
        default = { "lsp", "path", "snippets", "buffer" },
        providers = {
          lsp = {
            score_offset = 10,
          },
          snippets = {
            min_keyword_length = 4,
            score_offset = -5,
          },
          buffer = {
            min_keyword_length = 4,
            score_offset = -10,
          },
        },
      },
    },
  },

  {
    "mason-org/mason.nvim",
    cmd = "Mason",
    opts = {
      ui = {
        border = "rounded",
        icons = {
          package_installed = "✓",
          package_pending = "➜",
          package_uninstalled = "✗",
        },
      },
    },
  },

  {
    "mason-org/mason-lspconfig.nvim",
    dependencies = {
      "mason-org/mason.nvim",
      "neovim/nvim-lspconfig",
      "saghen/blink.cmp",
    },
    opts = {
      ensure_installed = ensure_installed_servers,
      automatic_enable = true,
    },
    config = function(_, opts)
      local capabilities = require("blink.cmp").get_lsp_capabilities()

      vim.lsp.config("ts_ls", {
        capabilities = capabilities,
        before_init = function(_, config)
          config.init_options = vim.tbl_deep_extend("force", config.init_options or {}, ts_init_options(config.root_dir))
        end,
      })

      for _, server in ipairs(frontend_servers) do
        vim.lsp.config(server, {
          capabilities = capabilities,
        })
      end

      vim.diagnostic.config({
        virtual_text = false,
        signs = true,
        underline = true,
        update_in_insert = true,
        severity_sort = true,
        float = {
          border = "rounded",
          source = "if_many",
          focusable = true,
        },
      })

      require("mason-lspconfig").setup(opts)
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      ensure_installed = {
        "javascript",
        "typescript",
        "tsx",
        "html",
        "css",
        "scss",
        "json",
        "jsonc",
        "vue",
        "svelte",
        "astro",
        "lua",
        "vim",
        "vimdoc",
        "markdown",
        "markdown_inline",
      },
      highlight = {
        enable = true,
      },
      indent = {
        enable = true,
      },
    },
    config = function(_, opts)
      require("nvim-treesitter.configs").setup(opts)
    end,
  },

  {
    "windwp/nvim-ts-autotag",
    event = "InsertEnter",
    opts = {
      opts = {
        enable_close = true,
        enable_rename = true,
        enable_close_on_slash = false,
      },
    },
  },
}
