#!/bin/sh
# VNC client (`vncviewer`) for the stealth-browser human takeover: stealth-vnc.sh
# opens it on the SSH-tunnelled VNC port of the homelab stealth container.

if command -v vncviewer >/dev/null 2>&1; then
  echo "vncviewer already installed — skipping."
  exit 0
fi

yay -S --needed --noconfirm tigervnc-viewer
