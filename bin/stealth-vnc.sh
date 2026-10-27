#!/bin/sh
# Open/close a direct VNC window into the live stealth-browser session (human
# takeover). Called by the opencode stealth-takeover plugin on
# stealth_request_control / stealth_release_control; also usable by hand.
#
#   stealth-vnc.sh open   # ensure agent+cert+ssh tunnel + vncviewer window
#   stealth-vnc.sh close  # kill vncviewer + tunnel
#
# Security model:
# - VNC stays loopback-only on the CT (x11vnc -localhost -nopw); the only path
#   in is this SSH tunnel, so nothing is exposed on the LAN.
# - SSH auth uses the standard homelab flow: short-lived (8h) root cert signed
#   by the Infisical-held CA (bin/issue-cert.sh), loaded into the ssh-agent.
#   No key material rests on disk. The script auto-issues the cert if the
#   agent has none, exactly like `mise //ansible:cert`.

CT_HOST="${STEALTH_CT_HOST:-root@192.168.20.34}"
VNC_PORT="${STEALTH_VNC_PORT:-5900}"
ISSUE_CERT="${HOME}/Homelab/ansible/bin/issue-cert.sh"
STATE_DIR="${XDG_STATE_HOME:-${HOME}/.local/state}/stealth-vnc"
AGENT_ENV="${STATE_DIR}/ssh-agent.env"

tunnel_running() {
	pgrep -f -- "-L ${VNC_PORT}:localhost:${VNC_PORT}" >/dev/null 2>&1
}

viewer_running() {
	pgrep -x vncviewer >/dev/null 2>&1
}

agent_reachable() {
	[ -n "${SSH_AUTH_SOCK:-}" ] && [ -S "${SSH_AUTH_SOCK}" ] || return 1
	rc=0
	ssh-add -l >/dev/null 2>&1 || rc=$?
	[ "$rc" -ne 2 ]
}

ensure_agent() {
	# Reuse the session's agent if one is reachable.
	if [ -n "${SSH_AUTH_SOCK:-}" ] && [ -S "${SSH_AUTH_SOCK}" ]; then
		if agent_reachable; then
			return 0
		fi
	fi
	# Reuse our private agent if it's still alive.
	if [ -f "${AGENT_ENV}" ]; then
		. "${AGENT_ENV}"
		if agent_reachable && kill -0 "${SSH_AGENT_PID}" 2>/dev/null; then
			return 0
		fi
	fi
	# Start a private persistent agent (survives this script; keys expire 8h).
	mkdir -p "${STATE_DIR}"
	chmod 700 "${STATE_DIR}"
	eval "$(ssh-agent 2>/dev/null | grep -v '^echo ')"
	(
		umask 077
		printf 'export SSH_AUTH_SOCK=%s\nexport SSH_AGENT_PID=%s\n' \
			"${SSH_AUTH_SOCK}" "${SSH_AGENT_PID}" >"${AGENT_ENV}"
	)
}

agent_empty() {
	# ssh-add -l: 0 = has identities, 1 = agent up but EMPTY, 2 = no agent
	rc=0
	ssh-add -l >/dev/null 2>&1 || rc=$?
	[ "$rc" -eq 1 ]
}

can_reach_ct() {
	ssh -o BatchMode=yes -o ConnectTimeout=5 "${CT_HOST}" true 2>/dev/null
}

open() {
	ensure_agent
	if ! can_reach_ct; then
		if [ -x "${ISSUE_CERT}" ]; then
			agent_empty && "${ISSUE_CERT}" >/dev/null 2>&1
		else
			printf 'stealth-vnc: cannot reach %s and %s is missing\n' "${CT_HOST}" "${ISSUE_CERT}" >&2
			return 1
		fi
	fi
	if ! can_reach_ct; then
		printf 'stealth-vnc: cannot reach %s (run %s to issue a fresh cert, then retry)\n' "${CT_HOST}" "${ISSUE_CERT}" >&2
		return 1
	fi
	if ! tunnel_running; then
		ssh -fN -o ExitOnForwardFailure=yes -o ServerAliveInterval=15 \
			"-L ${VNC_PORT}:localhost:${VNC_PORT}" "${CT_HOST}" || {
			printf 'stealth-vnc: failed to open tunnel to %s\n' "${CT_HOST}" >&2
			return 1
		}
		sleep 1
	fi
	if ! viewer_running; then
		setsid vncviewer "localhost:${VNC_PORT}" >/dev/null 2>&1 &
	fi
}

close() {
	pgrep -x vncviewer | xargs -r kill 2>/dev/null
	if tunnel_running; then
		pkill -f -- "-L ${VNC_PORT}:localhost:${VNC_PORT}" 2>/dev/null
	fi
}

case "${1:-}" in
open) open ;;
close) close ;;
*)
	printf 'usage: %s open|close\n' "$0" >&2
	exit 2
	;;
esac
