#!/usr/bin/env python3
"""Render an image as 24-bit colour half-block terminal art.

Each terminal cell shows two vertically stacked pixels: the upper one as the
foreground colour of "▀", the lower one as the background colour. Output is a
plain text file with ANSI escapes, which fastfetch prints verbatim with
`"logo": {"type": "file-raw"}` (see fastfetch/.config/fastfetch/config.jsonc).

Usage: render-halfblock-art.py <image> <columns> <output.txt>
  e.g. render-halfblock-art.py great-wave.jpg 54 ~/.config/omarchy/branding/about.txt

Needs ImageMagick (`magick`) only; rows = columns * image_height / image_width / 2.
"""
import subprocess
import sys


def main() -> int:
    if len(sys.argv) != 4:
        print(__doc__, file=sys.stderr)
        return 2
    image, columns, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]

    ident = subprocess.run(["magick", "identify", "-format", "%w %h", image], capture_output=True, text=True, check=True)
    w, h = (int(v) for v in ident.stdout.split())
    px_h = round(columns * h / w)
    if px_h % 2:
        px_h += 1
    raw = subprocess.run(
        ["magick", image, "-filter", "Lanczos", "-resize", f"{columns}x{px_h}!", "-depth", "8", "rgb:-"],
        capture_output=True, check=True,
    ).stdout
    px = [tuple(raw[i:i + 3]) for i in range(0, len(raw), 3)]

    lines = []
    for row in range(0, px_h, 2):
        cells = []
        for col in range(columns):
            top = px[row * columns + col]
            bottom = px[(row + 1) * columns + col]
            cells.append(f"\033[38;2;{top[0]};{top[1]};{top[2]}m\033[48;2;{bottom[0]};{bottom[1]};{bottom[2]}m▀")
        lines.append("".join(cells) + "\033[0m")

    with open(out, "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"{out}: {columns} columns x {len(lines)} rows")
    return 0


if __name__ == "__main__":
    sys.exit(main())
