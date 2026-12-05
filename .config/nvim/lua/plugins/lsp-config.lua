return {
  {
    "williamboman/mason.nvim",
    config = function()
      require("mason").setup()
    end,
  },
  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = { "williamboman/mason.nvim" },
    config = function()
      require("mason-lspconfig").setup({
        ensure_installed = {
          "lua_ls",
          "pyright",
          "ts_ls",
          "gopls",
          "rust_analyzer",
          "taplo",
          "jsonls",
        },
      })
    end,
  },
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      "b0o/schemastore.nvim",
    },
    config = function()
      local capabilities = vim.lsp.protocol.make_client_capabilities()
      local ok, cmp_capabilities = pcall(require, "cmp_nvim_lsp")
      if ok then
        capabilities = vim.tbl_deep_extend("force", capabilities, cmp_capabilities.default_capabilities())
      end

      -- Lua
      vim.lsp.config.lua_ls = {
        capabilities = capabilities,
        settings = {
          Lua = {
            diagnostics = { globals = { "vim" } },
          },
        },
      }

      -- Python
      vim.lsp.config.pyright = {
        capabilities = capabilities,
      }

      -- JavaScript / TypeScript
      vim.lsp.config.ts_ls = {
        capabilities = capabilities,
        init_options = {
          plugins = {},
        },
      }

      -- Go
      vim.lsp.config.gopls = {
        capabilities = capabilities,
        settings = {
          gopls = {
            gofumpt = true,
            codelenses = {
              gc_details = false,
              generate = true,
              regenerate_cgo = true,
              run_govulncheck = true,
              test = true,
              tidy = true,
              upgrade_dependency = true,
              vendor = true,
            },
          },
        },
      }

      -- Rust
      vim.lsp.config.rust_analyzer = {
        capabilities = capabilities,
        settings = {
          ["rust-analyzer"] = {
            check = {
              command = "clippy",
            },
          },
        },
      }

      -- TOML
      vim.lsp.config.taplo = {
        capabilities = capabilities,
      }

      -- JSON
      vim.lsp.config.jsonls = {
        capabilities = capabilities,
        settings = {
          json = {
            schemas = require("schemastore").json.schemas(),
            validate = { enable = true },
          },
        },
      }

      -- Zig: zls do sistema (~/.local/bin), não do Mason. A versão do zls tem que ser a mesma
      -- do Zig (0.16 aqui), e o Mason instalaria a mais nova. Formata com zig fmt ao salvar.
      local zls = vim.fn.expand("~/.local/bin/zls")
      vim.lsp.config.zls = {
        capabilities = capabilities,
        cmd = { vim.fn.executable(zls) == 1 and zls or "zls" },
        on_attach = function(_, bufnr)
          vim.api.nvim_create_autocmd("BufWritePre", {
            group = vim.api.nvim_create_augroup("ZigFormat" .. bufnr, { clear = true }),
            buffer = bufnr,
            callback = function()
              vim.lsp.buf.format({ bufnr = bufnr, name = "zls" })
            end,
          })
        end,
      }

      vim.lsp.enable({
        "zls",
        "lua_ls",
        "pyright",
        "ts_ls",
        "gopls",
        "rust_analyzer",
        "taplo",
        "jsonls",
      })

      -- Keymaps
      vim.keymap.set("n", "<leader>r", vim.lsp.buf.rename, { desc = "Rename" })
      vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code Action" })

      vim.keymap.set("n", "K", vim.lsp.buf.hover, { desc = "LSP Hover" })
      vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to Definition" })
      vim.keymap.set("n", "[d", function()
        vim.diagnostic.jump({ count = -1 })
      end, { desc = "Prev Diagnostic" })
      vim.keymap.set("n", "]d", function()
        vim.diagnostic.jump({ count = 1 })
      end, { desc = "Next Diagnostic" })
      vim.keymap.set("n", "gD", vim.lsp.buf.declaration, { desc = "Go to Declaration" })
      vim.keymap.set("n", "gi", vim.lsp.buf.implementation, { desc = "Go to Implementation" })
      vim.keymap.set("n", "[e", function()
        vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.ERROR })
      end, { desc = "Prev Error" })
      vim.keymap.set("n", "]e", function()
        vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.ERROR })
      end, { desc = "Next Error" })

      -- Diagnostic config: mostra popup ao passar o cursor
      vim.diagnostic.config({
        virtual_text = true,
        signs = true,
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          source = true,
          header = { "", "" },
          prefix = "",
        },
      })

      -- Auto-show diagnostic popup quando o cursor estiver na linha
      local diagnostic_popup = vim.api.nvim_create_augroup("DiagnosticPopup", { clear = true })
      vim.api.nvim_create_autocmd("CursorHold", {
        group = diagnostic_popup,
        callback = function()
          vim.diagnostic.open_float(nil, { focus = false })
        end,
      })
    end,
  },
}
