#!/bin/bash

# Description:
#   Sets up the systemd user services for $USER_NAME. `systemctl --user`
#   cannot reach a user manager from inside the chroot, so everything is
#   done with plain symlinks and unit files in the user's home:
#     - pipewire / pipewire-pulse / wireplumber (audio stack)
#     - dunst (notification daemon)
#     - hyprpolkitagent (polkit authentication agent)
#     - hypridle (idle daemon)
#   The desktop services bind to graphical-session.target, which uwsm
#   activates once the Hyprland session is ready. They therefore start
#   with every session no matter what the dotfiles autostart - fixing
#   the old setup where wireplumber was enabled for root, and hypridle,
#   the notification daemon and the polkit agent were never started at
#   all.

# Load configuration
source /root/chroot_config.sh

user_home=$(getent passwd "${USER_NAME}" | cut -d: -f6)
user_units="${user_home}/.config/systemd/user"

echo "Configuring user services..."

# --- Audio stack ---
# Enabled the same way `systemctl --user enable` would: symlinks in
# default.target.wants. Without these there is no sound at all.
mkdir -p "${user_units}/default.target.wants"
for unit in pipewire.service pipewire-pulse.service wireplumber.service; do
    if [[ -f "/usr/lib/systemd/user/${unit}" ]]; then
        ln -sfn "/usr/lib/systemd/user/${unit}" \
            "${user_units}/default.target.wants/${unit}"
    fi
done

# --- Desktop session services ---
# dunst and hypridle get hand-written units here so this script does not
# depend on whatever those packages happen to ship. hyprpolkitagent
# ships its own user unit (/usr/lib/systemd/user/hyprpolkitagent.service)
# and only needs a symlink.
mkdir -p "${user_units}/graphical-session.target.wants"

cat << 'EOF_DUNST' > "${user_units}/dunst.service"
[Unit]
Description=Notification daemon (dunst)
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStart=/usr/bin/dunst
Restart=on-failure

[Install]
WantedBy=graphical-session.target
EOF_DUNST

cat << 'EOF_HYPRIDLE' > "${user_units}/hypridle.service"
[Unit]
Description=Idle daemon (hypridle)
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStart=/usr/bin/hypridle
Restart=on-failure

[Install]
WantedBy=graphical-session.target
EOF_HYPRIDLE

ln -sfn "${user_units}/dunst.service" \
    "${user_units}/graphical-session.target.wants/dunst.service"
ln -sfn "${user_units}/hypridle.service" \
    "${user_units}/graphical-session.target.wants/hypridle.service"

if [[ -f /usr/lib/systemd/user/hyprpolkitagent.service ]]; then
    ln -sfn /usr/lib/systemd/user/hyprpolkitagent.service \
        "${user_units}/graphical-session.target.wants/hyprpolkitagent.service"
fi

# The files above were written as root; hand the tree to the user.
chown -R "${USER_NAME}:${USER_NAME}" "${user_home}/.config/systemd"
