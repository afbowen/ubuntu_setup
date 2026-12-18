#!/bin/bash
set -euo pipefail

if (( EUID == 0 )); then
    echo "Run as your development user." >&2
    exit 1
fi
if (( $# > 1 )); then
    echo "Usage: bash scripts/install_esp_idf.sh [git-tag-or-branch]" >&2
    exit 2
fi
# Default to the revision used on the existing development laptop.
ref="${1:-v6.0}"
target="$HOME/esp/esp-idf"
sudo apt-get update
sudo apt-get install -y git wget make cmake gcc g++ python3 python3-pip python3-venv \
    libncurses5-dev libncursesw5-dev flex bison gperf unzip ninja-build ccache libffi-dev libssl-dev dfu-util
if [[ -e "$target" ]]; then
    if [[ ! -d "$target/.git" ]]; then
        echo "Existing $target is not an ESP-IDF checkout." >&2
        exit 1
    fi
    if (( $# > 0 )) && [[ "$(git -C "$target" rev-parse HEAD)" != "$(git -C "$target" rev-parse "$ref")" ]]; then
        echo "Existing checkout differs from requested $ref. Select the revision manually." >&2
        exit 1
    fi
    echo "Using existing ESP-IDF checkout $(git -C "$target" rev-parse HEAD)"
else
    mkdir -p "$(dirname "$target")"
    git clone --branch "$ref" --recursive https://github.com/espressif/esp-idf.git "$target"
fi
cd "$target"
./install.sh
echo "Activate ESP-IDF in your shell with: source \"$target/export.sh\" (or get_idf)."
