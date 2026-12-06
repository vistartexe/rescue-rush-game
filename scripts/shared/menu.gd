
extends Control

const Sfx = preload("res://scripts/shared/sfx.gd")

var _time := 0.0
var _grid_offset := 0.0

var _credit_panel: Panel
var _credit_overlay: ColorRect
var _btn_credit: Button
var _btn_close_credit: Button


# ============================================================
# STYLE HELPER
# ============================================================

func _make_style(
	bg_col: Color,
	border_col: Color,
	border_w: int = 3,
	shadow_col: Color = Color(0, 0, 0, 0),
	shadow_size: int = 0
) -> StyleBoxFlat:

	var sb := StyleBoxFlat.new()

	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(6)

	if shadow_size > 0:
		sb.shadow_color = shadow_col
		sb.shadow_size = shadow_size

	return sb


# ============================================================
# LABEL HELPER
# ============================================================

func _label(
	parent: Node,
	text: String,
	pos: Vector2,
	sz: Vector2,
	font_sz: int,
	col: Color = Color.WHITE
) -> Label:

	var l := Label.new()

	l.text = text
	l.position = pos
	l.size = sz

	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)

	l.add_theme_color_override(
		"font_shadow_color",
		Color(0, 0, 0, 0.85)
	)

	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)

	parent.add_child(l)

	return l


# ============================================================
# BACKGROUND
# ============================================================

func _create_background() -> void:

	var bg := TextureRect.new()

	bg.name = "Background"

	var bg_path := "res://assets/ui/menu_bg.png"

	if ResourceLoader.exists(bg_path):

		bg.texture = load(bg_path) as Texture2D

		if bg.texture == null:
			push_error("Background texture could not be loaded.")

	else:

		push_error("Background image not found: " + bg_path)

	# Fill the entire screen
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE

	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(bg)

	# Ensure background is behind every other element
	move_child(bg, 0)


# ============================================================
# PARTICLES
# ============================================================

func _create_particles() -> void:

	var dust := CPUParticles2D.new()

	dust.name = "BackgroundParticles"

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

	dust.emitting = true


# ============================================================
# LOGO
# ============================================================

func _create_logo() -> void:

	var logo_path := "res://assets/ui/logo.png"

	if ResourceLoader.exists(logo_path):

		var logo := TextureRect.new()

		logo.name = "Logo"

		logo.texture = load(logo_path) as Texture2D

		if logo.texture == null:
			push_error("Logo texture could not be loaded.")
			return

		logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

		logo.expand_mode = TextureRect.EXPAND_KEEP_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP

		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE

		logo.position = Vector2(
			480.0 - logo.texture.get_width() * 0.5,
			8.0
		)

		add_child(logo)

		# Floating animation
		var tw := logo.create_tween().set_loops()

		tw.tween_property(
			logo,
			"position:y",
			13.0,
			1.6
		).set_trans(Tween.TRANS_SINE)

		tw.tween_property(
			logo,
			"position:y",
			8.0,
			1.6
		).set_trans(Tween.TRANS_SINE)

	else:

		_label(
			self,
			"RESCUE RUSH",
			Vector2(0, 38),
			Vector2(960, 72),
			62,
			Color("f5a623")
		)


# ============================================================
# BUTTON STYLE
# ============================================================

func _create_buttons() -> void:

	var sb_start_n := _make_style(
		Color(0.11, 0.14, 0.20, 0.94),
		Color("f5a623"),
		3,
		Color(0.96, 0.65, 0.14, 0.3),
		12
	)

	var sb_start_h := _make_style(
		Color(0.16, 0.21, 0.29, 0.98),
		Color("ffd166"),
		3,
		Color(1.0, 0.82, 0.4, 0.55),
		16
	)

	var sb_sec_n := _make_style(
		Color("222b3a"),
		Color("6c7a94"),
		3
	)

	var sb_sec_h := _make_style(
		Color("313e54"),
		Color("9eb0cf"),
		3
	)

	var sb_exit_n := _make_style(
		Color("5c2018"),
		Color("b85442"),
		3
	)

	var sb_exit_h := _make_style(
		Color("7d2c21"),
		Color("e87a66"),
		3
	)


	# --------------------------------------------------------
	# START BUTTON
	# --------------------------------------------------------

	var btn_start := Button.new()

	btn_start.name = "StartButton"
	btn_start.text = "MULAI"

	btn_start.size = Vector2(240, 50)
	btn_start.position = Vector2(360, 304)

	btn_start.add_theme_font_size_override("font_size", 22)

	btn_start.add_theme_stylebox_override("normal", sb_start_n)
	btn_start.add_theme_stylebox_override("hover", sb_start_h)
	btn_start.add_theme_stylebox_override("focus", sb_start_h)
	btn_start.add_theme_stylebox_override("pressed", sb_start_n)

	btn_start.pressed.connect(_start)

	add_child(btn_start)

	btn_start.grab_focus()


	# --------------------------------------------------------
	# CREDIT BUTTON
	# --------------------------------------------------------

	_btn_credit = Button.new()

	_btn_credit.name = "CreditButton"
	_btn_credit.text = "CREDIT"

	_btn_credit.size = Vector2(240, 48)
	_btn_credit.position = Vector2(360, 366)

	_btn_credit.add_theme_font_size_override("font_size", 20)

	_btn_credit.add_theme_stylebox_override("normal", sb_sec_n)
	_btn_credit.add_theme_stylebox_override("hover", sb_sec_h)
	_btn_credit.add_theme_stylebox_override("focus", sb_sec_h)
	_btn_credit.add_theme_stylebox_override("pressed", sb_sec_n)

	_btn_credit.pressed.connect(_show_credit)

	add_child(_btn_credit)


	# --------------------------------------------------------
	# EXIT BUTTON
	# --------------------------------------------------------

	var btn_exit := Button.new()

	btn_exit.name = "ExitButton"
	btn_exit.text = "EXIT"

	btn_exit.size = Vector2(240, 48)
	btn_exit.position = Vector2(360, 424)

	btn_exit.add_theme_font_size_override("font_size", 20)

	btn_exit.add_theme_stylebox_override("normal", sb_exit_n)
	btn_exit.add_theme_stylebox_override("hover", sb_exit_h)
	btn_exit.add_theme_stylebox_override("focus", sb_exit_h)
	btn_exit.add_theme_stylebox_override("pressed", sb_exit_n)

	btn_exit.pressed.connect(_exit_game)

	add_child(btn_exit)


# ============================================================
# CREDIT POPUP
# ============================================================

func _create_credit_popup() -> void:

	# Dark overlay covering the entire screen
	_credit_overlay = ColorRect.new()

	_credit_overlay.name = "CreditOverlay"

	_credit_overlay.color = Color(0.03, 0.05, 0.08, 0.85)

	_credit_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	_credit_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_credit_overlay.visible = false

	add_child(_credit_overlay)


	# --------------------------------------------------------
	# CREDIT PANEL
	# --------------------------------------------------------

	_credit_panel = Panel.new()

	_credit_panel.name = "CreditPanel"

	_credit_panel.position = Vector2(220, 85)
	_credit_panel.size = Vector2(520, 370)

	_credit_panel.add_theme_stylebox_override(
		"panel",
		_make_style(
			Color(0.08, 0.11, 0.16, 1.0),
			Color("f5a623"),
			4,
			Color(0, 0, 0, 0.85),
			24
		)
	)

	_credit_overlay.add_child(_credit_panel)


	# --------------------------------------------------------
	# CREDIT CONTENT
	# --------------------------------------------------------

	_label(
		_credit_panel,
		"CREDIT",
		Vector2(0, 22),
		Vector2(520, 42),
		34,
		Color("f5a623")
	)

	_label(
		_credit_panel,
		"Rescue Rush",
		Vector2(0, 62),
		Vector2(520, 26),
		18,
		Color("94a3b8")
	)


	# Separator
	var sep := ColorRect.new()

	sep.color = Color(0.96, 0.65, 0.14, 0.35)

	sep.position = Vector2(60, 98)
	sep.size = Vector2(400, 2)

	_credit_panel.add_child(sep)


	_label(
		_credit_panel,
		"Dikembangkan oleh:",
		Vector2(0, 112),
		Vector2(520, 26),
		17,
		Color("94a3b8")
	)

	_label(
		_credit_panel,
		"Rayhan Farras Yuhanda\nMuhammad Firza Al Rasikh\nVista Gema Angkasa",
		Vector2(20, 142),
		Vector2(480, 96),
		20,
		Color.WHITE
	)

	_label(
		_credit_panel,
		"Dibuat dengan Godot Engine 4",
		Vector2(0, 246),
		Vector2(520, 24),
		15,
		Color("64748b")
	)


	# --------------------------------------------------------
	# CLOSE BUTTON
	# --------------------------------------------------------

	_btn_close_credit = Button.new()

	_btn_close_credit.name = "CloseCreditButton"
	_btn_close_credit.text = "TUTUP"

	_btn_close_credit.position = Vector2(170, 292)
	_btn_close_credit.size = Vector2(180, 46)

	_btn_close_credit.add_theme_font_size_override("font_size", 19)

	_btn_close_credit.add_theme_stylebox_override(
		"normal",
		_make_style(Color("222b3a"), Color("6c7a94"), 3)
	)

	_btn_close_credit.add_theme_stylebox_override(
		"hover",
		_make_style(Color("313e54"), Color("9eb0cf"), 3)
	)

	_btn_close_credit.pressed.connect(_hide_credit)

	_credit_panel.add_child(_btn_close_credit)


# ============================================================
# CREDIT POPUP CONTROLS
# ============================================================

func _show_credit() -> void:

	_credit_overlay.visible = true

	_btn_close_credit.grab_focus()


func _hide_credit() -> void:

	_credit_overlay.visible = false

	_btn_credit.grab_focus()


# ============================================================
# GAME CONTROLS
# ============================================================

func _start() -> void:

	get_tree().change_scene_to_file(
		"res://scenes/shared/level_select.tscn"
	)


func _exit_game() -> void:

	get_tree().quit()


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	Sfx.music(self, "res://assets/ui/audio/menu_theme.wav", -8.0)

	# Background first
	_create_background()

	# Background particles
	_create_particles()

	# Logo
	_create_logo()

	# Main menu buttons
	_create_buttons()

	# Credit popup
	_create_credit_popup()


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:

	_time += delta

	_grid_offset = fmod(
		_grid_offset + 18.0 * delta,
		48.0
	)


# ============================================================
# KEYBOARD INPUT
# ============================================================

func _unhandled_input(event: InputEvent) -> void:

	if event is InputEventKey and event.pressed and not event.echo:

		if _credit_overlay != null and _credit_overlay.visible:

			if event.keycode == KEY_ESCAPE:

				_hide_credit()

		else:

			if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:

				_start()
