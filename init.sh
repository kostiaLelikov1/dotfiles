#!/bin/bash
# Bootstrap a new Mac:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/kostiaLelikov1/dotfiles/main/init.sh)"
set -euo pipefail

if [[ "$OSTYPE" != darwin* ]]; then
    echo "This script is for macOS only" >&2
    exit 1
fi

if [[ ! -x /opt/homebrew/bin/brew ]]; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv bash)"

brew install chezmoi
chezmoi init --apply kostiaLelikov1

echo "Done. Open a new terminal to load the new shell config."
