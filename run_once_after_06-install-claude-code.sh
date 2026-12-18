#!/bin/bash
# Claude Code, native installer (installs to ~/.local/bin/claude and updates itself).
set -euo pipefail

if [[ -x "$HOME/.local/bin/claude" ]] || command -v claude >/dev/null 2>&1; then
    exit 0
fi
curl -fsSL https://claude.ai/install.sh | bash
