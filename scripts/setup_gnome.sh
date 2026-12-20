#!/bin/bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if (( EUID == 0 )) || [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    echo "Run this script as the logged-in GNOME user." >&2
    exit 1
fi

# Capture a recoverable snapshot of affected user settings.
backup_dir="$(mktemp -d "$HOME/.ubuntu-setup-gnome.XXXXXX")"
dconf dump /org/gnome/ > "$backup_dir/gnome.conf"
echo "GNOME settings saved in $backup_dir/gnome.conf"

dconf load /org/gnome/desktop/wm/keybindings/ < "$REPO_DIR/config/gnome/keybindings/desktop-wm-keybindings.conf"
dconf load /org/gnome/shell/keybindings/ < "$REPO_DIR/config/gnome/keybindings/shell-keybindings.conf"
dconf load /org/gnome/shell/extensions/dash-to-dock/ < "$REPO_DIR/config/gnome/keybindings/shell-extensions-dash-to-dock-keybindings.conf"

# Keep the extension manager isolated from system Python and other projects.
venv="$HOME/.local/share/ubuntu-setup/gnome-extensions"
extensions_dir="$HOME/.local/share/gnome-shell/extensions"
python3 -m venv "$venv"
"$venv/bin/python" -m pip install gnome-extensions-cli==0.10.5

install_extension() {
    local uuid="$1" schema="$2"
    local schema_dir="$extensions_dir/$uuid/schemas"
    if [[ ! -d "$schema_dir" ]]; then
        "$venv/bin/gnome-extensions-cli" --filesystem install "$uuid"
    fi
    if [[ ! -f "$schema_dir/$schema" ]]; then
        echo "Extension $uuid did not install its expected schema." >&2
        return 1
    fi
    cp -- "$schema_dir/$schema" "$backup_dir/$schema"
    cp -- "$REPO_DIR/config/gnome/extensions/$schema" "$schema_dir/$schema"
    if ! glib-compile-schemas --strict "$schema_dir"; then
        cp -- "$backup_dir/$schema" "$schema_dir/$schema"
        glib-compile-schemas --strict "$schema_dir"
        return 1
    fi
    "$venv/bin/gnome-extensions-cli" --filesystem enable "$uuid"
}
install_extension putWindow@clemens.lab21.org org.gnome.shell.extensions.org-lab21-putwindow.gschema.xml
install_extension wsmatrix@martin.zurowietz.de org.gnome.shell.extensions.wsmatrix.gschema.xml

gsettings set org.gnome.desktop.wm.preferences button-layout 'close,minimize,maximize:'
gsettings set org.gnome.shell.extensions.dash-to-dock show-trash false
gsettings set org.gnome.shell.extensions.dash-to-dock show-mounts false
favorites="'org.gnome.Nautilus.desktop', 'org.gnome.Terminal.desktop'"
if command -v google-chrome >/dev/null; then
    favorites+=", 'google-chrome.desktop'"
fi
if command -v slack >/dev/null; then
    favorites+=", 'slack.desktop'"
fi
gsettings set org.gnome.shell favorite-apps "[$favorites, 'org.gnome.Calculator.desktop']"
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

bash "$REPO_DIR/scripts/force_numlock.sh"
if [[ "${XDG_SESSION_TYPE:-}" == wayland ]]; then
    bash "$REPO_DIR/scripts/wayland_numlock.sh"
elif [[ "${XDG_SESSION_TYPE:-}" == x11 ]]; then
    numlockx on
fi
