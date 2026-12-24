#!/bin/bash

# Description:
#   Partitions the disk, encrypts the root partition, and sets up the
#   Btrfs layout. Ran by main.sh. Expects $DISK, $BOOT_PART, $ROOT_PART,
#   and $LUKS_PASS to be set.
#
#   Subvolume layout:
#     @           /            Root. Snapper snapshots this.
#     @home       /home
#     @log        /var/log     Kept out of rollbacks so logs survive them.
#     @swap       /swap        Holds the swap file. Btrfs cannot snapshot a
#                              subvolume with an active swap file in it.
#     @snapshots  /.snapshots  Kept outside of @ so @ can be replaced on rollback.
#
#   Exports ROOT_PART_UUID ( the LUKS partition ) and ROOT_FS_UUID
#   ( the Btrfs filesystem inside it ).

# Size of the EFI system partition. Limine keeps kernel and initramfs
# copies on it for every bootable snapshot entry, and NVIDIA early-boot
# modules can push a single initramfs past 300M. 8G leaves room for several
# kernel versions' worth of snapshot entries (the entry tools deduplicate
# by content hash, which keeps the growth sublinear).
ESP_SIZE="8G"

# Mount options shared by the compressed subvolumes
COMPRESS_OPTS="compress=zstd"

# subvolume:mountpoint:mount options
# @ must stay first. Every other mountpoint is created inside of it.
SUBVOLUMES=(
    "@:/:${COMPRESS_OPTS}"
    "@home:/home:${COMPRESS_OPTS}"
    "@log:/var/log:${COMPRESS_OPTS}"
    "@swap:/swap:nodatacow"
    "@snapshots:/.snapshots:"
)

# Tear everything down after a failure
cleanup_disk() {
    umount -R /mnt 2>/dev/null
    cryptsetup close cryptroot 2>/dev/null
}

# Partition disk
echo "Partitioning $DISK..."
(
    echo g      # Create GPT partition table
    echo n      # New partition
    echo 1      # Partition number
    echo        # Default first sector
    echo "$ESP_SIZE"
    echo t      # Change type
    echo 1      # EFI System
    echo n      # New partition
    echo 2      # Partition number
    echo        # Default first sector
    echo        # Default last sector (use remaining space)
    echo t      # Change type
    echo 2      # Select partition 2
    echo 20     # Linux filesystem
    echo w      # Write changes
) | fdisk "$DISK"

# Wait for kernel to recognize changes
sleep 2
partprobe "$DISK" || true
sleep 2

# Verify partitions exist
if [[ ! -b "$BOOT_PART" ]]; then
    echo "Error: Boot partition $BOOT_PART not found!"
    exit 1
fi

if [[ ! -b "$ROOT_PART" ]]; then
    echo "Error: Root partition $ROOT_PART not found!"
    exit 1
fi

# Prepare the encrypted root partition
echo "Setting up encrypted root on $ROOT_PART..."
echo -n "$LUKS_PASS" | cryptsetup luksFormat --type luks2 "$ROOT_PART" -d - || {
    echo "Error: Failed to format LUKS partition"
    exit 1
}

echo -n "$LUKS_PASS" | cryptsetup open "$ROOT_PART" cryptroot -d - || {
    echo "Error: Failed to open LUKS partition"
    exit 1
}

# Create the filesystem and its subvolumes
echo "Creating Btrfs filesystem on /dev/mapper/cryptroot..."
mkfs.btrfs -q /dev/mapper/cryptroot || {
    echo "Error: Failed to format root filesystem"
    cryptsetup close cryptroot
    exit 1
}

echo "Creating subvolumes..."
mount -t btrfs -o subvolid=5 /dev/mapper/cryptroot /mnt || {
    echo "Error: Failed to mount top-level subvolume"
    cryptsetup close cryptroot
    exit 1
}

for entry in "${SUBVOLUMES[@]}"; do
    subvol="${entry%%:*}"
    btrfs subvolume create "/mnt/$subvol" || {
        echo "Error: Failed to create subvolume $subvol"
        cleanup_disk
        exit 1
    }
done
umount /mnt

# Mount the subvolumes at their final locations. genfstab records
# whatever is mounted, so these become the fstab entries.
echo "Mounting subvolumes..."
for entry in "${SUBVOLUMES[@]}"; do
    subvol="${entry%%:*}"
    rest="${entry#*:}"
    mountpoint="${rest%%:*}"
    opts="${rest#*:}"

    if [[ "$mountpoint" != "/" ]]; then
        mkdir -p "/mnt$mountpoint"
    fi

    mount -t btrfs -o "subvol=/$subvol${opts:+,$opts}" /dev/mapper/cryptroot "/mnt$mountpoint" || {
        echo "Error: Failed to mount $subvol at $mountpoint"
        cleanup_disk
        exit 1
    }
done

# Snapper requires this directory to be owned by root and not world readable
chmod 750 /mnt/.snapshots

# Prepare the boot partition
echo "Setting up boot partition on $BOOT_PART..."
mkfs.fat -F32 "$BOOT_PART" || {
    echo "Error: Failed to format boot partition"
    cleanup_disk
    exit 1
}

mkdir -p /mnt/boot
mount "$BOOT_PART" /mnt/boot || {
    echo "Error: Failed to mount boot partition"
    cleanup_disk
    exit 1
}

ROOT_PART_UUID=$(blkid -s UUID -o value "$ROOT_PART") || true
ROOT_FS_UUID=$(blkid -s UUID -o value /dev/mapper/cryptroot) || true
if [[ -z "$ROOT_PART_UUID" || -z "$ROOT_FS_UUID" ]]; then
    echo "ERROR: Failed to get the UUIDs of $ROOT_PART"
    cleanup_disk
    exit 1
fi
export ROOT_PART_UUID
export ROOT_FS_UUID

echo "Disk setup complete"
lsblk "$DISK"
