#!/bin/bash

# Description:
#   Driver setup for hybrid (Optimus) laptops: an Intel iGPU that drives
#   the built-in display plus an NVIDIA dGPU (e.g. RTX A2000).
#   Installs the Intel stack for the iGPU, the NVIDIA open modules for
#   the dGPU, and nvidia-prime so applications can opt into the dGPU
#   with `prime-run`.
#   https://wiki.archlinux.org/title/NVIDIA_Optimus
#   https://wiki.archlinux.org/title/PRIME

# NOTE (Ampere laptops): NVIDIA's GSP firmware is known to cause complete
# failure on some laptops with Ampere dGPUs. If the dGPU does not work
# after install, create /etc/modprobe.d/nvidia.conf containing:
#     options nvidia NVreg_EnableGpuFirmware=0
# and regenerate the initramfs.

source /root/chroot/bin/hardware/gpu-common.sh

enable_multilib

# Intel iGPU side (drives the internal panel)
install_pkgs mesa lib32-mesa \
             vulkan-intel \
             intel-media-driver

# NVIDIA dGPU side
install_pkgs nvidia-open nvidia-utils lib32-nvidia-utils \
             linux-firmware-nvidia

# PRIME render offload: run demanding apps on the dGPU via prime-run.
install_pkgs nvidia-prime

# Early-load the NVIDIA modules so they are ready before the display
# manager starts and nouveau never gets a chance to claim the card.
add_mkinitcpio_modules nvidia nvidia_modeset nvidia_uvm nvidia_drm
