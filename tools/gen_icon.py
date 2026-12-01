#!/usr/bin/env python3
"""Generate the Bit Survivor game icon (icon.png, 256x256 pixel-art).

Composes a clean 64x64 pixel-art emblem using Bit Survivor's ornate gold/navy
UI frame and a native-resolution pixel-art broadsword centered over a dark
gothic backdrop, then upscales 4x nearest-neighbor to 256x256.

Run:  py -3.13 tools/gen_icon.py
"""
from __future__ import annotations

import math
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPRITES = os.path.join(ROOT, "assets", "sprites")
OUT_PNG = os.path.join(ROOT, "icon.png")


def _open(rel: str) -> Image.Image:
    return Image.open(os.path.join(SPRITES, rel)).convert("RGBA")


def _nine_patch(src: Image.Image, size: int, m: int) -> Image.Image:
    """Nine-patch a square texture with margin `m` onto a `size x size` canvas."""
    sw, sh = src.size
    dst = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sx = [0, m, sw - m, sw]
    sy = [0, m, sh - m, sh]
    dx = [0, m, size - m, size]
    dy = [0, m, size - m, size]
    for iy in range(3):
        for ix in range(3):
            patch = src.crop((sx[ix], sy[iy], sx[ix + 1], sy[iy + 1]))
            tw = dx[ix + 1] - dx[ix]
            th = dy[iy + 1] - dy[iy]
            if tw <= 0 or th <= 0:
                continue
            if patch.size != (tw, th):
                patch = patch.resize((tw, th), Image.Resampling.NEAREST)
            dst.paste(patch, (dx[ix], dy[iy]), patch)
    return dst


def _add_glow(canvas: Image.Image, cx: float, cy: float, radius: float,
              color: tuple[int, int, int], strength: float) -> None:
    """Soft pixel-stepped additive radial glow."""
    px = canvas.load()
    w, h = canvas.size
    r2 = radius * radius
    x0 = max(0, int(cx - radius))
    x1 = min(w - 1, int(cx + radius))
    y0 = max(0, int(cy - radius))
    y1 = min(h - 1, int(cy + radius))
    for y in range(y0, y1 + 1):
        dy = y - cy
        for x in range(x0, x1 + 1):
            dx = x - cx
            d2 = dx * dx + dy * dy
            if d2 >= r2:
                continue
            t = 1.0 - math.sqrt(d2) / radius
            f = (t * t) * strength
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            nr = min(255, int(r + color[0] * f))
            ng = min(255, int(g + color[1] * f))
            nb = min(255, int(b + color[2] * f))
            px[x, y] = (nr, ng, nb, a)


def _draw_sword() -> Image.Image:
    """Hand-crafted 22x38 native pixel-art broadsword matching Bit Survivor's palette."""
    # Palette tuned to match Bit Survivor's Hero_Knight / Icon_Might / frame_large
    PAL = {
        ".": (0, 0, 0, 0),
        "K": (20, 14, 30, 255),      # dark indigo-black outline
        "W": (244, 248, 255, 255),   # bright steel specular
        "L": (202, 212, 232, 255),   # light steel
        "M": (146, 156, 182, 255),   # mid steel
        "D": (96, 104, 132, 255),    # shadow steel / fuller
        "G": (255, 224, 112, 255),   # bright gold
        "Y": (228, 174, 58, 255),    # mid gold
        "O": (158, 102, 34, 255),    # dark gold shadow
        "R": (236, 62, 78, 255),     # bright crimson ruby
        "r": (158, 26, 44, 255),     # dark crimson ruby
        "B": (148, 86, 52, 255),     # leather highlight
        "b": (96, 52, 34, 255),      # leather shadow
    }
    GRID = [
        "..........KK..........",
        ".........KWWK.........",
        "........KWLMDK........",
        ".......KWLLMMDK.......",
        ".......KWLLMMDK.......",
        "......KWWLLMMMDK......",
        "......KWWLMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "......KWLMMDMMDK......",
        "..KK..KWLMMDMMDK..KK..",
        ".KGGKKKYYYYYYYYKKKGGK.",
        "KGYGGGGYYRRRRYYGGGGYGK",
        "KOOYYYYYYRrrRYYYYYYOOK",
        ".KKOOOOOOYYYYOOOOOOKK.",
        "...KKKKKKKOOOKKKKKKK..",
        "........KBBBBK........",
        "........KbbbbK........",
        "........KBBBBK........",
        "........KbbbbK........",
        "........KBBBBK........",
        ".......KKGGGGKK.......",
        "......KGGYYYYGGK......",
        "......KOOYYYYOOK......",
        ".......KKOOOOKK.......",
        ".........KKKK.........",
    ]
    h = len(GRID)
    w = len(GRID[0])
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(GRID):
        for x, ch in enumerate(row):
            px[x, y] = PAL[ch]
    return img


def _drop_shadow(sprite: Image.Image, color=(8, 5, 16, 200),
                 offset=(0, 2)) -> Image.Image:
    """Crisp pixel drop-shadow behind a sprite."""
    w, h = sprite.size
    out = Image.new("RGBA", (w + abs(offset[0]) + 2, h + abs(offset[1]) + 2), (0, 0, 0, 0))
    sp = sprite.load()
    op = out.load()
    ox = 1 + max(0, offset[0])
    oy = 1 + max(0, offset[1])
    for y in range(h):
        for x in range(w):
            if sp[x, y][3] > 128:
                op[x + ox, y + oy] = color
    out.paste(sprite, (1, 1), sprite)
    return out


def build_icon() -> Image.Image:
    S = 64
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # 1. Clean dark midnight-indigo backdrop with subtle crimson-gold center glow
    bg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bg_px = bg.load()
    for y in range(5, S - 5):
        t = (y - 5) / float(S - 11)
        r = int(17 + t * 14)
        g = int(13 + t * 8)
        b = int(30 + t * 16)
        for x in range(5, S - 5):
            bg_px[x, y] = (r, g, b, 255)

    _add_glow(bg, 32, 30, 22, (175, 34, 56), 0.50)
    _add_glow(bg, 32, 26, 12, (255, 200, 96), 0.18)
    canvas.alpha_composite(bg)

    # 2. Centered native-pixel broadsword
    sword = _draw_sword()
    sword_sh = _drop_shadow(sword, offset=(0, 2))
    sx = (S - sword_sh.width) // 2
    sy = (S - sword_sh.height) // 2 + 1
    canvas.alpha_composite(sword_sh, (sx, sy))

    # 3. Ornate gold-and-navy border from ui/frame_large.png (interior punched out)
    frame_src = _open("ui/frame_large.png")
    frame_64 = _nine_patch(frame_src, S, 12)
    fpx = frame_64.load()
    for y in range(6, S - 6):
        for x in range(6, S - 6):
            r, g, b, a = fpx[x, y]
            if a > 0 and abs(r - 47) <= 3 and abs(g - 50) <= 3 and abs(b - 44) <= 3:
                fpx[x, y] = (0, 0, 0, 0)
    canvas.alpha_composite(frame_64)

    # 4. Upscale 4x nearest-neighbor -> crisp 256x256 icon
    return canvas.resize((256, 256), Image.Resampling.NEAREST)


def main() -> None:
    img = build_icon()
    img.save(OUT_PNG)
    print(f"Wrote {OUT_PNG} ({img.size[0]}x{img.size[1]})")


if __name__ == "__main__":
    main()
