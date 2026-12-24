#!/bin/bash

# Description:
#   Prerequisite script that writes the Tailscale auth key from
#   unattend.json to /mnt/root/tailscale_auth.sh (mode 600), to be
#   sourced while Tailscale is being installed.

# Check for unattend var
if [[ -z "${UNATTEND_TAILSCALE:-}" ]]; then
    return
fi

if [[ ! -d /mnt/root ]]; then
    echo "Error: /mnt/root does not exist. Is the root partition mounted?" >&2
    exit 1
fi

printf 'TS_AUTH=%q\n' "$UNATTEND_TAILSCALE" > /mnt/root/tailscale_auth.sh
chmod 600 /mnt/root/tailscale_auth.sh
echo "Tailscale auth key written to /mnt/root/tailscale_auth.sh"

