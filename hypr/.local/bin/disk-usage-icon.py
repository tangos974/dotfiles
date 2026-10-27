#!/usr/bin/env python3
"""Disk gauge for an Omarchy bar command module: % used on DISK_PATH (default /)."""
import json
import os
import shutil

TIERS = ["󰋊▁", "󰋊▂", "󰋊▃", "󰋊▄", "󰋊▅", "󰋊▆", "󰋊▇", "󰋊█"]
path = os.environ.get("DISK_PATH", "/")

try:
    du = shutil.disk_usage(path)
except OSError:
    print(json.dumps({"text": TIERS[0], "tooltip": f"{path}\n(unreadable)", "class": ""}, ensure_ascii=False))
    raise SystemExit(0)

pct = max(0, min(100, int(du.used * 100 / du.total) if du.total else 0))
used_gib = du.used / (1024**3)
total_gib = du.total / (1024**3)
free_gib = du.free / (1024**3)

tooltip = (
    f"{path}\n{used_gib:.1f} / {total_gib:.1f} GiB used ({pct}%)\n{free_gib:.1f} GiB free"
    "\nLeft: dust · Right: csud"
)
tier = TIERS[min(len(TIERS) - 1, pct * len(TIERS) // 100)]
cls = "active" if pct >= 82 else ""
print(json.dumps({"text": tier, "tooltip": tooltip, "class": cls}, ensure_ascii=False))
