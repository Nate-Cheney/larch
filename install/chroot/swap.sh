#!/bin/bash

# Description:
#   Creates the swap file for hibernation and registers it with systemd.
#   The file lives in the @swap subvolume (mounted at /swap, nodatacow),
#   created via btrfs filesystem mkswapfile so the NOCOW / no-compression /
#   no-snapshot constraints for Btrfs swap files are guaranteed.
#
#   Swap is activated on first boot by the swapfile.swap systemd unit, not
#   here: swapon during the install would keep /mnt/swap busy and break the
#   umount -R /mnt teardown in main/main.sh.
#
#   The size (RAM + 2 GB) exists for hibernation, so this script also
#   exports SWAP_OFFSET: hibernation needs resume=<ROOT_FS_UUID> and
#   resume_offset=<SWAP_OFFSET> on the kernel cmdline, and a swap file's
#   physical offset is only known once the file exists. boot.sh consumes
#   the export, so this script must be sourced BEFORE boot.sh.

# Load configuration
source /root/chroot_config.sh

SWAP_FILE="/swap/swapfile"

# The swap file must land in the @swap subvolume, not in @ (snapshotted,
# COW). Fail loudly if the layout is not what disk.sh created.
if ! mountpoint -q /swap; then
    echo "Error: /swap is not a mountpoint; refusing to create the swap file in @" >&2
    exit 1
fi

# Swap file size: total RAM + 2 GB, enough to hold the hibernation image
# with a small tolerance. /proc/meminfo is the live environment's, but the
# chroot runs on the same machine, so the total is the target's.
MEM_KB=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
MEM_MB=$((MEM_KB / 1024))
SWAP_MB=$((MEM_MB + 2048))

echo "Detected RAM: ${MEM_MB} MB"
echo "Creating a ${SWAP_MB} MB swap file at ${SWAP_FILE}..."

btrfs filesystem mkswapfile --size "${SWAP_MB}m" --uuid clear "$SWAP_FILE" || {
    echo "Error: failed to create the swap file" >&2
    exit 1
}

# Physical location of the swap file, in pages, exactly as the kernel's
# resume_offset parameter expects it. boot.sh puts this on the cmdline;
# without it the kernel cannot find the hibernation image at boot.
SWAP_OFFSET="$(btrfs inspect-internal map-swapfile --resume-offset "$SWAP_FILE")"
if [[ ! "${SWAP_OFFSET}" =~ ^[0-9]+$ ]]; then
    echo "Error: could not determine the swap file's resume offset" >&2
    exit 1
fi
export SWAP_OFFSET

# Activate the swap on every boot. Enabled, not started: see header.
cat > /etc/systemd/system/swapfile.swap << EOF
[Swap]
What=${SWAP_FILE}

[Install]
WantedBy=swap.target
EOF
systemctl enable swapfile.swap

echo "Swap file created (${SWAP_MB} MB, resume_offset=${SWAP_OFFSET})."
