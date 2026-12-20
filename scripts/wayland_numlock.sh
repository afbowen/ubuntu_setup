#!/bin/bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
if (( EUID == 0 )); then
    echo "Run as the GNOME user." >&2
    exit 1
fi
install -D -m 0644 "$REPO_DIR/config/systemd/user/set-numlock.service" "$unit_dir/set-numlock.service"
systemctl --user daemon-reload
systemctl --user enable set-numlock.service
echo "Num Lock service enabled. Log out and back in to apply it."
