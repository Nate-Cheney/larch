#!/bin/bash

# Description:
#   Configures and enables ufw:
#     - default deny incoming / allow outgoing
#     - SSH allowed from anywhere as a rescue path for when Tailscale is
#       broken (drop this rule for a leaner surface if undesired)
#     - everything allowed on tailscale0 - without this, ufw's deny
#       incoming would block the tailnet traffic that
#       `tailscale up --accept-routes` sets up
#   The old setup's blanket `allow 80` / `allow 443` rules are
#   intentionally gone: nothing on this desktop listens there.

echo "Configuring ufw..."

ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow in on tailscale0

ufw --force enable
