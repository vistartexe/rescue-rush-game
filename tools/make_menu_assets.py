#!/usr/bin/env python3
"""Latar menu (kolase 3 tahap), logo, ikon aplikasi, ikon papan. Butuh Pillow.
Argumen: <folder proyek> <logo.png> <icon.png>"""
import os, sys, random, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

ROOT = sys.argv[1]
LOGO = sys.argv[2] if len(sys.argv) > 2 else None
ICON = sys.argv[3] if len(sys.argv) > 3 else None
A = os.path.join(ROOT, "assets")
W, H = 480, 270
rng = random.Random(11)

def load(p):
    return Image.open(os.path.join(A, p)).convert("RGBA")

def grad(top, bot, h=H):
    im = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = min(1.0, y / (h - 1))
        d.line([(0, y), (W, y)], fill=tuple(int(top[i] * (1 - t) + bot[i] * t) for i in range(3)))
    return im.convert("RGBA")

def paste_bottom(im, spr, cx, by, k=1, flip=False):
    s = spr.resize((spr.width * k, spr.height * k), Image.NEAREST)
    if flip:
        s = s.transpose(Image.FLIP_LEFT_RIGHT)
    im.alpha_composite(s, (int(cx - s.width / 2), int(by - s.height)))

def blobs(im, n, y0, y1, col, rmin, rmax, alpha):
    ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for _ in range(n):
        x = rng.randint(-20, W + 20); y = rng.randint(y0, y1); r = rng.randint(rmin, rmax)
        d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=col + (alpha,))
    ov = ov.filter(ImageFilter.GaussianBlur(6))
    im.alpha_composite(ov)

def flame(d, cx, by, w, h):
    for col, k in (((200, 40, 20), 1.0), ((250, 120, 20), 0.75), ((255, 210, 70), 0.45)):
        pts = [(cx - w * k / 2, by)]
        n = 6
        for i in range(n + 1):
            x = cx - w * k / 2 + w * k * i / n
            y = by - h * k * (0.35 + 0.65 * (1 if i % 2 else 0.45)) * (1 - abs(i - n / 2) / (n * 0.9))
            pts.append((x, y))
        pts.append((cx + w * k / 2, by))
        d.polygon(pts, fill=col + (255,))

def scene_fire():
    im = grad((34, 12, 20), (190, 70, 28))
    blobs(im, 14, 10, 120, (30, 24, 28), 40, 70, 150)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 205, W, H], fill=(48, 28, 24, 255))
    for x in range(0, W, 14):
        d.rectangle([x, 205, x + 7, 207], fill=(70, 42, 30, 255))
    h1 = load("RESCUE_RUSH_assets/04_env_village_before/sprites/houses_wood_00.png")
    h2 = load("RESCUE_RUSH_assets/04_env_village_before/sprites/houses_concrete_00.png")
    paste_bottom(im, h1, 70, 206, 3)
    paste_bottom(im, h2, 165, 206, 2)
    d = ImageDraw.Draw(im)
    for cx, by, w, h in ((70, 160, 40, 70), (50, 190, 26, 44), (96, 186, 28, 50), (160, 160, 24, 40), (176, 192, 22, 34)):
        flame(d, cx, by, w, h)
    glow = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([-30, 90, 220, 280], fill=(255, 120, 30, 90))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(24)))
    d = ImageDraw.Draw(im)
    for _ in range(60):
        x = rng.randint(0, 220); y = rng.randint(30, 200)
        d.point((x, y), fill=(255, rng.randint(150, 230), 80, 255))
    return im

def scene_quake():
    im = grad((88, 82, 92), (186, 156, 118))
    d = ImageDraw.Draw(im)
    # siluet gedung runtuh
    for x0, w, h in ((150, 40, 120), (200, 30, 90), (245, 46, 140), (300, 34, 100)):
        pts = [(x0, 215), (x0, 215 - h), (x0 + w * 0.4, 215 - h + 12), (x0 + w * 0.7, 215 - h - 6), (x0 + w, 215 - h + 22), (x0 + w, 215)]
        d.polygon(pts, fill=(96, 92, 104, 255))
        for wy in range(215 - h + 24, 205, 22):
            for wx in range(int(x0 + 6), int(x0 + w - 8), 14):
                d.rectangle([wx, wy, wx + 6, wy + 9], fill=(70, 70, 84, 255))
    d.rectangle([0, 212, W, H], fill=(112, 92, 72, 255))
    d.rectangle([0, 212, W, 215], fill=(142, 118, 90, 255))
    w1 = load("level2/school_wall.png"); w2 = load("level2/school_wall_ruined.png")
    for i, (x, spr) in enumerate(((185, w1), (250, w2), (315, w1), (380, w2), (445, w1))):
        paste_bottom(im, spr, x, 214, 2)
    for rb in ("rubble_0", "rubble_1", "rubble_2"):
        pass
    for i, x in enumerate((205, 270, 330, 395, 440)):
        paste_bottom(im, load("level2/rubble_%d.png" % (i % 3)), x, 222, 2)
    paste_bottom(im, load("level2/slab_tall.png"), 350, 218, 2)
    paste_bottom(im, load("level2/ceiling_chunk_0.png"), 235, 130, 2)
    paste_bottom(im, load("level2/ceiling_chunk_2.png"), 410, 90, 2)
    d = ImageDraw.Draw(im)
    for x0 in (190, 300, 420):    # retakan tanah
        pts = [(x0, 215)]
        x, y = x0, 215
        for _ in range(7):
            x += rng.randint(-8, 8); y += rng.randint(6, 10); pts.append((x, y))
        d.line(pts, fill=(40, 28, 22, 255), width=2)
    blobs(im, 18, 130, 230, (206, 184, 150), 30, 60, 90)
    return im

def scene_flood():
    im = grad((52, 66, 88), (140, 160, 184))
    blobs(im, 12, 10, 90, (60, 70, 90), 40, 70, 160)
    d = ImageDraw.Draw(im)
    for x in range(-40, W + 40, 6):     # hujan
        y = rng.randint(0, H)
        d.line([(x, y), (x - 6, y + 14)], fill=(200, 215, 235, 150), width=1)
    d.rectangle([0, 165, W, H], fill=(46, 100, 156, 255))
    for y in range(165, H, 9):
        k = (y - 165) / (H - 165)
        d.rectangle([0, y, W, y + 8], fill=(int(48 - 20 * k), int(104 - 34 * k), int(160 - 40 * k), 255))
    h = [load("RESCUE_RUSH_assets/05_env_village_flood/sprites/%s.png" % n) for n in ("submerged_house_00", "rooftop_only_house_00", "damaged_house_00")]
    paste_bottom(im, h[1], 70, 196, 3)
    paste_bottom(im, h[2], 190, 200, 3)
    paste_bottom(im, h[0], 320, 192, 2)
    paste_bottom(im, h[1], 420, 205, 2)
    fp = load("RESCUE_RUSH_assets/05_env_village_flood/sprites/floating_planks_00.png")
    paste_bottom(im, fp, 120, 232, 3)
    paste_bottom(im, load("RESCUE_RUSH_assets/05_env_village_flood/sprites/floating_furniture_02.png"), 270, 240, 3)
    d = ImageDraw.Draw(im)
    for y in (172, 200, 236):
        for x in range(0, W, 16):
            d.arc([x, y - 4, x + 16, y + 4], 180, 360, fill=(170, 210, 240, 255), width=1)
    return im

def build_bg(path):
    s = [scene_fire(), scene_quake(), scene_flood()]
    out = Image.new("RGBA", (W, H))
    slant = 28
    cuts = [(0, 0), (178, 150), (338, 310), (W, W)]    # [x atas, x bawah] batas
    for i, sc in enumerate(s):
        l_top, l_bot = cuts[i]; r_top, r_bot = cuts[i + 1]
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).polygon([(l_top, 0), (r_top, 0), (r_bot, H), (l_bot, H)], fill=255)
        out.paste(sc, (0, 0), m)
    d = ImageDraw.Draw(out)
    for t, b in cuts[1:3]:
        d.line([(t, 0), (b, H)], fill=(245, 166, 35, 255), width=3)
    big = out.resize((W * 2, H * 2), Image.NEAREST).convert("RGB")
    # gelapkan + vinyet supaya tombol & logo mudah dibaca
    dark = Image.new("RGB", big.size, (8, 12, 20))
    big = Image.blend(big, dark, 0.45)
    vig = Image.new("L", big.size, 0)
    dv = ImageDraw.Draw(vig)
    dv.ellipse([-200, -160, big.width + 200, big.height + 160], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(120))
    big = Image.composite(big, Image.blend(big, dark, 0.8), vig)
    big.save(path)

def trim(im):
    bb = im.getbbox()
    return im.crop(bb) if bb else im

os.makedirs(os.path.join(A, "ui"), exist_ok=True)
build_bg(os.path.join(A, "ui", "menu_bg.png"))
if LOGO:
    lg = trim(Image.open(LOGO).convert("RGBA"))
    k = min(520 / lg.width, 280 / lg.height)
    lg.resize((int(lg.width * k), int(lg.height * k)), Image.LANCZOS).save(os.path.join(A, "ui", "logo.png"))
if ICON:
    ic = Image.open(ICON).convert("RGBA")
    ic = trim(ic)
    side = max(ic.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0)); sq.alpha_composite(ic, ((side - ic.width) // 2, (side - ic.height) // 2))
    sq.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
    sq.resize((256, 256), Image.LANCZOS).save(os.path.join(ROOT, "icon.ico"), sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
# ikon papan 32x32 (sesuai papan yang diambil di Level 2)
pl = load("level2/plank.png").rotate(35, expand=True, resample=Image.NEAREST)
pl = pl.resize((int(pl.width * 1.6), int(pl.height * 1.6)), Image.NEAREST)
ic = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
pl.thumbnail((32, 32), Image.NEAREST)
ic.alpha_composite(pl, ((32 - pl.width) // 2, (32 - pl.height) // 2))
ic.save(os.path.join(A, "level2", "plank_icon.png"))
print("ok")
