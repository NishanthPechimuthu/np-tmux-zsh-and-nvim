vim.g.mapleader = " "
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

local o = vim.opt
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = "yes"
o.termguicolors = true
o.showmode = false
o.wrap = false
o.scrolloff = 8
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.ignorecase = true
o.smartcase = true
o.splitright = true
o.splitbelow = true
o.undofile = true
o.clipboard = "unnamedplus"

local map = vim.keymap.set
map("n", "<Esc>", "<cmd>nohlsearch<CR>")
map("n", "<leader>w", "<cmd>write<CR>")
map("n", "<leader>q", "<cmd>quit<CR>")
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function() vim.hl.on_yank() end,
})

-- Plugin manager
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
o.rtp:prepend(lazypath)

require("lazy").setup({
  { "folke/tokyonight.nvim", priority = 1000, config = function()
      vim.cmd.colorscheme("tokyonight-night")
    end },
  { "nvim-lualine/lualine.nvim", dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = { options = { theme = "tokyonight", globalstatus = true,
      component_separators = "", section_separators = "" } } },
  { "nvim-tree/nvim-tree.lua", dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = { { "<leader>e", "<cmd>NvimTreeToggle<CR>" } }, opts = {} },
  { "ibhagwan/fzf-lua", cmd = "FzfLua", opts = {},
    keys = {
      { "<leader>ff", "<cmd>FzfLua files<CR>" },
      { "<leader>fg", "<cmd>FzfLua live_grep<CR>" },
      { "<leader>fb", "<cmd>FzfLua buffers<CR>" },
    } },
  -- "master" is the branch that supports Neovim 0.11
  { "nvim-treesitter/nvim-treesitter", branch = "master", build = ":TSUpdate",
    config = function()
      require("nvim-treesitter.configs").setup({
        ensure_installed = { "bash", "c", "cpp", "lua", "python", "javascript",
          "typescript", "json", "yaml", "markdown", "markdown_inline" },
        highlight = { enable = true },
        indent = { enable = true },
      })
    end },
  { "saghen/blink.cmp", version = "1.*",
    opts = {
      keymap = { preset = "enter",
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" } },
      completion = { documentation = { auto_show = true } },
    } },
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },
  { "lewis6991/gitsigns.nvim", opts = {} },
  { "folke/which-key.nvim", event = "VeryLazy", opts = {} },
})

-- Errors and warnings
vim.diagnostic.config({ virtual_text = true, severity_sort = true })
map("n", "<leader>d", vim.diagnostic.open_float)

-- Language servers: enabled only if installed
local servers = {
  clangd = { cmd = { "clangd" }, filetypes = { "c", "cpp" } },
  pylsp = { cmd = { "pylsp" }, filetypes = { "python" } },
}
for name, cfg in pairs(servers) do
  if vim.fn.executable(cfg.cmd[1]) == 1 then
    cfg.root_markers = { ".git" }
    vim.lsp.config(name, cfg)
    vim.lsp.enable(name)
  end
end

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    map("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf })
    map("n", "<leader>rn", vim.lsp.buf.rename, { buffer = ev.buf })
  end,
})
