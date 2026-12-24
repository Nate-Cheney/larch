#!/bin/bash

# Description:
#   This script installs yay and all necessary
#   packages for the system.

# Load configuration
source /root/chroot_config.sh

echo "Updating pacman manifest..."
pacman -Sy

echo "Installing yay dependencies..."
# Installed as root: makepkg refuses to run as root, so it cannot sudo
# its own dependencies in. go is needed to build yay; the AUR packages
# installed later resolve their own deps via yay (as the user, with the
# temporary passwordless sudo granted by user.sh).
pacman -S --noconfirm --needed base-devel git go

echo "Installing yay..."
# makepkg refuses to run as root, so yay is built as $USER_NAME and the
# built package is installed as root.
yay_build_dir=/tmp/yay-build
rm -rf "$yay_build_dir"
su -l "$USER_NAME" -c \
    "git clone --depth 1 https://aur.archlinux.org/yay.git '${yay_build_dir}' && cd '${yay_build_dir}' && makepkg -f --noconfirm"
yay_pkg=( "$yay_build_dir"/yay-*.pkg.tar.* )
pacman -U --noconfirm "${yay_pkg[@]}"
rm -rf "$yay_build_dir"

echo "Installing packages..."
# yay also runs as the user, for the same makepkg reason. (Git identity
# and shell setup used to happen here, as root, writing root's
# ~/.gitconfig - they now live in bin/configure-shell.sh.)
grep -vE '^\s*(#|$)' "/root/chroot/packages.txt" \
    | su -l "$USER_NAME" -c "yay -S --needed --noconfirm --answerdiff=None --answerclean=None --answeredit=None -"
