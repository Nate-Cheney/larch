#!/bin/bash

# Description:
#   Searches for a drive labeled CIDATA, mounts it,
#   and exports the mount path.

CIDATA_DIR=""

mount_cidata() {
    local dev
    dev=$(blkid -o device -t LABEL=cidata 2>/dev/null | head -n1) \
        || dev=$(blkid -o device -t LABEL=CIDATA 2>/dev/null | head -n1)
    [[ -z "$dev" ]] && return 0

    mkdir -p /run/cidata
    mount -o ro "$dev" /run/cidata 2>/dev/null || return 0
    CIDATA_DIR="/run/cidata"
    export CIDATA_DIR
}

mount_cidata
