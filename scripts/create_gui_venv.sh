#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV_PATH="$HOME/venv/gui_venv"
if [[ -e "$VENV_PATH" ]]; then
    # An existing Python 3.7 environment requires an explicit migration.
    if ! "$VENV_PATH/bin/python" -c 'import sys; sys.exit(sys.version_info[:2] != (3, 10))'; then
        echo "Existing $VENV_PATH is not a usable Python 3.10 venv. Move it aside and rerun." >&2
        exit 1
    fi
else
    python3.10 -m venv "$VENV_PATH"
fi
"$VENV_PATH/bin/python" -m pip install -r "$SCRIPT_DIR/gui_requirements.txt"
echo "Activate with: source \"$VENV_PATH/bin/activate\""
