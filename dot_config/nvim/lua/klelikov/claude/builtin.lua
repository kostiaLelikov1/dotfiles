-- Built-in Claude Code slash commands (from https://code.claude.com/docs/en/commands, Claude Code 2.1).
-- Skills, custom commands, plugins and subagents are discovered from disk in prompt.lua.
return vim.split(
	[[access add-dir advisor agents artifacts autocompact autofix-pr background batch branch btw bug cd changelog
chrome clear code-review color compact config context copy cost debug deep-research design desktop diff doctor effort
exit export fast feedback fewer-permission-prompts focus fork goal help hooks ide import init insights
install-github-app install-slack-app keybindings list-agents login logout loop mcp memory mobile model notifications
output-style permissions plan plugin powerup privacy-settings project recap reload-plugins reload-skills
remote-control remote-env rename restart resume review rewind run sandbox schedule security-review ship simplify
skill-doctor skills slides stats status statusline stop subtask tags tasks teleport terminal-setup theme tui
update-config upgrade usage verify voice web-setup whiteboard workflows]],
	'%s+',
	{ trimempty = true }
)
