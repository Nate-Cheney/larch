#!/bin/bash

# Description:
#   Sets dark mode for the user. Run as the target user by
#   chroot/main.sh - the old install script ran gsettings as root, which
#   configured *root's* dconf and left the actual user in light mode.
#   gsettings needs a session bus, which does not exist in the chroot,
#   so it runs inside a private dbus-run-session. The GTK settings.ini
#   files are written as a dconf-independent fallback.

echo "Setting dark mode..."

if command -v dbus-run-session &>/dev/null && command -v gsettings &>/dev/null; then
    dbus-run-session -- gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
    dbus-run-session -- gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' || true
fi

for gtk_ver in gtk-3.0 gtk-4.0; do
    settings_ini="$HOME/.config/${gtk_ver}/settings.ini"
    mkdir -p "$HOME/.config/${gtk_ver}"

    if [[ ! -f "$settings_ini" ]]; then
        printf '[Settings]\ngtk-application-prefer-dark-theme=true\n' > "$settings_ini"
    elif ! grep -q '^gtk-application-prefer-dark-theme' "$settings_ini"; then
        # Insert the key into the existing [Settings] section rather
        # than appending a bare line at the end of the file.
        sed -i '/^\[Settings\]/a gtk-application-prefer-dark-theme=true' "$settings_ini"
    fi
done
