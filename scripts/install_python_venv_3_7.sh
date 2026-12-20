#!/bin/bash
set -euo pipefail

# Legacy project compatibility only. Python 3.7 is no longer supported upstream.
sudo apt-get update
sudo apt-get install -y software-properties-common
sudo add-apt-repository -y ppa:deadsnakes/ppa
sudo apt-get update
sudo apt-get install -y python3.7 python3.7-venv python3.7-dev
