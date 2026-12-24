#!/bin/bash

# Description:
#   Deploys the system-level GUI config (the repo's config/ tree) and
#   generates the machine-local layer by running hypr-profile.sh. Run
#   as the target user by chroot/main.sh, which passes GPU_PROFILE as
#   $1: on a fresh install the NVIDIA driver is not loaded yet, so
#   driver-based detection would fail - the PCI-derived profile from
#   pre/hardware.sh is the source of truth at install time.
#
#   The repo config/ tree stays profile-agnostic: every per-machine bit
#   (uwsm/nvidia presence, AQ_DRM_DEVICES, wallpapers, local.lua,
#   hypridle listeners) is generated, never committed. This replaces
#   the old sync-dotfiles.sh download step, whose rsync excluded the
#   machine-specific env-hyprland file.
#
# Usage:
#   configure-hyprland.sh GPU_PROFILE

set -euo pipefail

GPU_PROFILE="${1:-}"

staged_config="/tmp/larch-config"
staged_bin="/tmp/larch-bin"

# -- Deploy the shared config tree --
# uwsm is handled separately: the nvidia env file is NOT deployed
# unconditionally - its presence on the target system is the NVIDIA
# switch (see config/uwsm/env).
echo "Deploying system config..."
for dir in hypr waybar walker elephant; do
    mkdir -p "$HOME/.config/$dir"
    cp -r "$staged_config/$dir/." "$HOME/.config/$dir/"
done

mkdir -p "$HOME/.config/uwsm"
for file in env env-hyprland gtk qt; do
    cp "$staged_config/uwsm/$file" "$HOME/.config/uwsm/$file"
done

case "$GPU_PROFILE" in
    nvidia|nvidia-hybrid)
        echo "NVIDIA profile: deploying uwsm/nvidia."
        cp "$staged_config/uwsm/nvidia" "$HOME/.config/uwsm/nvidia"
        ;;
esac

# -- Deploy the runtime profile generator --
echo "Installing hypr-profile.sh to ~/.local/bin..."
mkdir -p "$HOME/.local/bin"
cp "$staged_bin/hypr-profile.sh" "$HOME/.local/bin/hypr-profile.sh"
chmod +x "$HOME/.local/bin/hypr-profile.sh"

# -- Generate the machine-local layer from live hardware --
# A failure here is a warning, not an error: the installed system
# degrades gracefully without the generated files and the user can
# re-run hypr-profile.sh after booting.
if ! "$HOME/.local/bin/hypr-profile.sh"; then
    echo "Warning: profile generation failed; re-run hypr-profile.sh after booting." >&2
fi
