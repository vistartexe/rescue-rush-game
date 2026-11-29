extends CanvasLayer
# HUD Level 1 berbasis aset pixel art (bar nyawa, bar penyelamatan korban,
# timer, penghitung gendong korban, ikon alat/APAR, & bintang).

const HUD_PATH := "res://assets/RESCUE_RUSH_assets/11_ui_hud/sprites/"
const SC := 2.0   # skala pixel art 2x

const ICON_PATHS := {
	"kunci": "res://assets/free_rotating_key_frakassets/key_32x32_24f.png",
	"kapak": "res://assets/Axe.png",
	"apar": "res://assets/ui/icon_apar.png",
	"linggis": "res://assets/level2/crowbar.png",
	"dongkrak": "res://assets/level2/jack.png",
	"papan": "res://assets/ui/icon_papan.png",
}
const STAR_FULL := "res://assets/level2/star_full.png"
const STAR_EMPTY := "res://assets/level2/star_empty.png"

const TEXT_DARK := Color(0.17, 0.1, 0.05)

@onready var status: Label = $Status
@onready var hint: Label = $Hint
@onready var msg: Label = $Message
@onready var flash_rect: ColorRect = $HurtFlash
@onready var end_overlay: ColorRect = $EndOverlay
@onready var end_text: Label = $EndOverlay/EndText
var msg_t := 0.0

var _health_fill: Sprite2D
var _progress_fill: Sprite2D
var _progress_label: Label
var _time_label: Label
var _carry_label: Label
var _fill_green: Texture2D
var _fill_orange: Texture2D
var _fill_red: Texture2D

var items_row: HBoxContainer
var star_rects: Array[TextureRect] = []
var _star_full: Texture2D = null
var _star_empty: Texture2D = null
var _num_regex := RegEx.new()

func _ready() -> void:
	add_to_group("hud")
	_num_regex.compile("(\\d+)\\s*/\\s*(\\d+)")
	_build()

func _build() -> void:
	if ResourceLoader.exists(STAR_FULL):
		_star_full = load(STAR_FULL)
	if ResourceLoader.exists(STAR_EMPTY):
		_star_empty = load(STAR_EMPTY)

	_fill_green = _load_hud("health_bar_03.png")
	_fill_orange = _load_hud("health_bar_02.png")
	_fill_red = _load_hud("health_bar_01.png")

	# Sembunyikan label Status teks lama karena sudah diganti bar progres
	status.visible = false

	# Kiri atas: bar nyawa pemadam (ikon hati + bar)
	_make_sprite("health_bar_04.png", 12.0, 8.0)
	_make_sprite("health_bar_00.png", 50.0, 12.0)
	_health_fill = _make_sprite("health_bar_03.png", 58.0, 20.0)
	_health_fill.region_enabled = true
	_health_fill.region_rect = Rect2(0.0, 0.0, 72.0, 6.0)

	# Kiri atas: bar kemajuan penyelamatan korban (ikon warga/korban + bar biru)
	var victim_icon := _make_sprite("victim_counter_01.png", 14.0, 50.0)
	victim_icon.scale = Vector2(2.2, 2.2)
	_make_sprite("rescue_progress_00.png", 50.0, 52.0)
	_progress_fill = _make_sprite("rescue_progress_01.png", 58.0, 60.0)
	_progress_fill.region_enabled = true
	_progress_fill.region_rect = Rect2(0.0, 0.0, 0.0, 6.0)
	_progress_label = _make_label(216.0, 52.0, 14, Color.WHITE)
	_progress_label.add_theme_color_override("font_outline_color", TEXT_DARK)
	_progress_label.add_theme_constant_override("outline_size", 4)

	# Kiri atas (di bawah bar penyelamatan): kotak ikon alat yang dibawa (APAR, kunci, dll)
	items_row = HBoxContainer.new()
	items_row.position = Vector2(14.0, 92.0)
	items_row.add_theme_constant_override("separation", 6)
	items_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(items_row)

	# Kanan atas: timer & penghitung korban yang sedang digendong (0/1 atau 1/1)
	_make_sprite("timer_00.png", 836.0, 10.0)
	_make_sprite("timer_01.png", 842.0, 22.0)
	_time_label = _make_label(878.0, 17.0, 18, TEXT_DARK)

	_make_sprite("victim_counter_00.png", 836.0, 56.0)
	_make_sprite("victim_counter_01.png", 842.0, 68.0)
	_carry_label = _make_label(878.0, 63.0, 18, TEXT_DARK)

	# Kanan atas (di bawah penghitung korban): 3 bintang skor Level 1
	for i in range(3):
		var st := TextureRect.new()
		st.position = Vector2(838.0 + i * 36.0, 102.0)
		st.size = Vector2(32.0, 32.0)
		st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.texture = _star_full
		add_child(st)
		star_rects.append(st)

	# Pastikan teks notifikasi, efek flash merah, & overlay game over tetap di lapisan paling depan
	move_child(hint, get_child_count() - 1)
	move_child(msg, get_child_count() - 1)
	move_child(flash_rect, get_child_count() - 1)
	move_child(end_overlay, get_child_count() - 1)

	set_health(3, 3)
	set_progress(0, 5)
	set_time(0.0)
	set_carry(0, 1)

func _load_hud(file: String) -> Texture2D:
	var path: String = HUD_PATH + file
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	push_warning("HUD: gambar tidak ditemukan: " + path)
	return null

func _make_sprite(file: String, x: float, y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _load_hud(file)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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

func set_health(current: int, maximum: int = 3) -> void:
	var ratio: float = clampf(float(current) / float(maxi(maximum, 1)), 0.0, 1.0)
	_health_fill.region_rect = Rect2(0.0, 0.0, 72.0 * ratio, 6.0)
	_health_fill.visible = ratio > 0.0
	if ratio > 0.6:
		_health_fill.texture = _fill_green
	elif ratio > 0.3:
		_health_fill.texture = _fill_orange
	else:
		_health_fill.texture = _fill_red

func set_progress(saved: int, total: int = 5) -> void:
	var ratio: float = clampf(float(saved) / float(maxi(total, 1)), 0.0, 1.0)
	_progress_fill.region_rect = Rect2(0.0, 0.0, 72.0 * ratio, 6.0)
	_progress_fill.visible = ratio > 0.0
	_progress_label.text = "Selamat %d/%d" % [saved, total]

func set_carry(count: int, capacity: int = 1) -> void:
	_carry_label.text = "%d/%d" % [count, capacity]

# --- Fungsi yang dipanggil oleh level.gd & player.gd ---
func say(text: String, secs: float = 3.0) -> void:
	msg.text = text
	msg_t = secs

func set_hint(text: String) -> void:
	hint.text = text

func set_status(text: String) -> void:
	status.text = text
	var m := _num_regex.search(text)
	if m != null:
		set_progress(int(m.get_string(1)), int(m.get_string(2)))

func set_lives(n: int) -> void:
	set_health(n, 3)

func set_life_icon(_tex: Texture2D) -> void:
	pass

func set_items(items: Array) -> void:
	for c in items_row.get_children():
		c.queue_free()
	for it in items:
		var tex := _icon_for(str(it))
		if tex == null:
			continue
		var frame := Panel.new()
		frame.custom_minimum_size = Vector2(44, 44)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.08, 0.12, 0.85)
		sb.border_color = Color("f5a623")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		frame.add_theme_stylebox_override("panel", sb)
		var tr := TextureRect.new()
		tr.position = Vector2(4, 4)
		tr.size = Vector2(36, 36)
		tr.texture = tex
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(tr)
		items_row.add_child(frame)

func _icon_for(item: String) -> Texture2D:
	if not ICON_PATHS.has(item):
		return null
	var p: String = ICON_PATHS[item]
	if not ResourceLoader.exists(p):
		return null
	var tex := load(p) as Texture2D
	if item == "kunci":
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(0, 0, 32, 32)
		return at
	return tex

func set_time(sec: float) -> void:
	_time_label.text = "%d:%02d" % [int(sec / 60.0), int(sec) % 60]

func set_stars(n: int) -> void:
	for i in range(star_rects.size()):
		star_rects[i].texture = _star_full if i < n else _star_empty

func set_flash(a: float) -> void:
	flash_rect.color.a = clampf(a * 1.4, 0.0, 0.4)

func show_end(text: String) -> void:
	end_text.text = text
	end_overlay.visible = true

func _process(delta: float) -> void:
	msg_t -= delta
	if msg_t <= 0.0:
		msg.text = ""

	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		set_carry(1 if p.get("carrying") != null else 0, 1)
