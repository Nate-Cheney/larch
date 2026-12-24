#!/bin/bash

# Description:
#   Main install script. This script:
#     - Updates the system clock.
#     - Partitions the disk, encrypts the root, and creates the Btrfs layout.
#     - Installs essential packages.
#     - Generates a filesystem table.
#     - Runs the chroot scripts.
#     - Cleans up.

# -- Update system clock --
echo "Updating system clock..."
timedatectl set-ntp true

# -- Run disk script --
source "$REPO_DIR/install/main/disk.sh"

# -- Install essential packages --
echo "Installing packages with pacstrap..."
pacstrap /mnt "$CPU_UCODE" base linux linux-firmware networkmanager tailscale git sudo btrfs-progs limine efibootmgr snapper snap-pac

# -- Generate an fstab file --
echo "Generating fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

# -- Create chroot config and Tailscale auth. The root must be mounted by now. --
source "$REPO_DIR/install/main/config.sh"
source "$REPO_DIR/install/main/tailscale.sh"

# -- Copy chroot scripts --
cp -r "$REPO_DIR/install/chroot/" /mnt/root/

# -- Copy system GUI config templates and runtime scripts --
# Staged under /root like the chroot scripts; chroot/main.sh copies them
# somewhere the user can read and removes them again afterwards.
cp -r "$REPO_DIR/config" /mnt/root/larch-config
cp -r "$REPO_DIR/bin" /mnt/root/larch-bin

# -- Run chroot script --
arch-chroot /mnt /root/chroot/main.sh

# -- Clean up sensitive data --
rm -f /mnt/root/chroot_config.sh
rm -f /mnt/root/tailscale_auth.sh
rm -rf /mnt/root/chroot/
rm -rf /mnt/root/larch-config
rm -rf /mnt/root/larch-bin

# -- Unmount --
echo "Unmounting /mnt..."
umount -R /mnt

echo -e "\nFinished installing! Type 'reboot' to reboot into the system"
