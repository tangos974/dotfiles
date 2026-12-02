#!/bin/sh
# Configure Claude Code's access to the homelab from the dotfiles: stow the
# user-level instructions and register the homelab MCP servers.
#
# Claude Code itself (the `claude` binary) is installed separately.
#
# What this gives every Claude Code session, in every project:
# - ~/.claude/CLAUDE.md: the homelab web-tool policy (search throttling, what to
#   do on an anti-bot challenge, human takeover over VNC).
# - `stealth` MCP: the remote Camoufox stealth browser on the homelab.
# - `searxng` MCP: the stdio server from the opencode package, fronting the
#   homelab SearXNG. Needs setup-opencode.sh to have stowed it.
#
# MCP registrations live in ~/.claude.json, which Claude Code rewrites
# constantly (history, per-project state), so it cannot be stowed: the servers
# are registered through `claude mcp add --scope user` instead.
set -eu

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

STEALTH_MCP_URL="${STEALTH_MCP_URL:-http://192.168.20.34:7717/mcp}"
SEARXNG_URL="${SEARXNG_URL:-http://192.168.20.31:8888}"
SEARXNG_MCP="${HOME}/.config/opencode/mcp/searxng_mcp.py"

# shellcheck source=dotfiles-stow.sh
. "$SCRIPT_DIR/dotfiles-stow.sh"

# CLAUDE.md -> ~/.claude/CLAUDE.md (file-level link; ~/.claude itself stays a real dir)
stow_pkg claude

if ! command -v claude >/dev/null 2>&1; then
	echo "Claude Code instructions stowed; \`claude\` not installed, MCP servers not registered."
	exit 0
fi

registered() {
	claude mcp get "$1" >/dev/null 2>&1
}

if registered stealth; then
	echo "MCP server already registered: stealth"
else
	claude mcp add --scope user --transport http stealth "$STEALTH_MCP_URL"
fi

if registered searxng; then
	echo "MCP server already registered: searxng"
elif [ -f "$SEARXNG_MCP" ]; then
	# One query at a time: the upstream engines challenge the shared egress.
	claude mcp add --scope user searxng \
		-e "SEARXNG_URL=${SEARXNG_URL}" -e SEARXNG_MAX_CONCURRENCY=1 \
		-- /usr/bin/python3 "$SEARXNG_MCP"
else
	echo "searxng MCP not registered: ${SEARXNG_MCP} is missing (run setup-opencode.sh first)" >&2
fi

echo "Claude Code homelab access configured."
