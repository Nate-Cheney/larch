#!/bin/bash

# Description:
#   Configures and enables fail2ban. On Arch, sshd logs go to the
#   journal - not /var/log/auth.log - so fail2ban's default file backend
#   never matches anything and the shipped sshd jail stays inert. Every
#   jail therefore uses backend=systemd. The Tailscale CGNAT range is
#   trusted so tailnet SSH cannot get the machine banned.

echo "Configuring fail2ban..."

# The directory only exists once the fail2ban package is installed; do
# not rely on that.
mkdir -p /etc/fail2ban

cat << 'EOF_JAIL' > /etc/fail2ban/jail.local
[DEFAULT]
# Arch logs to the journal; the default file backend would never match.
backend = systemd
# Trust loopback and the Tailscale CGNAT range (tailnet traffic).
ignoreip = 127.0.0.1/8 ::1 100.64.0.0/10

[sshd]
enabled = true
maxretry = 5
backend = systemd
EOF_JAIL

if [[ -f /usr/lib/systemd/system/fail2ban.service ]]; then
    systemctl enable fail2ban.service
fi
