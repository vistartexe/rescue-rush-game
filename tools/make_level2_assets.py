#!/usr/bin/env python3
"""Generator aset Level 2 (Gempa Bumi di Sekolah) - gaya pixel-art berlapis seperti Level 1.

Cara pakai (dari folder proyek):  python3 tools/make_level2_assets.py
Butuh: Pillow + numpy.  Hasil ditulis ke assets/level2/ dan assets/level2/interior/.
Sprite interior (loker, mesin minuman, meja, papan tulis, rak, dll.) dipotong dari
assets/ruang kelas dan koridor/*.png sehingga gayanya sama dengan aset kelas/koridor bawaan.
"""
import os
import random
import sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "level2")
INT = os.path.join(OUT, "interior")
SRC = os.path.join(ROOT, "assets", "ruang kelas dan koridor")
os.makedirs(INT, exist_ok=True)


# ------------------------------------------------------------------ alat gambar
def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def ramp(*cols):
    return [hexc(c) if isinstance(c, str) else c for c in cols]


# ramp: [outline, shadow, base, light, highlight]
STEEL = ramp("1c2230", "56627a", "8c9ab2", "c4d0e2", "eef4ff")
RED = ramp("3a0f12", "8e1d20", "d2342f", "f0624e", "ffa58a")
WOOD = ramp("2c1a10", "6a4223", "9b6a38", "c8935a", "e8bf8a")
CONC = ramp("2a2c33", "6f737d", "9da1ab", "c3c6ce", "e6e8ec")
ROCK = ramp("26272d", "5d5f69", "868994", "adb0ba", "d2d5dc")
RUST = ramp("3a1608", "8a3a14", "c4621f", "e8903c", "ffc27a")
CANVAS = ramp("3b3a33", "9a9484", "cfc8b0", "ebe5cf", "fffbea")
GREEN = ramp("14301a", "2c6a34", "4a9a48", "7ac85a", "b6ee82")
DIRT = ramp("2a1a12", "5b3b26", "7e5436", "a47346", "c79a64")
ORANGE = ramp("4a1a08", "b8480f", "ec7a1c", "ffa23c", "ffd078")
NAVY = ramp("0e1424", "26385e", "3f5d94", "6b8cc4", "a8c4f0")
SKY = ramp("3a566e", "6f94b4", "a8c8e0", "cfe4f2", "f4fbff")


class Cv:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def mask(self, fn):
        im = Image.new("L", (self.w, self.h), 0)
        fn(ImageDraw.Draw(im))
        return np.array(im) > 0

    def poly_mask(self, pts):
        return self.mask(lambda d: d.polygon(pts, fill=255))

    def rect_mask(self, x, y, w, h):
        return self.mask(lambda d: d.rectangle([x, y, x + w - 1, y + h - 1], fill=255))

    def ellipse_mask(self, x0, y0, x1, y1):
        return self.mask(lambda d: d.ellipse([x0, y0, x1, y1], fill=255))

    def fill(self, m, col, a=255):
        self.a[m] = (*col, a)

    def shaded(self, m, pal, seed=0, speckle=0.06, outline=True):
        """Isi bentuk dengan 4 nada + outline gelap + bintik halus."""
        rng = random.Random(seed)
        inner = erode(m)
        hl = inner & ~shift(inner, 1, 1)          # tepi menghadap cahaya (kiri-atas)
        hl2 = hl & ~shift(hl, 1, 1)
        sh = inner & ~shift(inner, -1, -1)         # tepi membelakangi cahaya (kanan-bawah)
        self.fill(m, pal[0])
        self.fill(inner, pal[2])
        self.fill(sh, pal[1])
        self.fill(hl, pal[3])
        self.fill(hl2, pal[4])
        if speckle > 0:
            ys, xs = np.nonzero(inner & ~hl & ~sh)
            for y, x in zip(ys, xs):
                r = rng.random()
                if r < speckle:
                    self.a[y, x, :3] = pal[1]
                elif r < speckle * 1.6:
                    self.a[y, x, :3] = pal[3]
        if not outline:
            self.fill(m & ~inner, pal[2])

    def px(self, x, y, col, a=255):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*col, a)

    def line(self, p0, p1, col, th=1):
        m = self.mask(lambda d: d.line([p0, p1], fill=255, width=th))
        self.fill(m, col)

    def paste(self, im, x, y):
        im = np.array(im.convert("RGBA"))
        h, w = im.shape[:2]
        for yy in range(h):
            for xx in range(w):
                if im[yy, xx, 3] > 0 and 0 <= x + xx < self.w and 0 <= y + yy < self.h:
                    self.a[y + yy, x + xx] = im[yy, xx]

    def img(self):
        return Image.fromarray(self.a, "RGBA")

    def save(self, folder, name):
        self.img().save(os.path.join(folder, name))


def erode(m):
    p = np.pad(m, 1)
    return m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]


def shift(m, dx, dy):
    out = np.zeros_like(m)
    h, w = m.shape
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    out[yd, xd] = m[ys, xs]
    return out


def blob(cv, cx, cy, rx, ry, pal, seed, jitter=0.35, n=9):
    rng = random.Random(seed)
    pts = []
    for i in range(n):
        ang = i / n * 6.2832
        k = 1.0 - jitter * rng.random()
        pts.append((cx + np.cos(ang) * rx * k, cy + np.sin(ang) * ry * k))
    m = cv.poly_mask(pts)
    cv.shaded(m, pal, seed)
    return m


# ------------------------------------------------------------------ alat bantu
def crowbar():
    c = Cv(32, 32)
    # batang baja miring
    c.shaded(c.poly_mask([(7, 27), (9, 29), (26, 12), (24, 10)]), STEEL, 1)
    # kait di ujung atas
    c.shaded(c.poly_mask([(24, 10), (26, 12), (29, 9), (28, 5), (24, 4), (23, 6), (26, 7)]), STEEL, 2)
    # ujung pipih bawah
    c.shaded(c.poly_mask([(5, 25), (9, 29), (4, 30), (3, 27)]), STEEL, 3)
    # pita merah
    c.shaded(c.poly_mask([(14, 22), (16, 24), (19, 21), (17, 19)]), RED, 4, 0)
    return c


def jack():
    c = Cv(32, 32)
    c.shaded(c.rect_mask(6, 26, 20, 5), STEEL, 5)                      # alas
    c.shaded(c.poly_mask([(9, 26), (23, 26), (21, 11), (11, 11)]), RED, 6)  # tabung
    c.shaded(c.rect_mask(13, 6, 6, 6), STEEL, 7)                       # batang naik
    c.shaded(c.rect_mask(9, 3, 14, 4), STEEL, 8)                       # tatakan
    c.shaded(c.rect_mask(11, 15, 10, 2), STEEL, 9, 0)                  # pita
    c.shaded(c.poly_mask([(22, 22), (30, 14), (31, 16), (24, 24)]), STEEL, 10)  # tuas
    return c


def plank():
    c = Cv(40, 12)
    m = c.rect_mask(0, 2, 40, 8)
    c.shaded(m, WOOD, 11, 0.02)
    for x in range(3, 38, 6):
        c.px(x, 5, WOOD[1])
        c.px(x + 1, 6, WOOD[1])
    for x in (4, 35):
        c.px(x, 4, STEEL[3])
        c.px(x, 7, STEEL[3])
    c.px(0, 2, (0, 0, 0), 0)
    return c


def beam_fallen():
    c = Cv(72, 28)
    m = c.poly_mask([(2, 16), (6, 8), (66, 6), (70, 14), (68, 24), (4, 26)])
    c.shaded(m, CONC, 12)
    # tulangan besi menyembul
    for (x, y, dx, dy) in [(66, 10, 5, -3), (67, 17, 4, 1), (3, 14, -3, -2), (4, 21, -2, 3)]:
        c.line((x, y), (x + dx, y + dy), RUST[2], 1)
        c.px(x + dx, y + dy, RUST[4])
    for x in range(14, 62, 12):
        c.line((x, 8), (x + 3, 24), CONC[1], 1)
    return c


def slab():
    c = Cv(64, 20)
    m = c.poly_mask([(0, 5), (4, 1), (60, 0), (63, 6), (62, 17), (58, 19), (3, 19), (0, 14)])
    c.shaded(m, CONC, 13)
    c.line((20, 2), (26, 9), CONC[1])
    c.line((26, 9), (24, 17), CONC[1])
    c.line((44, 1), (40, 8), CONC[1])
    return c


def slab_tall():
    c = Cv(32, 48)
    m = c.poly_mask([(3, 47), (1, 20), (6, 6), (14, 1), (24, 3), (30, 14), (29, 47)])
    c.shaded(m, CONC, 14)
    for (x, y, dx, dy) in [(10, 3, -2, -4), (20, 4, 3, -4)]:
        c.line((x, y), (x + dx, y + dy), RUST[2])
        c.px(x + dx, y + dy, RUST[4])
    c.line((12, 10), (17, 22), CONC[1])
    c.line((17, 22), (13, 34), CONC[1])
    c.line((22, 18), (26, 30), CONC[1])
    return c


def rubble(k):
    sizes = [(32, 24), (32, 30), (32, 18)]
    w, h = sizes[k]
    c = Cv(w, h)
    rng = random.Random(40 + k)
    n = [5, 7, 4][k]
    for i in range(n):
        rx = rng.randint(4, 8)
        ry = rng.randint(3, 6)
        cx = rng.randint(rx + 1, w - rx - 2)
        cy = h - ry - 1 - (rng.randint(0, h // 2 - 2) if i > n // 2 else 0)
        blob(c, cx, cy, rx, ry, ROCK if i % 2 else CONC, 50 + k * 10 + i)
    # besi tulangan
    c.line((w // 2, h - 8), (w // 2 + 6, h - 14 - k * 3), RUST[2])
    return c


def falling_rock():
    c = Cv(64, 16)
    for i in range(4):
        sub = Cv(16, 16)
        blob(sub, 8, 8, 5 + (i % 2), 5, ROCK if i % 2 else CONC, 70 + i, 0.3, 8)
        c.paste(sub.img(), i * 16, 0)
    return c


def ground_tile():
    c = Cv(32, 32)
    rng = random.Random(80)
    c.a[:, :, :3] = DIRT[2]
    c.a[:, :, 3] = 255
    for y in range(32):
        for x in range(32):
            r = rng.random()
            if r < 0.10:
                c.a[y, x, :3] = DIRT[1]
            elif r < 0.17:
                c.a[y, x, :3] = DIRT[3]
    for (x, y) in [(5, 18), (19, 24), (26, 14), (11, 27)]:
        blob(c, x, y, 3, 2, ROCK, x * 7 + y, 0.2, 7)
    # rumput
    c.a[0:6, :, :3] = GREEN[2]
    for x in range(32):
        d = 4 + (rng.random() < 0.5) + (x % 5 == 0)
        c.a[d:d + 2, x, :3] = GREEN[1] if d > 4 else GREEN[2]
        if rng.random() < 0.4:
            c.a[0, x, :3] = GREEN[4]
        elif rng.random() < 0.4:
            c.a[1, x, :3] = GREEN[3]
    c.a[0:1, :, :3] = np.where(c.a[0:1, :, :3] == GREEN[2], GREEN[3], c.a[0:1, :, :3])
    c.a[6:8, :, :3] = DIRT[1]
    return c


def ground_broken():
    c = ground_tile()
    # tepi runtuh miring + retakan
    for x in range(32):
        cut = int(4 + x * 0.7)
        c.a[cut:, x, 3] = 0
    m = c.a[:, :, 3] > 0
    edge = m & ~erode(m)
    c.a[edge, :3] = DIRT[0]
    return c


def ceiling_chunk(k):
    sizes = [(40, 24), (28, 20), (20, 16)]
    w, h = sizes[k]
    c = Cv(w, h)
    m = c.poly_mask([(1, h - 6), (4, 3), (w - 6, 1), (w - 1, h // 2), (w - 4, h - 2), (5, h - 1)])
    c.shaded(m, CONC, 90 + k)
    c.line((w // 3, 2), (w // 3 + 3, h - 4), CONC[1])
    c.line((w - 8, h - 3), (w - 6, h // 2), RUST[2])
    return c


def tent():
    c = Cv(96, 64)
    m = c.poly_mask([(4, 62), (48, 6), (92, 62)])
    c.shaded(m, ORANGE, 100, 0.03)
    # kain putih berstrip
    c.shaded(c.poly_mask([(30, 62), (48, 30), (66, 62)]), CANVAS, 101, 0)
    c.shaded(c.poly_mask([(40, 62), (48, 46), (56, 62)]), NAVY, 102, 0)      # pintu tenda gelap
    for x in range(14, 84, 14):
        c.line((x, 60), (min(48, x + 14) if x < 48 else max(48, x - 14), 20 if x < 48 else 20), ORANGE[1])
    c.line((48, 6), (48, 0), STEEL[1], 2)
    c.shaded(c.rect_mask(38, 20, 20, 7), RED, 103, 0)                             # palang
    c.px(48, 23, (255, 255, 255))
    c.px(47, 23, (255, 255, 255))
    c.px(49, 23, (255, 255, 255))
    c.px(48, 22, (255, 255, 255))
    c.px(48, 24, (255, 255, 255))
    return c


def flag():
    c = Cv(16, 48)
    c.shaded(c.rect_mask(2, 2, 2, 46), STEEL, 104, 0)
    c.shaded(c.poly_mask([(4, 4), (15, 6), (14, 14), (4, 16)]), RED, 105, 0)
    c.px(9, 9, (255, 255, 255))
    c.px(8, 10, (255, 255, 255))
    c.px(10, 10, (255, 255, 255))
    c.px(9, 11, (255, 255, 255))
    return c


def stretcher():
    c = Cv(40, 14)
    c.shaded(c.rect_mask(1, 5, 38, 5), ORANGE, 106, 0)
    c.shaded(c.rect_mask(0, 3, 40, 2), STEEL, 107, 0)
    for x in (4, 34):
        c.shaded(c.rect_mask(x, 9, 2, 5), STEEL, 108, 0)
    return c


def sign_evac():
    c = Cv(32, 32)
    c.shaded(c.rect_mask(14, 14, 3, 18), STEEL, 109, 0)
    c.shaded(c.rect_mask(2, 1, 28, 15), GREEN, 110, 0.02)
    c.fill(c.rect_mask(4, 3, 24, 11), GREEN[2])
    # panah putih
    for (x, y) in [(8, 8), (9, 8), (10, 8), (11, 8), (12, 8), (13, 8), (14, 8), (15, 8), (16, 8), (17, 8),
                   (10, 6), (9, 7), (9, 9), (10, 10), (11, 5), (11, 11)]:
        c.px(x, y, (255, 255, 255))
    for (x, y) in [(21, 5), (22, 5), (21, 6), (21, 7), (22, 7), (21, 8), (21, 9), (21, 10), (22, 10), (23, 5), (24, 5)]:
        c.px(x, y, (255, 255, 255))
    return c


def radio():
    c = Cv(32, 24)
    c.shaded(c.rect_mask(2, 8, 28, 15), NAVY, 111)
    c.line((24, 8), (28, 1), STEEL[3])
    c.shaded(c.rect_mask(5, 11, 12, 9), STEEL, 112, 0)
    for y in (13, 15, 17):
        c.line((7, y), (14, y), STEEL[0])
    c.px(22, 13, (255, 90, 70))
    c.px(23, 13, (255, 90, 70))
    c.px(22, 17, (120, 255, 150))
    c.px(23, 17, (120, 255, 150))
    return c


def star(full):
    c = Cv(32, 32)
    pts = []
    for i in range(10):
        r = 14 if i % 2 == 0 else 6
        ang = -1.5708 + i * 0.6283
        pts.append((16 + r * np.cos(ang), 17 + r * np.sin(ang)))
    m = c.poly_mask(pts)
    if full:
        c.shaded(m, ramp("5a3a00", "c48a0a", "ffc42e", "ffe070", "fff5b8"), 120, 0.0)
    else:
        c.shaded(m, ramp("1f232d", "3a4150", "566074", "6e7a90", "8794ac"), 121, 0.0)
    return c


def school_wall(ruined):
    c = Cv(64, 96)
    m = c.rect_mask(0, 8, 64, 88)
    c.shaded(m, ramp("4a3b33", "a88b6a", "d8c19c", "efdcb8", "fff2d6"), 130, 0.02, False)
    c.fill(c.rect_mask(0, 0, 64, 8), (122, 80, 56))
    c.fill(c.rect_mask(0, 8, 64, 2), (90, 58, 40))
    for x in (10, 38):
        c.shaded(c.rect_mask(x, 24, 16, 24), SKY, 131 + x)
        c.fill(c.rect_mask(x, 35, 16, 2), (126, 90, 60))
        c.fill(c.rect_mask(x + 7, 24, 2, 24), (126, 90, 60))
    c.fill(c.rect_mask(0, 86, 64, 10), (122, 100, 80))
    if ruined:
        for x in range(64):
            cut = int(12 + 18 * abs(np.sin(x * 0.19)) + (x % 7 == 0) * 4)
            c.a[0:cut, x, 3] = 0
        c.line((30, 20), (36, 40), CONC[0])
        c.line((36, 40), (32, 60), CONC[0])
        c.line((32, 60), (38, 80), CONC[0])
        c.shaded(c.ellipse_mask(40, 84, 62, 95), CONC, 140)
        for (cx, cy, r) in ((6, 90, 5), (22, 92, 4)):
            blob(c, cx, cy, r + 2, r, ROCK, cx, 0.3, 8)
    return c


# ------------------------------------------------------------------ interior (dipotong dari atlas)
def crop(atlas, box, trim=True):
    im = Image.open(os.path.join(SRC, atlas)).convert("RGBA").crop(box)
    if trim:
        bb = im.getbbox()
        if bb:
            im = im.crop(bb)
    return im


def save_img(im, name, folder=INT):
    im.save(os.path.join(folder, name))


def scale_n(im, n):
    return im.resize((im.width * n, im.height * n), Image.NEAREST)


def build_interior():
    C, R = "Classrooms.png", "corridor school.png"
    # --- sprite perabot (koordinat atlas)
    save_img(crop(R, (2, 8, 26, 48)), "vending_red.png")
    save_img(crop(R, (2, 56, 26, 96)), "vending_blue.png")
    save_img(crop(R, (32, 20, 48, 27)), "sign_exit.png")
    save_img(crop(R, (50, 16, 61, 31)), "extinguisher.png")
    save_img(crop(R, (64, 9, 80, 48)), "locker_orange.png")
    save_img(crop(R, (80, 9, 96, 48)), "locker_yellow.png")
    save_img(crop(R, (160, 9, 176, 48)), "locker_gray.png")
    save_img(crop(R, (32, 57, 64, 96)), "locker_gray4.png")
    save_img(crop(R, (102, 6, 112, 48)), "pillar.png")
    save_img(crop(C, (224, 13, 288, 32)), "desk.png")
    save_img(crop(C, (224, 60, 256, 80)), "desk_broken.png")
    save_img(crop(C, (320, 61, 336, 80)), "desk_small.png")
    save_img(crop(C, (96, 103, 160, 128)), "teacher_desk_a.png")
    save_img(crop(C, (160, 103, 192, 128)), "teacher_desk_b.png")
    save_img(crop(C, (224, 118, 240, 143)), "chair_front.png")
    save_img(crop(C, (256, 118, 272, 143)), "chair_side.png")
    save_img(crop(C, (96, 64, 128, 96)), "poster_map.png")
    save_img(crop(C, (320, 144, 352, 191)), "bookshelf.png")
    save_img(crop(C, (117, 203, 153, 240)), "whiteboard.png")

    # papan tulis hijau: tutup kiri/kanan + bagian tengah diulang -> 96x48
    bd = crop(C, (176, 144, 224, 192))
    bd = bd.crop(bd.getbbox())
    w, h = bd.size
    out = Image.new("RGBA", (96, h), (0, 0, 0, 0))
    cap = 8
    out.paste(bd.crop((0, 0, cap, h)), (0, 0))
    out.paste(bd.crop((w - cap, 0, w, h)), (96 - cap, 0))
    mid = bd.crop((cap, 0, w - cap, h))
    x = cap
    while x < 96 - cap:
        out.paste(mid.crop((0, 0, min(mid.width, 96 - cap - x), h)), (x, 0))
        x += mid.width
    save_img(out, "blackboard.png")

    # rak buku roboh (diputar 90 derajat)
    save_img(crop(C, (320, 144, 352, 191)).rotate(90, expand=True), "bookshelf_fallen.png")

    # jendela dengan kaca
    win = crop(C, (0, 96, 48, 144), False)
    cv = Cv(win.width, win.height)
    cv.paste(win, 0, 0)
    inner = (cv.a[:, :, 3] == 0)
    ys, xs = np.nonzero(inner)
    # isi hanya lubang bagian dalam (bukan di luar bingkai)
    lo_x, hi_x = 6, win.width - 7
    lo_y, hi_y = 6, win.height - 7
    for y, x in zip(ys, xs):
        if lo_x <= x <= hi_x and lo_y <= y <= hi_y:
            t = (y - lo_y) / max(1, hi_y - lo_y)
            col = tuple(int(SKY[3][i] * (1 - t) + SKY[2][i] * t) for i in range(3))
            cv.a[y, x] = (*col, 255)
    cv.fill(cv.rect_mask(win.width // 2 - 1, lo_y, 2, hi_y - lo_y + 1), WOOD[2])
    cv.fill(cv.rect_mask(lo_x, win.height // 2 - 1, hi_x - lo_x + 1, 2), WOOD[2])
    cv.px(lo_x + 3, lo_y + 3, (255, 255, 255))
    cv.px(lo_x + 4, lo_y + 3, (255, 255, 255))
    save_img(cv.img(), "window.png")

    # --- tekstur dinding & lantai (tile)
    atl = Image.open(os.path.join(SRC, C)).convert("RGBA")
    for nm, x0 in (("wall_kelas.png", 0), ("wall_mint.png", 48)):
        top = atl.crop((x0, 0, x0 + 48, 40))
        w = Image.new("RGBA", (48, 112), (0, 0, 0, 0))
        w.paste(top, (0, 0)); w.paste(top, (0, 40))
        w.paste(atl.crop((x0, 40, x0 + 48, 48)), (0, 80))
        w.paste(atl.crop((48, 52, 96, 76)), (0, 88))
        w.save(os.path.join(INT, nm))
    atl.crop((0, 52, 48, 76)).save(os.path.join(INT, "floor_wood.png"))

    # lorong: abu-abu kebiruan + list bawah (dipotong dari panel loker polos)
    panel = Image.open(os.path.join(SRC, R)).convert("RGBA").crop((176, 12, 192, 48))
    pc = Cv(16, 112)
    base_col = tuple(int(v) for v in np.array(panel)[20, 8, :3])
    pc.a[:, :, :3] = base_col
    pc.a[:, :, 3] = 255
    pc.paste(panel, 0, 76)
    for y in range(72):
        t = y / 72.0
        pc.a[y, :, :3] = [int(base_col[i] * (0.93 + 0.07 * t)) for i in range(3)]
    pc.save(INT, "wall_lorong.png")
    # lantai ubin lorong 32x24
    fl = Cv(32, 24)
    for y in range(24):
        for x in range(32):
            chk = ((x // 16) + (y // 12)) % 2
            fl.a[y, x] = (*((168, 176, 188) if chk else (150, 160, 174)), 255)
    for x in range(32):
        fl.a[0, x, :3] = (205, 212, 224)
        fl.a[11, x, :3] = (120, 130, 148)
        fl.a[23, x, :3] = (120, 130, 148)
    for y in range(24):
        fl.a[y, 0, :3] = (120, 130, 148)
        fl.a[y, 16, :3] = (120, 130, 148)
    fl.save(INT, "floor_lorong.png")
    # pelat beton lantai 2 / atap, 64x14
    sl = Cv(64, 14)
    sl.a[:, :, :3] = CONC[2]
    sl.a[:, :, 3] = 255
    sl.a[0:2, :, :3] = CONC[4]
    sl.a[2:3, :, :3] = CONC[3]
    sl.a[11:14, :, :3] = CONC[1]
    sl.a[13:14, :, :3] = CONC[0]
    rng = random.Random(7)
    for _ in range(40):
        sl.a[rng.randint(3, 10), rng.randint(0, 63), :3] = CONC[1 if rng.random() < .5 else 3]
    sl.save(INT, "slab_floor.png")
    # dinding partisi (plester + retak), 16x56
    pt = Cv(16, 56)
    pt.a[:, :, :3] = (186, 168, 140)
    pt.a[:, :, 3] = 255
    pt.a[:, 0, :3] = (120, 100, 80)
    pt.a[:, 15, :3] = (120, 100, 80)
    pt.a[0:3, :, :3] = (110, 84, 60)
    pt.save(INT, "partition.png")


def build_doors_and_props():
    # pintu kelas (macet) 2 frame @ 24x48: tertutup | terbuka/rusak
    d = Cv(48, 48)
    for f in range(2):
        s = Cv(24, 48)
        if f == 0:
            s.shaded(s.rect_mask(0, 0, 24, 48), WOOD, 150 + f, 0.04)
            s.shaded(s.rect_mask(4, 5, 16, 16), WOOD, 152, 0.02)
            s.shaded(s.rect_mask(4, 26, 16, 18), WOOD, 153, 0.02)
            s.shaded(s.rect_mask(15, 24, 4, 3), STEEL, 154, 0)
            s.line((6, 12), (18, 3), WOOD[0])      # retak / macet
        else:
            s.shaded(s.poly_mask([(0, 0), (3, 2), (4, 46), (0, 47)]), WOOD, 155, 0.02)
            s.fill(s.rect_mask(5, 0, 19, 48), (20, 18, 28), 180)
            s.shaded(s.poly_mask([(10, 46), (22, 44), (23, 47), (9, 47)]), CONC, 156)
        d.paste(s.img(), f * 24, 0)
    d.save(OUT, "door_stuck.png")

    # tempat tidur UKS 48x20
    b = Cv(48, 20)
    b.shaded(b.rect_mask(0, 8, 48, 7), CANVAS, 160, 0.01)
    b.shaded(b.rect_mask(2, 5, 12, 4), CANVAS, 161, 0)
    b.shaded(b.rect_mask(0, 14, 48, 2), STEEL, 162, 0)
    for x in (2, 44):
        b.shaded(b.rect_mask(x, 15, 2, 5), STEEL, 163, 0)
    b.fill(b.rect_mask(30, 8, 17, 3), RED[2])
    b.save(INT, "bed_uks.png")

    # lemari P3K 24x34
    k = Cv(24, 34)
    k.shaded(k.rect_mask(0, 0, 24, 34), CANVAS, 164, 0.01)
    k.fill(k.rect_mask(2, 2, 20, 30), CANVAS[3])
    k.fill(k.rect_mask(10, 8, 4, 14), RED[2])
    k.fill(k.rect_mask(5, 13, 14, 4), RED[2])
    k.save(INT, "first_aid.png")

    # lampu gantung rusak (kabel) 12x24
    l = Cv(12, 24)
    l.line((6, 0), (6, 12), STEEL[1])
    l.shaded(l.rect_mask(1, 12, 10, 4), STEEL, 165, 0)
    l.fill(l.rect_mask(2, 16, 8, 2), (255, 232, 140))
    l.save(INT, "lamp_hang.png")


def main():
    items = {
        "crowbar.png": crowbar, "jack.png": jack, "plank.png": plank, "beam_fallen.png": beam_fallen,
        "slab.png": slab, "slab_tall.png": slab_tall,
        "rubble_0.png": lambda: rubble(0), "rubble_1.png": lambda: rubble(1), "rubble_2.png": lambda: rubble(2),
        "falling_rock.png": falling_rock, "ground_tile.png": ground_tile, "ground_broken.png": ground_broken,
        "ceiling_chunk_0.png": lambda: ceiling_chunk(0), "ceiling_chunk_1.png": lambda: ceiling_chunk(1),
        "ceiling_chunk_2.png": lambda: ceiling_chunk(2), "tent.png": tent, "flag.png": flag,
        "stretcher.png": stretcher, "sign_evac.png": sign_evac, "radio.png": radio,
        "star_full.png": lambda: star(True), "star_empty.png": lambda: star(False),
        "school_wall.png": lambda: school_wall(False), "school_wall_ruined.png": lambda: school_wall(True),
    }
    for name, fn in items.items():
        fn().save(OUT, name)
    build_interior()
    build_doors_and_props()
    # ikon nyawa pemain SAR
    sar = os.path.join(OUT, "sar", "SarIdle.png")
    if os.path.exists(sar):
        Image.open(sar).convert("RGBA").crop((0, 0, 32, 32)).save(os.path.join(OUT, "sar", "sar_icon.png"))
    print("selesai ->", OUT)


if __name__ == "__main__":
    main()
