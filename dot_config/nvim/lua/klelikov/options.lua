local opt = vim.opt

-- UI
opt.number = true
opt.relativenumber = true
opt.cursorline = true
opt.signcolumn = 'yes'
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.showmode = false
opt.laststatus = 3
opt.pumheight = 10
opt.winborder = 'rounded'
opt.pumborder = 'rounded'

-- Editing
opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.smartindent = true
opt.wrap = false
opt.breakindent = true

-- Search
opt.ignorecase = true
opt.smartcase = true

-- Splits
opt.splitright = true
opt.splitbelow = true

-- Files
opt.swapfile = false
opt.undofile = true
opt.confirm = true
opt.exrc = true

-- System
opt.clipboard = 'unnamedplus'
opt.updatetime = 100
opt.timeoutlen = 300

-- Spelling
opt.spelllang = 'en_us'
opt.spell = true

-- Completion: built-in autocompletion from open buffers; buffers with a
-- language server switch to LSP completion instead (see lsp.lua)
opt.autocomplete = true
opt.complete = '.,w,b'
opt.shortmess:append('c') -- no "match 1 of 2" messages
opt.completeopt = 'menuone,noselect,popup,fuzzy'

-- Folds: treesitter by default, LSP when the server supports it (see lsp.lua)
opt.foldmethod = 'expr'
opt.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
opt.foldtext = ''
opt.foldlevel = 99
opt.foldlevelstart = 99
opt.foldcolumn = '1'
opt.fillchars = { fold = ' ', foldopen = '', foldclose = '', foldsep = ' ', foldinner = ' ' }

-- nvim-tree replaces netrw
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- New message/cmdline UI (replaces noice.nvim and nvim-notify)
require('vim._core.ui2').enable({})
