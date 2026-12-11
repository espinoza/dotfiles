-- Plugins are managed by the built-in vim.pack (Neovim 0.12).
-- Versions are pinned in nvim-pack-lock.json; update with :lua vim.pack.update()

-- Keep tree-sitter parsers in sync with nvim-treesitter after it updates
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "nvim-treesitter" and kind == "update" then
      if not ev.data.active then vim.cmd.packadd("nvim-treesitter") end
      vim.cmd("TSUpdate")
    end
  end,
})

local gh = function(repo) return "https://github.com/" .. repo end

vim.pack.add({
  -- theme and status bar
  { src = gh("catppuccin/nvim"), name = "catppuccin" },
  gh("nvim-lualine/lualine.nvim"),
  gh("nvim-tree/nvim-web-devicons"),

  -- file explorer (replaces NERDTree)
  gh("nvim-tree/nvim-tree.lua"),

  -- fuzzy finder
  gh("nvim-lua/plenary.nvim"),
  gh("nvim-telescope/telescope.nvim"),

  -- notes (Obsidian vault); community fork, latest release
  { src = gh("obsidian-nvim/obsidian.nvim"), version = vim.version.range("*") },
  -- renders markdown in the buffer (tables, headings, callouts, checkboxes);
  -- when it is installed obsidian.nvim turns its own UI off
  gh("MeanderingProgrammer/render-markdown.nvim"),

  -- git (gitsigns replaces signify, git-blame and git-messenger)
  gh("tpope/vim-fugitive"),
  gh("lewis6991/gitsigns.nvim"),

  -- syntax
  { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },

  -- language servers
  gh("neovim/nvim-lspconfig"),
}, { confirm = false })

-- theme
require("catppuccin").setup({
  flavour = "auto",
  background = { light = "latte", dark = "macchiato" },
})
vim.cmd.colorscheme("catppuccin")

require("lualine").setup({
  options = { theme = "auto" },
  extensions = { "nvim-tree", "fugitive" },
})

-- nvim-tree: same feel as the old NERDTree setup
require("nvim-tree").setup({
  view = { width = 28 },
  filters = { dotfiles = false, git_ignored = false }, -- show hidden and ignored files
  tab = { sync = { open = true } },                    -- open the existing tree on each new tab
  renderer = { group_empty = true },
})

require("telescope").setup({})

-- render-markdown: the line under the cursor shows the raw text for editing
require("render-markdown").setup({
  file_types = { "markdown" },
  completions = { lsp = { enabled = true } }, -- callout/checkbox completion
  latex = { enabled = false },                -- no math in the notes
})
require("gitsigns").setup({})

-- obsidian.nvim: only active inside the vault. Link completion comes from its
-- in-process LSP (obsidian-ls), picked up by the LspAttach autocmd in lsp.lua
require("obsidian").setup({
  legacy_commands = false, -- new :Obsidian <subcommand> syntax; option goes away in 4.0
  workspaces = {
    { name = "vault", path = "~/my-vault" },
  },
  picker = { name = "telescope.nvim" },
  -- don't add id/aliases/tags frontmatter to notes on save
  frontmatter = { enabled = false },
  -- render-markdown.nvim draws the notes
  ui = { enable = false },
})

-- vault notes: conceal for links, and wrapped lines for prose
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  pattern = vim.fn.expand("~/my-vault") .. "/*.md",
  callback = function()
    vim.opt_local.conceallevel = 2
    -- prose: wrap long lines at word boundaries, keeping list indentation
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
  end,
})

-- tree-sitter: parsers are installed once (async) and then reused
local parsers = {
  "c_sharp", "ruby", "python", "embedded_template",
  "lua", "vim", "vimdoc", "query", "bash",
  "json", "yaml", "toml", "sql", "markdown", "markdown_inline",
  "html", "css", "javascript", "typescript", "tsx",
  "dockerfile", "gitcommit", "diff",
}
require("nvim-treesitter").install(parsers)

vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    if not pcall(vim.treesitter.start, ev.buf) then return end
    -- Tree-sitter indentation only where the parser ships indent rules
    -- (C# doesn't, so it keeps Neovim's built-in cindent)
    local lang = vim.treesitter.language.get_lang(vim.bo[ev.buf].filetype)
    if lang and vim.treesitter.query.get(lang, "indents") then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})
