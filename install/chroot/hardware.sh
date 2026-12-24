#!/bin/bash

# Description:
#   Dispatches to the GPU driver script matching the profile detected
#   by pre/hardware.sh (passed in via chroot_config.sh). Sourced by
#   main.sh BEFORE boot.sh: each gpu-*.sh script only installs packages
#   and appends to the mkinitcpio MODULES= array; boot.sh then performs
#   the single initramfs regeneration with the modules already in place.

# Load configuration
source /root/chroot_config.sh

case "$GPU_PROFILE" in
    cpu-only)       source /root/chroot/bin/hardware/gpu-cpu-only.sh ;;
    intel-discrete) source /root/chroot/bin/hardware/gpu-intel-discrete.sh ;;
    nvidia)         source /root/chroot/bin/hardware/gpu-nvidia.sh ;;
    nvidia-hybrid)  source /root/chroot/bin/hardware/gpu-nvidia-hybrid.sh ;;
    *)
        echo "Unknown GPU profile: $GPU_PROFILE" >&2
        exit 1
        ;;
esac
