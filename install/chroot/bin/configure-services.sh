#!/bin/bash

# Description:
#   Enables the system services belonging to packages installed by
#   packages.sh, and grants $USER_NAME access to docker. Every enable
#   is guarded by a unit/package check, so trimming packages.txt never
#   breaks the install.

# Load configuration
source /root/chroot_config.sh

enable_service() {
    if [[ -f "/usr/lib/systemd/system/$1" ]]; then
        echo "Enabling $1..."
        systemctl enable "$1"
    fi
}

echo "Configuring system services..."

enable_service bluetooth.service            # bluez (managed with blueman)
enable_service sshd.service                 # openssh
enable_service power-profiles-daemon.service
enable_service docker.service

# Let $USER_NAME use docker without sudo: ensure the docker group
# exists and add the user to it (idempotent).
if pacman -Q docker &>/dev/null; then
    getent group docker &>/dev/null || groupadd docker
    usermod -aG docker "${USER_NAME}"
fi
