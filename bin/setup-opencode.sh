#!/bin/sh
# Configure OpenCode from the dotfiles: stow the config package.
#
# OpenCode itself (the `opencode` binary) is installed separately — this only
# manages configuration for an already-installed OpenCode.
set -eu

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

# shellcheck source=dotfiles-stow.sh
. "$SCRIPT_DIR/dotfiles-stow.sh"

# opencode.json / tui.json / mcp/ / prompts/ -> ~/.config/opencode/
stow_pkg opencode

# NOTE: the `browser` agent's only browser is the `stealth` MCP — a REMOTE
# server hosted in the homelab (Camoufox in a container, Ansible-managed).
# Nothing to install on this desktop.

echo "OpenCode config stowed."
