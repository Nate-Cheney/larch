#!/bin/bash

# Description:
#   Driver setup for a single discrete NVIDIA GPU (Turing or newer,
#   e.g. GTX 1660 Ti). nvidia-open provides the open kernel modules,
#   which NVIDIA recommends for Turing and later; nvidia-utils supplies
#   the proprietary userspace and blacklists nouveau.
#
#   nvidia_drm modeset+fbdev are enabled by default since
#   nvidia-utils 560, so no kernel parameters are needed for Wayland.
#   https://wiki.archlinux.org/title/NVIDIA

source /root/chroot/bin/hardware/gpu-common.sh

enable_multilib

# mesa is installed alongside the NVIDIA stack as a software-rendering
# (llvmpipe) fallback and for Xwayland edge cases. linux-firmware-nvidia
# is a no-op if the linux-firmware meta package already pulled it in.
install_pkgs mesa lib32-mesa \
             nvidia-open nvidia-utils lib32-nvidia-utils \
             nvidia-settings \
             linux-firmware-nvidia

# Early-load the NVIDIA modules so they are ready before the display
# manager starts and nouveau never gets a chance to claim the card.
add_mkinitcpio_modules nvidia nvidia_modeset nvidia_uvm nvidia_drm
