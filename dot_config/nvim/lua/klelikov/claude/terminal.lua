-- A Claude Code terminal in a vertical split.
local state = { buf = nil, job = nil }

local function win()
	if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
		return vim.fn.win_findbuf(state.buf)[1]
	end
end

local function open()
	local existing = win()
	if existing then
		vim.api.nvim_set_current_win(existing)
		return vim.cmd.startinsert()
	end

	vim.cmd('botright vsplit')
	vim.api.nvim_win_set_width(0, math.floor(vim.o.columns * 0.4))

	if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
		vim.api.nvim_win_set_buf(0, state.buf)
		return vim.cmd.startinsert()
	end

	vim.cmd.enew()
	state.buf = vim.api.nvim_get_current_buf()
	state.job = vim.fn.jobstart({ 'claude' }, {
		term = true,
		on_exit = function()
			state.job = nil
		end,
	})
	vim.bo[state.buf].buflisted = false

	local function tmap(lhs, rhs, desc)
		vim.keymap.set('t', lhs, rhs, { buffer = state.buf, nowait = true, desc = desc })
	end
	-- Claude Code needs Esc itself (interrupt, close menus), so don't leave terminal mode on it
	tmap('<Esc>', '<Esc>', 'Send Esc to Claude')
	tmap('<C-q>', function()
		vim.api.nvim_win_close(0, false)
	end, 'Hide Claude')
	vim.cmd.startinsert()
end

local function toggle()
	local existing = win()
	if existing then
		vim.api.nvim_win_close(existing, false)
	else
		open()
	end
end

local function close()
	if state.job then
		vim.fn.jobstop(state.job)
	end
	if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
		vim.api.nvim_buf_delete(state.buf, { force = true })
	end
	state.buf, state.job = nil, nil
end

--- Type text into Claude's prompt without submitting it.
local function send(text)
	open()
	vim.api.nvim_chan_send(state.job, text)
end

local function relative_path()
	return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':.')
end

vim.api.nvim_create_user_command('ClaudeOpen', open, {})
vim.api.nvim_create_user_command('ClaudeToggle', toggle, {})
vim.api.nvim_create_user_command('ClaudeClose', close, {})

local function map(mode, lhs, rhs, desc)
	vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end
map('n', '<leader>ao', open, 'Open Claude')
map('n', '<leader>at', toggle, 'Toggle Claude')
map('n', '<leader>ac', close, 'Close Claude')
map('n', '<leader>af', function()
	send('@' .. relative_path() .. ' ')
end, 'Mention this file in Claude')
map('x', '<leader>as', function()
	local path = relative_path()
	local from, to = vim.fn.line('v'), vim.fn.line('.')
	if from > to then
		from, to = to, from
	end
	local lines = vim.api.nvim_buf_get_lines(0, from - 1, to, false)
	vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)
	local fence = '```'
	local block = { ('From %s lines %d-%d:'):format(path, from, to), fence .. vim.bo.filetype }
	vim.list_extend(block, lines)
	block[#block + 1] = fence
	-- bracketed paste keeps the newlines inside one prompt
	send('\27[200~' .. table.concat(block, '\n') .. '\n\27[201~')
end, 'Send selection to Claude')
