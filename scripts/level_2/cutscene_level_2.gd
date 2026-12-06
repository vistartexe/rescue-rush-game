extends Node2D
# Cutscene TAHAP 2 (gempa bumi).
#  mode "kelas": ruang kelas tiba-tiba diguncang gempa, seorang siswa lari keluar dan tertimpa runtuhan.
#  mode "sar"  : beberapa jam kemudian, tim SAR menerima panggilan dan berangkat ke sekolah.
#  mode "akhir": setelah misi, para korban berterima kasih dan tim SAR memberi tips saat gempa.
# E / Spasi = lanjut dialog (selesaikan ketikan / ke dialog berikutnya). Enter = lewati cutscene.

const Util = preload("res://scripts/shared/util.gd")
const Fx = preload("res://scripts/level_2/l2_fx.gd")
const Sfx = preload("res://scripts/shared/sfx.gd")
const L2 := "res://assets/level2/"
const NPC_SHEET := "res://assets/rescue_rush_npc_sheet.png"
const SAR_DIR := "res://assets/level2/sar/"
const FLOOR_Y := 470.0

@export var mode := "kelas"
@export var next_scene := "res://scenes/level_2/cutscene_quake_2.tscn"

var world: Node2D
var npctex: Texture2D
var steps: Array = []
var t := 0.0
var step_i := 0
var shake := 0.0
var done := false
var _tweens: Dictionary = {}

# UI
var speaker_label: Label
var label: Label
var portrait_rect: TextureRect
var full_text := ""
var visible_chars := 0.0
var fade_rect: ColorRect
var flash_rect: ColorRect
var caption: Label
var siren_l: ColorRect
var siren_r: ColorRect
var siren_on := false
var overlay: ColorRect
var l_edu: Label

# Adegan kelas
var teacher: AnimatedSprite2D
var students: Array = []
var homes: Dictionary = {}
var dito: AnimatedSprite2D
var lamps: Array = []
var beam: Sprite2D

# Adegan SAR
var radio: Sprite2D
var radio_ring := false
var sar_actors: Array = []
var quake_loop: AudioStreamPlayer
var siren_snd: AudioStreamPlayer
var static_snd: AudioStreamPlayer

func _ready() -> void:
	if ResourceLoader.exists(NPC_SHEET):
		npctex = load(NPC_SHEET)
	world = Node2D.new()
	add_child(world)
	_build_ui()
	if mode == "kelas":
		_build_kelas()
		_setup_kelas()
	elif mode == "akhir":
		_build_akhir()
		_setup_akhir()
	else:
		_build_sar()
		_setup_sar()

# ============================================================ helper
func _tex(name: String) -> Texture2D:
	var p := L2 + name
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

func _rect(pos: Vector2, size: Vector2, col: Color, z: int = 0) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = col
	r.z_index = z
	world.add_child(r)
	return r

func _img(name: String, pos: Vector2, sc: float, z: int = 1, bottom := true) -> Sprite2D:
	var tex := _tex(name)
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	if bottom:
		s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	else:
		s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height() * 0.5)
	s.scale = Vector2(sc, sc)
	s.position = pos
	s.z_index = z
	world.add_child(s)
	return s

func _npc(row: int, pos: Vector2, sc: float = 3.0, z: int = 2) -> AnimatedSprite2D:
	var defs := [["idle", row, 0, 2, 2.0], ["panic", row, 2, 2, 6.0], ["faint", row, 4, 2, 2.0], ["walk", row, 6, 4, 8.0]]
	var a := AnimatedSprite2D.new()
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(NPC_SHEET):
		a.sprite_frames = Util.make_frames(NPC_SHEET, 40, 40, defs)
	a.centered = false
	a.offset = Vector2(-20, -39)
	a.scale = Vector2(sc, sc)
	a.position = pos
	a.z_index = z
	world.add_child(a)
	if a.sprite_frames != null:
		a.play("idle")
	return a

func _portrait(row: int, col: int = 0) -> AtlasTexture:
	if npctex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = npctex
	at.region = Rect2(col * 40, row * 40, 40, 40)
	return at

func _sar_portrait(role: String) -> Texture2D:
	var p := SAR_DIR + role + "Idle.png"
	if not ResourceLoader.exists(p):
		return null
	var at := AtlasTexture.new()
	at.atlas = load(p)
	at.region = Rect2(2, 0, 28, 26)   # kepala + bahu
	return at

func _move(actor: AnimatedSprite2D, target: Vector2, dur: float, walk_anim := "walk", end_anim := "idle", face_after := 0) -> void:
	if actor == null:
		return
	if _tweens.has(actor):
		var old: Tween = _tweens[actor]
		if old != null and old.is_valid():
			old.kill()
	var dx := target.x - actor.position.x
	if absf(dx) > 1.0:
		actor.flip_h = dx < 0.0
	if actor.sprite_frames != null and actor.sprite_frames.has_animation(walk_anim):
		actor.play(walk_anim)
	var tw := actor.create_tween()
	_tweens[actor] = tw
	tw.tween_property(actor, "position", target, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if actor.sprite_frames != null and actor.sprite_frames.has_animation(end_anim):
			actor.play(end_anim)
		if face_after != 0:
			actor.flip_h = face_after < 0)

func _play_all(arr: Array, anim: String) -> void:
	for a in arr:
		if a != null and a.sprite_frames != null and a.sprite_frames.has_animation(anim):
			a.play(anim)

func _at(time: float, fn: Callable) -> void:
	steps.append({"t": time, "fn": fn})

func _fade(to_alpha: float, dur: float) -> void:
	var tw := fade_rect.create_tween()
	tw.tween_property(fade_rect, "color:a", to_alpha, dur)

func _flash() -> void:
	flash_rect.color.a = 0.85
	var tw := flash_rect.create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.5)

func _show_caption(text: String) -> void:
	caption.text = text
	caption.visible = true

# ============================================================ UI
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
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	panel.add_child(label)

	var hint := Label.new()
	hint.text = "E / Spasi: lanjut dialog    Enter: lewati"
	hint.position = Vector2(660, 10)
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1, 1, 1, 0.75)
	ui.add_child(hint)

	siren_l = ColorRect.new()
	siren_l.position = Vector2(0, 0)
	siren_l.size = Vector2(480, 430)
	siren_l.color = Color(0.9, 0.15, 0.15, 0.0)
	siren_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(siren_l)
	siren_r = ColorRect.new()
	siren_r.position = Vector2(480, 0)
	siren_r.size = Vector2(480, 430)
	siren_r.color = Color(0.15, 0.4, 0.95, 0.0)
	siren_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(siren_r)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash_rect)

	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade_rect)

	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.88)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	ui.add_child(overlay)
	l_edu = Label.new()
	l_edu.set_anchors_preset(Control.PRESET_FULL_RECT)
	l_edu.offset_left = 40
	l_edu.offset_right = -40
	l_edu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_edu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_edu.autowrap_mode = TextServer.AUTOWRAP_WORD
	l_edu.add_theme_font_size_override("font_size", 21)
	overlay.add_child(l_edu)

	caption = Label.new()
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD
	caption.add_theme_font_size_override("font_size", 28)
	caption.add_theme_color_override("font_color", Color("f5f1e6"))
	caption.visible = false
	ui.add_child(caption)

func _talk(speaker: String, text: String, col: Color, portrait: Texture2D) -> void:
	speaker_label.text = speaker
	speaker_label.add_theme_color_override("font_color", col)
	portrait_rect.texture = portrait
	full_text = text
	visible_chars = 0.0
	label.text = ""
	_fit_dialog()

func _fit_dialog() -> void:
	# Kecilkan huruf dialog jika kalimat edukasi panjang, agar tetap muat di kotak dan tidak terpotong.
	var font := label.get_theme_font("font")
	if font == null:
		return
	var fsz := 19
	while fsz > 13:
		var need := font.get_multiline_string_size(full_text, HORIZONTAL_ALIGNMENT_LEFT, label.size.x, fsz).y
		if need <= label.size.y:
			break
		fsz -= 1
	label.add_theme_font_size_override("font_size", fsz)

# ============================================================ CUTSCENE 1: KELAS
func _build_kelas() -> void:
	_rect(Vector2(0, 0), Vector2(960, 400), Color("dcc9a0"), -10)          # dinding
	_rect(Vector2(0, 290), Vector2(960, 110), Color("a7845c"), -9)         # lambris kayu
	_rect(Vector2(0, 286), Vector2(960, 6), Color("6a4a38"), -9)
	_rect(Vector2(0, 400), Vector2(960, 140), Color("b98a55"), -10)        # lantai
	for i in range(0, 960, 80):
		_rect(Vector2(i, 400), Vector2(2, 140), Color("8f6a3f"), -9)
	_rect(Vector2(0, 396), Vector2(960, 6), Color("5c3f2a"), -9)
	_img("bookshelf.png", Vector2(70, 410), 3.0, -8)
	_img("window.png", Vector2(210, 262), 3.0, -8)
	_img("window.png", Vector2(780, 262), 3.0, -8)
	_img("blackboard.png", Vector2(470, 262), 3.5, -8)
	_img("clock.png", Vector2(672, 120), 3.0, -8, false)
	_rect(Vector2(868, 232), Vector2(84, 168), Color("6a4a38"), -8)        # pintu keluar
	_rect(Vector2(876, 240), Vector2(68, 152), Color("8b5a2b"), -8)
	_rect(Vector2(884, 320), Vector2(6, 10), Color("e8c25a"), -7)
	for lx in [300.0, 640.0]:
		var lamp := _img("lamp.png", Vector2(lx, 0), 3.0, 5, false)
		if lamp != null:
			lamp.offset = Vector2(-12, 0)
			lamps.append(lamp)
	_img("teacher_desk.png", Vector2(160, 478), 3.0, 1)

func _setup_kelas() -> void:
	teacher = _npc(3, Vector2(340, FLOOR_Y), 3.0, 2)
	var defs := [[1, 440.0, "Rani"], [2, 540.0, "Sinta"], [6, 640.0, "Ayu"], [4, 760.0, "Dito"]]
	for d in defs:
		var row: int = d[0]
		var x: float = d[1]
		var st := _npc(row, Vector2(x, FLOOR_Y), 3.0, 2)
		students.append(st)
		homes[st] = st.position
		_img("desk.png", Vector2(x + 6, 482), 3.2, 3)
		if d[2] == "Dito":
			dito = st

	_at(0.3, func() -> void:
		_talk("Narasi", "SD Harapan Bangsa. Senin pagi, pukul 09.12. Pelajaran IPA sedang berlangsung...", Color("cbd5e1"), null))

	_at(3.4, func() -> void:
		_talk("Bu Sari (Guru)", "\"Anak-anak, perhatikan papan tulis. Hari ini kita belajar tentang lempeng bumi.\"", Color("d8b4fe"), _portrait(3, 0)))

	_at(7.2, func() -> void:
		_talk("Rani", "\"Bu, kenapa kadang tanah bisa bergetar?\"", Color("ff8fa3"), _portrait(1, 0)))

	_at(9.8, func() -> void:
		_talk("Bu Sari (Guru)", "\"Pertanyaan bagus, Rani. Itu terjadi karena lempeng-lempeng bumi sa...\"", Color("d8b4fe"), _portrait(3, 0)))

	_at(11.6, func() -> void:
		quake_loop = Sfx.loop(self, "rumble_loop", -8.0)
		Sfx.play(self, "quake_big", -4.0)
		shake = 0.9
		_start_lamps()
		_play_all(students, "panic")
		_talk("Sinta", "\"Bu...! Mejanya bergoyang! Ada apa ini?!\"", Color("ffd166"), _portrait(2, 2)))

	_at(14.0, func() -> void:
		Sfx.play(self, "crash", -2.0)
		shake = 3.2
		_start_lamps()
		_drop_chunk(250.0, 0)
		_drop_chunk(560.0, 1)
		_drop_chunk(700.0, 2)
		_play_all([teacher], "panic")
		_talk("Bu Sari (Guru)", "\"GEMPA BUMI! Tenang, anak-anak! Jangan panik! Berlindung di bawah meja dan lindungi kepalamu!\"", Color("d8b4fe"), _portrait(3, 2)))

	_at(15.2, func() -> void:
		for st in students:
			if st != dito:
				_duck(st))

	_at(18.0, func() -> void:
		Sfx.play(self, "@victim_help_cry_kid", -6.0)
		_talk("Dito", "\"Aku takut! Aku mau pulang! Aku mau keluar dari sini!!\"", Color("7dd3fc"), _portrait(4, 2))
		_stand(dito)
		_move(dito, Vector2(850, FLOOR_Y), 2.6, "walk", "walk", 1))

	_at(20.4, func() -> void:
		shake = 2.4
		_drop_chunk(420.0, 1)
		_talk("Bu Sari (Guru)", "\"Dito, jangan lari! Tetap di bawah meja! Bahaya!\"", Color("d8b4fe"), _portrait(3, 2)))

	_at(22.6, func() -> void:
		_drop_beam())

	_at(24.5, func() -> void:
		Sfx.stop(quake_loop, 2.0))

	_at(23.3, func() -> void:
		_talk("Bu Sari (Guru)", "\"DITOOO!!\"", Color("d8b4fe"), _portrait(3, 2)))

	_at(26.0, func() -> void:
		Sfx.play(self, "@victim_help_cry_kid", -5.0, 1.15)
		_talk("Rani", "\"Aaaah!! Dito tertimpa reruntuhan! Tolong...! Siapa saja, tolong!\"", Color("ff8fa3"), _portrait(1, 2)))

	_at(29.5, func() -> void:
		_fade(1.0, 1.2))

	_at(31.0, func() -> void:
		speaker_label.text = ""
		label.text = ""
		full_text = ""
		_show_caption("Gempa bumi berkekuatan M 6,4 mengguncang kota.\n\nBanyak siswa dan guru terjebak di dalam reruntuhan sekolah..."))

	_at(36.5, func() -> void: _go_next())

func _start_lamps() -> void:
	for l in lamps:
		if l == null:
			continue
		var tw: Tween = l.create_tween().set_loops(6)
		tw.tween_property(l, "rotation", 0.14, 0.22)
		tw.tween_property(l, "rotation", -0.14, 0.22)

func _duck(a: AnimatedSprite2D) -> void:
	if a == null:
		return
	var tw := a.create_tween()
	tw.tween_property(a, "scale:y", 2.3, 0.25)

func _stand(a: AnimatedSprite2D) -> void:
	if a == null:
		return
	var tw := a.create_tween()
	tw.tween_property(a, "scale:y", 3.0, 0.2)

func _drop_chunk(x: float, variant: int) -> void:
	var c := _img("ceiling_chunk_%d.png" % variant, Vector2(x, -40), 3.0, 6)
	if c == null:
		return
	var tw := c.create_tween()
	tw.tween_property(c, "position:y", FLOOR_Y + 8.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Sfx.play(self, "rock_hit", 0.0, randf_range(0.8, 1.0))
		Fx.puff(world, Vector2(x, FLOOR_Y - 10.0), 3.0, 7)
		shake = maxf(shake, 0.5))
	tw.tween_interval(1.2)
	tw.tween_property(c, "modulate:a", 0.0, 0.6)
	tw.tween_callback(c.queue_free)

func _drop_beam() -> void:
	beam = _img("beam_fallen.png", Vector2(850, -140), 3.0, 4)
	if beam == null:
		return
	var tw := beam.create_tween()
	tw.tween_property(beam, "position:y", FLOOR_Y + 12.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Sfx.play(self, "crash", 2.0)
		shake = 1.6
		_flash()
		for px in [790.0, 850.0, 910.0]:
			Fx.puff(world, Vector2(px, FLOOR_Y - 10.0), 3.4, 8)
		if dito != null:
			if _tweens.has(dito):
				var old: Tween = _tweens[dito]
				if old != null and old.is_valid():
					old.kill()
			dito.play("faint")
		_play_all(students, "panic")
		if dito != null:
			dito.play("faint"))

# ============================================================ CUTSCENE 2: TIM SAR
func _build_sar() -> void:
	_rect(Vector2(0, 0), Vector2(960, 380), Color("2b3547"), -10)         # dinding
	_rect(Vector2(0, 340), Vector2(960, 8), Color("1b2231"), -9)
	_rect(Vector2(0, 380), Vector2(960, 160), Color("424857"), -10)       # lantai
	_rect(Vector2(0, 376), Vector2(960, 6), Color("272d3b"), -9)
	# papan peta
	_rect(Vector2(120, 70), Vector2(320, 190), Color("5c4b36"), -8)
	_rect(Vector2(128, 78), Vector2(304, 174), Color("e6e2d4"), -8)
	for gx in range(0, 304, 38):
		_rect(Vector2(128 + gx, 78), Vector2(1, 174), Color("c9c4b0"), -7)
	for gy in range(0, 174, 29):
		_rect(Vector2(128, 78 + gy), Vector2(304, 1), Color("c9c4b0"), -7)
	_rect(Vector2(160, 150), Vector2(110, 12), Color("8d929b"), -7)       # jalan
	_rect(Vector2(260, 100), Vector2(12, 120), Color("8d929b"), -7)
	_rect(Vector2(300, 170), Vector2(40, 30), Color("7fb4d8"), -7)        # sungai/danau
	var pin := _rect(Vector2(344, 120), Vector2(16, 16), Color("e83a3a"), -6)
	var tw := pin.create_tween().set_loops()
	tw.tween_property(pin, "modulate:a", 0.25, 0.4)
	tw.tween_property(pin, "modulate:a", 1.0, 0.4)
	var tag := Label.new()
	tag.text = "SD Harapan Bangsa"
	tag.position = Vector2(300, 138)
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", Color("a31f1f"))
	tag.z_index = -5
	world.add_child(tag)
	var sign := Label.new()
	sign.text = "POS SIAGA SAR"
	sign.position = Vector2(560, 60)
	sign.size = Vector2(300, 40)
	sign.add_theme_font_size_override("font_size", 30)
	sign.add_theme_color_override("font_color", Color("f5a623"))
	sign.z_index = -5
	world.add_child(sign)
	_rect(Vector2(560, 104), Vector2(280, 4), Color("f5a623"), -5)
	# papan peralatan di dinding
	var tool_names := ["crowbar.png", "jack.png", "plank.png"]
	for i in range(tool_names.size()):
		_rect(Vector2(570 + i * 96, 130), Vector2(80, 70), Color("1d2433"), -8)
		_img(tool_names[i], Vector2(610 + i * 96, 188), 1.8, -7)
	# meja radio
	_rect(Vector2(390, 372), Vector2(180, 14), Color("8b5a2b"), 1)
	_rect(Vector2(398, 386), Vector2(10, 70), Color("6a4220"), 1)
	_rect(Vector2(552, 386), Vector2(10, 70), Color("6a4220"), 1)
	radio = _img("radio.png", Vector2(480, 372), 5.0, 2)
	if radio != null:
		radio.region_enabled = true
		radio.region_rect = Rect2(0, 0, 16, 24)
		radio.offset = Vector2(-8, -24)

func _sar_actor(role: String, pos: Vector2) -> AnimatedSprite2D:
	var ip := SAR_DIR + role + "Idle.png"
	var wp := SAR_DIR + role + "Walk.png"
	if not ResourceLoader.exists(ip) or not ResourceLoader.exists(wp):
		return null
	var sf := Util.make_frames(ip, 32, 32, [["idle", 0, 0, 4, 5.0]])
	var walk_tex := load(wp) as Texture2D
	sf.add_animation("walk")
	sf.set_animation_speed("walk", 10.0)
	sf.set_animation_loop("walk", true)
	for i in range(8):
		var at := AtlasTexture.new()
		at.atlas = walk_tex
		at.region = Rect2(i * 32, 0, 32, 32)
		sf.add_frame("walk", at)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = sf
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = Vector2(-16, -31)
	s.scale = Vector2(5, 5)
	s.position = pos
	s.z_index = 2
	s.play("idle")
	world.add_child(s)
	sar_actors.append(s)
	return s

func _run_to(s: AnimatedSprite2D, x: float, dur: float) -> void:
	if s == null:
		return
	s.flip_h = x < s.position.x
	s.play("walk")
	s.speed_scale = 1.4
	var tw := s.create_tween()
	tw.tween_property(s, "position:x", x, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		s.play("idle")
		s.speed_scale = 1.0)
	var steps_n := int(dur / 0.28)
	var st := s.create_tween().set_loops(steps_n)
	st.tween_interval(0.28)
	st.tween_callback(func() -> void: Sfx.play(self, "step", -12.0, randf_range(0.85, 1.15)))

func _setup_sar() -> void:
	var leader := _sar_actor("Leader", Vector2(250, FLOOR_Y))
	var medic := _sar_actor("Medic", Vector2(340, FLOOR_Y + 10))
	var res_m := _sar_actor("RescuerM", Vector2(640, FLOOR_Y))
	if res_m != null:
		res_m.flip_h = true
	var res_f := _sar_actor("RescuerF", Vector2(740, FLOOR_Y + 10))
	if res_f != null:
		res_f.flip_h = true   # tim SAR di kanan menghadap ke kiri (ke arah komandan)
	var p_leader := _sar_portrait("Leader")
	var p_medic := _sar_portrait("Medic")
	var p_res_m := _sar_portrait("RescuerM")
	var p_res_f := _sar_portrait("RescuerF")
	fade_rect.color.a = 1.0
	var radio_icon: Texture2D = null
	if _tex("radio.png") != null:
		var at := AtlasTexture.new()
		at.atlas = _tex("radio.png")
		at.region = Rect2(0, 0, 16, 24)
		radio_icon = at

	_at(0.1, func() -> void:
		_show_caption("Beberapa jam kemudian..."))

	_at(2.8, func() -> void:
		caption.visible = false
		_fade(0.0, 1.0)
		siren_on = true
		radio_ring = true
		Sfx.play(self, "radio_ring")
		static_snd = Sfx.loop(self, "radio_static", -14.0)
		siren_snd = Sfx.loop(self, "@alarm_siren_loop", -22.0)
		_talk("Radio", "\"Kriiing! Kriiing! ... Semua unit SAR, harap siaga! Panggilan darurat!\"", Color("7fd3ff"), radio_icon))

	_at(6.2, func() -> void:
		radio_ring = true
		Sfx.play(self, "radio_ring")
		_talk("Pusat Komando (Radio)", "\"Gempa bumi M 6,4 baru saja terjadi. SD Harapan Bangsa runtuh sebagian. Banyak siswa dan guru terjebak di dalam reruntuhan!\"", Color("7fd3ff"), radio_icon))

	_at(11.2, func() -> void:
		radio_ring = false
		Sfx.stop(static_snd, 0.5)
		_talk("Komandan Tim SAR", "\"Diterima, Pusat! Tim, kita berangkat sekarang! Bawa linggis, dongkrak hidrolik, dan papan penyeberangan!\"", Color("f5a623"), p_leader))

	_at(15.0, func() -> void:
		_talk("Penyelamat", "\"Siap, Komandan! Kami akan mencari dan mengevakuasi semua korban!\"", Color("86efac"), p_res_m))

	_at(18.2, func() -> void:
		_talk("Tim Medis", "\"Hati-hati, gempa susulan bisa terjadi kapan saja. Utamakan keselamatan diri kalian!\"", Color("fda4af"), p_medic))

	_at(21.6, func() -> void:
		_talk("Komandan Tim SAR", "\"Waktu sangat berharga. Semakin cepat korban dievakuasi, semakin besar peluang mereka selamat. Bergerak!\"", Color("f5a623"), p_leader))

	_at(25.2, func() -> void:
		Sfx.stop(siren_snd, 2.0)
		shake = 0.15
		_run_to(leader, 1100.0, 2.8)
		_run_to(res_m, 1180.0, 3.0)
		_run_to(medic, 1060.0, 3.2)
		_run_to(res_f, 1240.0, 3.2))

	_at(27.2, func() -> void:
		_fade(1.0, 1.5))

	_at(29.0, func() -> void:
		siren_on = false
		siren_l.color.a = 0.0
		siren_r.color.a = 0.0
		_show_caption("MISI 2: GEMPA BUMI\nSelamatkan semua korban secepat mungkin!"))

	_at(32.5, func() -> void: _go_next())

# ============================================================ CUTSCENE 3: PENUTUP
func _build_akhir() -> void:
	_rect(Vector2(0, 0), Vector2(960, 400), Color("a9c3d6"), -12)
	_rect(Vector2(0, 0), Vector2(960, 400), Color(0.78, 0.68, 0.5, 0.22), -11)
	_rect(Vector2(0, 400), Vector2(960, 140), Color("7b8088"), -12)
	_rect(Vector2(0, 396), Vector2(960, 8), Color("5d6169"), -11)
	for i in range(7):
		var nm := "school_wall_ruined.png" if i % 2 == 1 else "school_wall.png"
		var b := _img(nm, Vector2(60 + i * 140, 402), 2.4, -9)
		if b != null:
			b.modulate = Color(0.8, 0.82, 0.92)
	_img("tent.png", Vector2(800, 420), 3.0, -5)
	_img("flag.png", Vector2(930, 420), 3.0, -5)
	_img("stretcher.png", Vector2(560, 482), 3.2, 1)
	_img("sign_evac.png", Vector2(60, 440), 2.4, -4)

func _hop(a: Node2D) -> void:
	if a == null:
		return
	Sfx.play(self, "freed", -8.0)
	var y0 := a.position.y
	var tw := a.create_tween().set_loops(2)
	tw.tween_property(a, "position:y", y0 - 14.0, 0.14)
	tw.tween_property(a, "position:y", y0, 0.14)

func _setup_akhir() -> void:
	fade_rect.color.a = 1.0
	var leader := _sar_actor("Leader", Vector2(170, FLOOR_Y))
	var medic := _sar_actor("Medic", Vector2(270, FLOOR_Y + 10))
	var res_m := _sar_actor("RescuerM", Vector2(370, FLOOR_Y))
	var res_f := _sar_actor("RescuerF", Vector2(460, FLOOR_Y + 10))
	var guru := _npc(3, Vector2(640, FLOOR_Y), 3.0, 2)
	var rani := _npc(1, Vector2(720, FLOOR_Y + 6), 3.0, 2)
	var sinta := _npc(2, Vector2(795, FLOOR_Y), 3.0, 2)
	var ayu := _npc(6, Vector2(870, FLOOR_Y + 6), 3.0, 2)
	var dito := _npc(4, Vector2(560, FLOOR_Y - 8), 3.0, 2)
	var p_leader := _sar_portrait("Leader")
	var p_medic := _sar_portrait("Medic")
	var p_res_m := _sar_portrait("RescuerM")
	var gold := Color("f5a623")

	var lines: Array = [
		[1.2, "Narasi", "Berkat kerja keras tim SAR, semua korban gempa di sekolah berhasil dievakuasi dengan selamat.", Color("cbd5e1"), null],
		[4.6, "Bu Sari (Guru)", "\"Terima kasih banyak, Tim SAR! Kalian sudah menyelamatkan anak-anak dan saya.\"", Color("d8b4fe"), _portrait(3, 0)],
		[8.2, "Dito", "\"Terima kasih, Kak! Tadi aku lari keluar karena takut... ternyata itu justru berbahaya sekali.\"", Color("7dd3fc"), _portrait(4, 0)],
		[12.0, "Rani", "\"Terima kasih sudah tidak menyerah mencari kami!\"", Color("ff8fa3"), _portrait(1, 0)],
		[15.2, "Komandan Tim SAR", "\"Sama-sama. Itu sudah tugas kami. Yang terpenting, kalian semua selamat.\"", gold, p_leader],
		[19.0, "Komandan Tim SAR", "\"Dito, ingat ya: saat gempa, jangan berlari keluar ketika tanah masih berguncang. Reruntuhan bisa jatuh kapan saja.\"", gold, p_leader],
		[23.5, "Komandan Tim SAR", "\"Lakukan DROP, COVER, HOLD ON: merunduk, berlindung di bawah meja yang kokoh, dan berpegangan sampai guncangan berhenti.\"", gold, p_leader],
		[28.2, "Bu Sari (Guru)", "\"Kalau tidak ada meja, lindungi kepala dan leher dengan tangan, dan menjauh dari kaca, lemari, dan jendela.\"", Color("d8b4fe"), _portrait(3, 0)],
		[32.5, "Tim Medis", "\"Setelah guncangan reda, keluar dengan tertib lewat jalur evakuasi dan berkumpul di lapangan terbuka. Jangan pakai lift!\"", Color("fda4af"), p_medic],
		[37.0, "Penyelamat", "\"Kalau sedang di luar ruangan, jauhi gedung, tiang listrik, dan pohon. Tetap waspada gempa susulan!\"", Color("86efac"), p_res_m],
		[41.2, "Komandan Tim SAR", "\"Siapkan tas siaga bencana dan hafalkan nomor darurat, misalnya Basarnas 115. Persiapan kecil bisa menyelamatkan nyawa.\"", gold, p_leader],
		[46.0, "Rani", "\"Siap! Kami akan mengingat semuanya dan mengajari teman-teman juga!\"", Color("ff8fa3"), _portrait(1, 0)],
	]
	_at(0.1, func() -> void:
		_fade(0.0, 1.2)
		Sfx.play(self, "@win_jingle", -6.0)
		Sfx.loop(self, "wind_loop", -26.0))
	for ln in lines:
		var tt: float = ln[0]
		var sp: String = ln[1]
		var tx: String = ln[2]
		var col: Color = ln[3]
		var pt: Texture2D = ln[4]
		_at(tt, func() -> void: _talk(sp, tx, col, pt))
	_at(8.4, func() -> void: _hop(dito))
	_at(12.2, func() -> void:
		_hop(rani)
		_hop(ayu))
	_at(46.2, func() -> void: _hop(rani))
	_at(50.5, func() -> void: _show_edu())

func _show_edu() -> void:
	# Setelah cutscene penutup: layar tips keselamatan gempa (beberapa halaman).
	if done:
		return
	done = true
	get_tree().change_scene_to_file("res://scenes/level_2/tips_gempa.tscn")

# ============================================================ alur
func _go_next() -> void:
	if done:
		return
	done = true
	get_tree().change_scene_to_file(next_scene)

func _process(delta: float) -> void:
	t += delta
	while step_i < steps.size() and t >= float(steps[step_i]["t"]):
		(steps[step_i]["fn"] as Callable).call()
		step_i += 1

	if visible_chars < full_text.length():
		var before := int(visible_chars)
		visible_chars = minf(float(full_text.length()), visible_chars + 48.0 * delta)
		label.text = full_text.substr(0, int(visible_chars))
		if int(visible_chars) / 3 != before / 3 and speaker_label.text != "Narasi":
			Sfx.play(self, "blip", -14.0, randf_range(0.9, 1.15))

	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * minf(shake, 1.5) * 8.0
	else:
		world.position = Vector2.ZERO

	if siren_on:
		var p := (sin(t * 6.0) + 1.0) * 0.5
		siren_l.color.a = 0.05 + p * 0.12
		siren_r.color.a = 0.05 + (1.0 - p) * 0.12
	if radio != null and radio.region_enabled:
		var f := int(t * 6.0) % 2 if radio_ring else 0
		radio.region_rect = Rect2(f * 16, 0, 16, 24)
		if radio_ring:
			radio.rotation = sin(t * 40.0) * 0.06
		else:
			radio.rotation = 0.0

func _advance() -> void:
	# E / Spasi: selesaikan teks yang sedang diketik, atau langsung ke dialog berikutnya.
	if done:
		return
	Sfx.play(self, "select", -8.0)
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
	var edu_open := overlay != null and overlay.visible
	if edu_open:
		# Layar edukasi akhir: E / Spasi / Enter = lanjut, R = main lagi.
		if is_next or is_skip:
			_go_next()
		elif k == KEY_R:
			get_tree().change_scene_to_file("res://scenes/level_2/level_2.tscn")
		elif k == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/shared/level_select.tscn")
		return
	if is_next:
		_advance()
	elif is_skip:
		if mode == "akhir":
			_show_edu()
		else:
			_go_next()
	elif k == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/shared/level_select.tscn")
