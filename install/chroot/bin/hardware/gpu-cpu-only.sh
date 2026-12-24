#!/bin/bash

# Description:
#   Driver setup for systems with only an integrated GPU (no discrete
#   card detected). Installs the Mesa OpenGL stack plus the
#   vendor-specific Vulkan and VA-API drivers, selected via IGPU_VENDOR
#   from chroot_config.sh.
#   https://wiki.archlinux.org/title/Intel_graphics
#   https://wiki.archlinux.org/title/AMD_GPU

source /root/chroot/bin/hardware/gpu-common.sh

enable_multilib

install_pkgs mesa lib32-mesa

case "$IGPU_VENDOR" in
    intel)
        # intel-media-driver: VA-API for Broadwell (Gen 8) and newer.
        install_pkgs vulkan-intel lib32-vulkan-intel intel-media-driver
        ;;
    amd)
        # libva-mesa-driver: VA-API for all modern AMD GPUs.
        install_pkgs vulkan-radeon lib32-vulkan-radeon libva-mesa-driver
        ;;
esac
