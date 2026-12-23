return {
    {
        "neovim/nvim-lspconfig",
        dependencies = {
            "hrsh7th/cmp-nvim-lsp",
            "hrsh7th/cmp-buffer",
            "hrsh7th/cmp-path",
            "hrsh7th/cmp-cmdline",
            "hrsh7th/nvim-cmp",
            "L3MON4D3/LuaSnip",
            "saadparwaiz1/cmp_luasnip",
            "j-hui/fidget.nvim",
        },

        config = function()
            local cmp = require('cmp')

            require("fidget").setup({})

            local cmp_select = { behavior = cmp.SelectBehavior.Select }

            cmp.setup({
                snippet = {
                    expand = function(args)
                        require('luasnip').lsp_expand(args.body) -- For `luasnip` users.
                    end,
                },
                mapping = cmp.mapping.preset.insert({
                    ['<C-p>'] = cmp.mapping.select_prev_item(cmp_select),
                    ['<C-n>'] = cmp.mapping.select_next_item(cmp_select),
                    ['<C-y>'] = cmp.mapping.confirm({ select = true }),
                    ["<C-Space>"] = cmp.mapping.complete(),
                }),
                sources = cmp.config.sources({
                    { name = 'nvim_lsp' },
                    { name = 'luasnip' }, -- For luasnip users.
                }, {
                    { name = 'buffer' },
                })
            })

            vim.diagnostic.config({
                -- update_in_insert = true,
                float = {
                    focusable = false,
                    style = "minimal",
                    border = "rounded",
                    source = "always",
                    header = "",
                    prefix = "",
                },
            })

            ---------------------------------------------------------------
            -- LSP servers (installed via pacman, no Mason)
            --
            -- To add a new server:
            --   1. Install it:  sudo pacman -S <package>
            --   2. Add its nvim-lspconfig name to `servers` below.
            --      Names: https://github.com/neovim/nvim-lspconfig/tree/master/lsp
            --   3. (Optional) Add overrides with vim.lsp.config("<name>", {...})
            --      or in ~/.config/nvim/lsp/<name>.lua
            ---------------------------------------------------------------
            local servers = {
                "lua_ls",        -- pacman: lua-language-server
                "rust_analyzer", -- pacman: rust-analyzer (or rustup component)
                "gopls",         -- pacman: gopls
                "pylsp",         -- pacman: python-lsp-server
                "clangd",        -- pacman: clang
                "ts_ls",         -- pacman: typescript-language-server typescript
            }

            -- Shared settings for every server
            vim.lsp.config("*", {
                capabilities = require("cmp_nvim_lsp").default_capabilities(),
            })

            -- Per-server overrides (merged on top of nvim-lspconfig defaults)
            vim.lsp.config("clangd", {
                cmd = { "clangd", "--background-index", "--clang-tidy" },
            })

            vim.lsp.config("lua_ls", {
                settings = {
                    Lua = {
                        runtime = { version = "LuaJIT" },
                        diagnostics = {
                            globals = { "vim", "it", "describe", "before_each", "after_each" },
                        },
                    },
                },
            })

            -- Only enable servers whose binary is actually installed,
            -- so missing ones don't spam errors.
            for _, name in ipairs(servers) do
                local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
                if type(cmd) ~= "table" or vim.fn.executable(cmd[1]) == 1 then
                    vim.lsp.enable(name)
                end
            end
        end
    },
    {
        'stevearc/conform.nvim',
        -- Load at startup so the format-on-save autocmd below is always active
        -- (`keys` would otherwise make this plugin lazy-loaded).
        lazy = false,
        keys = {
            -- Format with conform; fall back to the LSP when no formatter is configured
            {
                "<leader>f",
                function()
                    require("conform").format({ lsp_format = "fallback" })
                end,
                desc = "Format buffer",
            },
        },
        config = function()
            require("conform").setup({
                formatters_by_ft = {
                    lua             = { "stylua" },

                    python          = { "isort", "black" },

                    rust            = { "rustfmt", lsp_format = "fallback" },

                    javascript      = { "prettierd", "prettier", stop_after_first = true },
                    typescriptreact = { "prettierd", "prettier", stop_after_first = true },
                    javascriptreact = { "prettierd", "prettier", stop_after_first = true },
                    typescript      = { "prettierd", "prettier", stop_after_first = true },

                    html            = { "prettierd", "prettier", stop_after_first = true },
                    css             = { "stylelint" },
                }
            })

            vim.api.nvim_create_autocmd("BufWritePre", {
                pattern = "*",
                callback = function(args)
                    require("conform").format({ bufnr = args.buf })
                end,
            })
        end
    }
}
