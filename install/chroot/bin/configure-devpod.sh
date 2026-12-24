#!/bin/bash

# Description:
#   Configures devpod's docker provider. Run as the target user by
#   chroot/main.sh, after the package install - the old flow ran
#   `devpod provider add docker` before docker was even installed, and
#   called `devpod`, a bash alias that does not exist in
#   non-interactive shells, so it never actually worked.

if ! command -v devpod-cli &>/dev/null; then
    echo "devpod-cli not installed; skipping."
    exit 0
fi

echo "Configuring devpod docker provider..."

if ! devpod-cli provider list 2>/dev/null | grep -q docker; then
    devpod-cli provider add docker
fi

devpod-cli provider set-options docker -o INACTIVITY_TIMEOUT=2h
devpod-cli ide use none
