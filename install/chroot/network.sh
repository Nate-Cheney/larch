#!/bin/bash

# Description:
#   This script configures the network stack (NetworkManager +
#   systemd-resolved) with support for Tailscale MagicDNS.

# Load configuration
source /root/chroot_config.sh

echo "Configuring network..."

echo "$HOST_NAME" > /etc/hostname

cat << EOF_HOSTS > /etc/hosts
127.0.0.1  localhost
::1        localhost
127.0.1.1  ${HOST_NAME}.localdomain ${HOST_NAME}
EOF_HOSTS

# --- Tailscale MagicDNS prerequisite ---
# Point /etc/resolv.conf at resolved's stub (127.0.0.53). tailscaled detects
# this symlink and registers 100.100.100.100 with resolved per-link, instead of
# overwriting resolv.conf itself. The symlink is intentionally "dangling" in
# the chroot; resolved populates it on first boot.
ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

# Global fallback resolvers. When MagicDNS is on, Tailscale forwards
# non-tailnet queries here; when Tailscale is down, resolved still resolves.
mkdir -p /etc/systemd/resolved.conf.d
cat << EOF_RESOLVED > /etc/systemd/resolved.conf.d/dns_servers.conf
[Resolve]
DNS=1.1.1.1 1.0.0.1
Domains=~.
EOF_RESOLVED

# --- NetworkManager ---
# Hand all DNS configuration to systemd-resolved rather than writing
# /etc/resolv.conf directly. This prevents NM from clobbering the
# stub symlink above (and clobbering tailscale's DNS settings).
mkdir -p /etc/NetworkManager/conf.d
cat << EOF_NM > /etc/NetworkManager/conf.d/90-dns.conf
[main]
dns=systemd-resolved
EOF_NM

# Enable network stack
systemctl enable NetworkManager.service
systemctl enable systemd-resolved.service

# Disable wait-online (causes time out issues)
systemctl disable NetworkManager-wait-online.service

# Enable Tailscale if installed (requires 'tailscale' in the package list)
if [ -f /usr/lib/systemd/system/tailscaled.service ]; then
    systemctl enable tailscaled.service
fi
