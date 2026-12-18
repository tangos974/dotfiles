#!/usr/bin/env bash
# Install the root half of the extra DNS provider "DigiGes" (Digitale
# Gesellschaft + FDN): the helper at /usr/local/bin/omarchy-dns-digiges and a
# sudoers rule letting wheel run it without a password (same arrangement as
# Omarchy's own omarchy-dns), so the network panel pill and the
# Setup > Network > DNS row work with one click.
#
# The unprivileged half is stowed: the omarchy-dns override (omarchy-bin), the
# panel pill (omarchy/plugins/tang.network) and the menu row
# (omarchy/extensions/omarchy-menu.jsonc). This does NOT switch DNS.
#
# Also installs vpn-dns-keep-digiges (+ a .path unit) so a VPN tunnel cannot
# take system DNS away from the global DigiGes servers.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

helper=/usr/local/bin/omarchy-dns-digiges
sudo install -o root -g root -m 0755 "$SCRIPT_DIR/omarchy-dns-digiges" "$helper"

printf '%s\n' "%wheel ALL=(root) NOPASSWD: $helper \"\"" >"$tmp"
visudo -cf "$tmp" >/dev/null
sudo install -o root -g root -m 0440 "$tmp" /etc/sudoers.d/omarchy-dns-digiges

# Keep DigiGes whatever VPN is up: a path unit watches resolved's per-link
# state and strips the catch-all DNS a tunnel registers (see the helper).
keeper=/usr/local/bin/vpn-dns-keep-digiges
sudo install -o root -g root -m 0755 "$SCRIPT_DIR/vpn-dns-keep-digiges" "$keeper"

sudo tee /etc/systemd/system/vpn-dns-keep-digiges.service >/dev/null <<UNIT
[Unit]
Description=Strip VPN tunnel DNS so system DNS stays on DigiGes
After=systemd-resolved.service

[Service]
Type=oneshot
ExecStart=$keeper
UNIT

sudo tee /etc/systemd/system/vpn-dns-keep-digiges.path >/dev/null <<'UNIT'
[Unit]
Description=Watch systemd-resolved link DNS for VPN tunnels
After=systemd-resolved.service

[Path]
PathChanged=/run/systemd/resolve/netif
PathModified=/run/systemd/resolve/netif

[Install]
WantedBy=multi-user.target
UNIT

sudo systemctl daemon-reload
sudo systemctl enable --now vpn-dns-keep-digiges.path
sudo systemctl start vpn-dns-keep-digiges.service

echo "DNS provider installed. Pick it in the network panel or run: omarchy-dns DigiGes"
