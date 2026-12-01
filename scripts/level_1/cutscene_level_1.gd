extends Node2D
# Cutscene dengan pergerakan karakter, aktivitas membaca koran, dialog, dan balon bicara.

const Util = preload("res://scripts/shared/util.gd")
@export var mode := "intro"
const GROUND := 470.0
const HX := 572.0        # posisi kiri rumah (untuk ending)
const S := 4.0           # skala rumah

const NPC_SHEET := "res://assets/rescue_rush_npc_sheet.png"
const FIRE_SHEET := "res://assets/flame-fire-64.png"
const HOUSE_SHEET := "res://assets/rumah hancur.png"
const TREE_SHEET := "res://assets/animasi pohon/AnimatedTreeFree/AnimatedAutum.png"
const FF_IDLE_SHEET := "res://assets/Firefighter/FiremanIdle.png"
const FF_WALK_SHEET := "res://assets/Firefighter/FiremanWalk.png"

const SLICE_BENCH := "part-Slice 455.png"
const SLICE_TABLE := "part-Slice 230.png"
const SLICE_PAINTING := "part-Slice 371.png"
const SLICE_PAINTING_ALT := "part-Slice 373.png"
const SLICE_DOOR := "part-Slice 306.png"
const SLICE_SOFA := "part-Slice 49.png"
const SLICE_PIANO := "part-Slice 282.png"
const SLICE_BOOKSHELF := "Slice 113.png"
const SLICE_EXTRA_16 := "Slice 16.png"
const SLICE_EXTRA_17 := "Slice 17.png"
const SLICE_EXTRA_46 := "Slice 46.png"

var objtex: Texture2D
var npctex: Texture2D
var fftex: Texture2D
var firetex: Texture2D
var treetex: Texture2D
var world: Node2D
var interior_layer: Node2D
var exterior_bg: Node2D
var station_bg: Node2D
var tetangga: AnimatedSprite2D
var tetangga_2: AnimatedSprite2D
var ff_player: AnimatedSprite2D
var ff_npc: AnimatedSprite2D
var house: Sprite2D
var fires: Array = []
var steps: Array = []
var step_i := 0
var t := 0.0
var shake := 0.0
var _actor_tweens: Dictionary = {}

# UI Dialog & Percakapan
var speaker_label: Label
var label: Label
var portrait_rect: TextureRect
var speech_bubble: Panel
var speech_bubble_lbl: Label
var active_speaker_node: Node2D = null
var full_text := ""
var visible_chars := 0.0

var overlay: ColorRect
var l_edu: Label

# Karakter & Properti Adegan
var kid: AnimatedSprite2D
var kakak: AnimatedSprite2D
var ayah: AnimatedSprite2D
var ibu: AnimatedSprite2D
var kakek: AnimatedSprite2D
var firefighter: AnimatedSprite2D
var koran: Node2D
var family_panic: Array = []
var family_faint: Array = []
var siren: Sprite2D
var phone: Sprite2D
var done := false

func _ready() -> void:
	if ResourceLoader.exists("res://assets/objects.png"):
		objtex = load("res://assets/objects.png")
	if ResourceLoader.exists(NPC_SHEET):
		npctex = load(NPC_SHEET)
	if ResourceLoader.exists(FF_IDLE_SHEET):
		fftex = load(FF_IDLE_SHEET)
	if ResourceLoader.exists(FIRE_SHEET):
		firetex = load(FIRE_SHEET)
	if ResourceLoader.exists(TREE_SHEET):
		treetex = load(TREE_SHEET)

	world = Node2D.new()
	add_child(world)
	if mode == "intro":
		_build_interior_bg()
		_build_intro_exterior_pov()
		_build_station_bg()
	else:
		_build_exterior_bg()
	_build_speech_bubble()
	_build_ui()
	if mode == "intro":
		_setup_intro()
	else:
		_setup_end()

func _make_ff_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if ResourceLoader.exists(FF_IDLE_SHEET):
		var idle_tex := load(FF_IDLE_SHEET) as Texture2D
		var fw := idle_tex.get_width() / 4.0
		var fh := float(idle_tex.get_height())
		sf.add_animation("idle")
		sf.set_animation_loop("idle", true)
		sf.set_animation_speed("idle", 6.0)
		for i in range(4):
			var at := AtlasTexture.new()
			at.atlas = idle_tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame("idle", at)

	if ResourceLoader.exists(FF_WALK_SHEET):
		var walk_tex := load(FF_WALK_SHEET) as Texture2D
		var wfw := walk_tex.get_width() / 8.0
		var wfh := float(walk_tex.get_height())
		sf.add_animation("run")
		sf.set_animation_loop("run", true)
		sf.set_animation_speed("run", 10.0)
		for i in range(8):
			var at := AtlasTexture.new()
			at.atlas = walk_tex
			at.region = Rect2(i * wfw, 0, wfw, wfh)
			sf.add_frame("run", at)
	return sf

func _make_fire_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if firetex == null:
		return sf
	var count := maxi(1, int(float(firetex.get_width()) / 64.0))
	sf.add_animation("burn")
	sf.set_animation_loop("burn", true)
	sf.set_animation_speed("burn", 10.0)
	for i in range(count):
		var at := AtlasTexture.new()
		at.atlas = firetex
		at.region = Rect2(i * 64, 0, 64, 64)
		sf.add_frame("burn", at)
	return sf

func _make_tree_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if treetex == null or treetex.get_height() <= 0:
		return sf
	var fh := float(treetex.get_height())
	var fw := fh
	var count := maxi(1, int(floor(float(treetex.get_width()) / fw)))
	sf.add_animation("sway")
	sf.set_animation_loop("sway", true)
	sf.set_animation_speed("sway", 6.0)
	for i in range(count):
		var at := AtlasTexture.new()
		at.atlas = treetex
		at.region = Rect2(i * fw, 0.0, fw, fh)
		sf.add_frame("sway", at)
	return sf

func _spawn_tree(parent: Node, pos: Vector2, sc: float, z_idx: int = 0, flip: bool = false, start_frame: int = 0) -> AnimatedSprite2D:
	if treetex == null:
		return null
	var tree_node := AnimatedSprite2D.new()
	tree_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree_node.sprite_frames = _make_tree_frames()
	tree_node.centered = false
	var fh := float(treetex.get_height())
	tree_node.offset = Vector2(-fh * 0.5, -fh)
	tree_node.scale = Vector2(sc, sc)
	tree_node.position = pos
	tree_node.flip_h = flip
	tree_node.z_index = z_idx
	parent.add_child(tree_node)
	if tree_node.sprite_frames.has_animation("sway"):
		tree_node.play("sway")
		var fcount := tree_node.sprite_frames.get_frame_count("sway")
		if fcount > 0:
			tree_node.frame = start_frame % fcount
	return tree_node

func _spawn_trees_around_house(parent: Node) -> void:
	# Deretan pohon di sisi kiri & kanan rumah (sekitar HX = 572, lebar rumah = 384)
	_spawn_tree(parent, Vector2(65, GROUND - 4), 2.4, 0, false, 0)
	_spawn_tree(parent, Vector2(145, GROUND - 2), 2.9, 1, true, 2)
	_spawn_tree(parent, Vector2(235, GROUND - 5), 2.2, 0, false, 4)
	_spawn_tree(parent, Vector2(455, GROUND - 4), 2.5, 0, true, 1)
	_spawn_tree(parent, Vector2(525, GROUND - 2), 2.8, 1, false, 3)

	# Sisi kanan rumah
	_spawn_tree(parent, Vector2(935, GROUND - 4), 2.6, 0, false, 2)
	_spawn_tree(parent, Vector2(1005, GROUND - 2), 3.0, 1, true, 5)
	_spawn_tree(parent, Vector2(1075, GROUND - 5), 2.3, 0, false, 1)

func _find_asset_path(filename: String) -> String:
	var direct := "res://assets/" + filename
	if ResourceLoader.exists(direct):
		return direct
	var stack: Array[String] = ["res://assets"]
	while not stack.is_empty():
		var current_dir: String = stack.pop_back()
		var dir := DirAccess.open(current_dir)
		if dir == null:
			continue
		dir.list_dir_begin()
		var entry := dir.get_next()
		while entry != "":
			if not entry.begins_with(".") and not entry.ends_with(".import"):
				var full := current_dir.path_join(entry)
				if dir.current_is_dir():
					stack.append(full)
				elif entry.to_lower() == filename.to_lower():
					return full
			entry = dir.get_next()
	return ""

func _place_slice(filename: String, pos: Vector2, target_h: float, z_idx: int = 1, bottom_anchor: bool = true, flip_h: bool = false, parent: Node = null) -> Sprite2D:
	var path := _find_asset_path(filename)
	if path == "" or not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex == null or tex.get_height() <= 0:
		return null

	var sc: float = target_h / float(tex.get_height())
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.flip_h = flip_h
	if bottom_anchor:
		sp.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	else:
		sp.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height() * 0.5)
	sp.scale = Vector2(sc, sc)
	sp.position = pos
	sp.z_index = z_idx
	if parent != null:
		parent.add_child(sp)
	else:
		world.add_child(sp)
	return sp

func _spawn_fire_truck(parent: Node, pos: Vector2, target_w: float, z_idx: int = 2) -> Sprite2D:
	var path := _find_asset_path("truk_damkar_hd_kanan.png")
	if path == "":
		path = _find_asset_path("truck.png")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex == null or tex.get_width() <= 0:
		return null

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.region_enabled = false
	sp.centered = false
	sp.offset = Vector2(0.0, -float(tex.get_height()))
	var sc := target_w / float(tex.get_width())
	sp.scale = Vector2(sc, sc)
	sp.position = pos
	sp.z_index = z_idx
	parent.add_child(sp)
	return sp

func _build_curtains(win_pos: Vector2, win_size: Vector2, parent: Node) -> void:
	var c := Node2D.new()
	c.z_index = 2
	parent.add_child(c)

	var rod_y := win_pos.y - 10.0
	var rod_x := win_pos.x - 10.0
	var rod_w := win_size.x + 20.0

	# Batang gorden kayu gelap + ujung finial
	_rect_on(c, Vector2(rod_x, rod_y), Vector2(rod_w, 6.0), Color("3d261c"))
	_rect_on(c, Vector2(rod_x - 4.0, rod_y - 2.0), Vector2(6.0, 10.0), Color("c48a47"))
	_rect_on(c, Vector2(rod_x + rod_w - 2.0, rod_y - 2.0), Vector2(6.0, 10.0), Color("c48a47"))

	var drape_h := win_size.y + 18.0
	var panel_w := 44.0
	var fold_w := 8.0
	var cols := [Color("6b221e"), Color("8f322c"), Color("a83c35"), Color("8f322c"), Color("591b18"), Color("782823")]

	# Panel gorden kiri
	var left_x := win_pos.x - 4.0
	for i in range(int(panel_w / fold_w)):
		var fx := left_x + i * fold_w
		var fh := drape_h - (8.0 if i % 2 == 1 else 0.0)
		_rect_on(c, Vector2(fx, rod_y + 5.0), Vector2(fold_w, fh), cols[i % cols.size()])
		_rect_on(c, Vector2(fx + 1.0, rod_y + 5.0), Vector2(2.0, fh), Color("c4544c"))

	# Tali pengikat (tieback) kiri
	_rect_on(c, Vector2(left_x - 2.0, win_pos.y + 88.0), Vector2(panel_w + 4.0, 6.0), Color("c48a47"))

	# Panel gorden kanan
	var right_x := win_pos.x + win_size.x - panel_w + 4.0
	for i in range(int(panel_w / fold_w)):
		var fx := right_x + i * fold_w
		var fh := drape_h - (8.0 if i % 2 == 1 else 0.0)
		_rect_on(c, Vector2(fx, rod_y + 5.0), Vector2(fold_w, fh), cols[(i + 2) % cols.size()])
		_rect_on(c, Vector2(fx + 1.0, rod_y + 5.0), Vector2(2.0, fh), Color("c4544c"))

	# Tali pengikat (tieback) kanan
	_rect_on(c, Vector2(right_x - 2.0, win_pos.y + 88.0), Vector2(panel_w + 4.0, 6.0), Color("c48a47"))

func _rect_on(parent: Node, pos: Vector2, size: Vector2, col: Color) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = col
	parent.add_child(r)

func _build_interior_bg() -> void:
	interior_layer = Node2D.new()
	world.add_child(interior_layer)

	# Dinding ruang tamu & panel kayu bawah
	_rect(Vector2(0, 0), Vector2(960, GROUND), Color("b59a78"), interior_layer)
	_rect(Vector2(0, 315), Vector2(960, GROUND - 315), Color("9c805e"), interior_layer)
	_rect(Vector2(0, 310), Vector2(960, 7), Color("6a4a38"), interior_layer)

	# Plafon & bingkai dinding kiri-kanan ruangan
	_rect(Vector2(0, 0), Vector2(960, 44), Color("4a3328"), interior_layer)
	_rect(Vector2(0, 0), Vector2(26, 540), Color("4a3328"), interior_layer)
	_rect(Vector2(934, 0), Vector2(26, 540), Color("4a3328"), interior_layer)

	# Lantai kayu dalam rumah
	_rect(Vector2(0, GROUND - 6), Vector2(960, 80), Color("6a4a38"), interior_layer)
	_rect(Vector2(0, GROUND - 6), Vector2(960, 6), Color("876047"), interior_layer)

	# Jendela ruang tamu (langit malam di luar) + gorden
	var win_pos := Vector2(632, 122)
	var win_size := Vector2(168, 148)
	_rect(win_pos, win_size, Color("4a3328"), interior_layer)
	_rect(Vector2(640, 130), Vector2(152, 132), Color("14182e"), interior_layer)
	_rect(Vector2(665, 152), Vector2(4, 4), Color(1, 1, 0.85, 0.75), interior_layer)
	_rect(Vector2(755, 175), Vector2(4, 4), Color(1, 1, 0.85, 0.6), interior_layer)
	_rect(Vector2(713, 130), Vector2(6, 132), Color("4a3328"), interior_layer)
	_rect(Vector2(640, 193), Vector2(152, 6), Color("4a3328"), interior_layer)
	_build_curtains(win_pos, win_size, interior_layer)

	# Pintu dari part-Slice 306.png menempel sampai lantai di sisi kiri
	_place_slice(SLICE_DOOR, Vector2(96, GROUND - 155), 134.0, 1, true, false, interior_layer)

	# Rak buku dari Slice 113.png di dekat pintu
	_place_slice(SLICE_BOOKSHELF, Vector2(200, GROUND - 140), 112.0, 1, true, false, interior_layer)

	# Lukisan dari part-Slice 371.png & 373.png diperbesar sedikit di dinding
	_place_slice(SLICE_PAINTING, Vector2(360, 155), 76.0, 1, false, false, interior_layer)
	_place_slice(SLICE_PAINTING_ALT, Vector2(480, 155), 76.0, 1, false, false, interior_layer)

	# Sofa (part-Slice 49.png), piano (part-Slice 282.png), & meja (part-Slice 230.png)
	_place_slice(SLICE_SOFA, Vector2(480, GROUND - 100), 68.0, 1, true, false, interior_layer)
	_place_slice(SLICE_PIANO, Vector2(750, GROUND - 120), 82.0, 1, true, false, interior_layer)
	_place_slice(SLICE_TABLE, Vector2(480, GROUND - 30), 66.0, 1, true, false, interior_layer)

	# Properti tambahan (2 kursi untuk Slice 46.png)
	_place_slice(SLICE_EXTRA_46, Vector2(580, GROUND - 100), 68.0, 1, true, false, interior_layer)
	_place_slice(SLICE_EXTRA_46, Vector2(380, GROUND - 100), 68.0, 1, true, false, interior_layer)

func _build_intro_exterior_pov() -> void:
	exterior_bg = Node2D.new()
	exterior_bg.visible = false
	world.add_child(exterior_bg)

	# Langit malam & halaman depan rumah tetangga
	_rect(Vector2(0, 0), Vector2(960, 540), Color("14182e"), exterior_bg)
	_rect(Vector2(60, 40), Vector2(4, 4), Color(1, 1, 0.85, 0.75), exterior_bg)
	_rect(Vector2(180, 75), Vector2(4, 4), Color(1, 1, 0.85, 0.6), exterior_bg)
	_rect(Vector2(340, 50), Vector2(4, 4), Color(1, 1, 0.85, 0.8), exterior_bg)
	_rect(Vector2(0, GROUND - 6), Vector2(960, 120), Color("2a4a2a"), exterior_bg)
	_rect(Vector2(0, GROUND - 6), Vector2(960, 6), Color("3a6a3a"), exterior_bg)

	_spawn_trees_around_house(exterior_bg)

	if ResourceLoader.exists(HOUSE_SHEET):
		var ext_house := Sprite2D.new()
		ext_house.texture = load(HOUSE_SHEET)
		ext_house.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ext_house.region_enabled = true
		ext_house.centered = false
		ext_house.scale = Vector2(S, S)
		ext_house.position = Vector2(HX, GROUND - 96.0 * S)
		ext_house.z_index = 2
		var cw := ext_house.texture.get_width() / 6.0
		var ch := ext_house.texture.get_height() / 3.0
		ext_house.region_rect = Rect2(1 * cw, 0.0, cw, ch)
		exterior_bg.add_child(ext_house)

		for p in [Vector2(20, 56), Vector2(42, 52), Vector2(40, 82), Vector2(18, 88)]:
			var f := AnimatedSprite2D.new()
			f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			f.sprite_frames = _make_fire_frames()
			f.centered = false
			f.offset = Vector2(-32, -56)
			f.scale = Vector2(3.4 * 0.55, 3.4 * 0.55)
			f.position = ext_house.position + p * S
			f.z_index = 4
			exterior_bg.add_child(f)
			if f.sprite_frames.has_animation("burn"):
				f.play("burn")

	# Dua karakter tetangga awalnya tidak ada; muncul berjalan masuk saat POV luar aktif
	tetangga = _anim(NPC_SHEET, 40, [
		["idle", 2, 0, 2, 2.0],
		["panic", 2, 2, 2, 6.0],
		["walk", 2, 6, 4, 8.0]
	], Vector2(-40, GROUND - 6), 3.2, Vector2(-20, -39))
	tetangga.visible = false
	tetangga.flip_h = false
	tetangga.z_index = 3
	if tetangga.get_parent() != null:
		tetangga.reparent(exterior_bg)
	else:
		exterior_bg.add_child(tetangga)

	tetangga_2 = _anim(NPC_SHEET, 40, [
		["idle", 4, 0, 2, 2.0],
		["panic", 4, 2, 2, 6.0],
		["walk", 4, 6, 4, 8.0]
	], Vector2(-95, GROUND - 6), 3.2, Vector2(-20, -39))
	tetangga_2.visible = false
	tetangga_2.flip_h = false
	tetangga_2.z_index = 3
	if tetangga_2.get_parent() != null:
		tetangga_2.reparent(exterior_bg)
	else:
		exterior_bg.add_child(tetangga_2)

func _build_station_bg() -> void:
	station_bg = Node2D.new()
	station_bg.visible = false
	world.add_child(station_bg)

	# Dinding & lantai pos pemadam kebakaran
	_rect(Vector2(0, 0), Vector2(960, GROUND), Color("1e293b"), station_bg)
	_rect(Vector2(0, 310), Vector2(960, GROUND - 310), Color("334155"), station_bg)
	_rect(Vector2(0, 304), Vector2(960, 6), Color("dc2626"), station_bg)
	_rect(Vector2(0, GROUND - 6), Vector2(960, 80), Color("0f172a"), station_bg)

	# 1. Loker Perlengkapan Pemadam di sisi kiri (x: 24..120)
	_rect(Vector2(24, GROUND - 182), Vector2(96, 176), Color("7f1d1d"), station_bg)
	for i in range(2):
		var lx := 28.0 + i * 46.0
		_rect(Vector2(lx, GROUND - 178), Vector2(42, 168), Color("b91c1c"), station_bg)
		_rect(Vector2(lx + 4, GROUND - 174), Vector2(34, 66), Color("991b1b"), station_bg)
		# Helm kuning & kisi ventilasi loker
		_rect(Vector2(lx + 11, GROUND - 134), Vector2(20, 10), Color("facc15"), station_bg)
		_rect(Vector2(lx + 8, GROUND - 124), Vector2(26, 4), Color("eab308"), station_bg)
		for vy in range(3):
			_rect(Vector2(lx + 10, GROUND - 96 + vy * 7), Vector2(22, 3), Color("450a0a"), station_bg)
		_rect(Vector2(lx + 34, GROUND - 92), Vector2(3, 14), Color("cbd5e1"), station_bg)

	# 2. Rak 2 Tabung APAR di sebelah loker (x: 134..192)
	_rect(Vector2(134, GROUND - 56), Vector2(58, 50), Color("475569"), station_bg)
	_rect(Vector2(132, GROUND - 60), Vector2(62, 5), Color("94a3b8"), station_bg)
	for i in range(2):
		var ax := 142.0 + i * 24.0
		_rect(Vector2(ax, GROUND - 92), Vector2(14, 32), Color("ef4444"), station_bg)
		_rect(Vector2(ax + 2, GROUND - 96), Vector2(10, 4), Color("dc2626"), station_bg)
		_rect(Vector2(ax + 4, GROUND - 102), Vector2(6, 6), Color("0f172a"), station_bg)
		_rect(Vector2(ax - 3, GROUND - 98), Vector2(8, 3), Color("1e293b"), station_bg)

	# 3. Papan Monitor Laporan 113 & Jam Dinding
	_rect(Vector2(130, 115), Vector2(210, 115), Color("0f172a"), station_bg)
	_rect(Vector2(140, 125), Vector2(190, 95), Color("1e3a8a"), station_bg)
	_rect(Vector2(155, 145), Vector2(160, 14), Color("ef4444"), station_bg)
	_rect(Vector2(155, 170), Vector2(120, 10), Color("93c5fd"), station_bg)
	_rect(Vector2(155, 190), Vector2(140, 10), Color("93c5fd"), station_bg)

	# Jam dinding di tengah atas
	_rect(Vector2(452, 74), Vector2(36, 36), Color("0f172a"), station_bg)
	_rect(Vector2(456, 78), Vector2(28, 28), Color("f8fafc"), station_bg)
	_rect(Vector2(469, 83), Vector2(2, 10), Color("0f172a"), station_bg)
	_rect(Vector2(469, 91), Vector2(8, 2), Color("dc2626"), station_bg)

	# 4. Kursi & Meja Operator + Komputer, Telepon 113, & Radio Dispatch
	_rect(Vector2(194, GROUND - 64), Vector2(20, 34), Color("1e293b"), station_bg)
	_rect(Vector2(198, GROUND - 30), Vector2(12, 24), Color("0f172a"), station_bg)

	_rect(Vector2(210, GROUND - 78), Vector2(150, 72), Color("475569"), station_bg)
	_rect(Vector2(204, GROUND - 84), Vector2(162, 8), Color("94a3b8"), station_bg)

	# Monitor komputer di atas meja kiri
	_rect(Vector2(226, GROUND - 118), Vector2(46, 28), Color("0f172a"), station_bg)
	_rect(Vector2(230, GROUND - 114), Vector2(38, 20), Color("0284c7"), station_bg)
	_rect(Vector2(234, GROUND - 110), Vector2(22, 4), Color("fde047"), station_bg)
	_rect(Vector2(234, GROUND - 102), Vector2(30, 3), Color("bae6fd"), station_bg)
	_rect(Vector2(244, GROUND - 90), Vector2(10, 6), Color("334155"), station_bg)
	_rect(Vector2(232, GROUND - 87), Vector2(34, 3), Color("cbd5e1"), station_bg)

	# Telepon darurat 113 (merah) & radio dispatch di atas meja kanan
	_rect(Vector2(288, GROUND - 98), Vector2(26, 14), Color("dc2626"), station_bg)
	_rect(Vector2(286, GROUND - 103), Vector2(30, 5), Color("991b1b"), station_bg)
	_rect(Vector2(324, GROUND - 104), Vector2(24, 20), Color("1e293b"), station_bg)
	_rect(Vector2(328, GROUND - 100), Vector2(16, 6), Color("22c55e"), station_bg)
	_rect(Vector2(342, GROUND - 122), Vector2(2, 18), Color("94a3b8"), station_bg)

	# 5. Garasi Truk, Lampu Sirine Atas, & Kisi-kisi Rolling Door Terbuka
	_rect(Vector2(720, 96), Vector2(30, 18), Color("0f172a"), station_bg)
	_rect(Vector2(724, 100), Vector2(22, 12), Color("ef4444"), station_bg)
	_rect(Vector2(730, 102), Vector2(10, 6), Color("fef08a"), station_bg)

	_rect(Vector2(580, 120), Vector2(310, GROUND - 126), Color("0f172a"), station_bg)
	_rect(Vector2(592, 132), Vector2(286, GROUND - 138), Color("1e1b4b"), station_bg)

	# Panel pintu rolling door yang tergulung di bagian atas garasi
	for ry in range(5):
		var py := 134.0 + ry * 12.0
		_rect(Vector2(594, py), Vector2(282, 9), Color("475569"), station_bg)
		_rect(Vector2(594, py + 7), Vector2(282, 2), Color("64748b"), station_bg)

	# Truk pemadam standby di dalam garasi pos
	_spawn_fire_truck(station_bg, Vector2(603, GROUND - 6.0), 264.0, 2)

	# 6. Kotak Gulungan Selang Kebakaran (Hose Reel) di pilar kanan (x: 902)
	_rect(Vector2(902, 218), Vector2(40, 48), Color("991b1b"), station_bg)
	_rect(Vector2(906, 222), Vector2(32, 40), Color("dc2626"), station_bg)
	_rect(Vector2(912, 230), Vector2(20, 20), Color("eab308"), station_bg)
	_rect(Vector2(918, 236), Vector2(8, 8), Color("7f1d1d"), station_bg)

	# Pemadam NPC (Komandan/Operator 113) & Pemadam Player
	var ff_frames := _make_ff_frames()

	ff_npc = AnimatedSprite2D.new()
	ff_npc.sprite_frames = ff_frames
	ff_npc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ff_npc.centered = false
	ff_npc.offset = Vector2(-16, -31)
	ff_npc.scale = Vector2(3.2, 3.2)
	ff_npc.position = Vector2(390, GROUND - 6)
	ff_npc.flip_h = false
	ff_npc.modulate = Color("fde047")
	ff_npc.z_index = 3
	station_bg.add_child(ff_npc)
	if ff_npc.sprite_frames.has_animation("idle"):
		ff_npc.play("idle")

	ff_player = AnimatedSprite2D.new()
	ff_player.sprite_frames = ff_frames
	ff_player.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ff_player.centered = false
	ff_player.offset = Vector2(-16, -31)
	ff_player.scale = Vector2(3.2, 3.2)
	ff_player.position = Vector2(545, GROUND - 6)
	ff_player.flip_h = true
	ff_player.z_index = 3
	station_bg.add_child(ff_player)
	if ff_player.sprite_frames.has_animation("idle"):
		ff_player.play("idle")

func _build_newspaper(pos: Vector2) -> Node2D:
	var paper := Node2D.new()
	paper.position = pos
	paper.z_index = 5
	world.add_child(paper)

	var border := ColorRect.new()
	border.position = Vector2(-2, -2)
	border.size = Vector2(44, 34)
	border.color = Color("334155")
	paper.add_child(border)

	var sheet := ColorRect.new()
	sheet.size = Vector2(40, 30)
	sheet.color = Color("f1f5f9")
	paper.add_child(sheet)

	var crease := ColorRect.new()
	crease.position = Vector2(19, 0)
	crease.size = Vector2(2, 30)
	crease.color = Color("94a3b8")
	paper.add_child(crease)

	for r in [
		Rect2(4, 4, 12, 4), Rect2(4, 11, 12, 2), Rect2(4, 16, 12, 2), Rect2(4, 21, 10, 2),
		Rect2(24, 4, 12, 2), Rect2(24, 9, 12, 2), Rect2(24, 14, 12, 6), Rect2(24, 23, 12, 2)
	]:
		var ink := ColorRect.new()
		ink.position = r.position
		ink.size = r.size
		ink.color = Color("475569")
		paper.add_child(ink)

	return paper

func _drop_newspaper() -> void:
	if koran == null or not koran.visible:
		return
	var tw := koran.create_tween()
	tw.tween_property(koran, "position", koran.position + Vector2(-14, 76), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(koran, "rotation", -0.35, 0.45)
	tw.tween_interval(1.2)
	tw.tween_property(koran, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void: koran.visible = false)

func _build_exterior_bg() -> void:
	_rect(Vector2(0, 0), Vector2(960, 540), Color("14182e"))
	_rect(Vector2(0, GROUND - 6), Vector2(960, 120), Color("2a4a2a"))
	_rect(Vector2(0, GROUND - 6), Vector2(960, 6), Color("3a6a3a"))

	_spawn_trees_around_house(world)

	if ResourceLoader.exists(HOUSE_SHEET):
		house = Sprite2D.new()
		house.texture = load(HOUSE_SHEET)
		house.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		house.region_enabled = true
		house.centered = false
		house.scale = Vector2(S, S)
		house.position = Vector2(HX, GROUND - 96.0 * S)
		house.z_index = 2
		world.add_child(house)
		_stage(0)

func _build_speech_bubble() -> void:
	speech_bubble = Panel.new()
	speech_bubble.size = Vector2(42, 30)
	speech_bubble.visible = false
	speech_bubble.z_index = 20
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.16, 0.95)
	sb.border_color = Color("f5a623")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	speech_bubble.add_theme_stylebox_override("panel", sb)
	world.add_child(speech_bubble)

	speech_bubble_lbl = Label.new()
	speech_bubble_lbl.text = "..."
	speech_bubble_lbl.size = Vector2(42, 30)
	speech_bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech_bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech_bubble_lbl.add_theme_font_size_override("font_size", 16)
	speech_bubble_lbl.add_theme_color_override("font_color", Color("ffd166"))
	speech_bubble.add_child(speech_bubble_lbl)

func _rect(pos: Vector2, size: Vector2, col: Color, parent: Node = null) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = col
	if parent != null:
		parent.add_child(r)
	else:
		world.add_child(r)

func _stage(i: int) -> void:
	if house != null and house.texture != null:
		var cw := house.texture.get_width() / 6.0
		var ch := house.texture.get_height() / 3.0
		house.region_rect = Rect2(i * cw, 0.0, cw, ch)

func _anim(path: String, cw: int, defs: Array, pos: Vector2, sc: float, off: Vector2) -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.z_index = 2
	if ResourceLoader.exists(path):
		a.sprite_frames = Util.make_frames(path, cw, cw, defs)
	a.centered = false
	a.offset = off
	a.scale = Vector2(sc, sc)
	a.position = pos
	world.add_child(a)
	if a.sprite_frames != null and a.sprite_frames.has_animation(defs[0][0]):
		a.play(defs[0][0])
	return a

func _spawn_family_member(row: int, pos: Vector2, sc: float = 3.0, can_faint: bool = true) -> AnimatedSprite2D:
	var defs := [
		["idle", row, 0, 2, 2.0],
		["panic", row, 2, 2, 6.0],
		["faint", row, 4, 2, 2.0],
		["walk", row, 6, 4, 8.0]
	]
	var member := _anim(NPC_SHEET, 40, defs, pos, sc, Vector2(-20, -39))
	family_panic.append(member)
	if can_faint:
		family_faint.append(member)
	return member

func _move_actor(actor: AnimatedSprite2D, target_pos: Vector2, duration: float, walk_anim: String = "walk", end_anim: String = "idle", face_after: int = 0) -> void:
	if actor == null:
		return
	if _actor_tweens.has(actor):
		var old_tw: Tween = _actor_tweens[actor]
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()

	var dx := target_pos.x - actor.position.x
	if abs(dx) > 1.0:
		actor.flip_h = dx < 0.0
	if actor.sprite_frames != null and actor.sprite_frames.has_animation(walk_anim):
		actor.play(walk_anim)

	var tw := actor.create_tween()
	_actor_tweens[actor] = tw
	tw.tween_property(actor, "position", target_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if actor.sprite_frames != null and actor.sprite_frames.has_animation(end_anim):
			actor.play(end_anim)
		if face_after != 0:
			actor.flip_h = face_after < 0
	)

func _npc_portrait(row: int, col: int = 0) -> AtlasTexture:
	if npctex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = npctex
	at.region = Rect2(col * 40, row * 40, 40, 40)
	return at

func _ff_portrait() -> AtlasTexture:
	if fftex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = fftex
	var fw := fftex.get_width() / 4.0
	var fh := float(fftex.get_height())
	at.region = Rect2(0, 0, fw, fh)
	return at

func _add_fire(lx: float, ly: float, sc: float) -> void:
	var pos := house.position + Vector2(lx, ly) * S if house != null else Vector2(lx, ly)
	_add_fire_at(pos, sc)

func _add_fire_at(pos: Vector2, sc: float) -> void:
	var a := AnimatedSprite2D.new()
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.sprite_frames = _make_fire_frames()
	a.centered = false
	a.offset = Vector2(-32, -56)
	a.scale = Vector2(sc * 0.55, sc * 0.55)
	a.position = pos
	a.z_index = 4
	world.add_child(a)
	if a.sprite_frames.has_animation("burn"):
		a.play("burn")
		var fcount := a.sprite_frames.get_frame_count("burn")
		if fcount > 0:
			a.frame = randi() % fcount
	fires.append(a)

func _clear_fires(keep := 0) -> void:
	while fires.size() > keep:
		var f: AnimatedSprite2D = fires.pop_back()
		var tw := f.create_tween()
		tw.tween_property(f, "modulate:a", 0.0, 0.6)
		tw.tween_callback(f.queue_free)

func _smoke(pos: Vector2) -> void:
	if objtex == null:
		return
	var s := Sprite2D.new()
	s.texture = objtex
	s.region_enabled = true
	s.region_rect = Rect2((randi() % 4) * 32, 128, 32, 32)
	s.scale = Vector2(S, S)
	world.add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_callback(func() -> void:
		s.position = pos
		s.modulate.a = 0.55)
	tw.tween_property(s, "position:y", pos.y - 190.0, 3.2)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 3.2)

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	var panel := Panel.new()
	panel.position = Vector2(16, 434)
	panel.size = Vector2(928, 96)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.90)
	sb.border_color = Color("f5a623")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	ui.add_child(panel)

	var p_frame := Panel.new()
	p_frame.position = Vector2(12, 10)
	p_frame.size = Vector2(76, 76)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.12, 0.16, 0.24, 1.0)
	p_sb.border_color = Color("94a3b8")
	p_sb.set_border_width_all(2)
	p_sb.set_corner_radius_all(6)
	p_frame.add_theme_stylebox_override("panel", p_sb)
	panel.add_child(p_frame)

	portrait_rect = TextureRect.new()
	portrait_rect.position = Vector2(4, 4)
	portrait_rect.size = Vector2(68, 68)
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_frame.add_child(portrait_rect)

	speaker_label = Label.new()
	speaker_label.position = Vector2(102, 8)
	speaker_label.size = Vector2(800, 26)
	speaker_label.add_theme_font_size_override("font_size", 18)
	speaker_label.add_theme_color_override("font_color", Color("f5a623"))
	panel.add_child(speaker_label)

	label = Label.new()
	label.position = Vector2(102, 34)
	label.size = Vector2(810, 56)
	label.add_theme_font_size_override("font_size", 19)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	panel.add_child(label)

	var hint := Label.new()
	hint.text = "E / Spasi: lanjut dialog    Enter: lewati"
	hint.position = Vector2(660, 10)
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1, 1, 1, 0.75)
	ui.add_child(hint)

	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.85)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	ui.add_child(overlay)

	l_edu = Label.new()
	l_edu.set_anchors_preset(Control.PRESET_FULL_RECT)
	l_edu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_edu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_edu.autowrap_mode = TextServer.AUTOWRAP_WORD
	l_edu.add_theme_font_size_override("font_size", 22)
	overlay.add_child(l_edu)

func _talk(speaker: String, text: String, col: Color, portrait: Texture2D, target: Node2D = null, urgent: bool = false) -> void:
	speaker_label.text = speaker
	speaker_label.add_theme_color_override("font_color", col)
	portrait_rect.texture = portrait
	full_text = text
	visible_chars = 0.0
	label.text = ""
	active_speaker_node = target
	if target != null:
		speech_bubble.visible = true
		speech_bubble_lbl.text = "!" if urgent else "..."
	else:
		speech_bubble.visible = false

func _set_intro_exterior_pov(enabled: bool) -> void:
	if interior_layer != null:
		interior_layer.visible = not enabled
	if exterior_bg != null:
		exterior_bg.visible = enabled
	if station_bg != null:
		station_bg.visible = false
	for actor in [kakak, ibu, kid, kakek, ayah]:
		if actor != null:
			actor.visible = not enabled
	if koran != null:
		koran.visible = not enabled
	for f in fires:
		if f != null:
			f.visible = not enabled
	if tetangga != null:
		tetangga.visible = enabled
	if tetangga_2 != null:
		tetangga_2.visible = enabled

func _set_intro_station_pov(enabled: bool) -> void:
	if enabled:
		if interior_layer != null:
			interior_layer.visible = false
		if exterior_bg != null:
			exterior_bg.visible = false
		for actor in [kakak, ibu, kid, kakek, ayah]:
			if actor != null:
				actor.visible = false
		if koran != null:
			koran.visible = false
		for f in fires:
			if f != null:
				f.visible = false
		if tetangga != null:
			tetangga.visible = false
		if tetangga_2 != null:
			tetangga_2.visible = false
	if station_bg != null:
		station_bg.visible = enabled
	if phone != null:
		phone.visible = false
	if siren != null:
		siren.visible = enabled

func _at(time: float, fn: Callable) -> void:
	steps.append({"t": time, "fn": fn})

func _setup_intro() -> void:
	kakak = _spawn_family_member(1, Vector2(245, GROUND - 6), 3.0, false)
	kakak.flip_h = true

	ibu = _spawn_family_member(3, Vector2(395, GROUND - 6), 3.0, true)

	kid = _anim(NPC_SHEET, 40, [
		["play", 6, 10, 4, 6.0],
		["panic", 6, 2, 2, 6.0],
		["walk", 6, 6, 4, 9.0]
	], Vector2(515, GROUND - 6), 3.0, Vector2(-20, -39))

	kakek = _spawn_family_member(0, Vector2(500, GROUND - 100), 3.0, true)
	kakek.flip_h = true

	ayah = _spawn_family_member(5, Vector2(595, GROUND - 100), 3.0, true)
	ayah.flip_h = true
	koran = _build_newspaper(Vector2(560, GROUND - 145))

	if ResourceLoader.exists("res://assets/scene_ui.png"):
		siren = Sprite2D.new()
		siren.texture = load("res://assets/scene_ui.png")
		siren.region_enabled = true
		siren.region_rect = Rect2(0, 0, 32, 32)
		siren.scale = Vector2(3.2, 3.2)
		siren.position = Vector2(95, 110)
		siren.visible = false
		world.add_child(siren)

		phone = Sprite2D.new()
		phone.texture = load("res://assets/scene_ui.png")
		phone.region_enabled = true
		phone.region_rect = Rect2(0, 32, 32, 32)
		phone.scale = Vector2(3.2, 3.2)
		phone.position = Vector2(215, 110)
		phone.visible = false
		world.add_child(phone)

	_at(0.2, func() -> void:
		_move_actor(kid, Vector2(630, GROUND - 130), 5, "play", "play", 1)
		_talk("Adik", "\"Wah, korek api ini menyala terang sekali! Coba kudekatkan ke sini...\"", Color("ffd166"), _npc_portrait(6, 10), kid))

	_at(3.2, func() -> void:
		_move_actor(kakak, Vector2(465, GROUND - 6), 1.8, "walk", "idle", 1)
		_talk("Kakak", "\"Hei Adik! Jangan main korek api di dekat gorden, nanti bahaya!\"", Color("ff8fa3"), _npc_portrait(1, 0), kakak, true))

	_at(5.8, func() -> void:
		# Api awal menyambar gorden kanan jendela + bunyi api kecil dari autoload Audio
		Audio1.fire_start("small", -4.0)
		_add_fire_at(Vector2(650, 235), 3.2)
		_drop_newspaper()
		shake = 0.3
		_move_actor(kid, Vector2(510, GROUND - 6), 0.7, "walk", "panic", 1)
		_talk("Adik", "\"Aaaah!! Apinya menyambar gorden! Tolooong!!\"", Color("ffd166"), _npc_portrait(6, 2), kid, true))

	_at(8.5, func() -> void:
		for m in family_panic:
			if m != null and m.sprite_frames != null and m.sprite_frames.has_animation("panic"):
				m.play("panic")
		_move_actor(kakek, Vector2(675, GROUND - 6), 1.4, "walk", "panic", -1)
		_move_actor(ibu, Vector2(355, GROUND - 6), 1.0, "walk", "panic", 1)
		_move_actor(kakak, Vector2(435, GROUND - 6), 0.9, "walk", "panic", 1)
		# Api menyambar sofa & piano (tidak mengenai Ibu/Kakek)
		_add_fire_at(Vector2(480, GROUND - 125), 3.3)
		_add_fire_at(Vector2(750, GROUND - 155), 3.4)
		_smoke(Vector2(620, 210))
		_talk("Ibu", "\"Ya ampun, apinya cepat sekali membesar! Semuanya menjauh dari jendela!\"", Color("d8b4fe"), _npc_portrait(3, 2), ibu, true))

	_at(11.5, func() -> void:
		# Ayah berlari sambil agak naik ke atas ke arah depan pintu lalu menghadap ke pintu
		_move_actor(ayah, Vector2(118, GROUND - 100), 1.4, "walk", "panic", -1)
		_talk("Ayah", "\"Pintu depan macet dan asapnya mulai tebal! Kakek, lewat sini!\"", Color("7dd3fc"), _npc_portrait(5, 2), ayah, true))

	_at(14.5, func() -> void:
		for m in family_faint:
			if m != null and m.sprite_frames != null and m.sprite_frames.has_animation("faint"):
				m.play("faint")
		# Api merambat ke rak buku, lukisan, & kursi di belakang (jauh dari Ibu & Kakek)
		_add_fire_at(Vector2(200, GROUND - 195), 3.2)
		_add_fire_at(Vector2(480, 175), 3.0)
		_add_fire_at(Vector2(580, GROUND - 125), 3.1)
		_smoke(Vector2(740, 180))
		_smoke(Vector2(460, 175))
		shake = 0.4
		_talk("Kakek", "\"Uhuk... uhuk... asapnya sesak sekali... kepala Kakek pusing...\"", Color("86efac"), _npc_portrait(0, 4), kakek))

	_at(17.8, func() -> void:
		_move_actor(kakak, Vector2(265, GROUND - 6), 1.3, "walk", "panic", -1)
		_move_actor(kid, Vector2(465, GROUND - 6), 1.2, "walk", "panic", -1)
		_talk("Kakak", "\"Ayah! Ibu! Kakek! Bangun!! Tolong, ada kebakaran!!\"", Color("ff8fa3"), _npc_portrait(1, 2), kakak, true))

	_at(20.8, func() -> void:
		# Pindah POV ke luar rumah; hentikan suara api ruangan dan tampilkan 2 tetangga
		Audio1.stop_fire()
		_set_intro_exterior_pov(true)
		tetangga.position = Vector2(-40, GROUND - 6)
		tetangga_2.position = Vector2(-95, GROUND - 6)
		_move_actor(tetangga, Vector2(365, GROUND - 6), 1.3, "walk", "panic", 1)
		_move_actor(tetangga_2, Vector2(295, GROUND - 6), 1.3, "walk", "panic", 1)
		_talk("Tetangga 1", "\"Astaga! Lihat rumah sebelah, apinya sudah membesar dan asapnya mengepul!\"", Color("cbd5e1"), _npc_portrait(2, 2), tetangga, true))

	_at(22.6, func() -> void:
		_talk("Tetangga 2", "\"Iya, sepertinya ada keluarganya di dalam! Cepat hubungi pemadam kebakaran!\"", Color("fde68a"), _npc_portrait(4, 2), tetangga_2, true))

	_at(24.4, func() -> void:
		if phone != null:
			phone.visible = true
		_talk("Tetangga 1 (Telepon 113)", "\"Halo 113! Ada kebakaran hebat di rumah tetangga saya, ada keluarga terjebak di dalam!\"", Color("cbd5e1"), _npc_portrait(2, 2), tetangga, true))

	_at(26.6, func() -> void:
		# Pindah kamera ke Pos/Kantor Pemadam Kebakaran
		_set_intro_station_pov(true)
		_talk("Petugas Operator 113", "\"Siap, laporan diterima! Lokasi dicatat. Tim penyelamat segera bersiap!\"", Color("fde047"), _ff_portrait(), ff_npc, true))

	_at(29.2, func() -> void:
		_move_actor(ff_player, Vector2(465, GROUND - 6), 0.7, "run", "idle", -1)
		_talk("Pemadam (Kamu)", "\"Ada panggilan darurat di mana, Komandan? Asapnya sudah tebal?\"", Color("f5a623"), _ff_portrait(), ff_player))

	_at(32.0, func() -> void:
		_talk("Petugas Operator 113", "\"Perumahan warga dekat sini! Api berasal dari ruang tamu dan penghuni terjebak di dalam. Bawa APAR dan selamatkan semuanya!\"", Color("fde047"), _ff_portrait(), ff_npc, true))

	_at(35.2, func() -> void:
		_move_actor(ff_player, Vector2(690, GROUND - 6), 1.0, "run", "idle", 1)
		_talk("Pemadam (Kamu)", "\"Siap laksanakan! Saya langsung meluncur ke lokasi sekarang!\"", Color("f5a623"), _ff_portrait(), ff_player, true))

	_at(37.4, func() -> void: _go_level())

func _go_level() -> void:
	if done:
		return
	done = true
<<<<<<< HEAD:scripts/cutscene.gd
	Audio1.stop_fire()
	get_tree().change_scene_to_file("res://scenes/level_1.tscn")
=======
	get_tree().change_scene_to_file("res://scenes/level_1/level_1.tscn")
>>>>>>> c43a733287cf1bf1749766284a63eb484852c551:scripts/level_1/cutscene_level_1.gd

func _setup_end() -> void:
	_spawn_fire_truck(world, Vector2(18, GROUND - 6.0), 195.0, 2)

	kid = _anim(NPC_SHEET, 40, [["idle", 6, 0, 2, 2.0]], Vector2(245, GROUND), 3.0, Vector2(-20, -39))
	ibu = _anim(NPC_SHEET, 40, [["idle", 3, 0, 2, 2.0]], Vector2(293, GROUND), 3.0, Vector2(-20, -39))
	ayah = _anim(NPC_SHEET, 40, [["idle", 5, 0, 2, 2.0]], Vector2(341, GROUND), 3.0, Vector2(-20, -39))
	kakek = _anim(NPC_SHEET, 40, [["idle", 0, 0, 2, 2.0]], Vector2(389, GROUND), 3.0, Vector2(-20, -39))
	kakak = _anim(NPC_SHEET, 40, [["idle", 1, 0, 2, 2.0]], Vector2(437, GROUND), 3.0, Vector2(-20, -39))

	firefighter = AnimatedSprite2D.new()
	firefighter.sprite_frames = _make_ff_frames()
	firefighter.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	firefighter.centered = false
	firefighter.offset = Vector2(-16, -31)
	firefighter.scale = Vector2(3.0, 3.0)
	firefighter.position = Vector2(545, GROUND)
	world.add_child(firefighter)
	if firefighter.sprite_frames.has_animation("idle"):
		firefighter.play("idle")

	_stage(1)
	for p in [Vector2(20, 56), Vector2(42, 52), Vector2(40, 82), Vector2(18, 88), Vector2(30, 30), Vector2(46, 32)]:
		_add_fire(p.x, p.y, 3.6)

	_at(0.2, func() -> void:
		_move_actor(firefighter, Vector2(500, GROUND), 1.0, "run", "idle", -1)
		_talk("Petugas Pemadam", "\"Semuanya aman! Seluruh anggota keluarga berhasil dievakuasi keluar.\"", Color("f5a623"), _ff_portrait(), firefighter))

	_at(3.4, func() -> void:
		_stage(2)
		_smoke(house.position + Vector2(34, 28) * S)
		shake = 0.3
		_talk("Ibu", "\"Terima kasih banyak, Pak Pemadam! Untung kalian datang tepat waktu.\"", Color("d8b4fe"), _npc_portrait(3, 0), ibu))

	_at(6.6, func() -> void:
		_stage(3)
		shake = 0.5
		_talk("Adik", "\"Maafkan aku Ayah, Ibu... aku janji tidak akan pernah bermain korek api lagi.\"", Color("ffd166"), _npc_portrait(6, 0), kid))

	_at(9.6, func() -> void:
		_stage(4)
		_clear_fires(3)
		shake = 1.2
		_talk("Ayah", "\"Lihat, lantai atasnya mulai runtuh! Syukurlah kita semua sudah di luar.\"", Color("7dd3fc"), _npc_portrait(5, 0), ayah, true))

	_at(12.2, func() -> void:
		_stage(5)
		_clear_fires(0)
		shake = 1.0
		_add_fire(30, 90, 2.2)
		_add_fire(44, 92, 1.6)
		_smoke(house.position + Vector2(32, 70) * S)
		_talk("Kakek", "\"Harta benda bisa dicari lagi, yang terpenting nyawa kita semua selamat.\"", Color("86efac"), _npc_portrait(0, 0), kakek))

	_at(16.0, func() -> void: _edu())

func _edu() -> void:
	if overlay.visible:
		return
	done = true
	overlay.visible = true
	_show_result_stars()
	l_edu.text = "MISI SELESAI!\n\nIngat saat terjadi kebakaran:\n- Tetap tenang, merunduk, dan hindari asap\n- Keluar lewat jalan teraman, jangan kembali ke dalam\n- Segera telepon pemadam kebakaran: 113\n- Jangan bermain korek api dan lilin\n\n[E / Spasi / Enter] Pilih Misi     [R] Main lagi     [Esc] Menu"

func _show_result_stars() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://rescue_rush.cfg") != OK:
		return
	var n: int = int(cfg.get_value("level1", "last_stars", 0))
	var tm: float = float(cfg.get_value("level1", "last_time", 0.0))
	if n <= 0:
		return
	var full_p := "res://assets/level2/star_full.png"
	var empty_p := "res://assets/level2/star_empty.png"
	if ResourceLoader.exists(full_p) and ResourceLoader.exists(empty_p):
		for i in range(3):
			var st := TextureRect.new()
			st.texture = load(full_p if i < n else empty_p) as Texture2D
			st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			st.size = Vector2(64, 64)
			st.position = Vector2(480 - 100 + i * 70, 30)
			st.pivot_offset = Vector2(32, 32)
			st.scale = Vector2.ZERO
			overlay.add_child(st)
			var tw := st.create_tween()
			tw.tween_interval(0.3 * i + 0.2)
			tw.tween_property(st, "scale", Vector2(1.2, 1.2), 0.15)
			tw.tween_property(st, "scale", Vector2.ONE, 0.1)
	var tl := Label.new()
	tl.text = "Waktu: %d:%02d" % [int(tm / 60.0), int(tm) % 60]
	tl.position = Vector2(0, 98)
	tl.size = Vector2(960, 30)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 22)
	overlay.add_child(tl)

func _process(delta: float) -> void:
	t += delta
	while step_i < steps.size() and t >= float(steps[step_i]["t"]):
		(steps[step_i]["fn"] as Callable).call()
		step_i += 1

	if visible_chars < full_text.length():
		visible_chars = min(float(full_text.length()), visible_chars + 48.0 * delta)
		label.text = full_text.substr(0, int(visible_chars))

	if active_speaker_node != null and speech_bubble.visible:
		var head_offset := -132.0
		var bob := sin(t * 8.0) * 3.0
		speech_bubble.position = active_speaker_node.position + Vector2(-21, head_offset + bob)

	if shake > 0.0:
		shake = max(0.0, shake - delta)
		world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 10.0
	else:
		world.position = Vector2.ZERO

	if siren != null and siren.visible:
		siren.region_rect = Rect2((int(t * 6.0) % 4) * 32, 0, 32, 32)
	if phone != null and phone.visible:
		phone.region_rect = Rect2((int(t * 4.0) % 3) * 32, 32, 32, 32)

func _advance() -> void:
	# E / Spasi: selesaikan teks yang sedang diketik, atau langsung ke dialog berikutnya.
	if done:
		return
	if visible_chars < full_text.length():
		visible_chars = float(full_text.length())
		label.text = full_text
		return
	if step_i < steps.size():
		t = maxf(t, float(steps[step_i]["t"]))

func _unhandled_input(event: InputEvent) -> void:
	# Kontrol dialog (sama untuk semua level):
	#   E / Spasi = lanjut dialog,  Enter = lewati cutscene.
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	var is_next := k == KEY_E or k == KEY_SPACE
	var is_skip := k == KEY_ENTER or k == KEY_KP_ENTER
	if mode == "end" and overlay.visible:
		# Layar hasil: E / Spasi / Enter = pilih misi, R = main lagi.
		if is_next or is_skip:
			get_tree().change_scene_to_file("res://scenes/shared/level_select.tscn")
		elif k == KEY_R:
			get_tree().change_scene_to_file("res://scenes/level_1/cutscene_intro.tscn")
		elif k == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")
		return
<<<<<<< HEAD:scripts/cutscene.gd
	if mode == "intro" and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_go_level()
	elif mode == "end" and not overlay.visible and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_edu()
	elif mode == "end" and overlay.visible and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		get_tree().change_scene_to_file("res://scenes/level_select.tscn")
	elif mode == "end" and overlay.visible and event.keycode == KEY_R:
		get_tree().change_scene_to_file("res://scenes/cutscene_intro.tscn")
	elif event.keycode == KEY_ESCAPE:
		Audio1.stop_fire()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
=======
	if is_next:
		_advance()
	elif is_skip:
		if mode == "intro":
			_go_level()
		else:
			_edu()
	elif k == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")
>>>>>>> c43a733287cf1bf1749766284a63eb484852c551:scripts/level_1/cutscene_level_1.gd
