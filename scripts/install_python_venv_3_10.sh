#!/bin/bash
set -euo pipefail

# Ubuntu 22.04 ships Python 3.10.
sudo apt-get update
sudo apt-get install -y python3.10 python3.10-venv python3.10-dev
