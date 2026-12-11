-- Migrated from the existing Nixvim configuration; gradually organize by feature.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
-- Ignore the user lua configuration

-- Nixvim's internal module table
-- Can be used to share code throughout init.lua
local _M = {}

-- Set up globals {{{
do
    local nixvim_globals = {
        loaded_netrw = 1,
        loaded_netrwPlugin = 1,
        mapleader = " ",
        maplocalleader = " ",
    }

    for k, v in pairs(nixvim_globals) do
        vim.g[k] = v
    end
end
-- }}}

-- Set up options {{{
do
    local nixvim_options = {
        clipboard = "unnamedplus",
        number = true,
        relativenumber = true,
        scrolloff = 8,
        signcolumn = "yes",
        splitbelow = true,
        splitright = true,
        termguicolors = true,
        timeoutlen = 300,
        undofile = true,
        updatetime = 250,
    }

    for k, v in pairs(nixvim_options) do
        vim.opt[k] = v
    end
end
-- }}}

require("kanagawa").setup({
    dimInactive = false,
    overrides = function()
        return {
            Normal = { fg = "#e8f7f1", bg = "#12211f" },
            NormalNC = { fg = "#9fc8bc", bg = "#12211f" },
            NormalFloat = { fg = "#e8f7f1", bg = "#172926" },
            FloatBorder = { fg = "#4f7d74", bg = "#172926" },
            FloatTitle = { fg = "#c9f8ec", bg = "#172926", bold = true },
            Pmenu = { fg = "#e8f7f1", bg = "#172926" },
            PmenuSel = { fg = "#1f3430", bg = "#c8f3e7", bold = true },
            PmenuSbar = { bg = "#223f39" },
            PmenuThumb = { bg = "#4f7d74" },
            Visual = { bg = "#294b45" },
            Search = { fg = "#1f3430", bg = "#f6cdbf" },
            IncSearch = { fg = "#1f3430", bg = "#c9f8ec" },
            CurSearch = { fg = "#1f3430", bg = "#c9f8ec" },
            CursorLine = { bg = "#19312d" },
            CursorLineNr = { fg = "#c9f8ec", bold = true },
            LineNr = { fg = "#79a89e" },
            Comment = { fg = "#79a89e", italic = true },
            Keyword = { fg = "#f4b7cc", bold = true },
            Conditional = { fg = "#f4b7cc", bold = true },
            Repeat = { fg = "#f4b7cc", bold = true },
            Function = { fg = "#c9f8ec" },
            Identifier = { fg = "#dff8f0" },
            String = { fg = "#8ee6df" },
            Character = { fg = "#8ee6df" },
            Type = { fg = "#95ebd4" },
            Constant = { fg = "#f6cdbf" },
            Number = { fg = "#f6cdbf" },
            Boolean = { fg = "#f6cdbf", bold = true },
            Special = { fg = "#f4ecb0" },
            ["@keyword"] = { fg = "#f4b7cc", bold = true },
            ["@function"] = { fg = "#c9f8ec" },
            ["@function.method"] = { fg = "#c9f8ec" },
            ["@string"] = { fg = "#8ee6df" },
            ["@type"] = { fg = "#95ebd4" },
            ["@variable"] = { fg = "#dff8f0" },
            ["@property"] = { fg = "#e8f7f1" },
            SignColumn = { bg = "#12211f" },
            EndOfBuffer = { fg = "#223f39" },
            WinSeparator = { fg = "#4f7d74" },
            VertSplit = { fg = "#4f7d74" },
            StatusLine = { fg = "#e8f7f1", bg = "#172926" },
            StatusLineNC = { fg = "#9fc8bc", bg = "#172926" },
            TabLineFill = { bg = "#172926" },
            TelescopeNormal = { fg = "#e8f7f1", bg = "#172926" },
            TelescopeBorder = { fg = "#4f7d74", bg = "#172926" },
            TelescopeTitle = { fg = "#1f3430", bg = "#c8f3e7", bold = true },
            TelescopePromptNormal = { fg = "#e8f7f1", bg = "#223f39" },
            TelescopePromptBorder = { fg = "#4f7d74", bg = "#223f39" },
            TelescopePromptTitle = { fg = "#1f3430", bg = "#f6cdbf", bold = true },
            TelescopePreviewTitle = { fg = "#1f3430", bg = "#c8f3e7", bold = true },
            TelescopeResultsTitle = { fg = "#1f3430", bg = "#c8f3e7", bold = true },
            SnacksDashboardHeader = { fg = "#c9f8ec" },
            SnacksDashboardDesc = { fg = "#9fc8bc" },
            SnacksDashboardDir = { fg = "#79a89e" },
            SnacksDashboardFile = { fg = "#e8f7f1" },
            SnacksDashboardSpecial = { fg = "#f6cdbf" },
            SnacksDashboardTitle = { fg = "#95ebd4", bold = true },
            DiagnosticVirtualTextError = { fg = "#f6cdbf", bg = "#172926" },
            DiagnosticVirtualTextWarn = { fg = "#f4ecb0", bg = "#172926" },
            DiagnosticVirtualTextInfo = { fg = "#8ee6df", bg = "#172926" },
            DiagnosticVirtualTextHint = { fg = "#95ebd4", bg = "#172926" },
            WinBar = { fg = "#9fc8bc", bg = "#223f39" },
            WinBarNC = { fg = "#79a89e", bg = "#223f39" },
        }
    end,
    terminalColors = true,
    theme = "wave",
    transparent = false,
})

vim.diagnostic.config({
    severity_sort = true,
    underline = true,
    update_in_insert = false,
    virtual_text = { source = "if_many", spacing = 4 },
})

vim.fn.mkdir(vim.fn.stdpath("data"), "p")

vim.cmd([[let $BAT_THEME = 'kanagawa'

colorscheme kanagawa
]])
require("nvim-web-devicons").setup({})

require("project").setup({
    detection_methods = { "lsp", "pattern" },
    patterns = { ".git", "go.mod", "package.json", "pyproject.toml" },
})

require("which-key").setup({
    spec = {
        { "<leader><tab>", group = "tabs" },
        { "<leader>b", group = "buffer" },
        { "<leader>c", group = "code" },
        { "<leader>f", group = "file/find" },
        { "<leader>g", group = "git" },
        { "<leader>gh", group = "hunks" },
        { "<leader>q", group = "quit/session" },
        { "<leader>s", group = "search" },
        { "<leader>sn", group = "noice" },
        { "<leader>u", group = "ui" },
        { "<leader>w", group = "windows" },
        { "<leader>x", group = "diagnostics/quickfix" },
        { "[", group = "previous" },
        { "]", group = "next" },
    },
})

require("ts-comments").setup({})

require("nvim-ts-autotag").setup({})

require("trouble").setup({})

-- Create autogroup for treesitter autocmds
local augroup = vim.api.nvim_create_augroup("nixvim_treesitter", { clear = true })

-- Detect nvim-treesitter API
local has_configs_module = pcall(require, "nvim-treesitter.configs")

if has_configs_module then
    require("nvim-treesitter.configs").setup({
        ensure_installed = { "bash", "css", "go", "gomod", "gosum", "gowork", "html", "javascript", "json", "lua", "markdown", "markdown_inline", "nix", "python", "query", "regex", "toml", "tsx", "typescript", "vim", "vimdoc", "vue", "yaml" },
        highlight = { enable = true },
        indent = { enable = true },
    })
else
    -- Enable features via autocommands for modern nvim-treesitter
    local disabled_highlight = {}

    vim.api.nvim_create_autocmd("FileType", {
        group = augroup,
        pattern = "*",
        callback = function(args)
            local filetype = vim.bo[args.buf].filetype
            local lang = vim.treesitter.language.get_lang(filetype) or filetype
            local start_highlight = true

            for _, disabled in ipairs(disabled_highlight) do
                if disabled == lang or disabled == filetype then
                    start_highlight = false
                    break
                end
            end

            if start_highlight then
                pcall(vim.treesitter.start, args.buf, lang)
            end
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end,
    })
end

require("todo-comments").setup({})

require("telescope").setup({ extensions = { file_browser = { hijack_netrw = true, theme = "ivy" } } })

local __telescopeExtensions = { "file_browser", "projects" }
for i, extension in ipairs(__telescopeExtensions) do
    require("telescope").load_extension(extension)
end

require("snacks").setup({
    bigfile = { enabled = true },
    dashboard = {
        enabled = true,
        preset = { header = "" },
        sections = {
            function()
                return require("config.dashboard_art").section()
            end,
            { indent = 2, limit = 8, padding = 1, section = "recent_files", title = "Recent Files" },
            { indent = 2, limit = 5, padding = 1, section = "projects", title = "Recent Projects" },
            function()
                local version = vim.version()
                return {
                    align = "center",
                    text = {
                        {
                            ("⚡ Neovim %d.%d.%d via lazy.nvim"):format(version.major, version.minor, version.patch),
                            hl = "footer",
                        },
                    },
                }
            end,
        },
        width = 80,
    },
    notifier = { enabled = true, timeout = 3000 },
    quickfile = { enabled = true },
})

require("smear_cursor").setup({})

require("render-markdown").setup({})

require("persistence").setup({})

require("oil").setup({
    columns = { "icon" },
    constrain_cursor = "name",
    default_file_explorer = true,
    keymaps = {
        ["<CR>"] = {
            callback = function()
                require("config.oil_sidebar").select_entry()
            end,
            desc = "Open entry from sidebar or enter directory",
        },
    },
    skip_confirm_for_simple_edits = true,
    view_options = {
        is_always_hidden = function(name)
            return name == ".DS_Store"
        end,
        natural_order = true,
        show_hidden = true,
    },
    win_options = {
        cursorcolumn = false,
        foldcolumn = "0",
        list = false,
        number = false,
        relativenumber = false,
        signcolumn = "no",
        spell = false,
        wrap = false,
    },
})

require("noice").setup({})

require("mini.pairs").setup({})

require("mini.ai").setup({})

require("lualine").setup({
    options = {
        component_separators = { left = "", right = "" },
        globalstatus = true,
        section_separators = { left = "", right = "" },
        theme = {
            command = { a = { bg = "#f4ecb0", fg = "#1f3430", gui = "bold" } },
            inactive = {
                a = { bg = "#172926", fg = "#9fc8bc" },
                b = { bg = "#172926", fg = "#9fc8bc" },
                c = { bg = "#172926", fg = "#79a89e" },
            },
            insert = { a = { bg = "#294b45", fg = "#1f3430", gui = "bold" } },
            normal = {
                a = { bg = "#c8f3e7", fg = "#1f3430", gui = "bold" },
                b = { bg = "#172926", fg = "#e8f7f1" },
                c = { bg = "#172926", fg = "#9fc8bc" },
            },
            replace = { a = { bg = "#f4b7cc", fg = "#1f3430", gui = "bold" } },
            visual = { a = { bg = "#f4b7cc", fg = "#1f3430", gui = "bold" } },
        },
    },
    sections = {
        lualine_a = { { "mode", padding = { left = 1, right = 1 } } },
        lualine_b = { "branch", "diff" },
        lualine_c = {
            { "filename", path = 1, symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" } },
        },
        lualine_x = {
            { "diagnostics", symbols = { error = "E:", hint = "H:", info = "I:", warn = "W:" } },
            "encoding",
            "filetype",
        },
        lualine_y = { "progress" },
        lualine_z = { "location" },
    },
})

local __lint = require("lint")
__lint.linters_by_ft = { bash = { "shellcheck" }, go = { "golangcilint" }, python = { "ruff" }, sh = { "shellcheck" } }

require("lazydev").setup({})

require("grug-far").setup({})

require("gitsigns").setup({})

require("flash").setup({})

require("conform").setup({
    format_on_save = { lsp_format = "fallback", timeout_ms = 3000 },
    formatters_by_ft = {
        bash = { "shfmt" },
        go = { "goimports", "gofumpt" },
        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        json = { "prettier" },
        jsonc = { "prettier" },
        lua = { "stylua" },
        nix = { "nixfmt" },
        python = { "ruff_organize_imports", "ruff_format" },
        sh = { "shfmt" },
        toml = { "taplo" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },
        vue = { "prettier" },
        yaml = { "prettier" },
    },
    notify_no_formatters = false,
    notify_on_error = true,
})

require("bufferline").setup({
    highlights = {
        background = { bg = "#25453f", fg = "#9fc8bc" },
        buffer_selected = { bg = "#c8f3e7", bold = true, fg = "#1f3430", italic = false },
        buffer_visible = { bg = "#25453f", fg = "#9fc8bc" },
        diagnostic = { bg = "#25453f", fg = "#9fc8bc" },
        diagnostic_selected = { bg = "#c8f3e7", fg = "#1f3430" },
        duplicate = { bg = "#25453f", fg = "#9fc8bc", italic = false },
        duplicate_selected = { bg = "#c8f3e7", fg = "#1f3430", italic = false },
        fill = { bg = "#172926" },
        hint = { bg = "#25453f", fg = "#79a89e" },
        hint_selected = { bg = "#c8f3e7", fg = "#79a89e" },
        modified = { bg = "#25453f", fg = "#f6cdbf" },
        modified_selected = { bg = "#c8f3e7", fg = "#f6cdbf" },
        numbers = { bg = "#25453f", bold = true, fg = "#9fc8bc" },
        numbers_selected = { bg = "#c8f3e7", bold = true, fg = "#1f3430" },
        numbers_visible = { bg = "#25453f", bold = true, fg = "#9fc8bc" },
        separator = { bg = "#172926", fg = "#172926" },
        separator_selected = { bg = "#172926", fg = "#172926" },
        separator_visible = { bg = "#172926", fg = "#172926" },
    },
    options = {
        always_show_bufferline = true,
        color_icons = true,
        diagnostics = "nvim_lsp",
        indicator = { style = "none" },
        numbers = "ordinal",
        offsets = {
            { filetype = "oil", highlight = "WinBar", separator = true, text = "Explorer", text_align = "left" },
        },
        separator_style = "thin",
        show_buffer_close_icons = false,
        show_buffer_icons = true,
        show_close_icon = false,
    },
})

require("blink-cmp").setup({
    appearance = { nerd_font_variant = "mono" },
    completion = { documentation = { auto_show = true } },
    keymap = { preset = "default" },
    sources = { default = { "lsp", "path", "snippets", "buffer" } },
})

local function __nixvim_lsp_on_attach(client, bufnr, event) end

vim.lsp.handlers["client/registerCapability"] = (function(overridden)
    return function(err, res, ctx, ...)
        local result = overridden(err, res, ctx, ...)
        local client = vim.lsp.get_client_by_id(ctx.client_id)
        if client == nil then
            return result
        end

        for bufnr, _ in pairs(client.attached_buffers) do
            __nixvim_lsp_on_attach(client, bufnr, {
                buf = bufnr,
                data = {
                    client_id = client.id,
                },
            })
        end

        return result
    end
end)(vim.lsp.handlers["client/registerCapability"])

-- Set up keybinds {{{
do
    local __nixvim_binds = {
        {
            action = function()
                require("which-key").show({ global = false })
            end,
            key = "<leader>?",
            mode = "n",
            options = { desc = "Buffer Keymaps", remap = false, silent = true },
        },
        {
            action = function()
                require("flash").jump()
            end,
            key = "<leader>j",
            mode = "n",
            options = { desc = "Flash Jump", remap = false, silent = true },
        },
        {
            action = function()
                require("flash").treesitter()
            end,
            key = "<leader>J",
            mode = "n",
            options = { desc = "Flash Treesitter", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope buffers sort_mru=true sort_lastused=true<cr>",
            key = "<leader>,",
            mode = "n",
            options = { desc = "Switch Buffer", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").live_grep({ cwd = require("project").current_project() or vim.uv.cwd() })
            end,
            key = "<leader>/",
            mode = "n",
            options = { desc = "Grep Project", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope command_history<cr>",
            key = "<leader>:",
            mode = "n",
            options = { desc = "Command History", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").find_files({ cwd = require("project").current_project() or vim.uv.cwd() })
            end,
            key = "<leader><space>",
            mode = "n",
            options = { desc = "Find Files in Project", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope buffers sort_mru=true sort_lastused=true ignore_current_buffer=true<cr>",
            key = "<leader>fb",
            mode = "n",
            options = { desc = "Buffers", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope buffers<cr>",
            key = "<leader>fB",
            mode = "n",
            options = { desc = "All Buffers", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").find_files({ cwd = require("project").current_project() or vim.uv.cwd() })
            end,
            key = "<leader>ff",
            mode = "n",
            options = { desc = "Find Files in Project", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").find_files({ cwd = vim.uv.cwd() })
            end,
            key = "<leader>fF",
            mode = "n",
            options = { desc = "Find Files in cwd", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").git_files({ cwd = require("project").current_project() or vim.uv.cwd() })
            end,
            key = "<leader>fg",
            mode = "n",
            options = { desc = "Find Git Files", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope projects<cr>",
            key = "<leader>fp",
            mode = "n",
            options = { desc = "Projects", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope oldfiles<cr>",
            key = "<leader>fr",
            mode = "n",
            options = { desc = "Recent Files", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").oldfiles({ cwd = vim.uv.cwd(), only_cwd = true })
            end,
            key = "<leader>fR",
            mode = "n",
            options = { desc = "Recent Files in cwd", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope git_commits<cr>",
            key = "<leader>gc",
            mode = "n",
            options = { desc = "Git Commits", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope git_commits<cr>",
            key = "<leader>gl",
            mode = "n",
            options = { desc = "Git Log", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope git_status<cr>",
            key = "<leader>gs",
            mode = "n",
            options = { desc = "Git Status", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope git_stash<cr>",
            key = "<leader>gS",
            mode = "n",
            options = { desc = "Git Stash", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope search_history<cr>",
            key = "<leader>s/",
            mode = "n",
            options = { desc = "Search History", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope autocommands<cr>",
            key = "<leader>sa",
            mode = "n",
            options = { desc = "Auto Commands", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope current_buffer_fuzzy_find<cr>",
            key = "<leader>sb",
            mode = "n",
            options = { desc = "Buffer Lines", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope command_history<cr>",
            key = "<leader>sc",
            mode = "n",
            options = { desc = "Command History", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope commands<cr>",
            key = "<leader>sC",
            mode = "n",
            options = { desc = "Commands", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope diagnostics<cr>",
            key = "<leader>sd",
            mode = "n",
            options = { desc = "Diagnostics", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope diagnostics bufnr=0<cr>",
            key = "<leader>sD",
            mode = "n",
            options = { desc = "Buffer Diagnostics", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").live_grep({ cwd = require("project").current_project() or vim.uv.cwd() })
            end,
            key = "<leader>sg",
            mode = "n",
            options = { desc = "Grep Project", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").live_grep({ cwd = vim.uv.cwd() })
            end,
            key = "<leader>sG",
            mode = "n",
            options = { desc = "Grep cwd", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope help_tags<cr>",
            key = "<leader>sh",
            mode = "n",
            options = { desc = "Help Pages", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope highlights<cr>",
            key = "<leader>sH",
            mode = "n",
            options = { desc = "Highlight Groups", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope jumplist<cr>",
            key = "<leader>sj",
            mode = "n",
            options = { desc = "Jumplist", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope keymaps<cr>",
            key = "<leader>sk",
            mode = "n",
            options = { desc = "Keymaps", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope loclist<cr>",
            key = "<leader>sl",
            mode = "n",
            options = { desc = "Location List", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope man_pages<cr>",
            key = "<leader>sM",
            mode = "n",
            options = { desc = "Man Pages", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope marks<cr>",
            key = "<leader>sm",
            mode = "n",
            options = { desc = "Marks", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope vim_options<cr>",
            key = "<leader>so",
            mode = "n",
            options = { desc = "Options", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope quickfix<cr>",
            key = "<leader>sq",
            mode = "n",
            options = { desc = "Quickfix List", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope resume<cr>",
            key = "<leader>sR",
            mode = "n",
            options = { desc = "Resume Search", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope lsp_document_symbols<cr>",
            key = "<leader>ss",
            mode = "n",
            options = { desc = "Document Symbols", remap = false, silent = true },
        },
        {
            action = "<cmd>Telescope lsp_dynamic_workspace_symbols<cr>",
            key = "<leader>sS",
            mode = "n",
            options = { desc = "Workspace Symbols", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").grep_string({
                    cwd = require("project").current_project() or vim.uv.cwd(),
                    word_match = "-w",
                })
            end,
            key = "<leader>sw",
            mode = "n",
            options = { desc = "Search Word in Project", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").grep_string({ cwd = vim.uv.cwd(), word_match = "-w" })
            end,
            key = "<leader>sW",
            mode = "n",
            options = { desc = "Search Word in cwd", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").grep_string({ cwd = require("project").current_project() or vim.uv.cwd() })
            end,
            key = "<leader>sw",
            mode = "x",
            options = { desc = "Search Selection in Project", remap = false, silent = true },
        },
        {
            action = function()
                require("telescope.builtin").grep_string({ cwd = vim.uv.cwd() })
            end,
            key = "<leader>sW",
            mode = "x",
            options = { desc = "Search Selection in cwd", remap = false, silent = true },
        },
        {
            action = "<cmd>GrugFar<cr>",
            key = "<leader>sr",
            mode = { "n", "x" },
            options = { desc = "Search and Replace", remap = false, silent = true },
        },
        {
            action = function()
                if vim.wo.diff then
                    vim.cmd.normal({ "]c", bang = true })
                else
                    require("gitsigns").nav_hunk("next")
                end
            end,
            key = "]h",
            mode = "n",
            options = { desc = "Next Hunk", remap = false, silent = true },
        },
        {
            action = function()
                if vim.wo.diff then
                    vim.cmd.normal({ "[c", bang = true })
                else
                    require("gitsigns").nav_hunk("prev")
                end
            end,
            key = "[h",
            mode = "n",
            options = { desc = "Previous Hunk", remap = false, silent = true },
        },
        {
            action = function()
                require("gitsigns").nav_hunk("last")
            end,
            key = "]H",
            mode = "n",
            options = { desc = "Last Hunk", remap = false, silent = true },
        },
        {
            action = function()
                require("gitsigns").nav_hunk("first")
            end,
            key = "[H",
            mode = "n",
            options = { desc = "First Hunk", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns stage_hunk<cr>",
            key = "<leader>ghs",
            mode = { "n", "x" },
            options = { desc = "Stage Hunk", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns reset_hunk<cr>",
            key = "<leader>ghr",
            mode = { "n", "x" },
            options = { desc = "Reset Hunk", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns stage_buffer<cr>",
            key = "<leader>ghS",
            mode = "n",
            options = { desc = "Stage Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns undo_stage_hunk<cr>",
            key = "<leader>ghu",
            mode = "n",
            options = { desc = "Undo Stage Hunk", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns reset_buffer<cr>",
            key = "<leader>ghR",
            mode = "n",
            options = { desc = "Reset Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns preview_hunk_inline<cr>",
            key = "<leader>ghp",
            mode = "n",
            options = { desc = "Preview Hunk", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns blame_line full=true<cr>",
            key = "<leader>ghb",
            mode = "n",
            options = { desc = "Blame Line", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns blame<cr>",
            key = "<leader>ghB",
            mode = "n",
            options = { desc = "Blame Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns diffthis<cr>",
            key = "<leader>ghd",
            mode = "n",
            options = { desc = "Diff This", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns diffthis ~<cr>",
            key = "<leader>ghD",
            mode = "n",
            options = { desc = "Diff This Against HEAD", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble diagnostics toggle<cr>",
            key = "<leader>xx",
            mode = "n",
            options = { desc = "Diagnostics", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
            key = "<leader>xX",
            mode = "n",
            options = { desc = "Buffer Diagnostics", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble symbols toggle<cr>",
            key = "<leader>cs",
            mode = "n",
            options = { desc = "Symbols", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble lsp toggle<cr>",
            key = "<leader>cS",
            mode = "n",
            options = { desc = "LSP Definitions and References", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble loclist toggle<cr>",
            key = "<leader>xL",
            mode = "n",
            options = { desc = "Location List", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble qflist toggle<cr>",
            key = "<leader>xQ",
            mode = "n",
            options = { desc = "Quickfix List", remap = false, silent = true },
        },
        {
            action = function()
                require("todo-comments").jump_next()
            end,
            key = "]t",
            mode = "n",
            options = { desc = "Next Todo", remap = false, silent = true },
        },
        {
            action = function()
                require("todo-comments").jump_prev()
            end,
            key = "[t",
            mode = "n",
            options = { desc = "Previous Todo", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble todo toggle<cr>",
            key = "<leader>xt",
            mode = "n",
            options = { desc = "Todo List", remap = false, silent = true },
        },
        {
            action = "<cmd>Trouble todo toggle filter = {tag = {TODO,FIX,FIXME}}<cr>",
            key = "<leader>xT",
            mode = "n",
            options = { desc = "Todo/Fix/Fixme List", remap = false, silent = true },
        },
        {
            action = "<cmd>TodoTelescope<cr>",
            key = "<leader>st",
            mode = "n",
            options = { desc = "Todo Search", remap = false, silent = true },
        },
        {
            action = "<cmd>TodoTelescope keywords=TODO,FIX,FIXME<cr>",
            key = "<leader>sT",
            mode = "n",
            options = { desc = "Todo/Fix/Fixme Search", remap = false, silent = true },
        },
        {
            action = function()
                require("noice").cmd("last")
            end,
            key = "<leader>snl",
            mode = "n",
            options = { desc = "Noice Last Message", remap = false, silent = true },
        },
        {
            action = function()
                require("noice").cmd("history")
            end,
            key = "<leader>snh",
            mode = "n",
            options = { desc = "Noice History", remap = false, silent = true },
        },
        {
            action = function()
                require("noice").cmd("all")
            end,
            key = "<leader>sna",
            mode = "n",
            options = { desc = "Noice All Messages", remap = false, silent = true },
        },
        {
            action = function()
                require("noice").cmd("dismiss")
            end,
            key = "<leader>snd",
            mode = "n",
            options = { desc = "Dismiss Noice Messages", remap = false, silent = true },
        },
        {
            action = function()
                require("noice").cmd("pick")
            end,
            key = "<leader>snt",
            mode = "n",
            options = { desc = "Noice Message Picker", remap = false, silent = true },
        },
        {
            action = function()
                Snacks.notifier.show_history()
            end,
            key = "<leader>n",
            mode = "n",
            options = { desc = "Notification History", remap = false, silent = true },
        },
        {
            action = function()
                Snacks.notifier.hide()
            end,
            key = "<leader>un",
            mode = "n",
            options = { desc = "Dismiss Notifications", remap = false, silent = true },
        },
        {
            action = function()
                require("persistence").load()
            end,
            key = "<leader>qs",
            mode = "n",
            options = { desc = "Restore Session", remap = false, silent = true },
        },
        {
            action = function()
                require("persistence").select()
            end,
            key = "<leader>qS",
            mode = "n",
            options = { desc = "Select Session", remap = false, silent = true },
        },
        {
            action = function()
                require("persistence").load({ last = true })
            end,
            key = "<leader>ql",
            mode = "n",
            options = { desc = "Restore Last Session", remap = false, silent = true },
        },
        {
            action = function()
                require("persistence").stop()
            end,
            key = "<leader>qd",
            mode = "n",
            options = { desc = "Do Not Save Session", remap = false, silent = true },
        },
        {
            action = "<cmd>MarkdownPreviewToggle<cr>",
            key = "<leader>cp",
            mode = "n",
            options = { desc = "Toggle Markdown Preview", remap = false, silent = true },
        },
        {
            action = vim.lsp.buf.declaration,
            key = "gD",
            mode = "n",
            options = { desc = "Go to Declaration", remap = false, silent = true },
        },
        {
            action = vim.lsp.buf.signature_help,
            key = "gK",
            mode = "n",
            options = { desc = "Signature Help", remap = false, silent = true },
        },
        {
            action = vim.lsp.buf.signature_help,
            key = "<C-k>",
            mode = "i",
            options = { desc = "Signature Help", remap = false, silent = true },
        },
        {
            action = vim.lsp.buf.code_action,
            key = "<leader>ca",
            mode = "x",
            options = { desc = "Code Action", remap = false, silent = true },
        },
        {
            action = function()
                require("conform").format({ async = true, lsp_format = "fallback" })
            end,
            key = "<leader>cf",
            mode = { "n", "x" },
            options = { desc = "Format", remap = false, silent = true },
        },
        {
            action = "<cmd>LspInfo<cr>",
            key = "<leader>cl",
            mode = "n",
            options = { desc = "LSP Info", remap = false, silent = true },
        },
        {
            action = vim.lsp.codelens.run,
            key = "<leader>cc",
            mode = { "n", "x" },
            options = { desc = "Run Codelens", remap = false, silent = true },
        },
        {
            action = vim.lsp.codelens.refresh,
            key = "<leader>cC",
            mode = "n",
            options = { desc = "Refresh Codelens", remap = false, silent = true },
        },
        {
            action = vim.diagnostic.open_float,
            key = "<leader>cd",
            mode = "n",
            options = { desc = "Line Diagnostics", remap = false, silent = true },
        },
        {
            action = function()
                vim.diagnostic.jump({
                    count = 1 * vim.v.count1,
                    severity = nil,
                    float = true,
                })
            end,
            key = "]d",
            mode = "n",
            options = { desc = "Next Diagnostic", remap = false, silent = true },
        },
        {
            action = function()
                vim.diagnostic.jump({
                    count = -1 * vim.v.count1,
                    severity = nil,
                    float = true,
                })
            end,
            key = "[d",
            mode = "n",
            options = { desc = "Previous Diagnostic", remap = false, silent = true },
        },
        {
            action = function()
                vim.diagnostic.jump({
                    count = 1 * vim.v.count1,
                    severity = vim.diagnostic.severity.ERROR,
                    float = true,
                })
            end,
            key = "]e",
            mode = "n",
            options = { desc = "Next Error", remap = false, silent = true },
        },
        {
            action = function()
                vim.diagnostic.jump({
                    count = -1 * vim.v.count1,
                    severity = vim.diagnostic.severity.ERROR,
                    float = true,
                })
            end,
            key = "[e",
            mode = "n",
            options = { desc = "Previous Error", remap = false, silent = true },
        },
        {
            action = function()
                vim.diagnostic.jump({
                    count = 1 * vim.v.count1,
                    severity = vim.diagnostic.severity.WARN,
                    float = true,
                })
            end,
            key = "]w",
            mode = "n",
            options = { desc = "Next Warning", remap = false, silent = true },
        },
        {
            action = function()
                vim.diagnostic.jump({
                    count = -1 * vim.v.count1,
                    severity = vim.diagnostic.severity.WARN,
                    float = true,
                })
            end,
            key = "[w",
            mode = "n",
            options = { desc = "Previous Warning", remap = false, silent = true },
        },
        { action = "h", key = "k", mode = { "n", "v" }, options = { desc = "Move Left", remap = false, silent = true } },
        { action = "j", key = "t", mode = { "n", "v" }, options = { desc = "Move Down", remap = false, silent = true } },
        { action = "k", key = "n", mode = { "n", "v" }, options = { desc = "Move Up", remap = false, silent = true } },
        {
            action = "l",
            key = "s",
            mode = { "n", "v" },
            options = { desc = "Move Right", remap = false, silent = true },
        },
        {
            action = "n",
            key = "h",
            mode = { "n", "v" },
            options = { desc = "Next Search Result", remap = false, silent = true },
        },
        {
            action = "s",
            key = "l",
            mode = { "n", "v" },
            options = { desc = "Substitute Character", remap = false, silent = true },
        },
        {
            action = "<cmd>w<cr><esc>",
            key = "<C-s>",
            mode = { "i", "x", "n", "s" },
            options = { desc = "Save File", remap = false, silent = true },
        },
        {
            action = "<esc>",
            key = "jj",
            mode = "i",
            options = { desc = "Escape to Normal Mode", remap = false, silent = true },
        },
        {
            action = "<cmd>nohlsearch<cr><esc>",
            key = "<esc>",
            mode = "n",
            options = { desc = "Escape and Clear Search", remap = false, silent = true },
        },
        {
            action = ",<C-g>u",
            key = ",",
            mode = "i",
            options = { desc = "Insert Comma with Undo Break", remap = false, silent = true },
        },
        {
            action = ".<C-g>u",
            key = ".",
            mode = "i",
            options = { desc = "Insert Period with Undo Break", remap = false, silent = true },
        },
        {
            action = ";<C-g>u",
            key = ";",
            mode = "i",
            options = { desc = "Insert Semicolon with Undo Break", remap = false, silent = true },
        },
        { action = "<gv", key = "<", mode = "x", options = { desc = "Indent Left", remap = false, silent = true } },
        { action = ">gv", key = ">", mode = "x", options = { desc = "Indent Right", remap = false, silent = true } },
        {
            action = "<cmd>execute 'move .+' . v:count1<cr>==",
            key = "<A-j>",
            mode = "n",
            options = { desc = "Move Line Down", remap = false, silent = true },
        },
        {
            action = "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==",
            key = "<A-k>",
            mode = "n",
            options = { desc = "Move Line Up", remap = false, silent = true },
        },
        {
            action = "<esc><cmd>move .+1<cr>==gi",
            key = "<A-j>",
            mode = "i",
            options = { desc = "Move Line Down", remap = false, silent = true },
        },
        {
            action = "<esc><cmd>move .-2<cr>==gi",
            key = "<A-k>",
            mode = "i",
            options = { desc = "Move Line Up", remap = false, silent = true },
        },
        {
            action = ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv",
            key = "<A-j>",
            mode = "x",
            options = { desc = "Move Selection Down", remap = false, silent = true },
        },
        {
            action = ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv",
            key = "<A-k>",
            mode = "x",
            options = { desc = "Move Selection Up", remap = false, silent = true },
        },
        {
            action = "<cmd>wincmd h<cr>",
            key = "<C-k>",
            mode = "n",
            options = { desc = "Go to Left Window", remap = false, silent = true },
        },
        {
            action = "<cmd>wincmd j<cr>",
            key = "<C-t>",
            mode = "n",
            options = { desc = "Go to Lower Window", remap = false, silent = true },
        },
        {
            action = "<cmd>wincmd k<cr>",
            key = "<C-n>",
            mode = "n",
            options = { desc = "Go to Upper Window", remap = false, silent = true },
        },
        {
            action = "<cmd>wincmd l<cr>",
            key = "<C-l>",
            mode = "n",
            options = { desc = "Go to Right Window", remap = false, silent = true },
        },
        {
            action = "<cmd>resize +2<cr>",
            key = "<C-Up>",
            mode = "n",
            options = { desc = "Increase Window Height", remap = false, silent = true },
        },
        {
            action = "<cmd>resize -2<cr>",
            key = "<C-Down>",
            mode = "n",
            options = { desc = "Decrease Window Height", remap = false, silent = true },
        },
        {
            action = "<cmd>vertical resize -2<cr>",
            key = "<C-Left>",
            mode = "n",
            options = { desc = "Decrease Window Width", remap = false, silent = true },
        },
        {
            action = "<cmd>vertical resize +2<cr>",
            key = "<C-Right>",
            mode = "n",
            options = { desc = "Increase Window Width", remap = false, silent = true },
        },
        {
            action = "<cmd>split<cr>",
            key = "<leader>-",
            mode = "n",
            options = { desc = "Split Window Below", remap = false, silent = true },
        },
        {
            action = "<cmd>vsplit<cr>",
            key = "<leader>|",
            mode = "n",
            options = { desc = "Split Window Right", remap = false, silent = true },
        },
        {
            action = "<cmd>close<cr>",
            key = "<leader>wd",
            mode = "n",
            options = { desc = "Delete Window", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineCyclePrev<cr>",
            key = "<S-h>",
            mode = "n",
            options = { desc = "Previous Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineCycleNext<cr>",
            key = "<S-l>",
            mode = "n",
            options = { desc = "Next Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineCyclePrev<cr>",
            key = "[b",
            mode = "n",
            options = { desc = "Previous Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineCycleNext<cr>",
            key = "]b",
            mode = "n",
            options = { desc = "Next Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineMovePrev<cr>",
            key = "[B",
            mode = "n",
            options = { desc = "Move Buffer Left", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineMoveNext<cr>",
            key = "]B",
            mode = "n",
            options = { desc = "Move Buffer Right", remap = false, silent = true },
        },
        {
            action = "<cmd>buffer #<cr>",
            key = "<leader>bb",
            mode = "n",
            options = { desc = "Switch to Other Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>buffer #<cr>",
            key = "<leader>`",
            mode = "n",
            options = { desc = "Switch to Other Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>lua Snacks.bufdelete()<cr>",
            key = "<leader>bd",
            mode = "n",
            options = { desc = "Delete Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>lua Snacks.bufdelete.other()<cr>",
            key = "<leader>bo",
            mode = "n",
            options = { desc = "Delete Other Buffers", remap = false, silent = true },
        },
        {
            action = "<cmd>lua Snacks.bufdelete.invisible()<cr>",
            key = "<leader>bi",
            mode = "n",
            options = { desc = "Delete Invisible Buffers", remap = false, silent = true },
        },
        {
            action = "<cmd>bdelete<cr>",
            key = "<leader>bD",
            mode = "n",
            options = { desc = "Delete Buffer and Window", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineTogglePin<cr>",
            key = "<leader>bp",
            mode = "n",
            options = { desc = "Toggle Buffer Pin", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGroupClose ungrouped<cr>",
            key = "<leader>bP",
            mode = "n",
            options = { desc = "Delete Non-Pinned Buffers", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineCloseRight<cr>",
            key = "<leader>br",
            mode = "n",
            options = { desc = "Delete Buffers to the Right", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineCloseLeft<cr>",
            key = "<leader>bl",
            mode = "n",
            options = { desc = "Delete Buffers to the Left", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLinePick<cr>",
            key = "<leader>bj",
            mode = "n",
            options = { desc = "Pick Buffer", remap = false, silent = true },
        },
        {
            action = "<cmd>Oil<cr>",
            key = "-",
            mode = "n",
            options = { desc = "Open Parent Directory", remap = false, silent = true },
        },
        {
            action = "<cmd>OilSidebarFocus<cr>",
            key = "<leader>e",
            mode = "n",
            options = { desc = "Focus Explorer", remap = false, silent = true },
        },
        {
            action = "<cmd>OilMainFocus<cr>",
            key = "<leader>m",
            mode = "n",
            options = { desc = "Focus Editor", remap = false, silent = true },
        },
        {
            action = "<cmd>enew<cr>",
            key = "<leader>fn",
            mode = "n",
            options = { desc = "New File", remap = false, silent = true },
        },
        {
            action = "<cmd>qa<cr>",
            key = "<leader>qq",
            mode = "n",
            options = { desc = "Quit All", remap = false, silent = true },
        },
        {
            action = "<cmd>nohlsearch<bar>diffupdate<bar>normal! <C-l><cr>",
            key = "<leader>ur",
            mode = "n",
            options = { desc = "Redraw and Clear Search", remap = false, silent = true },
        },
        {
            action = function()
                local ok, err = pcall(vim.cmd.cprev)
                if not ok then
                    vim.notify(err, vim.log.levels.ERROR)
                end
            end,
            key = "[q",
            mode = "n",
            options = { desc = "Previous Quickfix Item", remap = false, silent = true },
        },
        {
            action = function()
                local ok, err = pcall(vim.cmd.cnext)
                if not ok then
                    vim.notify(err, vim.log.levels.ERROR)
                end
            end,
            key = "]q",
            mode = "n",
            options = { desc = "Next Quickfix Item", remap = false, silent = true },
        },
        {
            action = function()
                local open = vim.fn.getloclist(0, { winid = 0 }).winid ~= 0
                vim.cmd(open and "lclose" or "lopen")
            end,
            key = "<leader>xl",
            mode = "n",
            options = { desc = "Location List", remap = false, silent = true },
        },
        {
            action = function()
                local open = vim.fn.getqflist({ winid = 0 }).winid ~= 0
                vim.cmd(open and "cclose" or "copen")
            end,
            key = "<leader>xq",
            mode = "n",
            options = { desc = "Quickfix List", remap = false, silent = true },
        },
        {
            action = "<cmd>tablast<cr>",
            key = "<leader><tab>l",
            mode = "n",
            options = { desc = "Last Tab", remap = false, silent = true },
        },
        {
            action = "<cmd>tabonly<cr>",
            key = "<leader><tab>o",
            mode = "n",
            options = { desc = "Close Other Tabs", remap = false, silent = true },
        },
        {
            action = "<cmd>tabfirst<cr>",
            key = "<leader><tab>f",
            mode = "n",
            options = { desc = "First Tab", remap = false, silent = true },
        },
        {
            action = "<cmd>tabnew<cr>",
            key = "<leader><tab><tab>",
            mode = "n",
            options = { desc = "New Tab", remap = false, silent = true },
        },
        {
            action = "<cmd>tabnext<cr>",
            key = "<leader><tab>]",
            mode = "n",
            options = { desc = "Next Tab", remap = false, silent = true },
        },
        {
            action = "<cmd>tabclose<cr>",
            key = "<leader><tab>d",
            mode = "n",
            options = { desc = "Close Tab", remap = false, silent = true },
        },
        {
            action = "<cmd>tabprevious<cr>",
            key = "<leader><tab>[",
            mode = "n",
            options = { desc = "Previous Tab", remap = false, silent = true },
        },
        {
            action = function()
                vim.opt_local.spell = not vim.opt_local.spell:get()
            end,
            key = "<leader>us",
            mode = "n",
            options = { desc = "Toggle Spelling", remap = false, silent = true },
        },
        {
            action = function()
                vim.opt_local.wrap = not vim.opt_local.wrap:get()
            end,
            key = "<leader>uw",
            mode = "n",
            options = { desc = "Toggle Wrap", remap = false, silent = true },
        },
        {
            action = function()
                vim.opt_local.relativenumber = not vim.opt_local.relativenumber:get()
            end,
            key = "<leader>uL",
            mode = "n",
            options = { desc = "Toggle Relative Number", remap = false, silent = true },
        },
        {
            action = function()
                vim.opt_local.number = not vim.opt_local.number:get()
            end,
            key = "<leader>ul",
            mode = "n",
            options = { desc = "Toggle Line Number", remap = false, silent = true },
        },
        {
            action = function()
                vim.diagnostic.enable(not vim.diagnostic.is_enabled())
            end,
            key = "<leader>ud",
            mode = "n",
            options = { desc = "Toggle Diagnostics", remap = false, silent = true },
        },
        {
            action = function()
                vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
            end,
            key = "<leader>uh",
            mode = "n",
            options = { desc = "Toggle Inlay Hints", remap = false, silent = true },
        },
        {
            action = "<cmd>Gitsigns toggle_signs<cr>",
            key = "<leader>uG",
            mode = "n",
            options = { desc = "Toggle Git Signs", remap = false, silent = true },
        },
        {
            action = "<cmd>RenderMarkdown toggle<cr>",
            key = "<leader>um",
            mode = "n",
            options = { desc = "Toggle Render Markdown", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 1<cr>",
            key = "<leader>1",
            mode = "n",
            options = { desc = "Go to Buffer 1", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 2<cr>",
            key = "<leader>2",
            mode = "n",
            options = { desc = "Go to Buffer 2", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 3<cr>",
            key = "<leader>3",
            mode = "n",
            options = { desc = "Go to Buffer 3", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 4<cr>",
            key = "<leader>4",
            mode = "n",
            options = { desc = "Go to Buffer 4", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 5<cr>",
            key = "<leader>5",
            mode = "n",
            options = { desc = "Go to Buffer 5", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 6<cr>",
            key = "<leader>6",
            mode = "n",
            options = { desc = "Go to Buffer 6", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 7<cr>",
            key = "<leader>7",
            mode = "n",
            options = { desc = "Go to Buffer 7", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 8<cr>",
            key = "<leader>8",
            mode = "n",
            options = { desc = "Go to Buffer 8", remap = false, silent = true },
        },
        {
            action = "<cmd>BufferLineGoToBuffer 9<cr>",
            key = "<leader>9",
            mode = "n",
            options = { desc = "Go to Buffer 9", remap = false, silent = true },
        },
    }
    for i, map in ipairs(__nixvim_binds) do
        vim.keymap.set(map.mode, map.key, map.action, map.options)
    end
end
-- }}}

-- LSP {{{
do
    vim.lsp.inlay_hint.enable(true)
    local __lspCapabilities = function()
        local capabilities = vim.lsp.protocol.make_client_capabilities()

        -- Capabilities configuration for blink-cmp
        capabilities = require("blink-cmp").get_lsp_capabilities(capabilities)

        return capabilities
    end

    local __setup = { capabilities = __lspCapabilities() }

    local __wrapConfig = function(cfg)
        if cfg == nil then
            cfg = __setup
        else
            cfg = vim.tbl_extend("keep", cfg, __setup)
        end
        return cfg
    end

    vim.lsp.config("bashls", __wrapConfig({}))
    vim.lsp.enable("bashls")
    vim.lsp.config(
        "gopls",
        __wrapConfig({
            settings = {
                gopls = {
                    analyses = { nilness = true, shadow = true, unusedparams = true, unusedwrite = true, useany = true },
                    completeUnimported = true,
                    gofumpt = true,
                    hints = {
                        assignVariableTypes = true,
                        compositeLiteralFields = true,
                        compositeLiteralTypes = true,
                        constantValues = true,
                        functionTypeParameters = true,
                        parameterNames = true,
                        rangeVariableTypes = true,
                    },
                    staticcheck = true,
                    usePlaceholders = true,
                },
            },
        })
    )
    vim.lsp.enable("gopls")
    vim.lsp.config(
        "jsonls",
        __wrapConfig({
            settings = { json = { schemas = require("schemastore").json.schemas({}), validate = { enable = true } } },
        })
    )
    vim.lsp.enable("jsonls")
    vim.lsp.config(
        "lua_ls",
        __wrapConfig({
            settings = {
                Lua = {
                    diagnostics = { globals = { "vim" } },
                    telemetry = { enable = false },
                    workspace = { checkThirdParty = false },
                },
            },
        })
    )
    vim.lsp.enable("lua_ls")
    vim.lsp.config(
        "pyright",
        __wrapConfig({ settings = { python = { analysis = { extraPaths = { "./" }, typeCheckingMode = "basic" } } } })
    )
    vim.lsp.enable("pyright")
    vim.lsp.config("taplo", __wrapConfig({}))
    vim.lsp.enable("taplo")
    local vue_executable = vim.fn.exepath("vue-language-server")
    local vue_resolved = vue_executable ~= "" and vim.uv.fs_realpath(vue_executable) or nil
    local vue_location
    if vue_resolved then
        local parent = vim.fs.dirname(vim.fs.dirname(vue_resolved))
        for _, candidate in ipairs({ parent, parent .. "/lib/language-tools/packages/language-server" }) do
            if vim.uv.fs_stat(candidate .. "/node_modules/@vue/typescript-plugin/package.json") then
                vue_location = candidate
                break
            end
        end
    end
    local ts_filetypes = {
        "javascript", "javascriptreact", "javascript.jsx", "typescript", "typescriptreact", "typescript.tsx",
    }
    local ts_options = { filetypes = ts_filetypes }
    if vue_location then
        table.insert(ts_filetypes, "vue")
        ts_options.init_options = {
            plugins = { { name = "@vue/typescript-plugin", location = vue_location, languages = { "vue" } } },
        }
    else
        vim.notify("Vue TypeScript plugin not found; Vue LSP integration disabled", vim.log.levels.WARN)
    end
    vim.lsp.config("ts_ls", __wrapConfig(ts_options))
    vim.lsp.enable("ts_ls")
    if vue_location then
        vim.lsp.config("vue_ls", __wrapConfig({}))
        vim.lsp.enable("vue_ls")
    end
    vim.lsp.config(
        "yamlls",
        __wrapConfig({
            settings = {
                yaml = {
                    schemaStore = { enable = false, url = "" },
                    schemas = require("schemastore").yaml.schemas({}),
                },
            },
        })
    )
    vim.lsp.enable("yamlls")
end
-- }}}

-- Set up autogroups {{
do
    local __nixvim_autogroups = { nixvim_binds_LspAttach = { clear = true }, nixvim_lsp_on_attach = { clear = false } }

    for group_name, options in pairs(__nixvim_autogroups) do
        vim.api.nvim_create_augroup(group_name, options)
    end
end
-- }}
-- Set up autocommands {{
do
    local __nixvim_autocommands = {
        {
            callback = function()
                require("lint").try_lint()
            end,
            event = "BufWritePost",
        },
        {
            callback = function(event)
                do
                    -- client and bufnr are supplied to the builtin `on_attach` callback,
                    -- so make them available in scope for our global `onAttach` impl
                    local client = vim.lsp.get_client_by_id(event.data.client_id)
                    if client == nil then
                        return
                    end

                    __nixvim_lsp_on_attach(client, event.buf, event)
                end
            end,
            desc = "Run LSP onAttach",
            event = "LspAttach",
            group = "nixvim_lsp_on_attach",
        },
        {
            callback = function(args)
                do
                    local __nixvim_binds = {
                        {
                            action = vim.diagnostic.goto_prev,
                            key = "[d",
                            mode = "n",
                            options = { desc = "Lsp diagnostic goto_prev", silent = true },
                        },
                        {
                            action = vim.diagnostic.goto_next,
                            key = "]d",
                            mode = "n",
                            options = { desc = "Lsp diagnostic goto_next", silent = true },
                        },
                        {
                            action = vim.lsp.buf.code_action,
                            key = "<leader>ca",
                            mode = "n",
                            options = { desc = "Lsp buf code_action", silent = true },
                        },
                        {
                            action = vim.lsp.buf.rename,
                            key = "<leader>cr",
                            mode = "n",
                            options = { desc = "Lsp buf rename", silent = true },
                        },
                        {
                            action = vim.lsp.buf.hover,
                            key = "K",
                            mode = "n",
                            options = { desc = "Lsp buf hover", silent = true },
                        },
                        {
                            action = vim.lsp.buf.implementation,
                            key = "gI",
                            mode = "n",
                            options = { desc = "Lsp buf implementation", silent = true },
                        },
                        {
                            action = vim.lsp.buf.definition,
                            key = "gd",
                            mode = "n",
                            options = { desc = "Lsp buf definition", silent = true },
                        },
                        {
                            action = vim.lsp.buf.references,
                            key = "gr",
                            mode = "n",
                            options = { desc = "Lsp buf references", silent = true },
                        },
                        {
                            action = vim.lsp.buf.type_definition,
                            key = "gy",
                            mode = "n",
                            options = { desc = "Lsp buf type_definition", silent = true },
                        },
                    }

                    for i, map in ipairs(__nixvim_binds) do
                        local options = vim.tbl_extend("keep", map.options or {}, { buffer = args.buf })
                        vim.keymap.set(map.mode, map.key, map.action, options)
                    end
                end
            end,
            desc = "Load keymaps for LspAttach",
            event = "LspAttach",
            group = "nixvim_binds_LspAttach",
        },
    }

    for _, autocmd in ipairs(__nixvim_autocommands) do
        vim.api.nvim_create_autocmd(autocmd.event, {
            group = autocmd.group,
            pattern = autocmd.pattern,
            buffer = autocmd.buffer,
            desc = autocmd.desc,
            callback = autocmd.callback,
            command = autocmd.command,
            once = autocmd.once,
            nested = autocmd.nested,
        })
    end
end
-- }}

require("config.markdown")

require("config.oil_sidebar").setup()

require("go").setup({
    lsp_cfg = false,
    lsp_gofumpt = true,
    trouble = true,
    test_runner = "go",
})
