#!/bin/bash

# Description:
#   Prerequisite script that gets the LUKS passphrase, either
#   from unattend.json or interactively (with confirmation).

# Check for unattend var
if [[ -n "${UNATTEND_LUKS:-}" ]]; then
    LUKS_PASS="$UNATTEND_LUKS"
    return
fi

# Interactively get LUKS passphrase
while true; do
    read -s -p "Enter LUKS passphrase: " LUKS_PASS || { echo "No input (EOF). Exiting." >&2; exit 1; }
    echo
    if [ -z "$LUKS_PASS" ]; then
        echo "Passphrase cannot be empty. Try again."
        continue
    fi
    read -s -p "Confirm LUKS passphrase: " LUKS_PASS_CONFIRM || { echo "No input (EOF). Exiting." >&2; exit 1; }
    echo
    if [ "$LUKS_PASS" == "$LUKS_PASS_CONFIRM" ]; then
        unset LUKS_PASS_CONFIRM
        break
    fi
    echo "Passphrases do not match. Please try again."
done
