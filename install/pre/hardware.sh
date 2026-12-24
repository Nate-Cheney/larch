#!/bin/bash

# Description:
#   Prerequisite script that classifies the GPUs into a profile so
#   later stages can install the matching drivers and boot config:
#     cpu-only        A single Intel or AMD integrated GPU
#     intel-discrete  A single discrete Intel Arc GPU
#     nvidia          A single discrete NVIDIA GPU
#     nvidia-hybrid   An NVIDIA GPU next to an integrated GPU ( Optimus laptops )
#   Also exports IGPU_VENDOR ( intel or amd ) when an integrated GPU is found.

gpus=()

for dev in /sys/bus/pci/devices/*; do
    # 0x03xxxx is a display controller ( VGA or 3D )
    [[ "$(cat "$dev/class")" == 0x03* ]] || continue
    gpus+=("$(cut -c3- "$dev/vendor"):$(cut -c3- "$dev/device")")
done

nvidia=0
intel_discrete=0
IGPU_VENDOR=""

for gpu in "${gpus[@]}"; do
    case "$gpu" in
        10de:*)            nvidia=1 ;;
        8086:56*|8086:e2*) intel_discrete=1 ;;  # Arc Alchemist and Battlemage
        8086:*)            IGPU_VENDOR="intel" ;;
        1002:*)            IGPU_VENDOR="amd" ;;
    esac
done

GPU_PROFILE="cpu-only"
if (( nvidia && ${#gpus[@]} > 1 )); then
    GPU_PROFILE="nvidia-hybrid"
elif (( nvidia )); then
    GPU_PROFILE="nvidia"
elif (( intel_discrete )); then
    GPU_PROFILE="intel-discrete"
fi

export GPU_PROFILE
export IGPU_VENDOR

# A battery means a laptop. (A UPS also shows up in
# /sys/class/power_supply, but never named BAT*.) Desktops with an
# eDP panel do not exist, so the connector check adds nothing.
IS_LAPTOP=0
for bat in /sys/class/power_supply/BAT*; do
    [[ -d "$bat" ]] && { IS_LAPTOP=1; break; }
done
export IS_LAPTOP

echo "Detected GPU profile: $GPU_PROFILE"
echo "Laptop: $IS_LAPTOP"
