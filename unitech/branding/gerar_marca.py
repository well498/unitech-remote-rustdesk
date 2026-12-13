#!/usr/bin/env python3
"""Gera ícones, logotipos e imagens do instalador do UNITECH Remote a partir da marca OFICIAL
UNITECH BRASIL (unitech/branding/oficial/UNITECH_Logo_Horizontal_Negativa.svg e tokens de cor).

    pip install cairosvg pillow
    python3 unitech/branding/gerar_marca.py

O desenho da marca não é alterado: o símbolo e o logotipo são extraídos do SVG oficial.
Única derivação: a versão POSITIVA do logotipo (para fundo claro) troca o branco pelo marinho
institucional, porque o pacote oficial traz só a versão negativa.
"""
import io
import json
import os
import re

import cairosvg
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OFICIAL = os.path.join(ROOT, "unitech", "branding", "oficial")
TOKENS = json.load(open(os.path.join(OFICIAL, "UNITECH_Portal_Tokens.json"), encoding="utf-8"))["cores"]
MARINHO = TOKENS["marinho"]
LOGO_NEG = open(os.path.join(OFICIAL, "UNITECH_Logo_Horizontal_Negativa.svg"), encoding="utf-8").read()

# Símbolo: o primeiro grupo do SVG oficial (caixa 286 x 410 no sistema do grupo).
_sym = re.search(r'<g transform="translate\(0 0\) scale\([0-9.]+\)">(.*?)</g>', LOGO_NEG, re.S).group(1)
SYM_W, SYM_H = 286, 410


def symbol_svg(size, background=True):
    """Símbolo centralizado num quadrado arredondado marinho, com área de proteção de 25%."""
    pad = 0.25 * SYM_H
    box = SYM_H + 2 * pad
    ox = (box - SYM_W) / 2
    bg = (f'<rect width="{box}" height="{box}" rx="{box * 0.2}" fill="{MARINHO}"/>' if background else "")
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
            f'viewBox="0 0 {box} {box}">{bg}<g transform="translate({ox} {pad})">{_sym}</g></svg>')


def render(svg, w=None, h=None):
    png = cairosvg.svg2png(bytestring=svg.encode("utf-8"), output_width=w, output_height=h)
    return Image.open(io.BytesIO(png)).convert("RGBA")


def out(rel):
    p = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p


def write_png(rel, img):
    img.save(out(rel))
    print("png ", rel, img.size)


def write_ico(rel, sizes):
    imgs = {s: render(symbol_svg(s), s, s) for s in sizes}
    imgs[max(sizes)].save(out(rel), format="ICO", sizes=[(s, s) for s in sizes],
                          append_images=[imgs[s] for s in sizes])
    print("ico ", rel, sizes)


def logo(rel, positive, height=360):
    svg = LOGO_NEG.replace("#FFFFFF", MARINHO) if positive else LOGO_NEG
    img = render(svg, h=height)
    img = img.crop(img.getbbox())  # remove a margem transparente do arquivo oficial
    write_png(rel, img)


def wix_bitmaps():
    banner = Image.new("RGB", (493, 58), "white")
    sym = render(symbol_svg(50), 50, 50)
    banner.paste(sym, (493 - 54, 4), sym)
    banner.save(out("res/msi/Package/Resources/WixUIBannerBmp.bmp"), format="BMP")
    print("bmp  WixUIBannerBmp 493x58")
    dlg = Image.new("RGB", (493, 312), "white")
    ImageDraw.Draw(dlg).rectangle([0, 0, 164, 312], fill=MARINHO)
    neg = render(LOGO_NEG, w=150)
    neg = neg.crop(neg.getbbox())
    dlg.paste(neg, ((164 - neg.width) // 2, 60), neg)
    dlg.save(out("res/msi/Package/Resources/WixUIDialogBmp.bmp"), format="BMP")
    print("bmp  WixUIDialogBmp 493x312")


def symbol_only_svg(size, fill_ratio):
    """Símbolo sem fundo, centralizado, ocupando `fill_ratio` da altura (ícones adaptativos)."""
    box = SYM_H / fill_ratio
    ox, oy = (box - SYM_W) / 2, (box - SYM_H) / 2
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
            f'viewBox="0 0 {box} {box}"><g transform="translate({ox} {oy})">{_sym}</g></svg>')


def symbol_round_svg(size):
    pad = 0.30 * SYM_H
    box = SYM_H + 2 * pad
    ox = (box - SYM_W) / 2
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
            f'viewBox="0 0 {box} {box}"><circle cx="{box / 2}" cy="{box / 2}" r="{box / 2}" '
            f'fill="{MARINHO}"/><g transform="translate({ox} {pad})">{_sym}</g></svg>')


def android_icons():
    """Ícones do aplicativo Android (launcher, redondo, adaptativo e notificação)."""
    res = "flutter/android/app/src/main/res"
    for d, s in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        write_png(f"{res}/mipmap-{d}/ic_launcher.png", render(symbol_svg(s), s, s))
        write_png(f"{res}/mipmap-{d}/ic_launcher_round.png", render(symbol_round_svg(s), s, s))
        fg = s * 108 // 48
        # zona segura do ícone adaptativo: 66 de 108 → símbolo com ~55% da altura
        write_png(f"{res}/mipmap-{d}/ic_launcher_foreground.png",
                  render(symbol_only_svg(fg, 0.55), fg, fg))
        st = s // 2
        a = render(symbol_only_svg(st, 0.85), st, st).getchannel("A")
        stat = Image.new("RGBA", (st, st), (255, 255, 255, 0))
        stat.putalpha(a)
        write_png(f"{res}/mipmap-{d}/ic_stat_logo.png", stat)
    with open(out(f"{res}/values/ic_launcher_background.xml"), "w", encoding="utf-8") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                f'    <color name="ic_launcher_background">{MARINHO}</color>\n</resources>\n')
    print("xml ", f"{res}/values/ic_launcher_background.xml")


def main():
    sizes = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
    write_ico("res/icon.ico", sizes)
    write_ico("flutter/windows/runner/resources/app_icon.ico", sizes)
    write_ico("flutter/assets/icon.ico", sizes)
    write_ico("res/tray-icon.ico", [16, 20, 24, 32, 48])
    for rel, s in [("res/icon.png", 1024), ("res/32x32.png", 32), ("res/64x64.png", 64),
                   ("res/128x128.png", 128), ("res/128x128@2x.png", 256), ("flutter/assets/icon.png", 512)]:
        write_png(rel, render(symbol_svg(s), s, s))
    for rel in ("flutter/assets/icon.svg", "res/scalable.svg"):
        with open(out(rel), "w", encoding="utf-8") as f:
            f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                    "<!-- Simbolo UNITECH BRASIL (marca oficial) -->\n" + symbol_svg(1024) + "\n")
        print("svg ", rel)
    logo("flutter/assets/logo.png", positive=True)    # tema claro
    logo("flutter/assets/logo_dark.png", positive=False)  # tema escuro
    write_png("unitech/branding/previa-icone.png", render(symbol_svg(256), 256, 256))
    wix_bitmaps()
    android_icons()


if __name__ == "__main__":
    main()
