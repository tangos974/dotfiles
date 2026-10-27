#!/usr/bin/env python3
"""VPN status as bar JSON: {"text", "tooltip", "class", "name"}.

Covers WireGuard interfaces brought up with wg-quick (the vortix profiles,
e.g. Homelab) and vortix OpenVPN sessions (run/<profile>.pid). Read by the
tang.network panel clone.
"""
from __future__ import annotations

import json
import os
import subprocess
from pathlib import Path


def wg_interfaces() -> list[str]:
    """Names of live WireGuard interfaces (the wg-quick profile name)."""
    try:
        r = subprocess.run(["wg", "show", "interfaces"], capture_output=True, text=True, timeout=2)
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return []
    return r.stdout.split() if r.returncode == 0 else []


def vortix_openvpn_sessions() -> list[str]:
    """Profile names of running vortix OpenVPN sessions."""
    run_dir = Path.home() / ".config" / "vortix" / "run"
    if not run_dir.is_dir():
        return []
    names = []
    for pidf in run_dir.glob("*.pid"):
        try:
            pid = int(pidf.read_text().strip())
            os.kill(pid, 0)
        except (ValueError, OSError):
            continue
        names.append(pidf.stem)
    return names


def main() -> None:
    names = wg_interfaces() + vortix_openvpn_sessions()
    active = bool(names)
    name = ", ".join(names)
    tip = f"VPN: {name}" if active else "VPN inactive"
    # "active" is the only class the Omarchy bar command module highlights.
    print(json.dumps({"text": "", "tooltip": tip, "class": "active" if active else "", "name": name}, ensure_ascii=False))


if __name__ == "__main__":
    main()
