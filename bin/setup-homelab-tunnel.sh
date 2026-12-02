#!/bin/sh
# Install the Homelab WireGuard profile for vortix from Infisical.
#
# The profile holds this client's private key, so it is never in git: it lives
# in the homelab Infisical project (prod, /) as HOMELAB_WG_PROFILE and is
# written to ~/.config/vortix/profiles/Homelab.conf as root:root 600, the form
# vortix and `wg-quick` expect. The tunnel is NOT brought up here.
#
# Needs: the ~/Homelab checkout (its mise config pins the infisical CLI and
# network/.infisical.json names the project) and a prior `infisical login`.
#
# One key = one peer = one tunnel IP (10.255.255.2): two machines sharing this
# profile cannot be connected at the same time. A machine that must be up
# alongside another needs its own peer on the router instead.
#
# Store / refresh the secret from a machine that has the profile (the copy sits
# in RAM, mode 600, and the key never appears on a command line):
#   t="$(mktemp -p /dev/shm)" && sudo cat ~/.config/vortix/profiles/Homelab.conf >"$t" &&
#     (cd ~/Homelab/network && infisical secrets set "HOMELAB_WG_PROFILE=@$t" --env=prod --path=/ --silent >/dev/null); rm -f "$t"
#
# Never drive this tunnel with nmcli (it deconfigures the wg-quick interface).
set -eu

SECRET="${HOMELAB_WG_SECRET:-HOMELAB_WG_PROFILE}"
INFISICAL_DIR="${HOMELAB_INFISICAL_DIR:-${HOME}/Homelab/network}"
PROFILE_DIR="${HOME}/.config/vortix/profiles"
PROFILE="${PROFILE_DIR}/Homelab.conf"
META="${PROFILE_DIR}/Homelab.meta.toml"

if sudo test -s "$PROFILE"; then
	echo "Homelab tunnel profile already installed — skipping."
	exit 0
fi

if [ ! -f "${INFISICAL_DIR}/.infisical.json" ]; then
	printf 'setup-homelab-tunnel: %s is missing (clone the Homelab repo to ~/Homelab first)\n' "${INFISICAL_DIR}/.infisical.json" >&2
	exit 1
fi

# Run from the Homelab checkout: that is where mise resolves `infisical` and
# where the project id is read from.
conf="$(cd "$INFISICAL_DIR" && infisical secrets get "$SECRET" --env=prod --path=/ --plain --silent 2>/dev/null)" || conf=""

case "$conf" in
*"[Interface]"*"PrivateKey"*"[Peer]"*) ;;
*)
	printf 'setup-homelab-tunnel: could not read a WireGuard profile from Infisical secret %s\n' "$SECRET" >&2
	printf '  (run `infisical login` in %s, and check the secret exists in prod)\n' "$INFISICAL_DIR" >&2
	exit 1
	;;
esac

mkdir -p "$PROFILE_DIR"
chmod 700 "$PROFILE_DIR"

# The key goes through a pipe into a root-owned 600 file, never an argument.
printf '%s\n' "$conf" | sudo install -m 600 -o root -g root /dev/stdin "$PROFILE"
unset conf

# The metadata vortix lists the profile from. Not secret; the id is per machine.
if ! sudo test -e "$META"; then
	sudo tee "$META" >/dev/null <<META
schema_version = 1
profile_id = "$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')"
display_name = "Homelab"
protocol = "WireGuard"
source = "dotfiles:setup-homelab-tunnel"

[imported_at]
secs_since_epoch = $(date +%s)
nanos_since_epoch = 0
META
	sudo chmod 644 "$META"
fi

echo "Homelab tunnel profile installed: ${PROFILE}"
echo "Bring it up with: sudo wg-quick up ${PROFILE}   (or the vortix panel)"
