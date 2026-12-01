#!/usr/bin/env python3
"""Varian peran Tim SAR untuk cutscene (komandan, medis, penyelamat putra/putri) dari SarIdle/SarWalk."""
import os, sys
from PIL import Image
ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = os.path.join(ROOT, "assets", "level2", "sar")
SKIN = {(193,132,71),(166,111,55),(218,154,91),(236,184,132)}

def is_orange(c):
    r, g, b = c
    return r > 150 and 55 < g < 175 and b < 95 and r - b > 90

def recolor(im, role, frames):
    out = im.copy()
    for f in range(frames):
        x0 = f * 32
        skin = [(x, y) for y in range(32) for x in range(32)
                if im.getpixel((x0 + x, y))[3] == 255 and im.getpixel((x0 + x, y))[:3] in SKIN]
        fy = min(y for _, y in skin); ly = max(y for _, y in skin)
        sx0 = min(x for x, _ in skin); sx1 = max(x for x, _ in skin)
        for y in range(32):
            for x in range(32):
                p = im.getpixel((x0 + x, y))
                if p[3] != 255 or not is_orange(p[:3]) or fy <= y <= ly:
                    continue
                r, g, b = p[:3]
                if role == "Leader":
                    c = (int(r * 0.78), int(g * 0.22), int(b * 0.3))
                elif role == "Medic":
                    c = (int(r * 0.12), int(r * 0.62), int(r * 0.56))
                else:
                    continue
                out.putpixel((x0 + x, y), c + (255,))
        if role == "RescuerF":
            hair = (84, 48, 26, 255); hl = (120, 76, 42, 255)
            for y in range(fy, ly + 1):
                for x in (sx0 - 1, sx1 + 1):
                    if 0 <= x < 32:
                        out.putpixel((x0 + x, y), hair if y > fy else hl)
            for y in range(ly + 1, ly + 3):
                x = sx1 + 1
                out.putpixel((x0 + x, y), hair)
                out.putpixel((x0 + x + 1, y), hair)
        if role == "Leader":      # pita emas di helm
            for x in range(sx0, sx1 + 1):
                if im.getpixel((x0 + x, fy - 1))[3] == 255:
                    out.putpixel((x0 + x, fy - 1), (245, 190, 40, 255))
    return out

for role in ("Leader", "Medic", "RescuerM", "RescuerF"):
    for kind, n in (("Idle", 4), ("Walk", 8)):
        src = Image.open(os.path.join(D, "Sar%s.png" % kind)).convert("RGBA")
        recolor(src, role, n).save(os.path.join(D, "%s%s.png" % (role, kind)))
print("ok")
