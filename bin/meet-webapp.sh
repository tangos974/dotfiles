#!/bin/bash
# Launch Google Meet in Brave as a standalone app window (Mullvad Browser,
# the default, breaks Meet). Accepts an optional https://meet.google.com/...
# link and opens that meeting directly.
#
# Uses Brave's default profile, the one web-browser-router.sh sends Meet links
# to, so the Google sign-in is shared between the two.

set -euo pipefail

url="${1:-}"
web_url="https://meet.google.com/"

if [[ $url =~ ^https://meet\.google\.com(/[A-Za-z0-9/?=_.\&-]*)?$ ]]; then
  web_url=$url
fi

exec setsid uwsm app -- brave --app="$web_url"
