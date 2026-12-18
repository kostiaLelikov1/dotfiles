-- Editing Claude Code prompts in Neovim.
--
-- Press Ctrl+G in Claude Code and the prompt opens here as
-- `claude-prompt-<id>.md`. For those buffers this module starts a tiny
-- in-process language server, so Neovim's built-in completion offers:
--   /…        skills, custom commands, plugin commands and built-in commands
--   @…        files in the project (and @agent-… subagents)
-- plus K for a skill's description and gd to jump to its file.
-- <CR> in normal mode (or Ctrl+G again, in any mode) saves and sends the prompt back.

local uv = vim.uv
local kinds = vim.lsp.protocol.CompletionItemKind

---Read the YAML frontmatter keys we care about (flat `key: value` pairs).
local function frontmatter(path)
	local meta, key = {}, nil
	local file = io.open(path)
	if not file then
		return meta
	end
	if (file:read('l') or ''):match('^%-%-%-%s*$') then
		for line in file:lines() do
			if line:match('^%-%-%-%s*$') then
				break
			end
			local k, v = line:match('^([%w_-]+):%s*(.-)%s*$')
			if k then
				key = k
				v = v:match('^[>|][+-]?$') and '' or v
				meta[k] = (v:gsub('^(["\'])(.*)%1$', '%2'))
			elseif key and line:match('^%s+%S') then
				meta[key] = vim.trim(meta[key] .. ' ' .. vim.trim(line))
			end
		end
	end
	file:close()
	return meta
end

local function find_markdown(dir, pattern)
	if not uv.fs_stat(dir) then
		return {}
	end
	return vim.fs.find(function(name)
		return name:match(pattern) ~= nil
	end, { path = dir, type = 'file', limit = math.huge })
end

---Everything that can follow "/" or "@agent-" for a session started in `cwd`.
local function discover(cwd)
	local commands, agents, seen = {}, {}, {}

	local function add_command(name, meta, source, path)
		if seen[name] or meta['user-invocable'] == 'false' then
			return
		end
		seen[name] = true
		commands[#commands + 1] = {
			name = name,
			source = source,
			path = path,
			description = meta.description,
			hint = meta['argument-hint'],
		}
	end

	---@param base string a `.claude` directory or a plugin root
	---@param prefix string '' or 'plugin:'
	local function scan(base, source, prefix)
		for _, path in ipairs(find_markdown(base .. '/skills', '^SKILL%.md$')) do
			local meta = frontmatter(path)
			add_command(prefix .. (meta.name or vim.fs.basename(vim.fs.dirname(path))), meta, source .. ' skill', path)
		end
		local commands_dir = base .. '/commands'
		for _, path in ipairs(find_markdown(commands_dir, '%.md$')) do
			local name = path:sub(#commands_dir + 2, -4):gsub('/', ':')
			add_command(prefix .. name, frontmatter(path), source .. ' command', path)
		end
		for _, path in ipairs(vim.fn.glob(base .. '/agents/*.md', true, true)) do
			local meta = frontmatter(path)
			agents[#agents + 1] = {
				name = prefix .. (meta.name or vim.fn.fnamemodify(path, ':t:r')),
				source = source .. ' agent',
				path = path,
				description = meta.description,
			}
		end
	end

	-- Same precedence as Claude Code: personal, then project (walking up), then plugins
	local home = vim.env.CLAUDE_CONFIG_DIR or vim.fs.normalize('~/.claude')
	scan(home, 'personal', '')
	local dir = cwd
	while dir and dir ~= vim.fs.dirname(dir) do
		if dir .. '/.claude' ~= home then
			scan(dir .. '/.claude', 'project', '')
		end
		if uv.fs_stat(dir .. '/.git') then
			break
		end
		dir = vim.fs.dirname(dir)
	end

	local installed = io.open(home .. '/plugins/installed_plugins.json')
	if installed then
		local ok, data = pcall(vim.json.decode, installed:read('a'))
		installed:close()
		for id, entries in pairs(ok and type(data) == 'table' and data.plugins or {}) do
			local plugin = id:match('^[^@]+')
			for _, entry in ipairs(vim.islist(entries) and entries or { entries }) do
				if type(entry) == 'table' and entry.installPath then
					scan(entry.installPath, 'plugin', plugin .. ':')
				end
			end
		end
	end

	for _, name in ipairs(require('klelikov.claude.builtin')) do
		add_command(name, {}, 'built-in', nil)
	end
	return commands, agents
end

---Project files for @-mentions, listed once per session and cached.
local function list_files(cwd, callback)
	local cmd = uv.fs_stat(cwd .. '/.git') and { 'git', 'ls-files', '--cached', '--others', '--exclude-standard' }
		or { 'fd', '--type', 'f', '--hidden', '--exclude', '.git' }
	vim.system(cmd, { cwd = cwd, text = true }, function(out)
		callback(vim.split(out.stdout or '', '\n', { trimempty = true }))
	end)
end

local MAX_FILES = 200

local function markdown(item)
	local lines = { ('**%s**  _%s_'):format(item.label or item.name, item.source) }
	if item.hint and item.hint ~= '' then
		lines[#lines + 1] = 'Arguments: `' .. item.hint .. '`'
	end
	if item.description and item.description ~= '' then
		lines[#lines + 1] = ''
		lines[#lines + 1] = item.description
	end
	return { kind = 'markdown', value = table.concat(lines, '\n') }
end

---The whitespace-delimited token that ends at (or contains) the given column.
local function token_at(buf, pos, whole)
	local line = vim.api.nvim_buf_get_lines(buf, pos.line, pos.line + 1, false)[1] or ''
	local before = line:sub(1, pos.character)
	local head = before:match('%S*$')
	local tail = whole and line:sub(pos.character + 1):match('^%S*') or ''
	return head .. tail, #before - #head
end

local function create_server(buf, cwd)
	local commands, agents = discover(cwd)
	local files

	local function lookup(token)
		local sigil, word = token:sub(1, 1), token:sub(2)
		if sigil == '/' then
			for _, c in ipairs(commands) do
				if c.name == word then
					return c
				end
			end
		elseif sigil == '@' then
			for _, a in ipairs(agents) do
				if 'agent-' .. a.name == word then
					return a
				end
			end
			if uv.fs_stat(cwd .. '/' .. word) then
				return { name = word, source = 'file', path = cwd .. '/' .. word }
			end
		end
	end

	local handlers = {}

	handlers['initialize'] = function(_, respond)
		respond(nil, {
			capabilities = {
				positionEncoding = 'utf-8',
				completionProvider = { triggerCharacters = { '/', '@' } },
				hoverProvider = true,
				definitionProvider = true,
			},
			serverInfo = { name = 'claude-prompt' },
		})
	end

	handlers['textDocument/completion'] = function(params, respond)
		local pos = params.position
		local token, start = token_at(buf, pos, false)
		local sigil, word = token:sub(1, 1), token:sub(2)
		local range = { start = { line = pos.line, character = start }, ['end'] = pos }

		local function item(label, kind, entry, sort)
			return {
				label = label,
				kind = kind,
				detail = entry.source,
				documentation = markdown(vim.tbl_extend('force', entry, { label = label })),
				filterText = label,
				sortText = sort,
				textEdit = { range = range, newText = label .. ' ' },
			}
		end

		if sigil == '/' then
			local items = {}
			for i, c in ipairs(commands) do
				items[i] =
					item('/' .. c.name, c.source == 'built-in' and kinds.Keyword or kinds.Function, c, ('%04d'):format(i))
			end
			return respond(nil, { isIncomplete = false, items = items })
		end

		if sigil ~= '@' then
			return respond(nil, { isIncomplete = false, items = {} })
		end

		local function reply()
			local items = {}
			for i, a in ipairs(agents) do
				items[i] = item('@agent-' .. a.name, kinds.Class, a, ('0%04d'):format(i))
			end
			local matches = word == '' and vim.list_slice(files, 1, MAX_FILES)
				or vim.fn.matchfuzzy(files, word, { limit = MAX_FILES })
			for i, path in ipairs(matches) do
				items[#items + 1] = item('@' .. path, kinds.File, { source = 'file' }, ('1%04d'):format(i))
			end
			respond(nil, { isIncomplete = #files > MAX_FILES, items = items })
		end

		if files then
			return reply()
		end
		list_files(cwd, function(list)
			files = list
			vim.schedule(reply)
		end)
	end

	handlers['textDocument/hover'] = function(params, respond)
		local entry = lookup((token_at(buf, params.position, true)))
		respond(nil, entry and entry.source ~= 'file' and { contents = markdown(entry) } or nil)
	end

	handlers['textDocument/definition'] = function(params, respond)
		local entry = lookup((token_at(buf, params.position, true)))
		if not (entry and entry.path) then
			return respond(nil, nil)
		end
		local origin = { line = 0, character = 0 }
		respond(nil, { uri = vim.uri_from_fname(entry.path), range = { start = origin, ['end'] = origin } })
	end

	handlers['shutdown'] = function(_, respond)
		respond(nil, nil)
	end

	return function(dispatchers)
		local closing, id = false, 0
		return {
			request = function(method, params, callback)
				id = id + 1
				local handler = handlers[method]
				if handler then
					handler(params, callback)
				else
					callback(nil, nil)
				end
				return true, id
			end,
			notify = function(method)
				if method == 'exit' then
					dispatchers.on_exit(0, 0)
				end
				return true
			end,
			is_closing = function()
				return closing
			end,
			terminate = function()
				closing = true
			end,
		}
	end
end

local function setup(buf)
	local cwd = uv.cwd()

	vim.bo[buf].bufhidden = 'wipe'
	vim.lsp.start({ name = 'claude-prompt', cmd = create_server(buf, cwd), root_dir = cwd }, { bufnr = buf })

	local function map(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
	end
	map('n', '<CR>', '<cmd>update | quit<CR>', 'Send prompt to Claude')
	map({ 'n', 'i' }, '<C-g>', '<cmd>stopinsert | update | quit<CR>', 'Send prompt to Claude')
	map('n', 'gd', vim.lsp.buf.definition, 'Open the skill / file under cursor')

	vim.api.nvim_create_autocmd('BufWinEnter', {
		buffer = buf,
		callback = function()
			vim.wo[0][0].wrap = true
			vim.wo[0][0].linebreak = true
			vim.wo[0][0].number = false
			vim.wo[0][0].relativenumber = false
			vim.wo[0][0].foldcolumn = '0'
			vim.fn.matchadd('Function', [[\v(^|\s)\zs/[a-zA-Z][a-zA-Z0-9:_-]*]])
			vim.fn.matchadd('Special', [[\v(^|\s)\zs\@[^ \t]+]])
		end,
	})

	-- Continue typing where the prompt left off
	vim.schedule(function()
		if vim.api.nvim_get_current_buf() == buf then
			vim.cmd('normal! G$')
			vim.cmd.startinsert({ bang = true })
		end
	end)
end

vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufNewFile' }, {
	pattern = '*/claude-prompt-*.md',
	callback = function(ev)
		setup(ev.buf)
	end,
})
