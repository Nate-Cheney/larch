#!/bin/bash

# Description:
#   This script TODO...
#
# Usage:
#   curl https://raw.githubusercontent.com/Nate-Cheney/larch/refs/heads/main/install.sh | sh

# Exit immediately uppon non-zero status
set -eEo pipefail

echo -e "\nInstalling dependencies..."
pacman -Syu --noconfirm git util-linux jq > /dev/null

echo -e "\nCloning the Larch repository..."
REPO_DIR="/root/larch"
export REPO_DIR
rm -rf "$REPO_DIR"
git clone --depth 1 https://github.com/Nate-Cheney/larch.git "$REPO_DIR" > /dev/null

# Pre-requisites
source "$REPO_DIR/install/pre/main.sh"

# Main install process
source "$REPO_DIR/install/main/main.sh"

