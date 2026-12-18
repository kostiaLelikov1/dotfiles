-- Built-in LSP client. Server definitions come from nvim-lspconfig (data only),
-- the binaries from Mason (see plugins.lua).
--
-- Default keymaps (built into Neovim):
--   K hover · grn rename · gra code action · grr references · gri implementation
--   grt type definition · gO document symbols · [d ]d diagnostics · <C-w>d diagnostic float
--   in visual mode: an / in grow or shrink the selection

vim.diagnostic.config({
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = '✘',
			[vim.diagnostic.severity.WARN] = '▲',
			[vim.diagnostic.severity.HINT] = '⚑',
			[vim.diagnostic.severity.INFO] = '»',
		},
	},
	virtual_text = true,
	severity_sort = true,
	float = { source = true },
})

vim.lsp.config('lua_ls', {
	settings = {
		Lua = {
			runtime = { version = 'LuaJIT' },
			workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME, '${3rd}/luv/library' } },
			telemetry = { enable = false },
		},
	},
})

vim.lsp.enable({
	'astro',
	'copilot',
	'cssls',
	'cssmodules_ls',
	'jsonls',
	'lua_ls',
	'prismals',
	'pyright',
	'ruff',
	'tailwindcss',
	'ts_ls',
})

-- Copilot ghost text through LSP inline completion; <Tab> accepts.
-- Sign in once with :LspCopilotSignIn
vim.lsp.inline_completion.enable()
vim.keymap.set('i', '<Tab>', function()
	if not vim.lsp.inline_completion.get() then
		return '<Tab>'
	end
end, { expr = true, desc = 'Accept inline completion' })

-- Completion menu
vim.keymap.set('i', '<C-j>', function()
	return vim.fn.pumvisible() == 1 and '<C-n>' or '<C-j>'
end, { expr = true, desc = 'Next completion item' })
vim.keymap.set('i', '<C-k>', function()
	return vim.fn.pumvisible() == 1 and '<C-p>' or '<C-k>'
end, { expr = true, desc = 'Previous completion item' })
vim.keymap.set('i', '<C-Space>', function()
	vim.lsp.completion.get()
end, { desc = 'Trigger completion' })

local word_chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_'

vim.api.nvim_create_autocmd('LspAttach', {
	callback = function(ev)
		local buf = ev.buf
		local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))

		-- cssmodules only adds go-to-definition for class names; let the main server win
		if client.name == 'cssmodules_ls' then
			client.server_capabilities.definitionProvider = false
		end

		-- LSP completion pops up while typing (not only on the server's trigger characters).
		-- Buffers without a language server fall back to 'autocomplete' with buffer words.
		if client:supports_method('textDocument/completion') then
			local provider = client.server_capabilities.completionProvider
			local chars = vim.list_extend(vim.split(word_chars, ''), provider.triggerCharacters or {})
			provider.triggerCharacters = vim.list.unique(chars)
			vim.lsp.completion.enable(true, client.id, buf, { autotrigger = true })
			vim.bo[buf].autocomplete = false
		end
		if client:supports_method('textDocument/foldingRange') then
			for _, win in ipairs(vim.fn.win_findbuf(buf)) do
				vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
			end
		end
		if client:supports_method('textDocument/documentColor') then
			vim.lsp.document_color.enable(true, { bufnr = buf })
		end
		if client:supports_method('textDocument/linkedEditingRange') then
			vim.lsp.linked_editing_range.enable(true, { client_id = client.id })
		end

		local function map(lhs, rhs, desc)
			vim.keymap.set('n', lhs, rhs, { buffer = buf, desc = desc })
		end
		local fzf = require('fzf-lua')
		map('gd', fzf.lsp_definitions, 'Go to definition')
		map('gD', vim.lsp.buf.declaration, 'Go to declaration')
		map('grr', fzf.lsp_references, 'References')
		map('gri', fzf.lsp_implementations, 'Implementations')
		map('gl', vim.diagnostic.open_float, 'Show diagnostic')
		map('<leader>lh', function()
			vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), { bufnr = buf })
		end, 'Toggle inlay hints')
	end,
})
