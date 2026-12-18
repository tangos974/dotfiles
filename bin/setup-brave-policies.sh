#!/usr/bin/env bash
#
# Brave's managed policy from brave-policies/policies.json (RestoreOnStartup:
# 5, open the New Tab page instead of reopening the last tabs). Brave is only
# the video-call browser here, so this applies to all of it.
#
# Installed as a root-owned COPY, /etc/brave/policies/managed/dotfiles.json:
# since Omarchy 4.6 the managed dir is root:root 0755 and Omarchy deletes any
# entry in it not owned by root (the old symlink into ~/dotfiles went that
# way). Omarchy's own /etc/brave/policies/recommended/omarchy.json only
# recommends a startup behaviour; a managed policy enforces it.
#
# Checks first, asks for sudo only when the copy is missing or stale. The
# post-update.d/conferencing-webapps hook runs it after every update. Fully
# quit Brave and relaunch to apply; verify at brave://policy.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)"
src="$SCRIPT_DIR/../brave-policies/policies.json"
dest=/etc/brave/policies/managed/dotfiles.json

if cmp -s "$src" "$dest" && [[ $(stat -c '%U' "$dest") == root ]]; then
  echo "Brave policy: already in place"
  exit 0
fi

python3 -I -c 'import json, sys; json.load(open(sys.argv[1]))' "$src"
sudo install -d -m 755 -o root -g root /etc/brave/policies/managed
sudo install -m 644 -o root -g root "$src" "$dest"
echo "Brave policy: installed $dest (quit Brave fully and relaunch to apply)"
