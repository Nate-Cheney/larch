#!/bin/bash

# Description:
#   Driver setup for a discrete Intel Arc GPU (Alchemist / Battlemage,
#   e.g. Arc B580). Mesa's ANV/iris drivers handle OpenGL and Vulkan;
#   the xe kernel module drives the card.
#
#   NOTE: Resizable BAR must be enabled in UEFI setup. It cannot be
#   configured from the OS, and with it disabled the card loses
#   significant performance and some programs (vainfo, mpv) can crash
#   with bus errors.
#   https://wiki.archlinux.org/title/Intel_graphics

source /root/chroot/bin/hardware/gpu-common.sh

enable_multilib

install_pkgs mesa lib32-mesa \
             vulkan-intel lib32-vulkan-intel \
             intel-media-driver \
             intel-gpu-tools \
             linux-firmware-intel

# Early-load xe for a flicker-free handoff from the firmware framebuffer
# (the HOOKS line set by boot.sh does not include the kms hook, so
# modules must be listed here instead).
add_mkinitcpio_modules xe
