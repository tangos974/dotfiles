#!/usr/bin/env bash
# Install the root half of the "Quad9" DNS provider: the helper at
# /usr/local/bin/omarchy-dns-quad9 and a sudoers rule letting wheel run it
# without a password (same arrangement as Omarchy's own omarchy-dns), so the
# network panel pill and Setup > Network > DNS > Quad9 work with one click.
#
# The unprivileged half is stowed: the omarchy-dns override (omarchy-bin), the
# panel pill (omarchy/plugins/tang.network) and the menu row
# (omarchy/extensions/omarchy-menu.jsonc). This does NOT switch DNS.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
HELPER=/usr/local/bin/omarchy-dns-quad9
SUDOERS=/etc/sudoers.d/omarchy-dns-quad9

sudo install -o root -g root -m 0755 "$SCRIPT_DIR/omarchy-dns-quad9" "$HELPER"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
printf '%s\n' "%wheel ALL=(root) NOPASSWD: $HELPER \"\"" >"$tmp"
visudo -cf "$tmp" >/dev/null
sudo install -o root -g root -m 0440 "$tmp" "$SUDOERS"

echo "Quad9 DNS provider installed. Pick it in the network panel or run: omarchy-dns Quad9"
