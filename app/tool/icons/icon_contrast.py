#!/usr/bin/env python3
"""Compares the current icon (ink field) with a paper-field alternative on
light, mid and dark launcher wallpapers. Output: docs/release/brand/icon_contrast.png"""
import cairocffi as cairo

import generate_icons as g
from brand_mockups import OUT, rrect, text

PAPER = (0xF6 / 255, 0xF5 / 255, 0xF2 / 255)
INK_CELL = (0x1B / 255, 0x1F / 255, 0x27 / 255)
ACCENT_LIGHT = (0x33 / 255, 0x55 / 255, 0xCC / 255)


def draw(ctx, x, y, size, variant):
    ctx.save()
    ctx.arc(x + size / 2, y + size / 2, size / 2, 0, 6.2832)
    ctx.clip()
    ctx.set_source_rgb(*(g.INK if variant == "ink" else PAPER))
    ctx.paint()
    unit = size / 108 * 1.45
    off = (size - 108 * unit) / 2
    for r, c, cx, cy in g.cells():
        centre = r == 1 and c == 1
        if variant == "ink":
            ctx.set_source_rgba(*(g.ACCENT if centre else g.CELL), 1 if centre else g.CELL_ALPHA)
        else:
            ctx.set_source_rgba(*(ACCENT_LIGHT if centre else INK_CELL), 1 if centre else 0.22)
        g.rounded(ctx, x + off + cx * unit, y + off + cy * unit,
                  g.CELL_SIZE * unit, g.CELL_SIZE * unit, g.RADIUS * unit)
        ctx.fill()
    ctx.restore()


walls = [("Açık duvar kağıdı", (0.89, 0.91, 0.94)), ("Orta ton", (0.45, 0.50, 0.58)),
         ("Koyu duvar kağıdı", (0.10, 0.11, 0.13))]
surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, 3 * 220 + 40, 2 * 200 + 90)
ctx = cairo.Context(surf)
ctx.set_source_rgb(1, 1, 1)
ctx.paint()
for row, (variant, label) in enumerate([("ink", "Mevcut: koyu zemin"), ("paper", "Alternatif: açık zemin")]):
    y = 60 + row * 210
    text(ctx, label, 20, y - 14, 17, (0x16, 0x18, 0x1D), bold=True)
    for col, (wl, wc) in enumerate(walls):
        x = 20 + col * 220
        ctx.set_source_rgb(*wc)
        rrect(ctx, x, y, 200, 180, 16)
        ctx.fill()
        draw(ctx, x + 50, y + 30, 100, variant)
        light = sum(wc) > 1.5
        text(ctx, wl, x + 100, y + 165, 14, (0x16, 0x18, 0x1D) if light else (0xF2, 0xF2, 0xF2), center=True)
surf.write_to_png(str(OUT / "icon_contrast.png"))
print(OUT / "icon_contrast.png")
