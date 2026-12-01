extends Control

var _time := 0.0
var _grid_offset := 0.0
var _credit_panel: Panel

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

func _process(delta: float) -> void:
	_time += delta
	_grid_offset = fmod(_grid_offset + 18.0 * delta, 48.0)
	queue_redraw()

func _draw() -> void:
	# 1. Background biru gelap taktis seragam dengan level_select
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 540)), Color("0f1520"))

	# 2. Grid peta taktis bergerak
	var grid_col := Color(0.22, 0.34, 0.50, 0.14)
	for x in range(-48, 1008, 48):
		draw_line(Vector2(x + _grid_offset, 0), Vector2(x + _grid_offset, 540), grid_col, 1.0)
	for y in range(-48, 588, 48):
		draw_line(Vector2(0, y + _grid_offset), Vector2(960, y + _grid_offset), grid_col, 1.0)

	# 3. Gelombang Sonar / Radar Penyelamatan
	var center := Vector2(480, 260)
	for i in range(3):
		var progress := fmod(_time * 0.35 + i * 0.33, 1.0)
		var radius := progress * 460.0
		var alpha := (1.0 - progress) * 0.22
		draw_arc(center, radius, 0, TAU, 64, Color(0.96, 0.65, 0.14, alpha), 2.0)

	# 4. Cahaya sirene darurat halus di pojok atas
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

	# Judul & Subjudul Umum Penyelamatan
	_label(self, "RESCUE RUSH", Vector2(0, 38), Vector2(960, 72), 62, Color("f5a623"))
	_label(self, "Operasi Penyelamatan Darurat — Selamatkan Semua Korban!", Vector2(0, 112), Vector2(960, 32), 20, Color("c8d0dc"))

	# Karakter Penyelamat di Tengah (pemadam idle 4 frame)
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
		var ff := AnimatedSprite2D.new()
		ff.sprite_frames = sf
		ff.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ff.scale = Vector2(5.0, 5.0)
		ff.position = Vector2(480, 215)
		add_child(ff)
		ff.play("idle")

	# 3 Tombol Utama: MULAI, CREDIT, EXIT
	var btn_start := Button.new()
	btn_start.text = "MULAI"
	btn_start.size = Vector2(240, 50)
	btn_start.position = Vector2(360, 295)
	btn_start.add_theme_font_size_override("font_size", 22)
	var sb_start_n := _make_style(Color(0.11, 0.14, 0.20, 0.94), Color("f5a623"), 3, Color(0.96, 0.65, 0.14, 0.3), 12)
	var sb_start_h := _make_style(Color(0.16, 0.21, 0.29, 0.98), Color("ffd166"), 3, Color(1.0, 0.82, 0.4, 0.55), 16)
	btn_start.add_theme_stylebox_override("normal", sb_start_n)
	btn_start.add_theme_stylebox_override("hover", sb_start_h)
	btn_start.add_theme_stylebox_override("focus", sb_start_h)
	btn_start.add_theme_stylebox_override("pressed", sb_start_n)
	btn_start.pressed.connect(_start)
	add_child(btn_start)
	btn_start.grab_focus()

	var btn_credit := Button.new()
	btn_credit.text = "CREDIT"
	btn_credit.size = Vector2(240, 48)
	btn_credit.position = Vector2(360, 360)
	btn_credit.add_theme_font_size_override("font_size", 20)
	var sb_sec_n := _make_style(Color("222b3a"), Color("6c7a94"), 3)
	var sb_sec_h := _make_style(Color("313e54"), Color("9eb0cf"), 3)
	btn_credit.add_theme_stylebox_override("normal", sb_sec_n)
	btn_credit.add_theme_stylebox_override("hover", sb_sec_h)
	btn_credit.add_theme_stylebox_override("focus", sb_sec_h)
	btn_credit.add_theme_stylebox_override("pressed", sb_sec_n)
	btn_credit.pressed.connect(func(): _credit_panel.visible = true)
	add_child(btn_credit)

	var btn_exit := Button.new()
	btn_exit.text = "EXIT"
	btn_exit.size = Vector2(240, 48)
	btn_exit.position = Vector2(360, 423)
	btn_exit.add_theme_font_size_override("font_size", 20)
	var sb_exit_n := _make_style(Color("5c2018"), Color("b85442"), 3)
	var sb_exit_h := _make_style(Color("7d2c21"), Color("e87a66"), 3)
	btn_exit.add_theme_stylebox_override("normal", sb_exit_n)
	btn_exit.add_theme_stylebox_override("hover", sb_exit_h)
	btn_exit.add_theme_stylebox_override("focus", sb_exit_h)
	btn_exit.add_theme_stylebox_override("pressed", sb_exit_n)
	btn_exit.pressed.connect(func(): get_tree().quit())
	add_child(btn_exit)

# Lapisan gelap layar penuh di belakang pop-up agar tombol menu tidak tembus
	var overlay := ColorRect.new()
	overlay.color = Color(0.03, 0.05, 0.08, 0.85)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)

	# Panel Pop-up CREDIT (Solid, rapi, dan proporsional)
	_credit_panel = Panel.new()
	_credit_panel.position = Vector2(220, 85)
	_credit_panel.size = Vector2(520, 370)
	_credit_panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.11, 0.16, 1.0), Color("f5a623"), 4, Color(0, 0, 0, 0.85), 24))
	overlay.add_child(_credit_panel)

	_label(_credit_panel, "CREDIT", Vector2(0, 22), Vector2(520, 42), 34, Color("f5a623"))
	_label(_credit_panel, "Rescue Rush", Vector2(0, 62), Vector2(520, 26), 18, Color("94a3b8"))

	# Garis pemisah tipis
	var sep := ColorRect.new()
	sep.color = Color(0.96, 0.65, 0.14, 0.35)
	sep.position = Vector2(60, 98)
	sep.size = Vector2(400, 2)
	_credit_panel.add_child(sep)

	_label(_credit_panel, "Dikembangkan oleh:", Vector2(0, 112), Vector2(520, 26), 17, Color("94a3b8"))
	_label(_credit_panel, "Rayhan Farras Yuhanda\nMuhammad Firza Al Rasikh\nVista Gema Angkasa", Vector2(20, 142), Vector2(480, 96), 20, Color.WHITE)
	_label(_credit_panel, "Dibuat dengan Godot Engine 4", Vector2(0, 246), Vector2(520, 24), 15, Color("64748b"))

	var btn_close_credit := Button.new()
	btn_close_credit.text = "TUTUP"
	btn_close_credit.position = Vector2(170, 292)
	btn_close_credit.size = Vector2(180, 46)
	btn_close_credit.add_theme_font_size_override("font_size", 19)
	btn_close_credit.add_theme_stylebox_override("normal", sb_sec_n)
	btn_close_credit.add_theme_stylebox_override("hover", sb_sec_h)
	btn_close_credit.add_theme_stylebox_override("focus", sb_sec_h)
	btn_close_credit.pressed.connect(func():
		overlay.visible = false
		btn_credit.grab_focus()
	)
	_credit_panel.add_child(btn_close_credit)

	# Hubungkan tombol CREDIT ke overlay (ganti koneksi lama btn_credit)
	for conn in btn_credit.pressed.get_connections():
		btn_credit.pressed.disconnect(conn["callable"])
	btn_credit.pressed.connect(func():
		overlay.visible = true
		btn_close_credit.grab_focus()
	)

	# Simpan referensi overlay di metadata agar bisa ditutup lewat tombol ESC
	set_meta("credit_overlay", overlay)

func _start() -> void:
	get_tree().change_scene_to_file("res://scenes/shared/level_select.tscn")

func _unhandled_input(event: InputEvent) -> void:
	var overlay := get_meta("credit_overlay") as ColorRect
	if event is InputEventKey and event.pressed and not event.echo:
		if overlay != null and overlay.visible and event.keycode == KEY_ESCAPE:
			overlay.visible = false
		elif (overlay == null or not overlay.visible) and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
			_start()
