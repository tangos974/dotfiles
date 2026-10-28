#!/usr/bin/env python3
"""CPU usage for an Omarchy bar command module: {"text", "tooltip", "class"}.

The tooltip lists total and per-core usage, like Waybar's cpu module did.
Usage is the delta since the previous poll, kept in a small state file, so a
single read is enough per call (the bar polls every few seconds).
"""
import json
import os
from pathlib import Path

STATE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "cpu-usage.prev"
GLYPH = "\U000f035b"  # nf-md-memory (the chip glyph used on the bar)


def read_stat() -> dict[str, tuple[int, int]]:
    """name -> (idle, total) jiffies for 'cpu' and each 'cpuN'."""
    out = {}
    for line in Path("/proc/stat").read_text().splitlines():
        if not line.startswith("cpu"):
            continue
        parts = line.split()
        name, vals = parts[0], [int(v) for v in parts[1:]]
        idle = vals[3] + (vals[4] if len(vals) > 4 else 0)  # idle + iowait
        out[name] = (idle, sum(vals))
    return out


def load_prev() -> dict[str, tuple[int, int]]:
    try:
        raw = json.loads(STATE.read_text())
        return {k: (int(v[0]), int(v[1])) for k, v in raw.items()}
    except (OSError, ValueError, TypeError):
        return {}


def usage(now: tuple[int, int], prev: tuple[int, int] | None) -> int | None:
    if not prev:
        return None
    d_total = now[1] - prev[1]
    d_idle = now[0] - prev[0]
    if d_total <= 0:
        return None
    return max(0, min(100, round(100 * (d_total - d_idle) / d_total)))


def main() -> None:
    now = read_stat()
    prev = load_prev()
    try:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        STATE.write_text(json.dumps({k: list(v) for k, v in now.items()}))
    except OSError:
        pass

    total = usage(now["cpu"], prev.get("cpu"))
    cores = sorted((k for k in now if k != "cpu"), key=lambda k: int(k[3:]))
    per_core = [(k[3:], usage(now[k], prev.get(k))) for k in cores]

    if total is None:
        tooltip = "CPU: measuring…"
    else:
        rows = []
        for i in range(0, len(per_core), 2):
            pair = per_core[i:i + 2]
            rows.append("   ".join(f"core {c:>2}: {('--' if u is None else u):>3}%" for c, u in pair))
        tooltip = f"CPU {total}% total\n" + "\n".join(rows) + "\n\nLeft: btop · Right: terminal"

    cls = "active" if total is not None and total >= 85 else ""
    print(json.dumps({"text": GLYPH, "tooltip": tooltip, "class": cls}, ensure_ascii=False))


if __name__ == "__main__":
    main()
