#!/bin/bash

# Description:
#   Orchestrates scripts that gather pre-install requisite
#   data from CI data or the user interactively.

source "$REPO_DIR/install/pre/cidata.sh"
if [[ -n "$CIDATA_DIR" && -f "$CIDATA_DIR/unattend.json" ]]; then
    cp "$CIDATA_DIR/unattend.json" "$REPO_DIR/unattend.json"
fi
source "$REPO_DIR/install/pre/unattend.sh"

# Run all pre scripts
source "$REPO_DIR/install/pre/disk.sh"
source "$REPO_DIR/install/pre/locale.sh"
source "$REPO_DIR/install/pre/luks.sh"
source "$REPO_DIR/install/pre/name.sh"
source "$REPO_DIR/install/pre/password.sh"
source "$REPO_DIR/install/pre/timezone.sh"
source "$REPO_DIR/install/pre/ucode.sh"
source "$REPO_DIR/install/pre/hardware.sh"

