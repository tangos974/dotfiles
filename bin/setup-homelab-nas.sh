#!/usr/bin/env bash
# Homelab NAS share + .home names, working with OR without the WireGuard tunnel.
#
# Installs, as root:
#   /etc/systemd/system/mnt-raspberrypi\x2dshared.{mount,automount}
#       On-demand CIFS mount of the Raspberry Pi NAS (Obsidian vault) at
#       /mnt/raspberrypi-shared. Addressed by IP and NOT bound to the Homelab
#       WireGuard interface: at home it goes straight over WiFi (the router
#       allows VLAN10 -> VLAN20), away it rides the tunnel through the same
#       route. The old units had BindsTo=<Homelab device>, which forced the
#       tunnel up at home and sent SMB through the WAN hairpin.
#   /etc/systemd/dns-delegate.d/home.dns-delegate
#       Sends *.home lookups to the router (it answers them from the homelab's
#       dns.tf records), everything else stays on the global resolver. (While
#       the Homelab tunnel is up, its profile's DNS= line sends every lookup
#       to the router instead; the router forwards them over DoH.)
#       A resolved delegate rather than NetworkManager per-connection DNS,
#       because Omarchy's [global-dns] config overrides per-connection DNS.
#       Needs systemd >= 258.
#
# Not installed: ~/.smbcredentials (username=/password=, mode 600) - create it
# by hand, it stays out of git.
#
# Away from home with the tunnel down, the first access to the mount point
# stalls for TimeoutSec (5 s) and then fails; that is the cost of not binding
# the mount to the tunnel.
#
# Rollback: systemctl disable --now 'mnt-raspberrypi\x2dshared.automount',
# remove the three files, daemon-reload, reload systemd-resolved.

set -euo pipefail

NAS_IP=192.168.20.20
NAS_SHARE=shared
MOUNT_POINT=/mnt/raspberrypi-shared
ROUTER_DNS=192.168.10.1
CREDENTIALS="$HOME/.smbcredentials"

UNIT_DIR=/etc/systemd/system
MOUNT_UNIT=$(systemd-escape --path --suffix=mount "$MOUNT_POINT")
AUTOMOUNT_UNIT=$(systemd-escape --path --suffix=automount "$MOUNT_POINT")
DELEGATE=/etc/systemd/dns-delegate.d/home.dns-delegate

command -v mount.cifs >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm cifs-utils
[ -f "$CREDENTIALS" ] ||
  printf '%s\n' "Note: $CREDENTIALS is missing; the share will not mount until it exists." >&2

# Stop the previous incarnation (it may be enabled under the Homelab device).
sudo systemctl disable --now "$AUTOMOUNT_UNIT" 2>/dev/null || true
sudo systemctl stop "$MOUNT_UNIT" 2>/dev/null || true

sudo tee "$UNIT_DIR/$MOUNT_UNIT" >/dev/null <<EOF
# Managed by dotfiles bin/setup-homelab-nas.sh
[Unit]
Description=Raspberry Pi SMB share (Obsidian vault)

[Mount]
What=//$NAS_IP/$NAS_SHARE
Where=$MOUNT_POINT
Type=cifs
Options=credentials=$CREDENTIALS,uid=$(id -u),gid=$(id -g),iocharset=utf8,vers=3.0,soft,nofail
TimeoutSec=5
LazyUnmount=yes
EOF

sudo tee "$UNIT_DIR/$AUTOMOUNT_UNIT" >/dev/null <<EOF
# Managed by dotfiles bin/setup-homelab-nas.sh
[Unit]
Description=Automount for Raspberry Pi SMB share

[Automount]
Where=$MOUNT_POINT
TimeoutIdleSec=60

[Install]
WantedBy=multi-user.target
EOF

sudo mkdir -p "$(dirname "$DELEGATE")"
sudo tee "$DELEGATE" >/dev/null <<EOF
# Managed by dotfiles bin/setup-homelab-nas.sh
[Delegate]
DNS=$ROUTER_DNS
Domains=~home
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now "$AUTOMOUNT_UNIT"
sudo systemctl reload systemd-resolved.service 2>/dev/null ||
  sudo systemctl restart systemd-resolved.service

printf '%s\n' "Installed $MOUNT_UNIT, $AUTOMOUNT_UNIT and $DELEGATE."
printf '%s\n' "Check: ls $MOUNT_POINT ; resolvectl query raspberrypi.home"
