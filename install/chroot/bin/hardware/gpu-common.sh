#!/bin/bash

# Description:
#   Shared helpers for the GPU hardware scripts in this directory.
#   Sourced by each gpu-*.sh script; never invoked directly.
#   These scripts run inside the arch-chroot (sourced by main.sh, so
#   `set -eEo pipefail` is inherited: any failure aborts the install).

# Paths are overridable so the helpers can be exercised in tests
# outside a chroot.
MKINITCPIO_CONF=${MKINITCPIO_CONF:-/etc/mkinitcpio.conf}
PACMAN_CONF=${PACMAN_CONF:-/etc/pacman.conf}

# install_pkgs PKG...
#   Installs packages with pacman, skipping anything already present.
install_pkgs() {
    pacman -S --noconfirm --needed "$@"
}

# enable_multilib
#   Uncomments the [multilib] repository in /etc/pacman.conf (a no-op if
#   already enabled) and refreshes the sync databases so lib32-* packages
#   from the multilib repo can be installed. Called before any lib32-*
#   package is installed; must run before packages.sh too, since yay
#   would otherwise fail resolving them.
enable_multilib() {
    if ! grep -q '^\[multilib\]' "$PACMAN_CONF"; then
        echo "Enabling [multilib] in /etc/pacman.conf..."
        # The stock file ends with:
        #   #[multilib]
        #   #Include = /etc/pacman.d/mirrorlist
        # Uncomment the header, then the Include line directly after it.
        # The address form cannot match [multilib-testing] etc. because of
        # the escaped closing bracket.
        sed -i -e 's|^#\[multilib\]|[multilib]|' \
               -e '/^\[multilib\]$/{n;s|^#Include|Include|}' \
               "$PACMAN_CONF"
    fi
    pacman -Sy
}

# add_mkinitcpio_modules MODULE...
#   Idempotently appends modules to the MODULES= array in
#   /etc/mkinitcpio.conf so they are early-loaded from the initramfs.
#   The initramfs itself is NOT regenerated here: boot.sh (which runs
#   after hardware.sh) performs the single `mkinitcpio -P`.
add_mkinitcpio_modules() {
    local module
    for module in "$@"; do
        # Create the array if the line is missing entirely.
        if ! grep -q '^MODULES=' "$MKINITCPIO_CONF"; then
            echo 'MODULES=()' >> "$MKINITCPIO_CONF"
        fi
        # Word-boundary match so "nvidia" does not count as present
        # when only "nvidia_modeset" is listed.
        if ! grep -Eq "^MODULES=\([^)]*\<$module\>" "$MKINITCPIO_CONF"; then
            sed -i -E "s/^MODULES=\(([^)]*)\)/MODULES=(\1 $module)/" \
                "$MKINITCPIO_CONF"
        fi
    done
}
