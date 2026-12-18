local function map(mode, lhs, rhs, desc, opts)
	vim.keymap.set(mode, lhs, rhs, vim.tbl_extend('force', { desc = desc, silent = true }, opts or {}))
end

map('i', 'jk', '<Esc>', 'Exit insert mode')
map('n', '<leader>nh', '<cmd>nohlsearch<CR>', 'Clear search highlights')
map('n', '<leader>h', '<cmd>WhichKey<CR>', 'Show keybinding help')

-- Windows (Ctrl+h/j/k/l navigation comes from vim-tmux-navigator)
map('n', '<A-h>', '<C-w>H', 'Move window left')
map('n', '<A-j>', '<C-w>J', 'Move window down')
map('n', '<A-k>', '<C-w>K', 'Move window up')
map('n', '<A-l>', '<C-w>L', 'Move window right')
map('n', '<A-Up>', '<cmd>resize -2<CR>', 'Decrease window height')
map('n', '<A-Down>', '<cmd>resize +2<CR>', 'Increase window height')
map('n', '<A-Left>', '<cmd>vertical resize -2<CR>', 'Decrease window width')
map('n', '<A-Right>', '<cmd>vertical resize +2<CR>', 'Increase window width')
map('n', '<leader>wq', '<C-w>q', 'Close window')
map('n', '<leader>ws', '<C-w>s', 'Split window horizontally')
map('n', '<leader>wv', '<C-w>v', 'Split window vertically')
map('n', '<leader>w=', '<C-w>=', 'Equal window sizes')
map('n', '<leader>wm', '<cmd>resize | vertical resize<CR>', 'Maximize current window')

-- Scrolling with centering
map('n', '<C-d>', '<C-d>zz', 'Scroll down half a page')
map('n', '<C-u>', '<C-u>zz', 'Scroll up half a page')

-- Replace word under cursor in the file
map(
	'n',
	'<leader>s',
	[[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]],
	'Replace word under cursor',
	{ silent = false }
)

-- Buffers
local function delete_hidden_buffers(force)
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.bo[buf].buflisted and vim.fn.bufwinnr(buf) == -1 then
			pcall(vim.api.nvim_buf_delete, buf, { force = force })
		end
	end
end
map('n', '<leader>bd', '<cmd>bdelete<CR>', 'Delete buffer')
map('n', '<leader>bn', '<cmd>bnext<CR>', 'Next buffer')
map('n', '<leader>bp', '<cmd>bprevious<CR>', 'Previous buffer')
map('n', '<leader>ba', function()
	delete_hidden_buffers(false)
end, 'Delete all hidden buffers')
map('n', '<leader>bA', function()
	delete_hidden_buffers(true)
end, 'Force delete all hidden buffers')

-- Tabs
map('n', '<leader>tn', '<cmd>$tabnew<CR>', 'New tab')
map('n', '<leader>tc', '<cmd>tabclose<CR>', 'Close tab')
map('n', '<leader>to', '<cmd>tabonly<CR>', 'Close all other tabs')
map('n', '<leader>tl', '<cmd>tabnext<CR>', 'Next tab')
map('n', '<leader>th', '<cmd>tabprevious<CR>', 'Previous tab')
for i = 1, 9 do
	map('n', '<A-' .. i .. '>', i .. 'gt', 'Go to tab ' .. i)
end
map('n', '<A-0>', '<cmd>tablast<CR>', 'Go to last tab')

-- Save / quit
map('n', '<leader>ww', '<cmd>write<CR>', 'Save file')
map('n', '<leader>wa', '<cmd>wall<CR>', 'Save all files')
map('n', '<leader>qq', '<cmd>quit<CR>', 'Quit')
map('n', '<leader>qa', '<cmd>qall<CR>', 'Quit all')
map('n', '<leader>qw', '<cmd>wq<CR>', 'Save and quit')

-- Whole-buffer helpers
map('n', '<leader>xy', '<cmd>%yank<CR>', 'Yank all text')
map('n', '<leader>xD', '<cmd>%delete _<CR>', 'Delete all text')
map('n', '<leader>ln', function()
	vim.o.relativenumber = not vim.o.relativenumber
end, 'Toggle relative line numbers')

-- Diagnostics lists (built-in quickfix instead of trouble.nvim)
map('n', '<leader>xw', function()
	vim.diagnostic.setqflist()
end, 'Workspace diagnostics')
map('n', '<leader>xd', function()
	vim.diagnostic.setloclist()
end, 'Document diagnostics')
map('n', '<leader>xq', '<cmd>copen<CR>', 'Open quickfix list')
map('n', '<leader>xl', '<cmd>lopen<CR>', 'Open location list')

-- Terminal
map('n', '<leader>Tt', '<cmd>terminal<CR>', 'Open terminal')
map('n', '<leader>Tv', '<cmd>vsplit | terminal<CR>', 'Open terminal in vertical split')
map('n', '<leader>Ts', '<cmd>split | terminal<CR>', 'Open terminal in horizontal split')
map('t', '<Esc>', [[<C-\><C-n>]], 'Exit terminal mode')

-- Built-in undo tree
map('n', '<leader>fu', '<cmd>Undotree<CR>', 'Undo tree')
