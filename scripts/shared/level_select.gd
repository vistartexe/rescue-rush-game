extends Control

const Util = preload("res://scripts/shared/util.gd")

var _time := 0.0
var _grid_offset := 0.0
var _fire_rect: TextureRect
var _fire_atlas: AtlasTexture
var _fire_frames := 1

func _make_style(bg_col: Color, border_col: Color, border_w: int = 3, shadow_col: Color = Color(0, 0, 0, 0), shadow_size: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(6)
	if shadow_size > 0:
		sb.shadow_color = shadow_col
		sb.shadow_size = shadow_size
	return sb

var _confirm: ColorRect

func _add_star_row(card: Control, section: String) -> void:
	# Tiga ikon bintang terbaik untuk satu tahap (diisi setelah misi selesai).
	var best := 0
	var cfg := ConfigFile.new()
	if cfg.load("user://rescue_rush.cfg") == OK:
		best = int(cfg.get_value(section, "stars", 0))
	var full_p := "res://assets/level2/star_full.png"
	var empty_p := "res://assets/level2/star_empty.png"
	if not (ResourceLoader.exists(full_p) and ResourceLoader.exists(empty_p)):
		return
	for i in range(3):
		var st := TextureRect.new()
		st.texture = load(full_p if i < best else empty_p) as Texture2D
		st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.position = Vector2(66 + i * 36, 176)
		st.size = Vector2(32, 32)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(st)

func _label(parent: Node, text: String, pos: Vector2, sz: Vector2, font_sz: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l

func _draw_lock_icon(parent: Control, center: Vector2) -> void:
	var shackle := Panel.new()
	shackle.position = center + Vector2(-14, -26)
	shackle.size = Vector2(28, 22)
	shackle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_sb := StyleBoxFlat.new()
	s_sb.bg_color = Color(0, 0, 0, 0)
	s_sb.border_color = Color("7b8494")
	s_sb.set_border_width_all(5)
	s_sb.corner_radius_top_left = 12
	s_sb.corner_radius_top_right = 12
	shackle.add_theme_stylebox_override("panel", s_sb)
	parent.add_child(shackle)

	var body := ColorRect.new()
	body.color = Color("7b8494")
	body.position = center + Vector2(-20, -8)
	body.size = Vector2(40, 30)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(body)

	var keyhole := ColorRect.new()
	keyhole.color = Color("191e29")
	keyhole.position = center + Vector2(-4, 2)
	keyhole.size = Vector2(8, 12)
	keyhole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(keyhole)

func _process(delta: float) -> void:
	_time += delta
	_grid_offset = fmod(_grid_offset + 18.0 * delta, 48.0)
	if _fire_atlas != null and _fire_frames > 0:
		var idx := int(_time * 12.0) % _fire_frames
		_fire_atlas.region = Rect2(idx * 64, 0, 64, 64)
	queue_redraw()

func _draw() -> void:
	# 1. Warna dasar background biru gelap taktis
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 540)), Color("0f1520"))

	# 2. Grid taktis bergerak perlahan
	var grid_col := Color(0.22, 0.34, 0.50, 0.14)
	for x in range(-48, 1008, 48):
		draw_line(Vector2(x + _grid_offset, 0), Vector2(x + _grid_offset, 540), grid_col, 1.0)
	for y in range(-48, 588, 48):
		draw_line(Vector2(0, y + _grid_offset), Vector2(960, y + _grid_offset), grid_col, 1.0)

	# 3. Gelombang Sonar / Radar Penyelamatan berdenyut
	var center := Vector2(480, 275)
	for i in range(3):
		var progress := fmod(_time * 0.35 + i * 0.33, 1.0)
		var radius := progress * 460.0
		var alpha := (1.0 - progress) * 0.25
		draw_arc(center, radius, 0, TAU, 64, Color(0.96, 0.65, 0.14, alpha), 2.0)

	# 4. Garis sapuan radar berputar pelan
	var angle := _time * 0.8
	var sweep_end := center + Vector2(cos(angle), sin(angle)) * 450.0
	draw_line(center, sweep_end, Color(0.96, 0.65, 0.14, 0.18), 2.0)

	# 5. Cahaya sirene halus berkedip di pojok atas
	var pulse := (sin(_time * 3.0) + 1.0) * 0.5
	draw_circle(Vector2(80, 45), 90.0, Color(0.9, 0.2, 0.2, 0.04 + pulse * 0.04))
	draw_circle(Vector2(880, 45), 90.0, Color(0.2, 0.5, 0.95, 0.04 + (1.0 - pulse) * 0.04))

func _ready() -> void:
	# Partikel cahaya melayang halus
	var dust := CPUParticles2D.new()
	dust.position = Vector2(480, 270)
	dust.amount = 30
	dust.lifetime = 5.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(480, 270)
	dust.direction = Vector2(0, -1)
	dust.spread = 180.0
	dust.gravity = Vector2(0, -5)
	dust.initial_velocity_min = 8.0
	dust.initial_velocity_max = 22.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 3.5
	dust.color = Color(0.96, 0.75, 0.3, 0.4)
	add_child(dust)

	# Judul & Karakter Penyelamat
	_label(self, "PILIH MISI", Vector2(0, 48), Vector2(960, 65), 50, Color("f5a623"))
	_label(self, "Pilih operasi penyelamatan yang ingin dijalankan", Vector2(0, 112), Vector2(960, 32), 19, Color("c8d0dc"))

	var idle_path := "res://assets/Firefighter/FiremanIdle.png"
	if ResourceLoader.exists(idle_path):
		var idle_tex := load(idle_path) as Texture2D
		var fw := idle_tex.get_width() / 4.0
		var fh := idle_tex.get_height()
		var sf := SpriteFrames.new()
		sf.add_animation("idle")
		sf.set_animation_loop("idle", true)
		sf.set_animation_speed("idle", 6.0)
		for i in range(4):
			var at := AtlasTexture.new()
			at.atlas = idle_tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame("idle", at)

		var icon_left := AnimatedSprite2D.new()
		icon_left.sprite_frames = sf
		icon_left.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_left.position = Vector2(305, 82)
		icon_left.scale = Vector2(2.0, 2.0)
		add_child(icon_left)
		icon_left.play("idle")

	# Kartu TAHAP 1 (Aktif)
	var btn_lvl1 := Button.new()
	btn_lvl1.position = Vector2(90, 175)
	btn_lvl1.size = Vector2(240, 210)
	var sb1_normal := _make_style(Color(0.11, 0.14, 0.20, 0.92), Color("f5a623"), 4, Color(0.96, 0.65, 0.14, 0.3), 14)
	var sb1_hover := _make_style(Color(0.15, 0.19, 0.26, 0.96), Color("ffd166"), 4, Color(1.0, 0.82, 0.4, 0.55), 18)
	btn_lvl1.add_theme_stylebox_override("normal", sb1_normal)
	btn_lvl1.add_theme_stylebox_override("hover", sb1_hover)
	btn_lvl1.add_theme_stylebox_override("focus", sb1_hover)
	btn_lvl1.add_theme_stylebox_override("pressed", sb1_normal)
	btn_lvl1.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/level_1/cutscene_intro.tscn")
	)
	add_child(btn_lvl1)

	# Potong rumah kuning ke-3 yang mulai terbakar (kolom 2, baris 0) dari rumah hancur.png
	if ResourceLoader.exists("res://assets/rumah hancur.png"):
		var full_tex := load("res://assets/rumah hancur.png") as Texture2D
		var atlas := AtlasTexture.new()
		atlas.atlas = full_tex
		var cell_w := full_tex.get_width() / 6.0
		var cell_h := full_tex.get_height() / 3.0
		atlas.region = Rect2(cell_w * 2, 0, cell_w, cell_h)

		var house_tex := TextureRect.new()
		house_tex.texture = atlas
		house_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		house_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		house_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		house_tex.position = Vector2(72, 16)
		house_tex.size = Vector2(96, 96)
		house_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_lvl1.add_child(house_tex)

	# Animasi api menyala di atas atap rumah memakai flame-fire-64.png (frame 64x64)
	if ResourceLoader.exists("res://assets/flame-fire-64.png"):
		var fire_tex := load("res://assets/flame-fire-64.png") as Texture2D
		_fire_frames = maxi(1, int(fire_tex.get_width() / 64))
		_fire_atlas = AtlasTexture.new()
		_fire_atlas.atlas = fire_tex
		_fire_atlas.region = Rect2(0, 0, 64, 64)

		_fire_rect = TextureRect.new()
		_fire_rect.texture = _fire_atlas
		_fire_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_fire_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fire_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_fire_rect.position = Vector2(178, 182)  # mengikuti posisi kartu Tahap 1
		_fire_rect.size = Vector2(64, 64)
		_fire_rect.z_index = 5
		_fire_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fire_rect)

	_label(btn_lvl1, "TAHAP 1", Vector2(0, 122), Vector2(240, 32), 24, Color.WHITE)
	_label(btn_lvl1, "Rumah Terbakar", Vector2(0, 154), Vector2(240, 28), 18, Color("f5a623"))
	_add_star_row(btn_lvl1, "level1")
	btn_lvl1.grab_focus()

	# Kartu TAHAP 2 (Gempa Bumi di Sekolah)
	var btn_lvl2 := Button.new()
	btn_lvl2.position = Vector2(360, 175)
	btn_lvl2.size = Vector2(240, 210)
	var sb2_normal := _make_style(Color(0.11, 0.14, 0.20, 0.92), Color("f5a623"), 4, Color(0.96, 0.65, 0.14, 0.3), 14)
	var sb2_hover := _make_style(Color(0.15, 0.19, 0.26, 0.96), Color("ffd166"), 4, Color(1.0, 0.82, 0.4, 0.55), 18)
	btn_lvl2.add_theme_stylebox_override("normal", sb2_normal)
	btn_lvl2.add_theme_stylebox_override("hover", sb2_hover)
	btn_lvl2.add_theme_stylebox_override("focus", sb2_hover)
	btn_lvl2.add_theme_stylebox_override("pressed", sb2_normal)
	btn_lvl2.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/level_2/cutscene_quake_1.tscn")
	)
	add_child(btn_lvl2)

	var school_path := "res://assets/level2/school_wall_ruined.png"
	if ResourceLoader.exists(school_path):
		var school_tex := TextureRect.new()
		school_tex.texture = load(school_path) as Texture2D
		school_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		school_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		school_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		school_tex.position = Vector2(72, 6)
		school_tex.size = Vector2(96, 96)
		school_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_lvl2.add_child(school_tex)

	_label(btn_lvl2, "TAHAP 2", Vector2(0, 106), Vector2(240, 30), 24, Color.WHITE)
	_label(btn_lvl2, "Gempa Bumi di Sekolah", Vector2(0, 136), Vector2(240, 26), 16, Color("f5a623"))

	_add_star_row(btn_lvl2, "level2")

	# Kartu TAHAP 3 (Bendungan Jebol dan Banjir)
	var btn_lvl3 := Button.new()
	btn_lvl3.position = Vector2(630, 175)
	btn_lvl3.size = Vector2(240, 210)
	btn_lvl3.add_theme_stylebox_override("normal", sb2_normal)
	btn_lvl3.add_theme_stylebox_override("hover", sb2_hover)
	btn_lvl3.add_theme_stylebox_override("focus", sb2_hover)
	btn_lvl3.add_theme_stylebox_override("pressed", sb2_normal)
	btn_lvl3.pressed.connect(func():
		# Buang sisa status dari permainan sebelumnya supaya alur selalu mulai
		# dari cutscene intro (intro -> misi -> edukasi -> laporan -> menu).
		for meta_name in ["level3_result", "level3_intro_done"]:
			if Engine.has_meta(meta_name):
				Engine.remove_meta(meta_name)
		get_tree().change_scene_to_file("res://scenes/level_3_flood/cutscene_level_3.tscn")
	)
	add_child(btn_lvl3)

	var flood_path := "res://assets/RESCUE_RUSH_assets/05_env_village_flood/sprites/rooftop_only_house_00.png"
	if ResourceLoader.exists(flood_path):
		var flood_tex := TextureRect.new()
		flood_tex.texture = load(flood_path) as Texture2D
		flood_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		flood_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flood_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flood_tex.position = Vector2(72, 6)
		flood_tex.size = Vector2(96, 96)
		flood_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_lvl3.add_child(flood_tex)

	_label(btn_lvl3, "TAHAP 3", Vector2(0, 106), Vector2(240, 30), 24, Color.WHITE)
	_label(btn_lvl3, "Banjir Bendungan Jebol", Vector2(0, 136), Vector2(240, 26), 16, Color("f5a623"))
	_add_star_row(btn_lvl3, "level3")

	# Tombol KEMBALI
	var btn_back := Button.new()
	btn_back.text = "KEMBALI"
	btn_back.position = Vector2(370, 430)
	btn_back.size = Vector2(220, 52)
	btn_back.add_theme_font_size_override("font_size", 22)
	btn_back.add_theme_color_override("font_color", Color.WHITE)
	var sb_back_n := _make_style(Color("2b3547"), Color("6c7a94"), 3)
	var sb_back_h := _make_style(Color("3a475e"), Color("9eb0cf"), 3)
	btn_back.add_theme_stylebox_override("normal", sb_back_n)
	btn_back.add_theme_stylebox_override("hover", sb_back_h)
	btn_back.add_theme_stylebox_override("focus", sb_back_h)
	btn_back.add_theme_stylebox_override("pressed", sb_back_n)
	btn_back.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")
	)
	add_child(btn_back)
	_build_reset_ui()

func _reset_stars() -> void:
	# Hapus bintang, waktu terbaik, dan catatan hasil semua tahap.
	var cfg := ConfigFile.new()
	if cfg.load("user://rescue_rush.cfg") == OK:
		for section in cfg.get_sections():
			cfg.erase_section(section)
		cfg.save("user://rescue_rush.cfg")
	get_tree().reload_current_scene()

func _build_reset_ui() -> void:
	var btn := Button.new()
	btn.text = "RESET BINTANG"
	btn.position = Vector2(730, 438)
	btn.size = Vector2(200, 44)
	btn.add_theme_font_size_override("font_size", 17)
	var n := _make_style(Color("5c2018"), Color("b85442"), 3)
	var h := _make_style(Color("7d2c21"), Color("e87a66"), 3)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_stylebox_override("pressed", n)
	add_child(btn)

	_confirm = ColorRect.new()
	_confirm.color = Color(0.03, 0.05, 0.08, 0.88)
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.visible = false
	add_child(_confirm)
	var panel := Panel.new()
	panel.position = Vector2(230, 170)
	panel.size = Vector2(500, 200)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.11, 0.16, 1.0), Color("f5a623"), 4, Color(0, 0, 0, 0.85), 24))
	_confirm.add_child(panel)
	_label(panel, "Reset semua bintang?", Vector2(0, 20), Vector2(500, 40), 28, Color("f5a623"))
	_label(panel, "Bintang dan waktu terbaik semua tahap akan dihapus.", Vector2(0, 66), Vector2(500, 30), 17, Color("c8d0dc"))
	var yes := Button.new()
	yes.text = "YA, RESET"
	yes.position = Vector2(60, 124)
	yes.size = Vector2(180, 46)
	yes.add_theme_font_size_override("font_size", 19)
	yes.add_theme_stylebox_override("normal", n)
	yes.add_theme_stylebox_override("hover", h)
	yes.add_theme_stylebox_override("focus", h)
	yes.pressed.connect(_reset_stars)
	panel.add_child(yes)
	var no := Button.new()
	no.text = "BATAL"
	no.position = Vector2(260, 124)
	no.size = Vector2(180, 46)
	no.add_theme_font_size_override("font_size", 19)
	var bn := _make_style(Color("2b3547"), Color("6c7a94"), 3)
	var bh := _make_style(Color("3a475e"), Color("9eb0cf"), 3)
	no.add_theme_stylebox_override("normal", bn)
	no.add_theme_stylebox_override("hover", bh)
	no.add_theme_stylebox_override("focus", bh)
	no.pressed.connect(func() -> void:
		_confirm.visible = false
		btn.grab_focus())
	panel.add_child(no)
	btn.pressed.connect(func() -> void:
		_confirm.visible = true
		no.grab_focus())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _confirm != null and _confirm.visible:
			_confirm.visible = false
			return
		get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")
