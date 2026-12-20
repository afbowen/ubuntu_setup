#!/bin/bash
set -euo pipefail

if (( EUID == 0 )); then
    echo "Run as your development user." >&2
    exit 1
fi

sudo apt-get update
sudo apt-get install -y curl ca-certificates python3-serial

# Keep the installed CLI if present so existing projects keep their toolchain.
if ! command -v arduino-cli >/dev/null; then
    version=1.2.2
    case "$(dpkg --print-architecture)" in
        amd64) platform=Linux_64bit ;;
        arm64) platform=Linux_ARM64 ;;
        *) echo "Unsupported architecture." >&2; exit 1 ;;
    esac
    archive="arduino-cli_${version}_${platform}.tar.gz"
    base_url="https://github.com/arduino/arduino-cli/releases/download/v$version"
    download_dir="$(mktemp -d)"
    trap 'rm -rf -- "$download_dir"' EXIT
    (
        cd "$download_dir"
        curl --fail --location --remote-name "$base_url/$archive"
        curl --fail --location --remote-name "$base_url/${version}-checksums.txt"
        awk -v name="$archive" '$2 == name || $2 == "*" name' "${version}-checksums.txt" | sha256sum --check -
        tar xf "$archive" arduino-cli
        sudo install -m 0755 arduino-cli /usr/local/bin/arduino-cli
    )
fi
arduino-cli version

# Add the board index without overwriting other board manager settings.
url=https://raw.githubusercontent.com/espressif/arduino-esp32/gh-pages/package_esp32_index.json
config="$(arduino-cli config dump)"
if [[ "$config" != *"$url"* ]]; then
    arduino-cli config add board_manager.additional_urls "$url"
fi
arduino-cli core update-index
arduino-cli core install esp32:esp32@2.0.6
# Ubuntu serial device permissions normally use the dialout group.
sudo usermod -aG dialout "$(id -un)"
echo "Log out and back in for serial access. Flashing hardware is a separate operation."
