-- Plugins are managed by Neovim's built-in vim.pack.
--   :packupdate        review and apply updates
--   :packdel ++all     remove plugins no longer listed here
-- Versions are pinned in nvim-pack-lock.json next to init.lua.

local function gh(repo)
	return 'https://github.com/' .. repo
end

local function map(mode, lhs, rhs, desc)
	vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end

-- Re-compile treesitter parsers after the plugin updates
vim.api.nvim_create_autocmd('PackChanged', {
	callback = function(ev)
		if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then
			if not ev.data.active then
				vim.cmd.packadd('nvim-treesitter')
			end
			vim.cmd('TSUpdate')
		end
	end,
})

vim.pack.add({
	-- UI
	{ src = gh('catppuccin/nvim'), name = 'catppuccin' },
	gh('nvim-tree/nvim-web-devicons'),
	gh('folke/which-key.nvim'),
	gh('lukas-reineke/indent-blankline.nvim'),

	-- Treesitter
	gh('nvim-treesitter/nvim-treesitter'),
	gh('nvim-treesitter/nvim-treesitter-textobjects'),
	gh('nvim-treesitter/nvim-treesitter-context'),
	gh('windwp/nvim-ts-autotag'),
	gh('JoosepAlviste/nvim-ts-context-commentstring'),

	-- LSP servers and formatters (the LSP client itself is built in, see lsp.lua)
	gh('neovim/nvim-lspconfig'),
	gh('mason-org/mason.nvim'),
	gh('stevearc/conform.nvim'),

	-- Navigation
	gh('ibhagwan/fzf-lua'),
	gh('nvim-tree/nvim-tree.lua'),
	gh('cbochs/grapple.nvim'),
	gh('christoomey/vim-tmux-navigator'),
	gh('folke/flash.nvim'),
	gh('MagicDuck/grug-far.nvim'),

	-- Editing
	gh('kylechui/nvim-surround'),
	gh('windwp/nvim-autopairs'),
	gh('mg979/vim-visual-multi'),

	-- Git
	gh('lewis6991/gitsigns.nvim'),
	gh('tpope/vim-fugitive'),
}, { confirm = false, load = true })

-- Bundled with Neovim, just not loaded by default: provides :Undotree
vim.cmd.packadd('nvim.undotree')

-- ── Colorscheme ───────────────────────────────────────────
require('catppuccin').setup({ flavour = 'macchiato', transparent_background = true })
vim.cmd.colorscheme('catppuccin')

-- ── Treesitter ────────────────────────────────────────────
require('nvim-treesitter').install({
	'astro',
	'bash',
	'comment', -- highlights TODO / FIXME / NOTE in comments
	'css',
	'dockerfile',
	'gitcommit',
	'gitignore',
	'html',
	'javascript',
	'jsdoc',
	'json',
	'lua',
	'markdown',
	'markdown_inline',
	'prisma',
	'python',
	'regex',
	'ruby',
	'scss',
	'solidity',
	'sql',
	'toml',
	'tsx',
	'typescript',
	'vim',
	'vimdoc',
	'yaml',
})

vim.filetype.add({ extension = { mdx = 'mdx' } })
vim.treesitter.language.register('markdown', 'mdx')

vim.api.nvim_create_autocmd('FileType', {
	callback = function(ev)
		if pcall(vim.treesitter.start, ev.buf) then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})

require('treesitter-context').setup({ max_lines = 4 })
require('nvim-ts-autotag').setup()

-- JSX/TSX-aware comments for the built-in `gc` operator
require('ts_context_commentstring').setup({ enable_autocmd = false })
local get_option = vim.filetype.get_option
---@diagnostic disable-next-line: duplicate-set-field
vim.filetype.get_option = function(filetype, option)
	return option == 'commentstring' and require('ts_context_commentstring.internal').calculate_commentstring()
		or get_option(filetype, option)
end

-- Text objects: af/if function, ac/ic class, as scope; ]m [m ]] [[ to jump
require('nvim-treesitter-textobjects').setup({ select = { lookahead = true }, move = { set_jumps = true } })
local select = require('nvim-treesitter-textobjects.select')
local move = require('nvim-treesitter-textobjects.move')
for lhs, query in pairs({
	af = '@function.outer',
	['if'] = '@function.inner',
	ac = '@class.outer',
	ic = '@class.inner',
}) do
	map({ 'x', 'o' }, lhs, function()
		select.select_textobject(query, 'textobjects')
	end, 'Select ' .. query)
end
map({ 'x', 'o' }, 'as', function()
	select.select_textobject('@local.scope', 'locals')
end, 'Select scope')
for lhs, spec in pairs({
	[']m'] = { 'goto_next_start', '@function.outer' },
	[']M'] = { 'goto_next_end', '@function.outer' },
	['[m'] = { 'goto_previous_start', '@function.outer' },
	['[M'] = { 'goto_previous_end', '@function.outer' },
	[']]'] = { 'goto_next_start', '@class.outer' },
	[']['] = { 'goto_next_end', '@class.outer' },
	['[['] = { 'goto_previous_start', '@class.outer' },
	['[]'] = { 'goto_previous_end', '@class.outer' },
}) do
	map({ 'n', 'x', 'o' }, lhs, function()
		move[spec[1]](spec[2], 'textobjects')
	end, spec[1]:gsub('_', ' ') .. ' ' .. spec[2])
end

-- ── UI helpers ────────────────────────────────────────────
require('ibl').setup({ indent = { char = '┊' } })

local wk = require('which-key')
wk.setup({ plugins = { spelling = { enabled = true } } })
wk.add({
	{ '<leader>a', group = 'claude' },
	{ '<leader>b', group = 'buffer' },
	{ '<leader>e', group = 'explorer' },
	{ '<leader>f', group = 'find' },
	{ '<leader>g', group = 'git' },
	{ '<leader>l', group = 'lsp' },
	{ '<leader>m', group = 'marks/format' },
	{ '<leader>q', group = 'quit' },
	{ '<leader>r', group = 'find & replace' },
	{ '<leader>t', group = 'tab' },
	{ '<leader>T', group = 'terminal' },
	{ '<leader>w', group = 'window' },
	{ '<leader>x', group = 'diagnostics/lists' },
})

-- ── Fuzzy finder (fzf-lua, uses the fzf/fd/rg/bat/delta already installed) ──
local fzf = require('fzf-lua')
fzf.setup({
	keymap = { fzf = { ['ctrl-q'] = 'select-all+accept' } }, -- send everything to quickfix
})
fzf.register_ui_select()

map('n', '<leader>ff', fzf.files, 'Find files')
map('n', '<leader>fr', fzf.oldfiles, 'Recent files')
map('n', '<leader>fs', fzf.live_grep, 'Find string in cwd')
map('n', '<leader>fc', fzf.grep_cword, 'Find word under cursor')
map('n', '<leader>fb', fzf.buffers, 'Find buffers')
map('n', '<leader>fh', fzf.helptags, 'Find help')
map('n', '<leader>fk', fzf.keymaps, 'Find keymaps')
map('n', '<leader>fC', fzf.commands, 'Find commands')
map('n', '<leader>fy', fzf.registers, 'Find in registers (yank history)')
map('n', '<leader>f.', fzf.resume, 'Resume last picker')
map('n', '<leader>ft', function()
	fzf.grep({ search = [[\b(TODO|FIXME|HACK|NOTE|BUG)\b]], no_esc = true })
end, 'Find todos')

map('n', '<leader>ls', fzf.lsp_document_symbols, 'Document symbols')
map('n', '<leader>lS', fzf.lsp_live_workspace_symbols, 'Workspace symbols')
map('n', '<leader>lr', fzf.lsp_references, 'References')
map('n', '<leader>ld', fzf.lsp_definitions, 'Definitions')
map('n', '<leader>li', fzf.lsp_implementations, 'Implementations')
map('n', '<leader>lt', fzf.lsp_typedefs, 'Type definitions')

map('n', '<leader>gc', fzf.git_commits, 'Git commits')
map('n', '<leader>gB', fzf.git_branches, 'Git branches')
map('n', '<leader>gS', fzf.git_status, 'Git status')
map('n', '<leader>gh', fzf.git_bcommits, 'Git history of this file')

-- ── File explorer ─────────────────────────────────────────
local tree_api = require('nvim-tree.api')
require('nvim-tree').setup({
	view = { width = 35, relativenumber = true },
	renderer = {
		indent_markers = { enable = true },
		icons = { glyphs = { folder = { arrow_closed = '▸', arrow_open = '▾' } } },
	},
	actions = { open_file = { window_picker = { enable = false } } },
	filters = { custom = { '^.DS_Store$', '^.git$' } },
	git = { ignore = false },
})
map('n', '<leader>ee', '<cmd>NvimTreeToggle<CR>', 'Toggle file explorer')
map('n', '<leader>ef', '<cmd>NvimTreeFindFileToggle<CR>', 'Toggle file explorer on current file')
map('n', '<leader>ec', '<cmd>NvimTreeCollapse<CR>', 'Collapse file explorer')
map('n', '<leader>er', '<cmd>NvimTreeRefresh<CR>', 'Refresh file explorer')

-- Renaming a file in the tree lets language servers fix imports
tree_api.events.subscribe(tree_api.events.Event.WillRenameNode, function(data)
	local params = {
		files = { { oldUri = vim.uri_from_fname(data.old_name), newUri = vim.uri_from_fname(data.new_name) } },
	}
	for _, client in ipairs(vim.lsp.get_clients()) do
		if client:supports_method('workspace/willRenameFiles') then
			local res = client:request_sync('workspace/willRenameFiles', params, 1000)
			if res and res.result then
				vim.lsp.util.apply_workspace_edit(res.result, client.offset_encoding)
			end
		end
	end
end)

-- ── File marks ────────────────────────────────────────────
require('grapple').setup({ scope = 'git' })
map('n', '<leader>M', '<cmd>Grapple toggle<CR>', 'Grapple toggle tag')
map('n', '<leader>mn', '<cmd>Grapple cycle_tags next<CR>', 'Grapple next tag')
map('n', '<leader>mN', '<cmd>Grapple cycle_tags prev<CR>', 'Grapple previous tag')
map('n', '<leader>mc', '<cmd>Grapple reset<CR>', 'Grapple reset tags')
map('n', '<leader>mq', '<cmd>Grapple quickfix<CR>', 'Grapple quickfix')
for i, key in ipairs({ 'a', 's', 'd', 'f' }) do
	map('n', '<A-' .. key .. '>', '<cmd>Grapple select index=' .. i .. '<CR>', 'Grapple goto ' .. i)
end

-- ── Motions and editing ───────────────────────────────────
local flash = require('flash')
flash.setup()
map({ 'n', 'x', 'o' }, 's', flash.jump, 'Flash')
map({ 'n', 'x', 'o' }, 'S', flash.treesitter, 'Flash treesitter')
map('o', 'r', flash.remote, 'Remote flash')
map({ 'o', 'x' }, 'R', flash.treesitter_search, 'Treesitter search')
map('c', '<C-s>', flash.toggle, 'Toggle flash search')

require('nvim-surround').setup()

-- <CR> accepts the selected completion item, otherwise autopairs handles it
local autopairs = require('nvim-autopairs')
autopairs.setup({ check_ts = true, map_cr = false })
vim.keymap.set('i', '<CR>', function()
	if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ 'selected' }).selected ~= -1 then
		return vim.keycode('<C-y>')
	end
	return autopairs.autopairs_cr()
end, { expr = true, replace_keycodes = false, desc = 'Accept completion or newline' })

-- ── Find & replace (grug-far) ─────────────────────────────
local grug = require('grug-far')
grug.setup()
map('n', '<leader>rp', function()
	grug.open()
end, 'Find & replace in project')
map('n', '<leader>rf', function()
	grug.open({ prefills = { paths = vim.fn.expand('%') } })
end, 'Find & replace in file')
map('n', '<leader>rw', function()
	grug.open({ prefills = { search = vim.fn.expand('<cword>') } })
end, 'Find & replace word under cursor')
map('x', '<leader>rs', function()
	grug.with_visual_selection()
end, 'Find & replace selection')

-- ── Formatting ────────────────────────────────────────────
local conform = require('conform')
local prettier = { 'prettier' }
conform.setup({
	formatters_by_ft = {
		javascript = prettier,
		typescript = prettier,
		javascriptreact = prettier,
		typescriptreact = prettier,
		astro = prettier,
		svelte = prettier,
		css = prettier,
		scss = prettier,
		html = prettier,
		json = prettier,
		jsonc = prettier,
		yaml = prettier,
		markdown = prettier,
		graphql = prettier,
		liquid = prettier,
		lua = { 'stylua' },
		python = { 'ruff_format' },
	},
	default_format_opts = { lsp_format = 'fallback' },
})
for _, lhs in ipairs({ '<leader>mp', '<leader>fp' }) do
	map({ 'n', 'x' }, lhs, function()
		conform.format({ async = true })
	end, 'Format file or selection')
end

-- ── Git ───────────────────────────────────────────────────
require('gitsigns').setup({
	signs = {
		add = { text = '▎' },
		change = { text = '▎' },
		delete = { text = '▁' },
		topdelete = { text = '▁' },
		changedelete = { text = '▎' },
		untracked = { text = '▎' },
	},
	on_attach = function(buf)
		local gs = require('gitsigns')
		local function bmap(lhs, rhs, desc)
			vim.keymap.set('n', lhs, rhs, { buffer = buf, desc = desc })
		end
		bmap('<leader>gs', gs.stage_hunk, 'Stage / unstage hunk')
		bmap('<leader>gr', gs.reset_hunk, 'Reset hunk')
		bmap('<leader>gR', gs.reset_buffer, 'Reset buffer')
		bmap('<leader>gp', gs.preview_hunk, 'Preview hunk')
		bmap('<leader>gb', gs.blame_line, 'Blame line')
		bmap('<leader>gd', gs.diffthis, 'Diff this')
		bmap(']g', function()
			gs.nav_hunk('next')
		end, 'Next git hunk')
		bmap('[g', function()
			gs.nav_hunk('prev')
		end, 'Previous git hunk')
	end,
})

-- ── Language servers and tools installed through Mason ────
require('mason').setup()
local ensure_installed = {
	'astro-language-server',
	'copilot-language-server',
	'css-lsp',
	'cssmodules-language-server',
	'json-lsp',
	'lua-language-server',
	'prettier',
	'prisma-language-server',
	'pyright',
	'ruff',
	'tailwindcss-language-server',
	'typescript-language-server',
}
local registry = require('mason-registry')
registry.refresh(function()
	for _, name in ipairs(ensure_installed) do
		local ok, pkg = pcall(registry.get_package, name)
		if ok and not pkg:is_installed() and not pkg:is_installing() then
			pkg:install()
		end
	end
end)
