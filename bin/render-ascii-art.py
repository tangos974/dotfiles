#!/usr/bin/env python3
"""Render an image as coloured ASCII art: ANSI text for terminals, PNG for
everything that can only show a picture (Plymouth, SDDM, icons).

Each cell is one character picked from a density ramp by the brightness of the
pixels under it, drawn in their colour. The PNG is the same grid typeset in the
terminal font on a transparent background, so it sits on whatever colour the
boot or login screen paints behind it.

Usage: render-ascii-art.py <image> <columns> [--crop WxH+X+Y] [--cell WxH]
                           [--background '#rrggbb'] [--txt out.txt] [--png out.png]
  e.g. render-ascii-art.py great-wave.jpg 160 --png unlock.png
       render-ascii-art.py great-wave.jpg 80 --crop 1280x576+0+60 --txt logo.txt

--background fills the PNG with a colour (rounded corners) instead of leaving
it transparent, for an icon that has to read on any surface.

A cell is --cell pixels in the PNG (default 8x16) and counts as twice as tall
as wide when working out the rows. Needs ImageMagick (`magick`), plus
`rsvg-convert` and JetBrainsMono Nerd Font for --png.
"""
import argparse
import subprocess
import sys
from xml.sax.saxutils import escape

RAMP = ".,:;-=+*oxO#%@"
FONT = "JetBrainsMono Nerd Font"
FONT_ADVANCE = 0.6  # JetBrains Mono: every glyph is 0.6 em wide
# A print is mostly pale paper, which plain brightness would turn into a wall of
# dense glyphs with the inked shapes as gaps in it.
HIGHLIGHT_GAMMA = 2.2  # only the brightest paper (foam, snow) stays dense; plain sky thins out
PAPER_DIM = 0.6  # ...and is drawn at this fraction of its brightness
MIN_BRIGHTNESS = 190  # dark ink gets sparse glyphs; lift its colour so they still read
SATURATION = 170  # percent; a glyph covers little of its cell, so colours need the push

def cells(image, columns, crop):
    source = [image] + (["-crop", crop, "+repage"] if crop else [])
    ident = subprocess.run(["magick", *source, "-format", "%w %h", "info:"], capture_output=True, text=True, check=True)
    w, h = (int(v) for v in ident.stdout.split())
    rows = max(1, round(columns * h / w / 2))
    raw = subprocess.run(
        ["magick", *source, "-filter", "Lanczos", "-resize", f"{columns}x{rows}!",
         "-modulate", f"100,{SATURATION}", "-depth", "8", "rgb:-"],
        capture_output=True, check=True,
    ).stdout
    lumas = sorted(0.2126 * raw[i] + 0.7152 * raw[i + 1] + 0.0722 * raw[i + 2] for i in range(0, len(raw), 3))
    low, high = lumas[len(lumas) // 50], lumas[-len(lumas) // 50]  # stretch the ramp over the middle 96%
    grid = []
    for row in range(rows):
        line = []
        for col in range(columns):
            r, g, b = raw[(row * columns + col) * 3:][:3]
            luma = max(0.0, min(1.0, (0.2126 * r + 0.7152 * g + 0.0722 * b - low) / max(1, high - low)))
            light = luma ** HIGHLIGHT_GAMMA
            char = RAMP[min(len(RAMP) - 1, int(light * len(RAMP)))]
            gain = max(MIN_BRIGHTNESS / max(r, g, b, 1), PAPER_DIM + (1 - PAPER_DIM) * light)
            r, g, b = (min(255, round(v * gain)) for v in (r, g, b))
            line.append((char, r, g, b))
        grid.append(line)
    return grid


def write_txt(grid, out):
    lines = []
    for line in grid:
        text, last = [], None
        for char, r, g, b in line:
            if char != " " and (r, g, b) != last:
                text.append(f"\033[38;2;{r};{g};{b}m")
                last = (r, g, b)
            text.append(char)
        lines.append("".join(text).rstrip() + "\033[0m")
    with open(out, "w") as f:
        f.write("\n".join(lines) + "\n")


def write_png(grid, out, cell_w, cell_h, background):
    width, height = len(grid[0]) * cell_w, len(grid) * cell_h
    size = cell_w / FONT_ADVANCE
    svg = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}">',
        f'<rect width="{width}" height="{height}" rx="{width / 10:g}" fill="{background}"/>' if background else "",
        f'<g font-family="{FONT}" font-size="{size:.3f}" font-weight="bold" text-anchor="middle">',
    ]
    for row, line in enumerate(grid):
        y = row * cell_h + cell_h * 0.76
        spans = "".join(
            f'<tspan x="{col * cell_w + cell_w / 2:g}" fill="#{r:02x}{g:02x}{b:02x}">{escape(char)}</tspan>'
            for col, (char, r, g, b) in enumerate(line) if char != " "
        )
        svg.append(f'<text y="{y:g}">{spans}</text>')
    svg.append("</g></svg>")
    subprocess.run(
        ["rsvg-convert", "-w", str(width), "-h", str(height), "-o", out],
        input="\n".join(svg).encode(), check=True,
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("image")
    parser.add_argument("columns", type=int)
    parser.add_argument("--crop")
    parser.add_argument("--cell", default="8x16")
    parser.add_argument("--background")
    parser.add_argument("--txt")
    parser.add_argument("--png")
    args = parser.parse_args()
    if not (args.txt or args.png):
        parser.error("give --txt and/or --png")

    grid = cells(args.image, args.columns, args.crop)
    if args.txt:
        write_txt(grid, args.txt)
    if args.png:
        cell_w, cell_h = (int(v) for v in args.cell.split("x"))
        write_png(grid, args.png, cell_w, cell_h, args.background)
    print(f"{args.columns} columns x {len(grid)} rows -> {' '.join(p for p in (args.txt, args.png) if p)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
