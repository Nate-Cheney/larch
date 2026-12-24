#!/bin/bash

# Description:
#   Writes the values gathered by the pre scripts to /mnt/root/chroot_config.sh
#   so the chroot scripts can source them. Ran by main.sh. main.sh removes
#   the file once the chroot scripts finish.

# Values are shell-quoted so passwords with special characters survive
# being sourced
{
    printf 'TIMEZONE=%q\n' "$TIMEZONE"
    printf 'LOCALE=%q\n' "$LOCALE"
    printf 'HOST_NAME=%q\n' "$HOST_NAME"
    printf 'USER_NAME=%q\n' "$USER_NAME"
    printf 'CPU_UCODE=%q\n' "$CPU_UCODE"
    printf 'GPU_PROFILE=%q\n' "$GPU_PROFILE"
    printf 'IGPU_VENDOR=%q\n' "$IGPU_VENDOR"
    printf 'IS_LAPTOP=%q\n' "$IS_LAPTOP"
    printf 'ROOT_PART_UUID=%q\n' "$ROOT_PART_UUID"
    printf 'ROOT_FS_UUID=%q\n' "$ROOT_FS_UUID"
    printf 'ROOT_PASS=%q\n' "$ROOT_PASS"
    printf 'USER_PASS=%q\n' "$USER_PASS"
} > /mnt/root/chroot_config.sh

chmod 600 /mnt/root/chroot_config.sh
