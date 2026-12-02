#!/usr/bin/env python3
"""Is system DNS really going to a trusted resolver, encrypted? Bar JSON:
{"class": "ok" | "", "tooltip", "resolver", "via"}.

Read by the tang.network panel clone, which draws a shield on the network
icon while the class is "ok".

Settings can't answer this (opportunistic DNS-over-TLS downgrades silently,
and a tunnel's DNS= line overrides resolved.conf), so this measures instead:
it resolves whoami.akamai.net through the system resolver. Akamai answers
that name with the address of whichever recursive resolver asked, so the
answer names the resolver that actually did the work, however many
forwarders (the home router, say) sit in between.

"ok" needs both:
  - the resolver is Digitale Gesellschaft or FDN, and
  - the first hop off this machine is protected: systemd-resolved reports an
    encrypted transport, or the query left through a WireGuard interface.

Digitale Gesellschaft has no plain port 53 at all, so reaching it proves the
upstream leg was DNS-over-TLS or DNS-over-HTTPS. FDN also answers plain DNS,
so it only counts when resolved itself reports encryption.

Blind spots: programs that bring their own resolver (browsers with DoH, or
anything with a hard-coded plain DNS server) never touch the system path.
"""
from __future__ import annotations

import ipaddress
import json
import re
import subprocess
from pathlib import Path

PROBE = "whoami.akamai.net"

# Networks the trusted resolvers send their own queries from.
RESOLVERS = {
    "Digitale Gesellschaft": ("185.95.216.0/22", "2a05:fc84::/32"),
    "FDN": ("80.67.160.0/19", "2001:910::/32"),
}
# Resolvers with no unencrypted service: reaching them proves the upstream leg.
ENCRYPTED_ONLY = {"Digitale Gesellschaft"}


def probe() -> tuple[str, str, bool] | None:
    """(resolver address, answering link, encrypted first hop) or None."""
    try:
        r = subprocess.run(
            ["resolvectl", "query", "--cache=no", "-4", PROBE],
            capture_output=True, text=True, timeout=8,
        )
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return None
    if r.returncode != 0:
        return None
    answer = re.search(r"^\S+:\s+(\d+\.\d+\.\d+\.\d+)(?:\s+-- link: (\S+))?", r.stdout, re.M)
    if not answer:
        return None
    encrypted = bool(re.search(r"local or encrypted transport: yes", r.stdout))
    return answer.group(1), answer.group(2) or "", encrypted


def resolver_name(address: str) -> str:
    ip = ipaddress.ip_address(address)
    for name, networks in RESOLVERS.items():
        if any(ip in ipaddress.ip_network(n) for n in networks):
            return name
    return ""


def is_wireguard(link: str) -> bool:
    try:
        return "DEVTYPE=wireguard" in Path(f"/sys/class/net/{link}/uevent").read_text()
    except OSError:
        return False


def main() -> None:
    result = probe()
    if result is None:
        print(json.dumps({"class": "", "tooltip": "DNS: no answer", "resolver": "", "via": ""}))
        return

    address, link, encrypted = result
    name = resolver_name(address)
    tunnel = bool(link) and is_wireguard(link)

    if not name:
        ok, tip = False, f"DNS: unknown resolver {address}"
    elif tunnel:
        ok = name in ENCRYPTED_ONLY
        tip = f"DNS: {name} through the {link} tunnel" + ("" if ok else " (upstream may be plain)")
    elif encrypted:
        ok, tip = True, f"DNS: {name}, encrypted"
    else:
        ok, tip = False, f"DNS: {name}, first hop not encrypted"

    via = link if tunnel else ("tls" if encrypted else "plain")
    print(json.dumps({"class": "ok" if ok else "", "tooltip": tip, "resolver": name or address, "via": via}))


if __name__ == "__main__":
    main()
