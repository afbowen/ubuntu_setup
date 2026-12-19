#!/bin/bash
# Compatibility entry point for the original dotfile helper.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$SCRIPT_DIR/install_dotfiles.sh" "$@"
