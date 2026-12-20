#!/bin/bash
set -euo pipefail

gsettings set org.gnome.desktop.peripherals.keyboard numlock-state true
echo "Num Lock preference set. Log out and back in to apply it."
