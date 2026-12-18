# Neovim config

Requires Neovim 0.12+ (uses the built-in plugin manager, LSP client and completion).

| File | What it does |
|---|---|
| `lua/klelikov/options.lua` | Options, built-in completion and fold settings |
| `lua/klelikov/plugins.lua` | Plugin list (`vim.pack`) and plugin setup |
| `lua/klelikov/lsp.lua` | Language servers, diagnostics, completion keys |
| `lua/klelikov/statusline.lua` | Statusline |
| `lua/klelikov/keymaps.lua` | General keymaps (`<leader>` is Space; `<leader>h` lists everything) |
| `lua/klelikov/claude/` | Claude Code terminal and prompt editing |

## Plugins

- `:packupdate` reviews and applies updates, `:packdel ++all` removes unused plugins.
- Versions are pinned in `nvim-pack-lock.json`. After updating, run
  `chezmoi re-add ~/.config/nvim/nvim-pack-lock.json` to save them to the dotfiles.
- Language servers and formatters are installed by Mason (`:Mason`).

## Claude Code

- `<leader>at` toggles a Claude Code split, `<leader>af` mentions the current file,
  `<leader>as` (visual) sends the selection. Inside the split, `Ctrl+Q` hides it.
- Press `Ctrl+G` in Claude Code to edit the prompt here. Typing `/` completes skills
  and commands, `@` completes files and subagents, `K` shows a skill's description,
  `gd` opens it. `Enter` in normal mode, or `Ctrl+G` again, sends the prompt back.

## Copilot

Run `:LspCopilotSignIn` once. Suggestions appear as ghost text; `Tab` accepts.
