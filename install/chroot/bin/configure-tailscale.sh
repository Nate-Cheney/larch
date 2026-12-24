#!/bin/bash

# Description:
#   Sets up one-shot Tailscale authentication for first boot.
#   `tailscale up` cannot run inside the chroot (tailscaled is not
#   running there), so when pre/tailscale.sh gathered an auth key it is
#   stored root-only in /etc/tailscale/ and a oneshot unit registers the
#   machine on the first boot, then removes the key and disables itself.
#   Without a key nothing is created, and authentication is a manual
#   `tailscale up` after first boot.
#   MagicDNS needs no extra .network file: network.sh pointed
#   /etc/resolv.conf at the resolved stub, so tailscaled registers
#   100.100.100.100 with systemd-resolved per-link.

if [[ -r /root/tailscale_auth.sh ]]; then
    # TS_AUTH=<key>, written by install/main/tailscale.sh
    # shellcheck disable=SC1091
    source /root/tailscale_auth.sh
fi

if [[ -z "${TS_AUTH:-}" ]]; then
    echo "No Tailscale auth key found; skipping first-boot authentication."
else
    echo "Configuring Tailscale first-boot authentication..."

    mkdir -p /etc/tailscale
    printf '%s' "${TS_AUTH}" > /etc/tailscale/tsauthkey
    chmod 600 /etc/tailscale/tsauthkey

    # /usr/local/bin may not exist on a fresh install
    mkdir -p /usr/local/bin

    cat << 'EOF_AUTH_SCRIPT' > /usr/local/bin/larch-tailscale-auth
#!/bin/bash
# One-shot Tailscale authentication helper, installed by
# bin/configure-tailscale.sh during the chroot stage. Waits for
# tailscaled to come up, registers with the stored auth key, then
# removes the key file and disables the unit so it never runs again.

KEY_FILE=/etc/tailscale/tsauthkey

# Already authenticated? Then there is nothing to do.
if tailscale status --peers=false &>/dev/null; then
    rm -f "$KEY_FILE"
    systemctl disable tailscale-auth.service
    exit 0
fi

KEY=$(cat "$KEY_FILE")
attempts=0
until tailscale up --accept-routes --auth-key="$KEY"; do
    attempts=$(( attempts + 1 ))
    if (( attempts >= 30 )); then
        echo "larch-tailscale-auth: tailscale up kept failing, giving up" >&2
        exit 1
    fi
    sleep 2
done

rm -f "$KEY_FILE"
systemctl disable tailscale-auth.service
EOF_AUTH_SCRIPT
    chmod 700 /usr/local/bin/larch-tailscale-auth

    mkdir -p /etc/systemd/system

    cat << 'EOF_AUTH_UNIT' > /etc/systemd/system/tailscale-auth.service
[Unit]
Description=Authenticate Tailscale on first boot
After=tailscaled.service
Wants=tailscaled.service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/larch-tailscale-auth
TimeoutStartSec=120

[Install]
WantedBy=multi-user.target
EOF_AUTH_UNIT

    systemctl enable tailscale-auth.service
fi
