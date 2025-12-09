
-- Bootssudo apt install ripgreptrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  error("lazy.nvim is not installed!")
end
vim.opt.rtp:prepend(lazypath)

-- Set leader key FIRST (before any keymaps)
vim.g.mapleader = " "

-- Configure diagnostics display
vim.diagnostic.config({
  virtual_text = {
    prefix = "●", -- Could be '●', '▎', 'x', '■', etc.
    source = "if_many", -- Show source if multiple sources
  },
  float = {
    source = "always", -- Always show the source (ruff, basedpyright, etc.)
    border = "rounded",
    max_width = 80,
  },
  signs = true,
  underline = true,
  update_in_insert = false,
  severity_sort = true,
})

-- Setup your plugins
require("lazy").setup({
  -- Example plugins
  { "nvim-treesitter/nvim-treesitter", build = ":TSUpdate" },
  { "nvim-lualine/lualine.nvim" },
  { "nvim-telescope/telescope.nvim", tag = "0.1.8", dependencies = { "nvim-lua/plenary.nvim" } },
  {
    "neanias/everforest-nvim",
    lazy = false,           -- Load immediately
    priority = 1000,        -- Set high priority for immediate use
    config = function()
      vim.cmd("colorscheme everforest")  -- Apply the theme
    end,
  },

  -- Completion engine
  {
    "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",     -- LSP completion source
      "hrsh7th/cmp-buffer",       -- Buffer completion source
      "hrsh7th/cmp-path",         -- Path completion source
      "hrsh7th/cmp-cmdline",      -- Command line completion
      "L3MON4D3/LuaSnip",        -- Snippet engine
      "saadparwaiz1/cmp_luasnip", -- Snippet completion source
    },
    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")

      cmp.setup({
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-b>"] = cmp.mapping.scroll_docs(-4),
          ["<C-f>"] = cmp.mapping.scroll_docs(4),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"] = cmp.mapping.abort(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
              luasnip.expand_or_jump()
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp", priority = 1000 },
          { name = "luasnip", priority = 750 },
        }, {
          { name = "buffer", priority = 500, keyword_length = 3 },
          { name = "path", priority = 250 },
        }),
        formatting = {
          format = function(entry, vim_item)
            -- Add icons for different completion sources
            local kind_icons = {
              Text = "󰉿",
              Method = "󰆧",
              Function = "󰊕",
              Constructor = "",
              Field = "󰜢",
              Variable = "󰀫",
              Class = "󰠱",
              Interface = "",
              Module = "",
              Property = "󰜢",
              Unit = "󰑭",
              Value = "󰎠",
              Enum = "",
              Keyword = "󰌋",
              Snippet = "",
              Color = "󰏘",
              File = "󰈙",
              Reference = "󰈇",
              Folder = "󰉋",
              EnumMember = "",
              Constant = "󰏿",
              Struct = "󰙅",
              Event = "",
              Operator = "󰆕",
              TypeParameter = "",
            }
            vim_item.kind = string.format('%s %s', kind_icons[vim_item.kind] or "", vim_item.kind)
            vim_item.menu = ({
              nvim_lsp = "[LSP]",
              luasnip = "[Snip]",
              buffer = "[Buf]",
              path = "[Path]",
            })[entry.source.name]
            return vim_item
          end,
        },
        window = {
          completion = cmp.config.window.bordered(),
          documentation = cmp.config.window.bordered(),
        },
      })

      -- Command line completion
      cmp.setup.cmdline({ "/", "?" }, {
        mapping = cmp.mapping.preset.cmdline(),
        sources = {
          { name = "buffer" }
        }
      })

      cmp.setup.cmdline(":", {
        mapping = cmp.mapping.preset.cmdline(),
        sources = cmp.config.sources({
          { name = "path" }
        }, {
          { name = "cmdline" }
        })
      })
    end,
  },



  -- LSP + basedpyright
  {
    "neovim/nvim-lspconfig",
    -- Pin to 1.x so it works with Neovim 0.9
    version = "~1.8.0",
    config = function()
      local lspconfig = require("lspconfig")

      -- Python: basedpyright (type checking)
      lspconfig.basedpyright.setup({
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
        settings = {
          basedpyright = {
            analysis = {
              typeCheckingMode = "basic", -- "off" | "basic" | "standard" | "strict"
              autoImportCompletions = true,
              useLibraryCodeForTypes = true,
              autoSearchPaths = true,
              stubPath = "typings",
              diagnosticMode = "workspace",
              -- Enable better completion for external packages
              extraPaths = {},
            },
          },
        },
      })



      -- Simple LSP keymaps on attach
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local bufnr = args.buf
          local opts = { buffer = bufnr }
          vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
          vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
          vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
          vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
          vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
          vim.keymap.set("n", "<leader>f", vim.lsp.buf.format, opts)  -- Format code
          -- Signature help
          vim.keymap.set("n", "<C-k>", vim.lsp.buf.signature_help, opts)
          -- Trigger completion manually
          vim.keymap.set("i", "<C-Space>", vim.lsp.buf.completion, opts)
        end,
      })
    end,
  },
})

-- Additional LSP and completion settings for better Python support
vim.lsp.handlers["textDocument/publishDiagnostics"] = vim.lsp.with(
  vim.lsp.diagnostic.on_publish_diagnostics, {
    underline = true,
    update_in_insert = false,
    virtual_text = { spacing = 4, prefix = "●" },
    severity_sort = true,
  }
)

-- Configure completion behavior
vim.opt.completeopt = { "menu", "menuone", "noselect" }

-- Set up better Python path detection for your project
vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function()
    -- Try to detect virtual environment
    local venv_path = vim.fn.getcwd() .. "/.venv"
    if vim.fn.isdirectory(venv_path) == 1 then
      vim.env.PYTHONPATH = venv_path .. "/lib/python*/site-packages:" .. (vim.env.PYTHONPATH or "")
    end
  end,
})

-- Ruff configuration and toggles
local ruff_enabled = true
local ruff_diagnostics_enabled = true

-- Toggle ruff linting on/off
local function toggle_ruff_linting()
  ruff_diagnostics_enabled = not ruff_diagnostics_enabled
  if ruff_diagnostics_enabled then
    print("✅ Ruff linting enabled")
  else
    -- Clear existing diagnostics
    vim.diagnostic.reset()
    print("❌ Ruff linting disabled")
  end
end

-- Ruff formatting function
local function format_with_ruff()
  local filename = vim.api.nvim_buf_get_name(0)
  if filename ~= "" and vim.bo.filetype == "python" then
    vim.cmd("silent !~/.local/bin/ruff format " .. vim.fn.shellescape(filename))
    vim.cmd("checktime") -- Reload the file
    print("🎨 Formatted with Ruff")
  end
end

-- Ruff linting function (manual)
local function lint_with_ruff()
  local filename = vim.api.nvim_buf_get_name(0)
  if filename ~= "" and vim.bo.filetype == "python" then
    if ruff_diagnostics_enabled then
      vim.cmd("!~/.local/bin/ruff check " .. vim.fn.shellescape(filename))
    else
      print("⚠️  Ruff linting is disabled. Use <leader>rt to toggle.")
    end
  end
end

-- Auto-format on save (can be toggled)
local function setup_auto_format()
  vim.api.nvim_create_autocmd("BufWritePre", {
    pattern = "*.py",
    callback = function()
      if ruff_enabled then
        format_with_ruff()
      end
    end,
  })
end

-- Setup auto-format
setup_auto_format()

-- Keymaps for ruff
vim.keymap.set("n", "<leader>rf", format_with_ruff, { desc = "Format with Ruff" })
vim.keymap.set("n", "<leader>rl", lint_with_ruff, { desc = "Lint with Ruff" })
vim.keymap.set("n", "<leader>rt", toggle_ruff_linting, { desc = "Toggle Ruff linting" })
vim.keymap.set("n", "<leader>ra", function()
  ruff_enabled = not ruff_enabled
  if ruff_enabled then
    print("✅ Ruff auto-format on save enabled")
  else
    print("❌ Ruff auto-format on save disabled")
  end
end, { desc = "Toggle Ruff auto-format on save" })

-- Show current ruff status
vim.keymap.set("n", "<leader>rs", function()
  print("🔍 Ruff Status:")
  print("  Auto-format on save: " .. (ruff_enabled and "✅ ON" or "❌ OFF"))
  print("  Linting diagnostics: " .. (ruff_diagnostics_enabled and "✅ ON" or "❌ OFF"))
end, { desc = "Show Ruff status" })

-- Buffer navigation
vim.keymap.set("n", "<leader>bp", ":bprev<CR>", { desc = "Previous buffer" })
vim.keymap.set("n", "<leader>bn", ":bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<leader>bd", ":bdelete<CR>", { desc = "Delete buffer" })
vim.keymap.set("n", "<leader>bl", ":ls<CR>", { desc = "List buffers" })

-- Quick buffer switching  
vim.keymap.set("n", "<leader><leader>", "<C-^>", { desc = "Toggle last buffer" })

-- Telescope buffer finder
vim.keymap.set("n", "<leader>fb", ":Telescope buffers<CR>", { desc = "Find buffers" })

-- Diagnostic (error/warning) navigation and display
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Show diagnostic popup" })
vim.keymap.set("n", "<leader>dn", vim.diagnostic.goto_next, { desc = "Next diagnostic" })
vim.keymap.set("n", "<leader>dp", vim.diagnostic.goto_prev, { desc = "Previous diagnostic" })
vim.keymap.set("n", "<leader>dl", vim.diagnostic.setloclist, { desc = "Diagnostic list" })

-- Auto-show diagnostic popup when cursor hovers on error (optional)
vim.api.nvim_create_autocmd("CursorHold", {
  callback = function()
    local opts = {
      focusable = false,
      close_events = { "BufLeave", "CursorMoved", "InsertEnter", "FocusLost" },
      border = "rounded",
      source = "always",
      prefix = " ",
    }
    vim.diagnostic.open_float(nil, opts)
  end
})

-- Set some basic options
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.updatetime = 1000  -- Auto-hover delay (1 second)

vim.keymap.set("n", "<leader>w", ":w<CR>") -- Save file
vim.keymap.set("n", "<leader>q", ":q<CR>") -- Quit file
-- Split window horizontally and vertically
vim.keymap.set("n", "<leader>sh", ":split<CR>", { desc = "Horizontal split" })
vim.keymap.set("n", "<leader>sv", ":vsplit<CR>", { desc = "Vertical split" })
vim.keymap.set({ "n", "v" }, "<leader>ty", [["+y]], { desc = "Yank to clipboard" })
-- Resize windows
vim.keymap.set("n", "<C-w>+", ":resize +5<CR>", { desc = "Increase window height" })
vim.keymap.set("n", "<C-w>-", ":resize -5<CR>", { desc = "Decrease window height" })
vim.keymap.set("n", "<C-w>>", ":vertical resize +5<CR>", { desc = "Increase window width" })
vim.keymap.set("n", "<C-w><", ":vertical resize -5<CR>", { desc = "Decrease window width" })
-- Search for a term in the current file using Telescope
vim.keymap.set("n", "<leader>fg", ":Telescope live_grep<CR>", { desc = "Find text in files" })

-- Search for files using Telescope
vim.keymap.set("n", "<leader>ff", ":Telescope find_files<CR>", { desc = "Find files" })

