extends Node2D
# Cutscene dengan pergerakan karakter, aktivitas membaca koran, dialog, dan balon bicara.

const Util = preload("res://scripts/util.gd")
@export var mode := "intro"
const GROUND := 470.0
const HX := 572.0        # posisi kiri rumah (untuk ending)
const S := 4.0           # skala rumah

var objtex: Texture2D
var npctex: Texture2D
var fftex: Texture2D
var world: Node2D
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
	objtex = load("res://assets/objects.png")
	npctex = load("res://assets/npc.png")
	fftex = load("res://assets/firefighter.png")
	world = Node2D.new()
	add_child(world)
	if mode == "intro":
		_build_interior_bg()
	else:
		_build_exterior_bg()
	_build_speech_bubble()
	_build_ui()
	if mode == "intro":
		_setup_intro()
	else:
		_setup_end()

func _build_interior_bg() -> void:
	# Dinding ruang tamu & panel kayu bawah
	_rect(Vector2(0, 0), Vector2(960, GROUND), Color("b59a78"))
	_rect(Vector2(0, 315), Vector2(960, GROUND - 315), Color("9c805e"))
	_rect(Vector2(0, 310), Vector2(960, 7), Color("6a4a38"))

	# Plafon & bingkai dinding kiri-kanan ruangan
	_rect(Vector2(0, 0), Vector2(960, 44), Color("4a3328"))
	_rect(Vector2(0, 0), Vector2(26, 540), Color("4a3328"))
	_rect(Vector2(934, 0), Vector2(26, 540), Color("4a3328"))

	# Lantai kayu dalam rumah
	_rect(Vector2(0, GROUND - 6), Vector2(960, 80), Color("6a4a38"))
	_rect(Vector2(0, GROUND - 6), Vector2(960, 6), Color("876047"))

	# Jendela ruang tamu (langit malam di luar)
	_rect(Vector2(632, 122), Vector2(168, 148), Color("4a3328"))
	_rect(Vector2(640, 130), Vector2(152, 132), Color("14182e"))
	_rect(Vector2(665, 152), Vector2(4, 4), Color(1, 1, 0.85, 0.75))
	_rect(Vector2(755, 175), Vector2(4, 4), Color(1, 1, 0.85, 0.6))
	_rect(Vector2(713, 130), Vector2(6, 132), Color("4a3328"))
	_rect(Vector2(640, 193), Vector2(152, 6), Color("4a3328"))

	# Dekorasi perabot dalam rumah (ditata agar ruang gerak karakter lega)
	_rect(Vector2(54, GROUND - 138), Vector2(106, 132), Color("4a3328"))
	_obj_sprite(0, 0, Vector2(107, GROUND - 6), 4.0) # pintu depan
	_obj_sprite(4, 2, Vector2(195, GROUND - 6), 4.0) # rak buku
	_obj_sprite(0, 3, Vector2(615, 282), 4.2)        # gorden kiri
	_obj_sprite(0, 3, Vector2(815, 282), 4.2)        # gorden kanan
	_obj_sprite(5, 2, Vector2(715, GROUND - 6), 4.0) # meja
	_obj_sprite(7, 3, Vector2(865, GROUND - 6), 4.0) # kursi baca Ayah

func _build_newspaper(pos: Vector2) -> Node2D:
	var paper := Node2D.new()
	paper.position = pos
	paper.z_index = 5
	world.add_child(paper)

	# Kertas koran lipat (warna putih kertas koran dengan garis lipatan)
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

	# Baris headline & kolom berita mini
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
	house = Sprite2D.new()
	house.texture = load("res://assets/house_kuning.png")
	house.region_enabled = true
	house.centered = false
	house.scale = Vector2(S, S)
	house.position = Vector2(HX, GROUND - 96.0 * S)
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

func _obj_sprite(col: int, row: int, pos: Vector2, sc: float = 4.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = objtex
	s.region_enabled = true
	s.region_rect = Rect2(col * 32, row * 32, 32, 32)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = Vector2(-16, -31)
	s.scale = Vector2(sc, sc)
	s.position = pos
	world.add_child(s)
	return s

func _rect(pos: Vector2, size: Vector2, col: Color) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = col
	world.add_child(r)

func _stage(i: int) -> void:
	if house != null:
		house.region_rect = Rect2(i * 64, 0, 64, 96)

func _anim(path: String, cw: int, defs: Array, pos: Vector2, sc: float, off: Vector2) -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Util.make_frames(path, cw, cw if cw != 40 else 40, defs)
	a.centered = false
	a.offset = off
	a.scale = Vector2(sc, sc)
	a.position = pos
	world.add_child(a)
	a.play(defs[0][0])
	return a

func _spawn_family_member(row: int, pos: Vector2, sc: float = 4.0, can_faint: bool = true) -> AnimatedSprite2D:
	var defs := [
		["idle", row, 0, 2, 2.0],
		["panic", row, 2, 2, 6.0],
		["faint", row, 4, 2, 2.0],
		["walk", row, 6, 4, 8.0]
	]
	var member := _anim("res://assets/npc.png", 40, defs, pos, sc, Vector2(-20, -39))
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
	if actor.sprite_frames.has_animation(walk_anim):
		actor.play(walk_anim)

	var tw := actor.create_tween()
	_actor_tweens[actor] = tw
	tw.tween_property(actor, "position", target_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if actor.sprite_frames.has_animation(end_anim):
			actor.play(end_anim)
		if face_after != 0:
			actor.flip_h = face_after < 0
	)

func _npc_portrait(row: int, col: int = 0) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = npctex
	at.region = Rect2(col * 40, row * 40, 40, 40)
	return at

func _ff_portrait() -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = fftex
	at.region = Rect2(0, 0, 32, 32)
	return at

func _add_fire(lx: float, ly: float, sc: float) -> void:
	var pos := house.position + Vector2(lx, ly) * S if house != null else Vector2(lx, ly)
	_add_fire_at(pos, sc)

func _add_fire_at(pos: Vector2, sc: float) -> void:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Util.make_frames("res://assets/fire.png", 32, 32, [["burn", 0, 0, 5, 8.0]])
	a.centered = false
	a.offset = Vector2(-16, -31)
	a.scale = Vector2(sc, sc)
	a.position = pos
	world.add_child(a)
	a.play("burn")
	a.frame = randi() % 5
	fires.append(a)

func _clear_fires(keep := 0) -> void:
	while fires.size() > keep:
		var f: AnimatedSprite2D = fires.pop_back()
		var tw := f.create_tween()
		tw.tween_property(f, "modulate:a", 0.0, 0.6)
		tw.tween_callback(f.queue_free)

func _smoke(pos: Vector2) -> void:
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
	hint.text = "Enter / Spasi: lewati"
	hint.position = Vector2(785, 10)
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

func _at(time: float, fn: Callable) -> void:
	steps.append({"t": time, "fn": fn})

func _setup_intro() -> void:
	# Jarak antar karakter dibuat lega & masing-masing punya aktivitas berbeda
	kakak = _spawn_family_member(1, Vector2(245, GROUND - 6), 4.0, false)
	kakak.flip_h = true # melihat buku di rak

	ibu = _spawn_family_member(3, Vector2(395, GROUND - 6), 4.0, true)

	kid = _anim("res://assets/npc.png", 40, [
		["play", 6, 10, 4, 6.0],
		["panic", 6, 2, 2, 6.0],
		["walk", 6, 6, 4, 9.0]
	], Vector2(515, GROUND - 6), 4.0, Vector2(-20, -39))

	kakek = _spawn_family_member(0, Vector2(745, GROUND - 6), 4.0, true)
	kakek.flip_h = true

	# Ayah bersantai di kursi kanan sambil membaca koran
	ayah = _spawn_family_member(5, Vector2(860, GROUND - 6), 4.0, true)
	ayah.flip_h = true
	koran = _build_newspaper(Vector2(802, GROUND - 102))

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

	# 1. Adik jalan mendekati gorden; Ayah santai membaca koran di kursi kanan
	_at(0.2, func() -> void:
		_move_actor(kid, Vector2(590, GROUND - 6), 2.5, "play", "play", 1)
		_talk("Adik", "\"Wah, korek api ini menyala terang sekali! Coba kudekatkan ke sini...\"", Color("ffd166"), _npc_portrait(6, 10), kid))

	# 2. Kakak berbalik & berjalan menghampiri Adik untuk menegurnya
	_at(3.2, func() -> void:
		_move_actor(kakak, Vector2(465, GROUND - 6), 1.8, "walk", "idle", 1)
		_talk("Kakak", "\"Hei Adik! Jangan main korek api di dekat gorden, nanti bahaya!\"", Color("ff8fa3"), _npc_portrait(1, 0), kakak, true))

	# 3. Gorden terbakar! Ayah kaget menjatuhkan korannya; Adik melompat mundur
	_at(5.8, func() -> void:
		_add_fire_at(Vector2(615, 255), 3.4)
		_drop_newspaper()
		shake = 0.3
		_move_actor(kid, Vector2(510, GROUND - 6), 0.7, "walk", "panic", 1)
		_talk("Adik", "\"Aaaah!! Apinya menyambar gorden! Tolooong!!\"", Color("ffd166"), _npc_portrait(6, 2), kid, true))

	# 4. Keluarga panik & bergerak menjauhi jendela yang terbakar
	_at(8.5, func() -> void:
		for m in family_panic:
			m.play("panic")
		_move_actor(kakek, Vector2(675, GROUND - 6), 1.4, "walk", "panic", -1)
		_move_actor(ibu, Vector2(355, GROUND - 6), 1.0, "walk", "panic", 1)
		_move_actor(kakak, Vector2(435, GROUND - 6), 0.9, "walk", "panic", 1)
		_add_fire_at(Vector2(630, GROUND - 6), 3.6)
		_add_fire_at(Vector2(735, GROUND - 42), 3.2)
		_smoke(Vector2(620, 210))
		_talk("Ibu", "\"Ya ampun, apinya cepat sekali membesar! Semuanya menjauh dari jendela!\"", Color("d8b4fe"), _npc_portrait(3, 2), ibu, true))

	# 5. Ayah berlari dari kursi kanan menuju pintu depan untuk membukanya
	_at(11.5, func() -> void:
		_move_actor(ayah, Vector2(155, GROUND - 6), 1.8, "walk", "panic", 1)
		_talk("Ayah", "\"Pintu depan macet dan asapnya mulai tebal! Kakek, lewat sini!\"", Color("7dd3fc"), _npc_portrait(5, 2), ayah, true))

	# 6. Orang tua pingsan karena menghirup asap tebal
	_at(14.5, func() -> void:
		for m in family_faint:
			m.play("faint")
		_add_fire_at(Vector2(825, GROUND - 6), 4.2)
		_add_fire_at(Vector2(380, GROUND - 6), 3.5)
		_smoke(Vector2(740, 180))
		_smoke(Vector2(460, 175))
		shake = 0.4
		_talk("Kakek", "\"Uhuk... uhuk... asapnya sesak sekali... kepala Kakek pusing...\"", Color("86efac"), _npc_portrait(0, 4), kakek))

	# 7. Kakak & Adik berlari panik menghampiri Ayah dan Ibu yang pingsan
	_at(17.8, func() -> void:
		_move_actor(kakak, Vector2(265, GROUND - 6), 1.3, "walk", "panic", -1)
		_move_actor(kid, Vector2(465, GROUND - 6), 1.2, "walk", "panic", -1)
		_talk("Kakak", "\"Ayah! Ibu! Kakek! Bangun!! Tolong, ada kebakaran!!\"", Color("ff8fa3"), _npc_portrait(1, 2), kakak, true))

	_at(20.8, func() -> void:
		phone.visible = true
		_talk("Tetangga (Telepon 113)", "\"Halo 113! Ada kebakaran hebat di rumah tetangga saya, ada keluarga terjebak di dalam!\"", Color("cbd5e1"), _npc_portrait(2, 2), null, true))

	_at(24.0, func() -> void:
		siren.visible = true
		_talk("Petugas Pemadam", "\"Laporan diterima! Unit Pemadam meluncur ke lokasi sekarang!\"", Color("f5a623"), _ff_portrait(), null, true))

	_at(27.0, func() -> void: _go_level())

func _go_level() -> void:
	if done:
		return
	done = true
	get_tree().change_scene_to_file("res://scenes/level_1.tscn")

func _setup_end() -> void:
	var truck := Sprite2D.new()
	truck.texture = load("res://assets/truck.png")
	truck.region_enabled = true
	truck.region_rect = Rect2(0, 0, 64, 32)
	truck.centered = false
	truck.scale = Vector2(3, 3)
	truck.position = Vector2(24, GROUND - 96.0)
	world.add_child(truck)

	kid = _anim("res://assets/npc.png", 40, [["idle", 6, 0, 2, 2.0]], Vector2(245, GROUND), 3.0, Vector2(-20, -39))
	ibu = _anim("res://assets/npc.png", 40, [["idle", 3, 0, 2, 2.0]], Vector2(293, GROUND), 3.0, Vector2(-20, -39))
	ayah = _anim("res://assets/npc.png", 40, [["idle", 5, 0, 2, 2.0]], Vector2(341, GROUND), 3.0, Vector2(-20, -39))
	kakek = _anim("res://assets/npc.png", 40, [["idle", 0, 0, 2, 2.0]], Vector2(389, GROUND), 3.0, Vector2(-20, -39))
	kakak = _anim("res://assets/npc.png", 40, [["idle", 1, 0, 2, 2.0]], Vector2(437, GROUND), 3.0, Vector2(-20, -39))
	firefighter = _anim("res://assets/firefighter.png", 32, [["idle", 0, 0, 8, 6.0], ["run", 1, 2, 6, 10.0]], Vector2(545, GROUND), 3.0, Vector2(-16, -31))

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
	done = true
	overlay.visible = true
	l_edu.text = "MISI SELESAI!\n\nIngat saat terjadi kebakaran:\n- Tetap tenang, merunduk, dan hindari asap\n- Keluar lewat jalan teraman, jangan kembali ke dalam\n- Segera telepon pemadam kebakaran: 113\n- Jangan bermain korek api dan lilin\n\n[R] Main lagi     [Esc] Menu"

func _process(delta: float) -> void:
	t += delta
	while step_i < steps.size() and t >= float(steps[step_i]["t"]):
		(steps[step_i]["fn"] as Callable).call()
		step_i += 1

	if visible_chars < full_text.length():
		visible_chars = min(float(full_text.length()), visible_chars + 48.0 * delta)
		label.text = full_text.substr(0, int(visible_chars))

	if active_speaker_node != null and speech_bubble.visible:
		var head_offset := -172.0 if mode == "intro" else -132.0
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

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if mode == "intro" and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_go_level()
	elif mode == "end" and not overlay.visible and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_edu()
	elif mode == "end" and overlay.visible and event.keycode == KEY_R:
		get_tree().change_scene_to_file("res://scenes/cutscene_intro.tscn")
	elif event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
