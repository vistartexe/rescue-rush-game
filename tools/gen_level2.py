#!/usr/bin/env python3
"""Membuat scene Level 2 (hierarki node lengkap) + scene komponen. Jalankan: python3 tools/gen_level2.py"""
import os, sys
from PIL import Image

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SC = os.path.join(ROOT, "scenes", "level_2")
A2 = "res://assets/level2/"
IN = A2 + "interior/"


def tsize(res):
    return Image.open(os.path.join(ROOT, res[len("res://"):])).size


def V(x, y):
    f = lambda v: ("%g" % v)
    return "Vector2(%s, %s)" % (f(x), f(y))


def Q(s):
    return '"%s"' % s


class Res:
    def __init__(self):
        self.ext = {}
        self.order = []
        self.sub = []
        self.n = 0
        self.rects = {}

    def e(self, typ, path):
        if path not in self.ext:
            self.n += 1
            self.ext[path] = ("%d_%s" % (self.n, os.path.basename(path).split(".")[0][:8].replace(" ", "")), typ)
            self.order.append(path)
        return 'ExtResource("%s")' % self.ext[path][0]

    def rect(self, w, h):
        k = (w, h)
        if k not in self.rects:
            self.n += 1
            sid = "Rect_%d_%dx%d" % (self.n, w, h)
            self.rects[k] = sid
            self.sub.append('[sub_resource type="RectangleShape2D" id="%s"]\nsize = %s\n' % (sid, V(w, h)))
        return 'SubResource("%s")' % self.rects[k]

    def raw_sub(self, text):
        self.sub.append(text)


class N:
    def __init__(self, name, typ=None, inst=None, **props):
        self.name, self.typ, self.inst = name, typ, inst
        self.props = list(props.items())
        self.kids = []
        self.override = False

    def p(self, k, v):
        self.props.append((k, v))
        return self

    def add(self, n):
        self.kids.append(n)
        return n


def emit(n, path, out, root=False):
    if root:
        head = '[node name="%s" type="%s"]' % (n.name, n.typ) if not n.inst else '[node name="%s" instance=%s]' % (n.name, n.inst)
        here = "."
    else:
        par = path or "."
        if n.override:
            head = '[node name="%s" parent="%s" index="0"]' % (n.name, par)
        elif n.inst:
            head = '[node name="%s" parent="%s" instance=%s]' % (n.name, par, n.inst)
        else:
            head = '[node name="%s" type="%s" parent="%s"]' % (n.name, n.typ, par)
        here = (path + "/" if path and path != "." else "") + n.name
    out.append(head)
    for k, v in n.props:
        out.append("%s = %s" % (k, v))
    out.append("")
    for c in n.kids:
        emit(c, "" if root else here, out)


def write_scene(path, res, root):
    out = ["[gd_scene format=3]", ""]
    for p in res.order:
        typ = res.ext[p][1]
        out.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ, p, res.ext[p][0]))
    out.append("")
    out += res.sub
    emit(root, "", out, True)
    s = "\n".join(out).rstrip() + "\n"
    with open(path, "w", encoding="utf-8") as f:
        f.write(s)


# ------------------------------------------------------------------ helper node
def sprite(R, name, tex, x, yb, z=-5, flip=False, hframes=None, modulate=None):
    w, h = tsize(tex)
    fw = w // hframes if hframes else w
    n = N(name, "Sprite2D", texture_filter="1") if False else N(name, "Sprite2D")
    n.p("z_index", z)
    n.p("position", V(x, yb))
    n.p("texture", R.e("Texture2D", tex))
    n.p("centered", "false")
    n.p("offset", V(-fw / 2, -h))
    if hframes:
        n.p("hframes", hframes)
    if flip:
        n.p("flip_h", "true")
    if modulate:
        n.p("modulate", modulate)
    return n


def trect(R, name, tex, x, y, w, h, z=-6, mod=None):
    n = N(name, "TextureRect")
    n.p("z_index", z)
    n.p("layout_mode", 0)
    n.p("offset_left", x)
    n.p("offset_top", y)
    n.p("offset_right", x + w)
    n.p("offset_bottom", y + h)
    n.p("mouse_filter", 2)
    n.p("texture", R.e("Texture2D", tex))
    n.p("expand_mode", 1)
    n.p("stretch_mode", 1)
    if mod:
        n.p("modulate", mod)
    return n


def crect(R, name, x, y, w, h, color, z=0):
    n = N(name, "ColorRect")
    n.p("z_index", z)
    n.p("layout_mode", 0)
    n.p("offset_left", x)
    n.p("offset_top", y)
    n.p("offset_right", x + w)
    n.p("offset_bottom", y + h)
    n.p("mouse_filter", 2)
    n.p("color", color)
    return n


def body(R, name, x, y, w, h, tex=None, vis=None):
    """StaticBody2D di (x,y) ukuran w x h. tex = TextureRect pengisi (tinggi vis atau h)."""
    b = N(name, "StaticBody2D")
    b.p("position", V(x, y))
    b.p("collision_layer", 1)
    b.p("collision_mask", 0)
    cs = N("CollisionShape2D", "CollisionShape2D")
    cs.p("position", V(w / 2, h / 2))
    cs.p("shape", R.rect(int(w), int(h)))
    b.add(cs)
    if tex:
        b.add(trect(R, "Tekstur", tex, 0, 0, w, vis if vis else h, 0))
    return b


def label(name, text, x, y, w=150):
    n = N(name, "Label")
    n.p("z_index", 3)
    n.p("layout_mode", 0)
    n.p("offset_left", x - w / 2)
    n.p("offset_top", y)
    n.p("offset_right", x + w / 2)
    n.p("offset_bottom", y + 20)
    n.p("mouse_filter", 2)
    n.p("theme_override_colors/font_color", "Color(1, 0.913725, 0.658824, 1)")
    n.p("theme_override_colors/font_outline_color", "Color(0, 0, 0, 1)")
    n.p("theme_override_constants/outline_size", 3)
    n.p("theme_override_font_sizes/font_size", 8)
    n.p("text", Q(text))
    n.p("horizontal_alignment", 1)
    n.p("autowrap_mode", 2)
    return n


# ================================================================== scene komponen
def make_components():
    # --- pemain SAR (turunan player.tscn)
    R = Res()
    inst = R.e("PackedScene", "res://scenes/shared/player.tscn")
    idle = R.e("Texture2D", A2 + "sar/SarIdle.png")
    walk = R.e("Texture2D", A2 + "sar/SarWalk.png")
    ids = {}
    def atlas(key, tex, x):
        sid = "At_" + key
        R.raw_sub('[sub_resource type="AtlasTexture" id="%s"]\natlas = %s\nregion = Rect2(%d, 0, 32, 32)\n' % (sid, tex, x))
        return 'SubResource("%s")' % sid
    idle_f = [atlas("i%d" % i, idle, i * 32) for i in range(4)]
    run_f = [atlas("r%d" % i, walk, i * 32) for i in range(8)]
    def frames(lst):
        return "[" + ", ".join('{\n"duration": 1.0,\n"texture": %s\n}' % t for t in lst) + "]"
    sf = ('[sub_resource type="SpriteFrames" id="SF_sar"]\nanimations = [{\n"frames": %s,\n"loop": true,\n"name": &"idle",\n"speed": 6.0\n}, {\n"frames": %s,\n"loop": true,\n"name": &"run",\n"speed": 10.0\n}, {\n"frames": %s,\n"loop": true,\n"name": &"spray",\n"speed": 6.0\n}]\n'
          % (frames(idle_f), frames(run_f), frames(idle_f[:1])))
    R.raw_sub(sf)
    root = N("PlayerSar", inst=inst)
    root.p("use_nozzle_anim", "false")
    root.p("footsteps", "true")
    a = N("AnimatedSprite2D")
    a.override = True
    a.p("sprite_frames", 'SubResource("SF_sar")')
    a.p("animation", '&"idle"')
    root.add(a)
    write_scene(os.path.join(SC, "player_sar.tscn"), R, root)

    # --- korban Level 2
    R = Res()
    sheet = R.e("Texture2D", "res://assets/rescue_rush_npc_sheet.png")
    scr = R.e("Script", "res://scripts/level_2/l2_victim.gd")
    atl = []
    for i, (cx) in enumerate((4, 5, 0, 1)):
        sid = "V%d" % i
        R.raw_sub('[sub_resource type="AtlasTexture" id="%s"]\natlas = %s\nregion = Rect2(%d, 40, 40, 40)\n' % (sid, sheet, cx * 40))
        atl.append('SubResource("%s")' % sid)
    R.raw_sub('[sub_resource type="SpriteFrames" id="SF_v"]\nanimations = [{\n"frames": %s,\n"loop": true,\n"name": &"faint",\n"speed": 2.0\n}, {\n"frames": %s,\n"loop": true,\n"name": &"idle",\n"speed": 2.0\n}]\n' % (frames(atl[:2]), frames(atl[2:])))
    root = N("Korban", "Area2D")
    root.p("collision_layer", 4)
    root.p("collision_mask", 0)
    root.p("script", scr)
    s = N("AnimatedSprite2D", "AnimatedSprite2D")
    s.p("sprite_frames", 'SubResource("SF_v")')
    s.p("animation", '&"faint"')
    s.p("centered", "false")
    s.p("offset", V(-20, -39))
    root.add(s)
    c = N("CollisionShape2D", "CollisionShape2D")
    c.p("position", V(0, -8))
    c.p("shape", R.rect(34, 16))
    root.add(c)
    write_scene(os.path.join(SC, "victim_l2.tscn"), R, root)

    # --- barang (pickup)
    R = Res()
    root = N("Barang", "Area2D")
    root.p("collision_layer", 0)
    root.p("collision_mask", 2)
    root.p("script", R.e("Script", "res://scripts/shared/pickup.gd"))
    sp = N("Sprite2D", "Sprite2D")
    sp.p("texture", R.e("Texture2D", A2 + "crowbar.png"))
    sp.p("script", R.e("Script", "res://scripts/level_2/l2_bob.gd"))
    root.add(sp)
    c = N("CollisionShape2D", "CollisionShape2D")
    c.p("shape", R.rect(22, 26))
    root.add(c)
    write_scene(os.path.join(SC, "pickup_l2.tscn"), R, root)

    # --- penghalang: beberapa varian (tekstur, tubuh padat atau tidak)
    def obstacle(fname, tex, hframes, solid_sz, area_sz, props):
        R = Res()
        root = N("Rintangan", "Node2D")
        root.p("script", R.e("Script", "res://scripts/level_2/l2_obstacle.gd"))
        for k, v in props.items():
            root.p(k, v)
        w, h = tsize(tex)
        fw = w // hframes if hframes else w
        sp = N("Sprite2D", "Sprite2D")
        sp.p("texture", R.e("Texture2D", tex))
        sp.p("centered", "false")
        sp.p("offset", V(-fw / 2, -h))
        if hframes:
            sp.p("hframes", hframes)
        root.add(sp)
        if solid_sz:
            b = N("Body", "StaticBody2D")
            b.p("collision_layer", 1)
            b.p("collision_mask", 0)
            cs = N("CollisionShape2D", "CollisionShape2D")
            cs.p("position", V(0, -solid_sz[1] / 2))
            cs.p("shape", R.rect(*solid_sz))
            b.add(cs)
            root.add(b)
        ia = N("Interact", "Area2D")
        ia.p("script", R.e("Script", "res://scripts/shared/interact_proxy.gd"))
        cs = N("CollisionShape2D", "CollisionShape2D")
        cs.p("position", V(0, -area_sz[1] / 2))
        cs.p("shape", R.rect(*area_sz))
        ia.add(cs)
        root.add(ia)
        write_scene(os.path.join(SC, fname), R, root)

    obstacle("obstacle_slab.tscn", A2 + "slab_tall.png", None, (28, 48), (68, 56),
             {"needs_item": Q("linggis"), "tool_name": Q("Linggis"), "hits_needed": 4, "prompt_text": Q("Hancurkan beton (Linggis)")})
    obstacle("obstacle_door.tscn", A2 + "door_stuck.png", 2, (14, 48), (56, 56),
             {"needs_item": Q("linggis"), "tool_name": Q("Linggis"), "hits_needed": 4, "prompt_text": Q("Dobrak pintu macet (Linggis)"), "open_frame": 1})
    obstacle("obstacle_lift_slab.tscn", A2 + "slab.png", None, None, (104, 38),
             {"needs_item": Q("dongkrak"), "tool_name": Q("Dongkrak"), "hits_needed": 3, "prompt_text": Q("Angkat beton (Dongkrak)"), "z_index": 2})
    obstacle("obstacle_lift_beam.tscn", A2 + "beam_fallen.png", None, None, (112, 42),
             {"needs_item": Q("dongkrak"), "tool_name": Q("Dongkrak"), "hits_needed": 4, "prompt_text": Q("Angkat balok runtuhan (Dongkrak)"), "z_index": 2})

    # --- reruntuhan rendah (dilompati)
    R = Res()
    root = N("ReruntuhanRendah", "Node2D")
    sp = N("Sprite2D", "Sprite2D")
    sp.p("z_index", 1)
    sp.p("texture", R.e("Texture2D", A2 + "rubble_1.png"))
    sp.p("centered", "false")
    sp.p("offset", V(-16, -30))
    root.add(sp)
    b = N("Body", "StaticBody2D")
    b.p("collision_layer", 1)
    b.p("collision_mask", 0)
    cs = N("CollisionShape2D", "CollisionShape2D")
    cs.p("position", V(0, -9))
    cs.p("shape", R.rect(24, 18))
    b.add(cs)
    root.add(b)
    write_scene(os.path.join(SC, "rubble_low.tscn"), R, root)

    # --- jembatan papan
    R = Res()
    root = N("Jembatan", "Node2D")
    root.p("script", R.e("Script", "res://scripts/level_2/l2_bridge.gd"))
    root.p("span", 120.0)
    ia = N("Interact", "Area2D")
    ia.p("script", R.e("Script", "res://scripts/shared/interact_proxy.gd"))
    cs = N("CollisionShape2D", "CollisionShape2D")
    cs.p("position", V(-16, -20))
    cs.p("shape", R.rect(56, 40))
    ia.add(cs)
    root.add(ia)
    pp = N("Papan", "Sprite2D")
    pp.p("z_index", 1)
    pp.p("position", V(0, -3))
    pp.p("scale", V(3, 1))
    pp.p("texture", R.e("Texture2D", A2 + "plank.png"))
    pp.p("centered", "false")
    root.add(pp)
    b = N("Body", "StaticBody2D")
    b.p("collision_layer", 1)
    b.p("collision_mask", 0)
    cs = N("CollisionShape2D", "CollisionShape2D")
    cs.p("position", V(60, 5))
    cs.p("shape", R.rect(120, 10))
    b.add(cs)
    root.add(b)
    write_scene(os.path.join(SC, "bridge.tscn"), R, root)


# ================================================================== level
FL1, FL2 = 300, 174        # permukaan lantai 1 dan lantai 2
H = 112                    # tinggi ruang
CEIL1 = FL1 - H            # 188  (dasar pelat lantai 2)
DARK = "Color(0.09, 0.075, 0.12, 1)"


def make_level():
    R = Res()
    root = N("Level2", "Node2D")
    root.p("script", R.e("Script", "res://scripts/level_2/level_2.gd"))
    PS = lambda p: R.e("PackedScene", "res://scenes/%s" % p)
    VIC, PICK, RUB = PS("level_2/victim_l2.tscn"), PS("level_2/pickup_l2.tscn"), PS("level_2/rubble_low.tscn")

    # ---------------- Latar
    lat = root.add(N("Latar", "Node2D"))
    lat.add(crect(R, "Langit", -500, -300, 2300, 720, "Color(0.663, 0.765, 0.839, 1)", -30))
    lat.add(crect(R, "Debu", -500, -300, 2300, 720, "Color(0.78, 0.68, 0.5, 0.28)", -29))
    ged = lat.add(N("GedungLatar", "Node2D"))
    i = 0
    x = -160
    while x < 90:
        nm = "school_wall_ruined.png" if i % 2 == 1 else "school_wall.png"
        ged.add(sprite(R, "Tembok%d" % (i + 1), A2 + nm, x + 32, FL1, -20, modulate="Color(0.78, 0.8, 0.9, 1)"))
        x += 64
        i += 1
    pos = lat.add(N("Posko", "Node2D"))
    pos.add(sprite(R, "Tenda", A2 + "tent.png", -110, FL1, -2))
    pos.add(sprite(R, "Bendera", A2 + "flag.png", -44, FL1, -2))
    pos.add(sprite(R, "PapanEvakuasi", A2 + "sign_evac.png", 26, FL1, -2))
    pos.add(sprite(R, "Tandu", A2 + "stretcher.png", -20, FL1, -1))

    # ---------------- Struktur
    st = root.add(N("Struktur", "Node2D"))
    st.add(crect(R, "Fondasi", -700, FL1, 2500, 200, DARK, -8))
    st.add(body(R, "BatasKiri", -170, -200, 10, 600))
    st.add(body(R, "Halaman", -160, FL1, 220, 32, A2 + "ground_tile.png", 32))
    # tanah di luar batas kamera (supaya tidak ada "jurang" / ruang kosong di kiri dan kanan)
    st.add(trect(R, "TanahKiri", A2 + "ground_tile.png", -700, FL1, 540, 32, 0))
    st.add(trect(R, "TanahKanan", A2 + "ground_tile.png", 1260, FL1, 540, 32, 0))
    # lantai 2 / atap lantai 1: dua segmen dengan lubang tangga
    LX = 330   # posisi tangga
    sl = st.add(N("PelatLantai2", "Node2D"))
    sl.add(body(R, "KiriTangga", 60, FL2, LX - 14 - 60, 14, IN + "slab_floor.png"))
    sl.add(body(R, "KananTangga", LX + 14, FL2, 1260 - LX - 14, 14, IN + "slab_floor.png"))
    # dinding luar lantai 1
    dl = st.add(N("DindingLuar", "Node2D"))
    dl.add(body(R, "AmbangDepan", 60, CEIL1 + 0, 12, 64, IN + "partition.png"))
    dl.add(body(R, "DindingKanan", 1248, CEIL1, 12, 112, IN + "partition.png"))
    # lantai 2 (ruang atas)
    at = st.add(N("LantaiAtas", "Node2D"))
    at.add(body(R, "DindingKiri", 240, 62, 12, 112, IN + "partition.png"))
    at.add(body(R, "DindingKanan", 708, 62, 12, 112, IN + "partition.png"))
    at.add(body(R, "Atap", 240, 48, 480, 14, IN + "slab_floor.png"))
    at.add(body(R, "PartisiD2", 560, 62, 12, 64, IN + "partition.png"))
    # partisi lantai 1
    pt = st.add(N("Partisi", "Node2D"))
    pt.add(body(R, "LobiLorong", 250, CEIL1, 12, 64, IN + "partition.png"))
    pt.add(body(R, "LorongKelas_D1", 714, CEIL1, 12, 64, IN + "partition.png"))
    pt.add(body(R, "KelasUKS", 1010, CEIL1, 12, 64, IN + "partition.png"))

    # ---------------- Ruangan
    rg = root.add(N("Ruangan", "Node2D"))

    def room(name, x0, x1, ytop, fl, wall, floor, floors):
        r = rg.add(N(name, "Node2D"))
        r.add(trect(R, "Dinding", wall, x0, ytop, x1 - x0, H, -6))
        lan = r.add(N("Lantai", "Node2D"))
        for (a, b2) in floors:
            lan.add(body(R, "Segmen_%d" % a, a, fl, b2 - a, 24, floor, 24))
        dk = r.add(N("Dekorasi", "Node2D"))
        return r, dk

    WL, WM, WK = IN + "wall_lorong.png", IN + "wall_mint.png", IN + "wall_kelas.png"
    FLR, FLW = IN + "floor_lorong.png", IN + "floor_wood.png"

    r, d = room("Lobi", 72, 250, CEIL1, FL1, WL, FLR, [(60, 250)])
    d.add(sprite(R, "MesinMinuman", IN + "vending_red.png", 100, FL1))
    d.add(sprite(R, "LokerOranye", IN + "locker_orange.png", 138, FL1))
    d.add(sprite(R, "LokerKuning", IN + "locker_yellow.png", 154, FL1))
    d.add(sprite(R, "PemadamApi", IN + "extinguisher.png", 186, 268))
    d.add(sprite(R, "TandaKeluar", IN + "sign_exit.png", 120, 214))
    d.add(sprite(R, "Tiang", IN + "pillar.png", 224, FL1))
    d.add(sprite(R, "LampuGantung", IN + "lamp_hang.png", 150, CEIL1 + 24, -4))

    r, d = room("Lorong1", 262, 714, CEIL1, FL1, WL, FLR, [(250, 400), (440, 540), (660, 726)])
    d.add(sprite(R, "LokerAbu1", IN + "locker_gray.png", 276, FL1))
    d.add(sprite(R, "LokerAbu2", IN + "locker_gray.png", 292, FL1))
    d.add(sprite(R, "MesinMinumanBiru", IN + "vending_blue.png", 372, FL1))
    d.add(sprite(R, "Jendela1", IN + "window.png", 480, 276))
    d.add(sprite(R, "Jendela2", IN + "window.png", 600, 276))
    d.add(sprite(R, "PemadamApi", IN + "extinguisher.png", 520, 268))
    d.add(sprite(R, "PetaDinding", IN + "poster_map.png", 440, 252))
    d.add(sprite(R, "LokerAbuEmpat", IN + "locker_gray4.png", 690, FL1))
    for k, lx in enumerate((300, 420, 560, 650)):
        d.add(sprite(R, "LampuGantung%d" % (k + 1), IN + "lamp_hang.png", lx, CEIL1 + 24, -4))

    r, d = room("Kelas1A", 726, 1010, CEIL1, FL1, WK, FLW, [(726, 1010)])
    d.add(sprite(R, "PapanTulis", IN + "blackboard.png", 790, 268))
    d.add(sprite(R, "MejaGuru", IN + "teacher_desk_a.png", 850, FL1))
    d.add(sprite(R, "Jendela1", IN + "window.png", 890, 276))
    d.add(sprite(R, "Jendela2", IN + "window.png", 960, 276))
    d.add(sprite(R, "MejaMurid1", IN + "desk.png", 770, FL1))
    d.add(sprite(R, "KursiMurid1", IN + "chair_front.png", 770, FL1 - 2))
    d.add(sprite(R, "MejaRusak", IN + "desk_broken.png", 900, FL1))
    d.add(sprite(R, "RakBuku", IN + "bookshelf.png", 995, FL1))
    d.add(sprite(R, "LampuGantung", IN + "lamp_hang.png", 860, CEIL1 + 24, -4))

    r, d = room("UKS", 1022, 1248, CEIL1, FL1, WM, FLW, [(1010, 1248)])
    d.add(sprite(R, "TempatTidur1", IN + "bed_uks.png", 1068, FL1))
    d.add(sprite(R, "TempatTidur2", IN + "bed_uks.png", 1122, FL1))
    d.add(sprite(R, "LemariP3K", IN + "first_aid.png", 1215, FL1))
    d.add(sprite(R, "Jendela", IN + "window.png", 1100, 276))
    d.add(sprite(R, "PapanPutih", IN + "whiteboard.png", 1172, 270))
    d.add(sprite(R, "PetaDinding", IN + "poster_map.png", 1048, 252))
    d.add(sprite(R, "LampuGantung", IN + "lamp_hang.png", 1150, CEIL1 + 24, -4))

    r, d = room("Lorong2", 252, 560, 62, FL2, WL, FLR, [])
    for k, bx in enumerate((276, 292)):
        d.add(sprite(R, "LokerAbu%d" % (k + 1), IN + "locker_gray.png", bx, FL2))
    d.add(sprite(R, "Jendela1", IN + "window.png", 400, 150))
    d.add(sprite(R, "Jendela2", IN + "window.png", 500, 150))
    d.add(sprite(R, "MejaRusak", IN + "desk_broken.png", 360, FL2))
    d.add(sprite(R, "TandaKeluar", IN + "sign_exit.png", 440, 96))
    for k, lx in enumerate((340, 440, 530)):
        d.add(sprite(R, "LampuGantung%d" % (k + 1), IN + "lamp_hang.png", lx, 62 + 24, -4))

    r, d = room("Perpustakaan", 572, 708, 62, FL2, WK, FLW, [])
    d.add(sprite(R, "RakBuku1", IN + "bookshelf.png", 592, FL2))
    d.add(sprite(R, "RakBuku2", IN + "bookshelf.png", 628, FL2))
    d.add(sprite(R, "RakRoboh", IN + "bookshelf_fallen.png", 664, FL2, -4))
    d.add(sprite(R, "Jendela", IN + "window.png", 690, 150))
    d.add(sprite(R, "MejaBaca", IN + "desk.png", 640, FL2))
    d.add(sprite(R, "LampuGantung", IN + "lamp_hang.png", 640, 62 + 24, -4))
    # ---------------- Barang
    br = root.add(N("Barang", "Node2D"))
    # override harus jadi anak instance: dibangun manual di bawah
    br_nodes = []
    for (name, item, label_, tex, x, y) in (
            ("Linggis", "linggis", "Linggis", "crowbar.png", 130, FL1 - 15),
            ("PapanKayu", "papan", "Papan kayu", "plank.png", 205, FL1 - 10),
            ("Dongkrak", "dongkrak", "Dongkrak hidrolik", "jack.png", 440, FL2 - 16)):
        n = N(name, inst=PICK)
        n.p("position", V(x, y))
        n.p("item", Q(item))
        n.p("label", Q(label_))
        br.add(n)
        o = N("Sprite2D")
        o.override = True
        o.p("texture", R.e("Texture2D", A2 + tex))
        n.kids.append(o)
    # ---------------- Tangga
    tg = root.add(N("Tangga", "Node2D"))
    lad = N("TanggaKeLantai2", inst=PS("shared/ladder.tscn"))
    lad.p("position", V(LX, FL1))
    lad.p("height", float(FL1 - FL2))
    lad.p("top_offset", float(FL1 - FL2))
    tg.add(lad)

    # ---------------- Rintangan
    rt = root.add(N("Rintangan", "Node2D"))
    SLAB, DOOR = PS("level_2/obstacle_slab.tscn"), PS("level_2/obstacle_door.tscn")
    LIFT_S, LIFT_B, BRIDGE = PS("level_2/obstacle_lift_slab.tscn"), PS("level_2/obstacle_lift_beam.tscn"), PS("level_2/bridge.tscn")

    def rubble(name, x, y, variant):
        n = N(name, inst=RUB)
        n.p("position", V(x, y))
        rt.add(n)
        if variant != 1:
            o = N("Sprite2D")
            o.override = True
            o.p("texture", R.e("Texture2D", A2 + "rubble_%d.png" % variant))
            sz = tsize(A2 + "rubble_%d.png" % variant)
            o.p("offset", V(-sz[0] / 2, -sz[1]))
            n.kids.append(o)

    rubble("Reruntuhan_Lorong1", 360, FL1, 1)
    rubble("Reruntuhan_Kelas", 840, FL1, 0)
    rubble("Reruntuhan_UKS", 1090, FL1, 2)
    rubble("Reruntuhan_Lorong2", 380, FL2, 2)
    rubble("Reruntuhan_Perpus", 612, FL2, 0)
    def put(name, scene, x, y, **kw):
        n = N(name, inst=scene)
        n.p("position", V(x, y))
        for k, v in kw.items():
            n.p(k, v)
        rt.add(n)
        return n
    put("BetonLorong", SLAB, 490, FL1)
    put("PintuD1", DOOR, 720, FL1)
    put("PintuD2", DOOR, 566, FL2)
    put("Jembatan", BRIDGE, 540, FL1)
    put("BalokDito", LIFT_B, 690, FL1)
    put("BetonBuSari", LIFT_S, 940, FL1)

    # ---------------- Korban
    kb = root.add(N("Korban", "Node2D"))
    def vic(name, vname, row, x, y, trapped=False):
        n = N(name, inst=VIC)
        n.p("position", V(x, y))
        n.p("victim_name", Q(vname))
        n.p("sheet_row", row)
        if trapped:
            n.p("trapped", "true")
        kb.add(n)
    vic("Rani", "Rani", 1, 800, FL1)
    vic("Sinta", "Sinta", 2, 665, FL2)
    vic("BuSari", "Bu Sari", 3, 940, FL1, True)
    vic("Ayu", "Ayu", 6, 1160, FL1)
    vic("Dito", "Dito", 4, 690, FL1, True)

    # ---------------- Catatan petunjuk
    ct = root.add(N("Catatan", "Node2D"))
    ct.add(label("Posko", "Posko Evakuasi", -110, 222, 100))
    ct.add(label("Masuk", "Masuk ke gedung sekolah ->", 130, 222, 120))
    ct.add(label("Alat", "Linggis & papan kayu ada di lobi", 170, 236, 130))
    ct.add(label("Tangga", "Tangga ke lantai 2 (W)", 330, 258, 90))
    ct.add(label("Retakan", "Retakan lantai! Lompati dengan W / Spasi", 420, 228, 150))
    ct.add(label("Jurang", "Jurang lebar! Pakai papan kayu", 600, 228, 130))
    ct.add(label("Dongkrak", "Dongkrak: angkat beton / balok berat", 440, 135, 130))
    ct.add(label("Pintu", "Pintu macet: dobrak dengan linggis", 566, 118, 110))

    # ---------------- Titik pulih (checkpoint)
    tp = root.add(N("TitikPulih", "Node2D"))
    for nm, x, y in (("Posko", 40, FL1), ("Lobi", 120, FL1), ("Lorong1", 280, FL1), ("Lorong2", 300, FL2),
                     ("SeberangJurang", 670, FL1), ("Kelas1A", 745, FL1), ("UKS", 1040, FL1)):
        m = N(nm, "Marker2D")
        m.p("position", V(x, y))
        tp.add(m)

    # ---------------- Zona keluar, pemain, HUD
    ez = N("ZonaKeluar", inst=PS("shared/exit_zone.tscn"))
    ez.p("position", V(-50, 200))
    ez.p("size", V(70, 100))
    root.add(ez)
    pl = N("Pemain", inst=PS("level_2/player_sar.tscn"))
    pl.p("position", V(40, FL1))
    root.add(pl)
    root.add(N("HUD", inst=PS("shared/hud.tscn")))

    write_scene(os.path.join(SC, "level_2.tscn"), R, root)


if __name__ == "__main__":
    make_components()
    make_level()
    print("ok")
