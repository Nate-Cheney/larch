#!/bin/bash

# Description:
#   Hides clutter desktop entries from the app menu (walker) by copying
#   them into ~/.local/share/applications and setting NoDisplay=true.
#   Run as the target user by chroot/main.sh. Entries whose source file
#   does not exist are skipped - the old version printed "Skipping..."
#   but still attempted the copy.

local_apps="$HOME/.local/share/applications"
usr_apps="/usr/share/applications"

mkdir -p "$local_apps"

apps=(
    "avahi-discover.desktop"
    "bssh.desktop"
    "bvnc.desktop"
    "electron37.desktop"
    "lstopo.desktop"
    "qv4l2.desktop"
    "qvidcap.desktop"
    "uuctl.desktop"
    "winetricks.desktop"
    "xgps.desktop"
    "xgpsspeed.desktop"
)

for app in "${apps[@]}"; do
    src_file="${usr_apps}/${app}"
    dest_file="${local_apps}/${app}"

    if [[ ! -f "$src_file" ]]; then
        echo "${app} not found in ${usr_apps}. Skipping..."
        continue
    fi

    if [[ ! -f "$dest_file" ]]; then
        echo "Copying ${app} to ${local_apps}..."
        cp "$src_file" "$dest_file"
    fi

    if grep -q '^NoDisplay=true' "$dest_file"; then
        echo "${app} is already hidden."
    elif grep -q '^NoDisplay=' "$dest_file"; then
        sed -i 's/^NoDisplay=.*/NoDisplay=true/' "$dest_file"
    else
        echo 'NoDisplay=true' >> "$dest_file"
    fi
done

echo "Updating desktop database..."
update-desktop-database "$local_apps" 2>/dev/null || true
