#!/usr/bin/env python3
"""Gera a identidade visual PROVISÓRIA do UNITECH Remote.

Substituível: quando as artes oficiais da UNITECH BRASIL chegarem, substitua os arquivos
listados em unitech/branding/README.md (mesmos nomes e tamanhos) ou ajuste as cores/desenho
abaixo e rode novamente:

    pip install cairocffi pillow
    python3 unitech/branding/gerar_marca_provisoria.py

Todos os arquivos são escritos a partir da raiz do repositório.
"""
import io
import math
import os

import cairocffi as cairo
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

# Paleta provisória (substituir pelas cores institucionais)
NAVY = (0x0B / 255, 0x3C / 255, 0x78 / 255)
CYAN = (0x19 / 255, 0xA7 / 255, 0xE0 / 255)
WHITE = (1, 1, 1)
DARK_TEXT = (0x1E / 255, 0x29 / 255, 0x3B / 255)
GRAY = (0.45, 0.47, 0.50)


def rounded_rect(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def draw_mark(ctx, size):
    """Símbolo: quadrado azul com 'U' branco e ponto ciano (conexão)."""
    s = size / 1024.0
    ctx.save()
    ctx.scale(s, s)
    rounded_rect(ctx, 0, 0, 1024, 1024, 210)
    ctx.set_source_rgb(*NAVY)
    ctx.fill()
    ctx.set_source_rgb(*WHITE)
    ctx.set_line_width(150)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(330, 270)
    ctx.line_to(330, 560)
    ctx.arc_negative(512, 560, 182, math.pi, 0)
    ctx.line_to(694, 270)
    ctx.stroke()
    ctx.set_source_rgb(*CYAN)
    ctx.arc(812, 230, 78, 0, 2 * math.pi)
    ctx.fill()
    ctx.restore()


def mark_png(size):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    ctx = cairo.Context(surf)
    draw_mark(ctx, size)
    buf = io.BytesIO()
    surf.write_to_png(buf)
    return Image.open(io.BytesIO(buf.getvalue())).convert("RGBA")


def write_png(rel, img):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("png ", rel, img.size)


def write_ico(rel, sizes):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    big = mark_png(256)
    imgs = [mark_png(s) for s in sizes]
    big.save(path, format="ICO", sizes=[(s, s) for s in sizes], append_images=imgs)
    print("ico ", rel, sizes)


def logo_png(rel, text_rgb, w=960, h=180):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    ctx = cairo.Context(surf)
    ctx.save()
    ctx.translate(10, 10)
    draw_mark(ctx, h - 20)
    ctx.restore()
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(78)
    ctx.set_source_rgb(*text_rgb)
    ctx.move_to(h + 10, 100)
    ctx.show_text("UNITECH")
    xb = ctx.get_current_point()[0]
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_source_rgb(*CYAN)
    ctx.move_to(xb + 18, 100)
    ctx.show_text("Remote")
    ctx.set_font_size(26)
    ctx.set_source_rgb(*GRAY)
    ctx.move_to(h + 14, 150)
    ctx.show_text("UNITECH BRASIL  ·  marca provisória")
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    surf.write_to_png(path)
    print("logo", rel, (w, h))


def wix_bitmap(rel, w, h, banner):
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
    ctx = cairo.Context(surf)
    ctx.set_source_rgb(*WHITE)
    ctx.paint()
    if banner:
        ctx.save()
        ctx.translate(w - h + 4, 4)
        draw_mark(ctx, h - 8)
        ctx.restore()
    else:
        ctx.set_source_rgb(*NAVY)
        ctx.rectangle(0, 0, 164, h)
        ctx.fill()
        ctx.save()
        ctx.translate(32, 40)
        draw_mark(ctx, 100)
        ctx.restore()
        ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
        ctx.set_font_size(15)
        ctx.set_source_rgb(*WHITE)
        ctx.move_to(22, 180)
        ctx.show_text("UNITECH Remote")
        ctx.set_font_size(10)
        ctx.move_to(22, 200)
        ctx.show_text("marca provisória")
    buf = io.BytesIO()
    surf.write_to_png(buf)
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.open(io.BytesIO(buf.getvalue())).convert("RGB").save(path, format="BMP")
    print("bmp ", rel, (w, h))


SVG = """<?xml version="1.0" encoding="UTF-8"?>
<!-- UNITECH Remote - simbolo PROVISORIO (substituir pela arte oficial) -->
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <rect x="0" y="0" width="1024" height="1024" rx="210" ry="210" fill="#0B3C78"/>
  <path d="M330 270 V560 A182 182 0 0 0 694 560 V270" fill="none" stroke="#FFFFFF"
        stroke-width="150" stroke-linecap="round"/>
  <circle cx="812" cy="230" r="78" fill="#19A7E0"/>
</svg>
"""


def main():
    ico_sizes = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
    write_ico("res/icon.ico", ico_sizes)
    write_ico("flutter/windows/runner/resources/app_icon.ico", ico_sizes)
    write_ico("flutter/assets/icon.ico", ico_sizes)
    write_ico("res/tray-icon.ico", [16, 20, 24, 32, 48])
    write_png("res/icon.png", mark_png(1024))
    write_png("res/32x32.png", mark_png(32))
    write_png("res/64x64.png", mark_png(64))
    write_png("res/128x128.png", mark_png(128))
    write_png("res/128x128@2x.png", mark_png(256))
    write_png("flutter/assets/icon.png", mark_png(512))
    for rel in ("flutter/assets/icon.svg", "res/scalable.svg"):
        with open(os.path.join(ROOT, rel), "w", encoding="utf-8") as f:
            f.write(SVG)
        print("svg ", rel)
    logo_png("flutter/assets/logo.png", DARK_TEXT)
    logo_png("flutter/assets/logo_dark.png", WHITE)
    logo_png("unitech/branding/provisorio/logo-unitech-remote.png", DARK_TEXT)
    write_png("unitech/branding/provisorio/simbolo-1024.png", mark_png(1024))
    wix_bitmap("res/msi/Package/Resources/WixUIBannerBmp.bmp", 493, 58, banner=True)
    wix_bitmap("res/msi/Package/Resources/WixUIDialogBmp.bmp", 493, 312, banner=False)


if __name__ == "__main__":
    main()
