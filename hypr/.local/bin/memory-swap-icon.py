#!/usr/bin/env python3
"""Swap gauge for an Omarchy bar command module: {"text": tier glyph, "tooltip", "class"}."""
import json
from pathlib import Path

TIERS = ["󰓡▁", "󰓡▂", "󰓡▃", "󰓡▄", "󰓡▅", "󰓡▆", "󰓡▇", "󰓡█"]


def kb(prefix: str) -> int:
    for line in Path("/proc/meminfo").read_text().splitlines():
        if line.startswith(prefix):
            return int(line.split()[1])
    return 0


def gib(k: int) -> str:
    return f"{k / 1024 / 1024:.2f}"


st = kb("SwapTotal:")
sf = kb("SwapFree:")
mt = kb("MemTotal:")
ma = kb("MemAvailable:")

swap_used = max(0, st - sf)
pct = max(0, min(100, int(swap_used * 100 / st) if st else 0))
mem_used = max(0, mt - ma)
mem_pct = int(mem_used * 100 / mt) if mt else 0

tooltip = f"RAM {gib(mem_used)} / {gib(mt)} GiB ({mem_pct}%)\n"
tooltip += f"Swap {gib(swap_used)} / {gib(st)} GiB ({pct}%)" if st else "No swap"
tooltip += "\nLeft: btop · Right: terminal"

tier = TIERS[min(len(TIERS) - 1, pct * len(TIERS) // 100)]
cls = "active" if st and pct >= 40 else ""
print(json.dumps({"text": tier, "tooltip": tooltip, "class": cls}, ensure_ascii=False))
