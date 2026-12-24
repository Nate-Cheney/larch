#!/bin/bash

# Description:
#   This script configures everything related to the root and non-root user.

# Load configuration
source /root/chroot_config.sh

# Set the root password
echo "Setting root password..."
echo "root:${ROOT_PASS}" | chpasswd

# Create user
echo "Creating user ${USER_NAME}..."
useradd -m -G wheel -s /bin/bash "${USER_NAME}"

# Set the user's password
echo "${USER_NAME}:${USER_PASS}" | chpasswd

# Uncomment the wheel group in sudoers to allow sudo access
echo "Configuring sudo..."
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# Temporary passwordless sudo so packages.sh can build and install AUR
# packages as the user (makepkg refuses to run as root). chroot/main.sh
# removes this file via an EXIT trap however the install ends.
echo "${USER_NAME} ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/99-larch-install
chmod 440 /etc/sudoers.d/99-larch-install

# Create Dev dir
dev_dir="/home/${USER_NAME}/Dev"
mkdir -p "${dev_dir}"
chown "${USER_NAME}:${USER_NAME}" "${dev_dir}"

# Clone this repo onto the installed system. The repo is new and not
# published yet, so a failed clone is a warning, not an error.
echo "Cloning larch repo..."
mkdir -p "/home/${USER_NAME}/.local/"
if git clone https://github.com/Nate-Cheney/larch.git "/home/${USER_NAME}/.local/larch"; then
    git -C "/home/${USER_NAME}/.local/larch" remote set-url origin git@github.com:Nate-Cheney/larch.git
else
    echo "Warning: could not clone the larch repo (not published yet?); skipping." >&2
fi
chown -R "${USER_NAME}:${USER_NAME}" "/home/${USER_NAME}/.local"
