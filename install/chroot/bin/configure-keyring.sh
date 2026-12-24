#!/bin/bash

# Description:
#   Wires gnome-keyring (installed by packages.sh) into PAM. Without
#   this the keyring daemon runs but can never be unlocked, making the
#   package useless. The keyring unlocks:
#     - /etc/pam.d/greetd: at graphical login (note: the initial_session
#       autologin path never sees a password, so with autologin the
#       keyring is instead unlocked on the first hyprlock/sudo auth)
#     - /etc/pam.d/login: at console login
#     - /etc/pam.d/hyprlock: with the same password used to unlock the
#       lockscreen, so locking and unlocking hyprlock is enough to get
#       at stored secrets

add_keyring_pam() {
    local pam_file=$1
    local session_line=$2   # "session" to also add the session line

    [[ -f "$pam_file" ]] || return 0
    grep -q pam_gnome_keyring "$pam_file" && return 0

    echo "Adding pam_gnome_keyring to ${pam_file}..."
    {
        echo ""
        echo "# Unlock the gnome keyring with the login password"
        echo "auth       optional     pam_gnome_keyring.so"
        if [[ "$session_line" == "session" ]]; then
            echo "session    optional     pam_gnome_keyring.so auto_start"
        fi
    } >> "$pam_file"
}

echo "Configuring gnome-keyring PAM..."

add_keyring_pam /etc/pam.d/greetd "session"
add_keyring_pam /etc/pam.d/login "session"
# hyprlock authenticates only; a session line there does nothing.
add_keyring_pam /etc/pam.d/hyprlock "auth"
