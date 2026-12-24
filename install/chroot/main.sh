#!/bin/bash

# Description:
#   Orchestrates scripts that run in the chroot environment

set -eEo pipefail

# Load configuration
source /root/chroot_config.sh

# Remove the temporary passwordless sudo grant (created by user.sh for
# the package stage) no matter how the install ends.
trap 'rm -f /etc/sudoers.d/99-larch-install' EXIT

source "/root/chroot/timezone.sh"
source "/root/chroot/locale.sh"
source "/root/chroot/network.sh"
source "/root/chroot/hardware.sh"
source "/root/chroot/swap.sh"
source "/root/chroot/user.sh"
source "/root/chroot/packages.sh"

# Boot setup runs after the package stage: the limine entry tools that
# automate the boot configuration are AUR packages installed there.
# swap.sh must still run before boot.sh: it exports SWAP_OFFSET, which
# boot.sh puts on the kernel command line for hibernation.
source "/root/chroot/boot.sh"

# Post-package configuration. System-level scripts are sourced as root;
# user-level scripts run as $USER_NAME. /root is not readable by the
# user, so the bin scripts are staged somewhere the user can reach.
echo "Running post-install configuration..."
rm -rf /tmp/larch-bin /tmp/larch-config
cp -r /root/chroot/bin /tmp/larch-bin
cp -r /root/larch-config /tmp/larch-config
# hypr-profile.sh and dotfiles-sync.sh are runtime tools rather than
# chroot scripts: stage them alongside the bin scripts so
# configure-hyprland.sh / configure-dotfiles.sh can install them for
# the user.
cp /root/larch-bin/hypr-profile.sh /tmp/larch-bin/
cp /root/larch-bin/dotfiles-sync.sh /tmp/larch-bin/
chmod -R a+rX /tmp/larch-bin /tmp/larch-config

# User level first: the dotfiles are copied into ~/.config (see
# configure-dotfiles.sh), not stowed, so nothing larch generates can
# end up inside a git checkout. The greeter wallpaper does NOT come
# from the dotfiles - it comes from the config/ tree that
# configure-hyprland.sh deploys below, which is why that must run
# before configure-greetd.sh goes looking for it.
su -l "$USER_NAME" -c "bash /tmp/larch-bin/configure-dotfiles.sh"

# System GUI config: deploy config/ and generate the machine-local
# layer (greeter wallpaper included) - still before configure-greetd.sh
# goes looking for that wallpaper.
su -l "$USER_NAME" -c "bash /tmp/larch-bin/configure-hyprland.sh '$GPU_PROFILE'"

# System level
source "/root/chroot/bin/configure-greetd.sh"
source "/root/chroot/bin/configure-services.sh"
source "/root/chroot/bin/configure-user_services.sh"
source "/root/chroot/bin/configure-keyring.sh"
source "/root/chroot/bin/configure-fail2ban.sh"
source "/root/chroot/bin/configure-firewall.sh"
source "/root/chroot/bin/configure-tailscale.sh"

# User level
su -l "$USER_NAME" -c "bash /tmp/larch-bin/configure-appearance.sh"
su -l "$USER_NAME" -c "bash /tmp/larch-bin/configure-shell.sh"
su -l "$USER_NAME" -c "bash /tmp/larch-bin/configure-devpod.sh"
su -l "$USER_NAME" -c "bash /tmp/larch-bin/hide-apps.sh"

rm -rf /tmp/larch-bin /tmp/larch-config
echo "Post-install configuration complete."
