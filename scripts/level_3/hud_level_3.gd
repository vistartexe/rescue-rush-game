extends Node2D
## HUD Level 3 berbasis aset: bar nyawa, bar penyelamatan, timer, dan penghitung korban.
## Dibuat lewat kode. Level memanggil fungsi set_* untuk memperbarui tampilan.

const HUD_PATH := "res://assets/RESCUE_RUSH_assets/11_ui_hud/sprites/"
const SC := 2.0   # skala gambar (pixel art diperbesar 2x)

const TEXT_DARK := Color(0.17, 0.1, 0.05)
const TEXT_URGENT := Color(0.85, 0.2, 0.18)

var _health_fill: Sprite2D
var _progress_fill: Sprite2D
var _progress_label: Label
var _time_label: Label
var _carry_label: Label

var _fill_green: Texture2D
var _fill_orange: Texture2D
var _fill_red: Texture2D


func _ready() -> void:
	_fill_green = _load("health_bar_03.png")
	_fill_orange = _load("health_bar_02.png")
	_fill_red = _load("health_bar_01.png")

	# Kiri atas: nyawa perahu (ikon hati + bar).
	_make_sprite("health_bar_04.png", 12.0, 8.0)
	_make_sprite("health_bar_00.png", 50.0, 12.0)
	_health_fill = _make_sprite("health_bar_03.png", 58.0, 20.0)
	_health_fill.region_enabled = true
	_health_fill.region_rect = Rect2(0.0, 0.0, 72.0, 6.0)

	# Kiri atas: kemajuan penyelamatan (ikon pelampung + bar biru).
	_make_sprite("rescue_progress_02.png", 12.0, 48.0)
	_make_sprite("rescue_progress_00.png", 50.0, 52.0)
	_progress_fill = _make_sprite("rescue_progress_01.png", 58.0, 60.0)
	_progress_fill.region_enabled = true
	_progress_fill.region_rect = Rect2(0.0, 0.0, 0.0, 6.0)
	_progress_label = _make_label(216.0, 52.0, 14, Color.WHITE)
	_progress_label.add_theme_color_override("font_outline_color", TEXT_DARK)
	_progress_label.add_theme_constant_override("outline_size", 4)

	# Kanan atas: timer dan jumlah korban di perahu.
	_make_sprite("timer_00.png", 836.0, 10.0)
	var timer_icon := _make_sprite("timer_01.png", 844.0, 18.0)
	timer_icon.scale = Vector2(1.5, 1.5)
	_time_label = _make_label(878.0, 17.0, 18, TEXT_DARK)

	_make_sprite("victim_counter_00.png", 836.0, 56.0)
	_make_sprite("victim_counter_01.png", 842.0, 68.0)
	_carry_label = _make_label(878.0, 63.0, 18, TEXT_DARK)

	set_health(3, 3)
	set_progress(0, 1)
	set_time("0:00", false)
	set_carry(0, 1)


func set_health(current: int, maximum: int) -> void:
	var ratio: float = clampf(float(current) / float(maxi(maximum, 1)), 0.0, 1.0)
	_health_fill.region_rect = Rect2(0.0, 0.0, 72.0 * ratio, 6.0)
	_health_fill.visible = ratio > 0.0
	if ratio > 0.6:
		_health_fill.texture = _fill_green
	elif ratio > 0.3:
		_health_fill.texture = _fill_orange
	else:
		_health_fill.texture = _fill_red


func set_progress(saved: int, total: int) -> void:
	var ratio: float = clampf(float(saved) / float(maxi(total, 1)), 0.0, 1.0)
	_progress_fill.region_rect = Rect2(0.0, 0.0, 72.0 * ratio, 6.0)
	_progress_fill.visible = ratio > 0.0
	_progress_label.text = "Selamat %d/%d" % [saved, total]


func set_time(text: String, urgent: bool) -> void:
	_time_label.text = text
	_time_label.add_theme_color_override("font_color", TEXT_URGENT if urgent else TEXT_DARK)


func set_carry(count: int, capacity: int) -> void:
	_carry_label.text = "%d/%d" % [count, capacity]


func _load(file: String) -> Texture2D:
	var path: String = HUD_PATH + file
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	push_warning("HUD: gambar tidak ditemukan: " + path)
	return null


func _make_sprite(file: String, x: float, y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _load(file)
	s.centered = false
	s.scale = Vector2(SC, SC)
	s.position = Vector2(x, y)
	add_child(s)
	return s


func _make_label(x: float, y: float, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l
