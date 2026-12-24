#!/bin/bash

# Description:
#   This script configures everything for the system to boot:
#   snapper, the initramfs, and the Limine boot loader. With the
#   limine entry tools installed (limine-mkinitcpio-hook and
#   limine-snapper-sync, both AUR packages), boot entries are
#   fully automated: limine-install deploys the Limine binary to
#   the ESP (mounted at /boot), limine-update builds the
#   initramfs and generates limine.conf (kernel entries plus a
#   //Snapshots menu that limine-snapper-sync fills with a
#   bootable entry per snapper snapshot), and the packages' own
#   pacman hooks keep everything current on upgrades. Without
#   the tools, the boot setup is configured manually.
#
# Usage:
#   Called from chroot/main.sh AFTER packages.sh (the entry tools are
#   AUR packages) within the arch-chroot environment. swap.sh must be
#   sourced first: it exports SWAP_OFFSET for the hibernation resume
#   parameters below.

# Load configuration
source /root/chroot_config.sh

# Configure snapper. snap-pac (installed by pacstrap) creates pre/post
# snapshots around pacman transactions, but only once a config exists.
#
# create-config wants to create an @/.snapshots subvolume, but @snapshots
# is already mounted at /.snapshots (disk.sh). Temporarily move the mount
# aside, let snapper create (and then discard) its subvolume, and restore
# the mount - fstab already has the @snapshots entry from genfstab.
echo "Configuring snapper..."
if [[ ! -e /etc/snapper/configs/root ]]; then
    umount /.snapshots
    rm -r /.snapshots
    snapper -c root create-config /
    btrfs subvolume delete /.snapshots
    mkdir /.snapshots
    mount /.snapshots
fi
chmod 750 /.snapshots
# limine-snapper-sync ships a drop-in (snapper-cleanup.service.d) that
# defers snapshot cleanup until boot entries are synced; it applies
# automatically once the cleanup service is enabled here.
systemctl enable snapper-timeline.timer snapper-cleanup.timer

# Pin the initramfs compression explicitly. limine-snapper-sync
# deduplicates kernel files on the ESP by content hash; reproducible
# builds make unchanged initramfs images actually identical so the hash
# matches and no duplicate copy is stored per snapshot entry.
if grep -q '^#COMPRESSION=' /etc/mkinitcpio.conf; then
    sed -i 's/^#COMPRESSION=.*/COMPRESSION="zstd"/' /etc/mkinitcpio.conf
elif ! grep -q '^COMPRESSION=' /etc/mkinitcpio.conf; then
    echo 'COMPRESSION="zstd"' >> /etc/mkinitcpio.conf
fi

# ---------------------------------------------------------------------------
# Automated boot setup: limine-entry-tool (provided by
# limine-mkinitcpio-hook) + limine-snapper-sync.
# ---------------------------------------------------------------------------
configure_limine_automated() {
    # Configure mkinitcpio
    #
    #   microcode       - embeds CPU microcode in the initramfs. Replaces
    #                     the separate initrd /${CPU_UCODE}.img entry; the
    #                     CPU_UCODE package itself is still installed by
    #                     pacstrap.
    #   resume          - restores the hibernation image from the swap file
    #                     created by swap.sh. Placed after encrypt: the
    #                     swap file lives inside cryptroot, so the LUKS
    #                     partition must be open first, and the passphrase
    #                     is only prompted once for both.
    #   btrfs           - honors rootflags=subvol=, required because @ is
    #                     not the default subvolume. Also allows booting
    #                     snapshot subvolumes.
    #   btrfs-overlayfs - from limine-mkinitcpio-hook (there is no "limine"
    #                     mkinitcpio hook; kernel entries are managed by
    #                     the package's pacman hooks instead). Boots
    #                     read-only snapshots with a tmpfs writable
    #                     overlay, so services that need write access
    #                     (greetd, etc.) can still start.
    #   fsck            - dropped, btrfs does not use fsck
    echo "Configuring mkinitcpio hooks..."
    sed -i 's/^HOOKS=(.*)/HOOKS=(base udev autodetect microcode modconf keyboard block encrypt resume btrfs filesystems btrfs-overlayfs)/' /etc/mkinitcpio.conf

    # The entry tools store kernel files in a directory named after the
    # machine ID and target the OS entry by it. A fresh pacstrap leaves
    # /etc/machine-id empty (systemd commits one on first boot); commit
    # it now - a first-boot regeneration would no longer match the ESP
    # layout written during install.
    if [[ ! -s /etc/machine-id ]]; then
        echo "Generating machine-id..."
        systemd-machine-id-setup || true
    fi

    # Shared configuration for limine-entry-tool and limine-snapper-sync.
    # KERNEL_CMDLINE must be set explicitly: the tools otherwise fall back
    # to /proc/cmdline, which inside the chroot is the live ISO's.
    echo "Writing /etc/default/limine..."
    cat << EOF_LIMINE_DEFAULT > /etc/default/limine
# The ESP (FAT32, from disk.sh) is mounted at /boot and holds limine.conf
# at its root, kernel files under /boot/<machine-id>/, and the Limine
# binary. Both tools find it automatically; set the paths explicitly so
# the install never depends on autodetection.
ESP_PATH=/boot
BOOT_PATH=/boot

# '+' appends and ignores /etc/kernel/cmdline and /proc/cmdline (which,
# inside the chroot, is the live ISO's). rootflags=subvol=@ is required
# because @ is not the default subvolume; the resume parameters point at
# the swap file swap.sh created inside cryptroot (@swap subvolume).
KERNEL_CMDLINE[default]+=cryptdevice=UUID=${ROOT_PART_UUID}:cryptroot root=/dev/mapper/cryptroot rootflags=subvol=@ rw resume=UUID=${ROOT_FS_UUID} resume_offset=${SWAP_OFFSET}

# Fallback initramfs for the main kernel only: fallback images skip
# autodetect and are large, and they are excluded from snapshot entries
# below.
MKINITCPIO_FALLBACK=linux

# Also maintain EFI/BOOT/BOOTX64.EFI (the removable-media path) so the
# firmware finds Limine even without an NVRAM entry. limine-install
# registers the NVRAM entry itself.
ENABLE_LIMINE_FALLBACK=yes

# Embed BLAKE2 checksums of the bootable files in limine.conf; Limine
# verifies them at boot.
ENABLE_VERIFICATION=yes

# --- limine-snapper-sync ---
# larch keeps snapshots in a dedicated @snapshots subvolume (disk.sh), not
# snapper's default @/.snapshots - the tools' autodetection assumes the
# latter, so set the path explicitly.
SNAPPER_CONFIG_NAME=root
ROOT_SUBVOLUME_PATH=/@
ROOT_SNAPSHOTS_PATH=/@snapshots

# 'replace' creates a new subvolume from the chosen snapshot and swaps it
# with @; the other subvolumes (@home, @log, @swap) are unaffected.
RESTORE_METHOD=replace

# Keep fallback images (and any foreign OS entries) out of snapshot
# entries - the fallback image is only for a broken main image on this
# machine, not something to roll back to.
EXCLUDE_SNAPSHOT_ENTRIES="Windows*, windows*, *fallback"

# Fast hashing for kernel file deduplication (xxhash package).
HASH_FUNCTION=xxhash

# Read-only snapshots stay read-only: btrfs-overlayfs provides the
# writable layer at boot, so writable snapshots are unnecessary.
SNAPSHOT_WRITABLE=no
EOF_LIMINE_DEFAULT

    # Deploy Limine (UEFI): copies BOOTX64.EFI to EFI/limine/limine_x64.efi
    # and registers an NVRAM entry; --fallback also refreshes the
    # removable-media copy. A BIOS install is not possible with this
    # partition layout (no BIOS boot partition on the GPT disk).
    echo "Deploying Limine..."
    limine-install
    limine-install --fallback

    # Build the initramfs (via limine-mkinitcpio), copy the kernel files
    # to the ESP, and generate limine.conf - kernel entries plus the
    # //Snapshots menu that limine-snapper-sync fills in. From here on the
    # tools' own pacman hooks handle kernel upgrades and Limine binary
    # redeployments; nothing of larch's remains to maintain.
    echo "Generating boot configuration..."
    limine-update

    # Watch for snapshot creation/deletion in real time (needs
    # inotify-tools, in packages.txt); the snapper plugin integration
    # covers the remaining events.
    if systemctl cat limine-snapper-sync.service &>/dev/null; then
        systemctl enable limine-snapper-sync.service
    else
        echo "Warning: limine-snapper-sync.service not found; snapshot entries will only sync via the snapper plugins." >&2
    fi

    # Validate the tool configuration while still in the chroot. No
    # snapshots exist yet, so this is a no-op that still parses
    # limine.conf, checks the subvolume paths, and surfaces problems now
    # instead of at first boot.
    echo "Running initial snapshot sync..."
    limine-snapper-sync

    # A rollback point whose kernel matches the freshly installed one.
    # Snapshots from before the tools existed cannot boot (their kernel
    # files were never copied to the ESP), so this is the earliest useful
    # snapshot. Sync again to generate its boot entry.
    echo "Creating post-install snapshot..."
    snapper -c root create --description "post-install"
    limine-snapper-sync

    echo "Boot configuration:"
    cat /boot/limine.conf
}

# ---------------------------------------------------------------------------
# Manual boot setup: the pre-automation larch flow. Used when the limine
# entry tools are unavailable, e.g. their AUR builds failed or they were
# removed from packages.txt.
# ---------------------------------------------------------------------------
configure_limine_manual() {
    # Same HOOKS as the automated path minus btrfs-overlayfs: that hook
    # comes from limine-mkinitcpio-hook, which is exactly what is missing
    # here.
    echo "Configuring mkinitcpio hooks..."
    sed -i 's/^HOOKS=(.*)/HOOKS=(base udev autodetect microcode modconf keyboard block encrypt resume btrfs filesystems)/' /etc/mkinitcpio.conf

    # Generate the initramfs. It is written to /boot, which is the ESP, so
    # the kernel and initramfs images are already where Limine expects
    # them.
    echo "Generating initramfs..."
    mkinitcpio -P

    # Deploy Limine (UEFI). BOOTX64.EFI goes to the removable-media path
    # so the firmware finds it even without an NVRAM entry. limine.conf
    # lives at the root of the ESP next to the kernels.
    echo "Deploying Limine..."
    mkdir -p /boot/EFI/BOOT
    cp /usr/share/limine/BOOTX64.EFI /boot/EFI/BOOT/BOOTX64.EFI

    # Register a proper NVRAM boot entry as well. Purely a nicety - the
    # removable-media path above boots on its own.
    if command -v efibootmgr >/dev/null && [[ -d /sys/firmware/efi/efivars ]]; then
        ESP_DEV="$(findmnt -no SOURCE /boot)"
        ESP_DISK="/dev/$(lsblk -no pkname "$ESP_DEV")"
        [[ "$ESP_DEV" =~ ([0-9]+)$ ]] && ESP_PARTNUM="${BASH_REMATCH[1]}"
        if [[ -n "$ESP_PARTNUM" ]]; then
            efibootmgr --create --disk "$ESP_DISK" --part "$ESP_PARTNUM" \
                --label "Limine Boot Manager" \
                --loader '\EFI\BOOT\BOOTX64.EFI' --unicode || true
        fi
    fi

    # Re-deploy the Limine binary whenever the limine package is upgraded.
    # Kernels and initramfs images need no hook: mkinitcpio already writes
    # them straight to the ESP at /boot, and limine.conf points at fixed
    # names.
    mkdir -p /etc/pacman.d/hooks
    cat << 'EOF_LIMINE_HOOK' > /etc/pacman.d/hooks/99-limine.hook
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = limine

[Action]
Description = Deploying Limine after upgrade...
When = PostTransaction
Exec = /usr/bin/cp /usr/share/limine/BOOTX64.EFI /boot/EFI/BOOT/BOOTX64.EFI
EOF_LIMINE_HOOK

    # Create limine.conf. boot(): refers to the partition holding
    # limine.conf, i.e. the ESP mounted at /boot.
    cat << EOF_LIMINE_CONF > /boot/limine.conf
timeout: 3
default_entry: 1

/Arch Linux
    protocol: linux
    path: boot():/vmlinuz-linux
    cmdline: cryptdevice=UUID=${ROOT_PART_UUID}:cryptroot root=/dev/mapper/cryptroot rootflags=subvol=@ rw resume=UUID=${ROOT_FS_UUID} resume_offset=${SWAP_OFFSET}
    module_path: boot():/initramfs-linux.img

/Arch Linux (fallback initramfs)
    protocol: linux
    path: boot():/vmlinuz-linux
    cmdline: cryptdevice=UUID=${ROOT_PART_UUID}:cryptroot root=/dev/mapper/cryptroot rootflags=subvol=@ rw resume=UUID=${ROOT_FS_UUID} resume_offset=${SWAP_OFFSET}
    module_path: boot():/initramfs-linux-fallback.img

# Template for booting a snapper snapshot. Uncomment, replace N with a
# number from `snapper -c root list`. The snapshot mounts read-only, which
# is fine for repairing a broken system or verifying a rollback target.
# Changes made in this session are lost on reboot.
#
# /Snapshot N
#     protocol: linux
#     path: boot():/vmlinuz-linux
#     cmdline: cryptdevice=UUID=${ROOT_PART_UUID}:cryptroot root=/dev/mapper/cryptroot rootflags=subvol=@snapshots/N/snapshot rw
#     module_path: boot():/initramfs-linux.img
EOF_LIMINE_CONF

    echo "Boot configuration:"
    cat /boot/limine.conf
}

if command -v limine-update >/dev/null 2>&1 \
   && command -v limine-snapper-sync >/dev/null 2>&1; then
    configure_limine_automated
else
    echo "Warning: limine entry tools not found (AUR build failure, or" >&2
    echo "removed from packages.txt?); configuring the boot setup manually." >&2
    configure_limine_manual
fi
