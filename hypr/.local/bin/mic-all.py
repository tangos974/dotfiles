#!/usr/bin/env python3
"""Mute/unmute ALL PipeWire capture sources (not just the default one).

Omarchy's XF86AudioMicMute default only toggles @DEFAULT_AUDIO_SOURCE@; with a
dock mic + laptop mic + webcam mic that leaves live microphones behind.
Bound in ~/.config/hypr/bindings.lua. OSD goes through the Omarchy shell.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys


def _pactl_sources() -> list[dict]:
    r = subprocess.run(
        ["pactl", "-f", "json", "list", "sources"],
        capture_output=True,
        text=True,
        check=False,
    )
    if r.returncode != 0:
        return []
    try:
        data = json.loads(r.stdout)
    except json.JSONDecodeError:
        return []
    return data if isinstance(data, list) else []


def capture_sources(sources: list[dict]) -> list[dict]:
    out: list[dict] = []
    for s in sources:
        props = s.get("properties") or {}
        name = s.get("name", "")
        desc = (s.get("description") or "").lower()
        if props.get("media.class") != "Audio/Source":
            continue
        if name.endswith(".monitor") or "monitor of" in desc:
            continue
        if props.get("device.class") == "monitor":
            continue
        out.append(s)
    return out


def show_osd(all_muted: bool) -> None:
    icon, msg = ("microphone-muted", "Microphones muted") if all_muted else ("microphone", "Microphones on")
    subprocess.Popen(
        ["omarchy-osd", "-i", icon, "-m", msg],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )


def set_led(all_muted: bool) -> None:
    # Keyboard mic-mute LED, same helper Omarchy's default binding uses.
    subprocess.run(
        ["omarchy-brightness-keyboard-mute", "on" if all_muted else "off"],
        capture_output=True,
    )


def cmd_status() -> None:
    sources = capture_sources(_pactl_sources())
    all_muted = bool(sources) and all(s.get("mute") is True for s in sources)
    print(json.dumps({
        "muted": all_muted,
        "sources": [s.get("description") or s.get("name", "?") for s in sources],
    }, ensure_ascii=False))


def cmd_toggle(*, osd: bool, force: int | None = None) -> None:
    """force=1 mutes all, force=0 unmutes all, None toggles."""
    sources = capture_sources(_pactl_sources())
    if not sources:
        if osd:
            show_osd(True)
        return
    any_unmuted = any(s.get("mute") is not True for s in sources)
    new_mute = force if force is not None else (1 if any_unmuted else 0)
    for s in sources:
        subprocess.run(
            ["pactl", "set-source-mute", str(s["index"]), str(new_mute)],
            capture_output=True,
        )
    all_muted = bool(new_mute)
    set_led(all_muted)
    if osd:
        show_osd(all_muted)


def main() -> int:
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status", help="Print JSON mute state")
    for name, help_text in (("toggle", "Mute all if any live; else unmute all"),
                            ("mute", "Mute all capture sources"),
                            ("unmute", "Unmute all capture sources")):
        sp = sub.add_parser(name, help=help_text)
        sp.add_argument("--osd", action="store_true", help="Show the Omarchy OSD")
    args = p.parse_args()
    if args.cmd == "status":
        cmd_status()
    else:
        cmd_toggle(osd=args.osd, force={"mute": 1, "unmute": 0}.get(args.cmd))
    return 0


if __name__ == "__main__":
    sys.exit(main())
