#!/bin/bash

# Description:
#   This script sets the timezone for the system.


# Load configuration
source /root/chroot_config.sh

# Set time zone
echo "Setting timezone to $TIMEZONE..."
ln -sf /usr/share/zoneinfo/$TIMEZONE /etc/localtime
hwclock --systohc

