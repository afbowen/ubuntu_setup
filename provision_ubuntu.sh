#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
    cat <<'HELP'
Usage: bash provision_ubuntu.sh [--headless] [--skip-dotfiles] [--upgrade] [--skip-vendor-apps] [--ssh-key]

Provision an Ubuntu 22.04 GNOME laptop from an installed Ubuntu system.
  --headless          Install common CLI packages and Bash/Git dotfiles only.
  --skip-dotfiles     Leave the user shell, Git and Kate configuration alone.
  --upgrade           Upgrade existing APT packages as well.
  --skip-vendor-apps  Skip Chrome and Slack downloads.
  --ssh-key           Create an Ed25519 SSH key if absent (prompts for passphrase).
  --help              Show this help.
HELP
}

headless=false
dotfiles=true
upgrade=false
vendor_apps=true
ssh_key=false
for arg in "$@"; do
    case "$arg" in
        --headless) headless=true ;;
        --skip-dotfiles) dotfiles=false ;;
        --upgrade) upgrade=true ;;
        --skip-vendor-apps) vendor_apps=false ;;
        --ssh-key) ssh_key=true ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

if (( EUID == 0 )); then
    echo "Run provision_ubuntu.sh as the intended user. It will use sudo for system changes." >&2
    exit 1
fi
source /etc/os-release
if [[ "$ID" != ubuntu || "$VERSION_ID" != 22.04 ]]; then
    echo "This setup targets Ubuntu 22.04, found $PRETTY_NAME." >&2
    exit 1
fi
if ! $headless; then
    if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" || -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
        echo "Desktop provisioning needs a logged-in GNOME session. Use --headless over SSH." >&2
        exit 1
    fi
    if $vendor_apps && [[ "$(dpkg --print-architecture)" != amd64 ]]; then
        echo "Chrome and Slack downloads target amd64. Use --skip-vendor-apps." >&2
        exit 1
    fi
fi

echo "Installing Ubuntu packages..."
sudo apt-get update
if $upgrade; then
    sudo apt-get upgrade -y
fi
sudo apt-get install -y git curl wget tree python3-pip python3-venv stow grip \
    openssh-client net-tools iproute2 minicom picocom can-utils imagemagick

mkdir -p "$HOME/git" "$HOME/shared"
if $headless; then
    if $dotfiles; then
        bash "$SCRIPT_DIR/install_dotfiles.sh" --headless
    fi
else
    sudo apt-get install -y gnome-tweaks gnome-shell-extensions \
        gnome-shell-extension-prefs gnome-shell-extension-manager \
        kate libkf5config-bin numlockx putty v4l-utils dconf-cli libglib2.0-bin

    if $vendor_apps; then
        # Vendor installers are downloaded into a private temporary directory.
        download_dir="$(mktemp -d)"
        trap 'rm -rf -- "$download_dir"' EXIT
        if ! command -v google-chrome >/dev/null; then
            curl --fail --location --output "$download_dir/chrome.deb" \
                https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
            sudo apt-get install -y "$download_dir/chrome.deb"
        fi
        if ! command -v slack >/dev/null; then
            curl --fail --location --output "$download_dir/slack.deb" \
                https://downloads.slack-edge.com/desktop-releases/linux/x64/4.41.96/slack-desktop-4.41.96-amd64.deb
            sudo apt-get install -y "$download_dir/slack.deb"
        fi
    fi

    if $dotfiles; then
        bash "$SCRIPT_DIR/install_dotfiles.sh"
    fi
    bash "$SCRIPT_DIR/scripts/setup_gnome.sh"

    # Use a drop-in so the distribution and other administrator settings survive.
    sudo install -D -m 0644 "$SCRIPT_DIR/config/systemd/logind.conf.d/90-ubuntu-setup.conf" \
        /etc/systemd/logind.conf.d/90-ubuntu-setup.conf

    mkdir -p "$HOME/.putty/sessions"
    for session in "$SCRIPT_DIR"/config/putty/sessions/*; do
        target="$HOME/.putty/sessions/$(basename "$session")"
        if [[ ! -e "$target" && ! -L "$target" ]]; then
            cp -- "$session" "$target"
        fi
    done
fi

if $ssh_key; then
    key="$HOME/.ssh/id_ed25519"
    if [[ ! -e "$key" ]]; then
        install -d -m 0700 "$HOME/.ssh"
        ssh-keygen -t ed25519 -C "$USER@$(hostname)" -f "$key"
    fi
    if [[ -f "$key.pub" ]]; then
        echo "Public SSH key (register it at https://github.com/settings/ssh/new):"
        cat "$key.pub"
    else
        echo "Public key missing. Use ssh-keygen -y -f \"$key\" to recover it." >&2
        exit 1
    fi
fi

echo "Setup complete."
if $dotfiles; then
    echo "Open a new shell to load the dotfiles."
fi
if ! $headless; then
    printf '\n'
    if [[ -t 1 ]]; then
        printf '\033[1m%s\033[0m\n' "Log out and back in to activate the GNOME extensions and settings."
    else
        printf '%s\n' "Log out and back in to activate the GNOME extensions and settings."
    fi
    echo "Reboot at your convenience for lid settings."
fi
