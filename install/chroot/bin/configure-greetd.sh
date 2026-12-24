#!/bin/bash

# Description:
#   Configures greetd + ReGreet (installed by packages.sh) and enables
#   greetd so the system boots to a graphical login instead of a TTY.
#   The user and timezone come from chroot_config.sh - nothing is
#   hardcoded the way the old setup hardcoded "nate" and
#   "America/Detroit".

# Load configuration
source /root/chroot_config.sh

echo "Configuring greetd..."

# ReGreet needs a real unprivileged user to run the greeter as. greetd
# does not create one itself.
if ! id greeter &>/dev/null; then
    useradd -m greeter
fi

mkdir -p /etc/greetd

# --- /etc/greetd/config.toml ---
# default_session: the greeter - ReGreet running inside a Hyprland
#   session with its own minimal config. (uwsm 0.27 no longer ships a
#   start-hyprland binary, so plain Hyprland hosts the greeter.)
# initial_session: autologin straight into the user's uwsm Hyprland
#   session on boot. greetd falls back to the greeter after the session
#   exits, so the login screen is not lost.
cat << EOF_GREETD > /etc/greetd/config.toml
[terminal]
vt = 1

[default_session]
command = "Hyprland -c /etc/greetd/hyprland.conf"
user = "greeter"

[initial_session]
command = "uwsm start -- hyprland.desktop"
user = "${USER_NAME}"
EOF_GREETD

# --- /etc/greetd/hyprland.conf ---
# monitor=,preferred,auto,1 matches any single display, replacing the
# old hardcoded HDMI-A-3/DP-2 entries.
cat << EOF_HYPRCONF > /etc/greetd/hyprland.conf
monitor=,preferred,auto,1

exec-once = regreet; hyprctl dispatch exit

misc {
    disable_hyprland_logo = true
    disable_splash_rendering = true
}
EOF_HYPRCONF

# --- /etc/greetd/regreet.toml ---
# The greeter user cannot read anything under /home, so a background
# image (if the stowed dotfiles provide one) is copied to a
# world-readable path first. Without one, the [background] section is
# omitted instead of pointing at a file that does not exist.
greeter_wallpaper=""
for candidate in /home/"${USER_NAME}"/.config/hypr/wallpaper/*.{jpg,jpeg,png}; do
    if [[ -f "$candidate" ]]; then
        mkdir -p /usr/share/backgrounds
        cp "$candidate" /usr/share/backgrounds/greeter.jpg
        chmod 644 /usr/share/backgrounds/greeter.jpg
        greeter_wallpaper=/usr/share/backgrounds/greeter.jpg
        break
    fi
done

cat << EOF_REGREET > /etc/greetd/regreet.toml
[GTK]
application_prefer_dark_theme = true
cursor_theme_name = "Adwaita"
font_name = "JetBrainsMono Nerd Font 18"
icon_theme_name = "Adwaita"
theme_name = "Adwaita"

[commands]
reboot = [ "systemctl", "reboot" ]
poweroff = [ "systemctl", "poweroff" ]

[widget.clock]
format = "%a %H:%M"
resolution = "500ms"
timezone = "${TIMEZONE}"
label_width = 150
EOF_REGREET

if [[ -n "$greeter_wallpaper" ]]; then
    cat << EOF_REGREET_BG >> /etc/greetd/regreet.toml

[background]
path = "${greeter_wallpaper}"
fit = "Cover"
EOF_REGREET_BG
fi

systemctl enable greetd.service
