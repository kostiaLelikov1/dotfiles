-- Small hand-written statusline (replaces lualine).
local M = {}

local modes = {
	n = 'NORMAL',
	i = 'INSERT',
	v = 'VISUAL',
	V = 'V-LINE',
	['\22'] = 'V-BLOCK',
	c = 'COMMAND',
	R = 'REPLACE',
	t = 'TERMINAL',
	s = 'SELECT',
	S = 'S-LINE',
}

local function git()
	local head = vim.b.gitsigns_head
	if not head then
		return ''
	end
	local s = vim.b.gitsigns_status_dict or {}
	local parts = { ' ' .. head }
	for key, sign in pairs({ added = '+', changed = '~', removed = '-' }) do
		if (s[key] or 0) > 0 then
			parts[#parts + 1] = sign .. s[key]
		end
	end
	return table.concat(parts, ' ')
end

local function unsaved()
	local count = 0
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted and vim.bo[buf].modified then
			count = count + 1
		end
	end
	return count > 0 and ('󰈸 ' .. count) or ''
end

local function marks()
	local ok, grapple = pcall(require, 'grapple')
	local tags = ok and grapple.tags() or nil
	if not tags or #tags == 0 then
		return ''
	end
	local current = vim.api.nvim_buf_get_name(0)
	local names = {}
	for _, tag in ipairs(tags) do
		local name = vim.fn.fnamemodify(tag.path, ':t')
		names[#names + 1] = tag.path == current and ('[' .. name .. ']') or name
	end
	return '󰓾 ' .. table.concat(names, ' ')
end

function M.render()
	local mode = modes[vim.api.nvim_get_mode().mode] or vim.api.nvim_get_mode().mode:upper()
	local left = {}
	for _, part in ipairs({ git(), vim.diagnostic.status(), unsaved() }) do
		if part ~= '' then
			left[#left + 1] = part
		end
	end
	return table.concat({
		'%#StatusLineMode# ' .. mode .. ' %*',
		' ' .. table.concat(left, '  '),
		'%=%f %m%r',
		'%#StatusLineMarks# ' .. marks() .. '%*',
		'%=',
		vim.bo.filetype,
		' %l:%c  %P ',
	})
end

local function highlights()
	local palette = require('catppuccin.palettes').get_palette()
	vim.api.nvim_set_hl(0, 'StatusLineMode', { fg = palette.base, bg = palette.blue, bold = true })
	vim.api.nvim_set_hl(0, 'StatusLineMarks', { fg = palette.green })
end
highlights()
vim.api.nvim_create_autocmd('ColorScheme', { callback = highlights })

vim.o.statusline = "%!v:lua.require'klelikov.statusline'.render()"

return M
