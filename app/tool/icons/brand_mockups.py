#!/usr/bin/env python3
"""Renders brand-candidate mockups: launcher label, home header (light/dark),
Premium title and Play listing title, using the real app colours and icon.

    python3 tool/icons/brand_mockups.py        # from app/
Output: ../docs/release/brand/brand_<slug>.png and brand_sheet.png
"""
from __future__ import annotations

import pathlib

import cairocffi as cairo

from generate_icons import ROOT, png

OUT = ROOT.parent / "docs/release/brand"
ICON = ROOT / "tool/icons/out/play_store_512.png"

LIGHT = dict(bg=(0xF6, 0xF5, 0xF2), fg=(0x16, 0x18, 0x1D), note=(0x6B, 0x71, 0x80),
             accent=(0x33, 0x55, 0xCC), on_accent=(0xFF, 0xFF, 0xFF), line=(0xD8, 0xD6, 0xD0))
DARK = dict(bg=(0x0F, 0x11, 0x15), fg=(0xE9, 0xEC, 0xF2), note=(0x9A, 0xA1, 0xB2),
            accent=(0x8F, 0xA6, 0xFF), on_accent=(0x0F, 0x11, 0x15), line=(0x2A, 0x2E, 0x37))

CANDIDATES = [
    dict(slug="dokuz", name="Dokuz", play_tr="Dokuz: Klasik Sudoku",
         play_en="Dokuz: Classic Sudoku", pkg="com.anli.dokuz"),
    dict(slug="ninefold", name="Ninefold", play_tr="Ninefold: Klasik Sudoku",
         play_en="Ninefold: Classic Sudoku", pkg="com.anli.ninefold"),
    dict(slug="kare", name="Kare", play_tr="Kare: Klasik Sudoku",
         play_en="Kare: Classic Sudoku", pkg="com.anli.kare"),
]

W, H = 720, 1270


def rgb(c):
    return tuple(v / 255 for v in c)


def text(ctx, s, x, y, size, color, face="Inter", bold=False, center=False, spacing=0.0):
    ctx.select_font_face(face, cairo.FONT_SLANT_NORMAL,
                         cairo.FONT_WEIGHT_BOLD if bold else cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(size)
    ctx.set_source_rgb(*rgb(color))
    width = ctx.text_extents(s)[4] + spacing * (len(s) - 1)
    cx = x - width / 2 if center else x
    for ch in s:
        ctx.move_to(cx, y)
        ctx.show_text(ch)
        cx += ctx.text_extents(ch)[4] + spacing
    return width


def rrect(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -1.5708, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, 1.5708)
    ctx.arc(x + r, y + h - r, r, 1.5708, 3.1416)
    ctx.arc(x + r, y + r, r, 3.1416, 4.7124)
    ctx.close_path()


def icon(ctx, x, y, size, circle=True):
    img = cairo.ImageSurface.create_from_png(str(ICON))
    ctx.save()
    if circle:
        ctx.arc(x + size / 2, y + size / 2, size / 2, 0, 6.2832)
    else:
        rrect(ctx, x, y, size, size, size * 0.22)
    ctx.clip()
    ctx.translate(x, y)
    ctx.scale(size / img.get_width(), size / img.get_height())
    ctx.set_source_surface(img, 0, 0)
    ctx.paint()
    ctx.restore()


def launcher(ctx, x, y, w, h, name, wall, label_color):
    ctx.set_source_rgb(*rgb(wall))
    rrect(ctx, x, y, w, h, 18)
    ctx.fill()
    size = 96
    icon(ctx, x + w / 2 - size / 2, y + 26, size)
    shown = name if len(name) <= 11 else name[:10] + "…"
    text(ctx, shown, x + w / 2, y + 26 + size + 32, 22, label_color, face="Roboto", center=True)


def home(ctx, x, y, w, h, name, theme, tr=True):
    t = theme
    ctx.set_source_rgb(*rgb(t["bg"]))
    rrect(ctx, x, y, w, h, 22)
    ctx.fill()
    pad = 30
    text(ctx, name, x + pad, y + 86, 52, t["fg"], face="Inter Display", bold=True, spacing=-1.2)
    text(ctx, "Sakin, net, klasik." if tr else "Calm, clear, classic.",
         x + pad, y + 122, 20, t["note"])
    by = y + 156
    ctx.set_source_rgb(*rgb(t["accent"]))
    rrect(ctx, x + pad, by, w - 2 * pad, 52, 26)
    ctx.fill()
    text(ctx, "Yeni oyun" if tr else "New game", x + w / 2, by + 33, 19, t["on_accent"],
         bold=True, center=True)
    by += 66
    ctx.set_source_rgb(*rgb(t["line"]))
    ctx.set_line_width(1.5)
    rrect(ctx, x + pad, by, w - 2 * pad, 52, 26)
    ctx.stroke()
    text(ctx, "Günlük Sudoku" if tr else "Daily Sudoku", x + w / 2, by + 33, 19, t["accent"],
         bold=True, center=True)


def render(c):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    ctx = cairo.Context(surf)
    ctx.set_source_rgb(1, 1, 1)
    ctx.paint()
    text(ctx, c["name"], 36, 70, 40, (0x16, 0x18, 0x1D), face="Inter Display", bold=True)
    text(ctx, f"Android adı: {c['name']}   ·   paket önerisi: {c['pkg']}", 36, 104, 17,
         (0x6B, 0x71, 0x80))

    text(ctx, "Ana ekran simgesi", 36, 156, 16, (0x6B, 0x71, 0x80), bold=True)
    launcher(ctx, 36, 172, 312, 188, c["name"], (0xE4, 0xE7, 0xEE), (0x16, 0x18, 0x1D))
    launcher(ctx, 372, 172, 312, 188, c["name"], (0x1A, 0x1C, 0x22), (0xF2, 0xF2, 0xF2))

    text(ctx, "Uygulama ana menüsü — açık / koyu", 36, 404, 16, (0x6B, 0x71, 0x80), bold=True)
    home(ctx, 36, 420, 312, 300, c["name"], LIGHT, tr=True)
    home(ctx, 372, 420, 312, 300, c["name"], DARK, tr=False)

    text(ctx, "Premium ekranı başlığı", 36, 764, 16, (0x6B, 0x71, 0x80), bold=True)
    ctx.set_source_rgb(*rgb(LIGHT["bg"]))
    rrect(ctx, 36, 780, 648, 96, 22)
    ctx.fill()
    text(ctx, f"{c['name']} Premium", 66, 840, 34, LIGHT["fg"], face="Inter Display", bold=True)

    text(ctx, "Google Play listesi (başlık en fazla 30 karakter)", 36, 920, 16,
         (0x6B, 0x71, 0x80), bold=True)
    for i, (title, lang) in enumerate([(c["play_tr"], "TR"), (c["play_en"], "EN")]):
        yy = 940 + i * 130
        ctx.set_source_rgb(0.97, 0.97, 0.98)
        rrect(ctx, 36, yy, 648, 112, 18)
        ctx.fill()
        icon(ctx, 56, yy + 16, 80, circle=False)
        text(ctx, title, 156, yy + 50, 26, (0x16, 0x18, 0x1D), face="Roboto", bold=True)
        text(ctx, f"{lang} · {len(title)}/30 karakter · Bulmaca", 156, yy + 84, 17,
             (0x6B, 0x71, 0x80), face="Roboto")
        assert len(title) <= 30, title

    text(ctx, "Simge, isimden bağımsız: 3×3 hücre + vurgulu orta hücre.", 36, 1230, 17,
         (0x6B, 0x71, 0x80))
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"brand_{c['slug']}.png"
    surf.write_to_png(str(path))
    return path


def main():
    if not ICON.exists():
        png(ICON, 512, scale=1.45)
    paths = [render(c) for c in CANDIDATES]
    sheet = cairo.ImageSurface(cairo.FORMAT_ARGB32, W * 3 + 40, H)
    ctx = cairo.Context(sheet)
    ctx.set_source_rgb(0.92, 0.92, 0.94)
    ctx.paint()
    for i, p in enumerate(paths):
        ctx.set_source_surface(cairo.ImageSurface.create_from_png(str(p)), i * (W + 20), 0)
        ctx.paint()
    sheet.write_to_png(str(OUT / "brand_sheet.png"))
    print("\n".join(str(p) for p in paths))


if __name__ == "__main__":
    main()
