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

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

helper=/usr/local/bin/omarchy-dns-digiges
sudo install -o root -g root -m 0755 "$SCRIPT_DIR/omarchy-dns-digiges" "$helper"

printf '%s\n' "%wheel ALL=(root) NOPASSWD: $helper \"\"" >"$tmp"
visudo -cf "$tmp" >/dev/null
sudo install -o root -g root -m 0440 "$tmp" /etc/sudoers.d/omarchy-dns-digiges

echo "DNS provider installed. Pick it in the network panel or run: omarchy-dns DigiGes"
