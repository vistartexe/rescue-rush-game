extends CanvasLayer
# HUD: nyawa (ikon karakter + angka), alat yang dibawa (ikon), bintang & waktu.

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
const LIFE_ICON_DEFAULT := "res://assets/Firefighter/FiremanIdle.png"

@onready var status: Label = $Status
@onready var hint: Label = $Hint
@onready var msg: Label = $Message
@onready var flash_rect: ColorRect = $HurtFlash
@onready var end_overlay: ColorRect = $EndOverlay
@onready var end_text: Label = $EndOverlay/EndText
var msg_t := 0.0

var life_icon: TextureRect
var lives_label: Label
var items_row: HBoxContainer
var time_label: Label
var star_rects: Array[TextureRect] = []
var _star_full: Texture2D = null
var _star_empty: Texture2D = null

func _ready() -> void:
	add_to_group("hud")
	_build()

func _outline(l: Label, size: int, col: Color = Color.WHITE) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	l.add_theme_constant_override("outline_size", 6)

func _build() -> void:
	if ResourceLoader.exists(STAR_FULL):
		_star_full = load(STAR_FULL)
	if ResourceLoader.exists(STAR_EMPTY):
		_star_empty = load(STAR_EMPTY)

	# nyawa: ikon karakter + "x 3"
	life_icon = TextureRect.new()
	life_icon.position = Vector2(12, 6)
	life_icon.size = Vector2(44, 44)
	life_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	life_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	life_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	life_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(life_icon)
	if ResourceLoader.exists(LIFE_ICON_DEFAULT):
		var at := AtlasTexture.new()
		at.atlas = load(LIFE_ICON_DEFAULT)
		at.region = Rect2(0, 0, 32, 32)
		life_icon.texture = at
	lives_label = Label.new()
	lives_label.position = Vector2(60, 12)
	lives_label.size = Vector2(70, 34)
	lives_label.text = "x 3"
	_outline(lives_label, 26, Color("ffd166"))
	add_child(lives_label)

	# jumlah korban
	status.position = Vector2(138, 14)
	status.size = Vector2(520, 28)
	status.add_theme_font_size_override("font_size", 20)

	# alat yang dibawa (ikon)
	items_row = HBoxContainer.new()
	items_row.position = Vector2(12, 56)
	items_row.add_theme_constant_override("separation", 6)
	items_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(items_row)

	# waktu + bintang (kanan atas)
	time_label = Label.new()
	time_label.position = Vector2(700, 8)
	time_label.size = Vector2(250, 34)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_label.text = "0:00"
	_outline(time_label, 26)
	add_child(time_label)
	for i in range(3):
		var st := TextureRect.new()
		st.position = Vector2(950 - 3 * 40 + i * 40, 44)
		st.size = Vector2(36, 36)
		st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.texture = _star_full
		add_child(st)
		star_rects.append(st)
	move_child(end_overlay, get_child_count() - 1)   # overlay game over di paling atas

func say(text: String, secs: float = 3.0) -> void:
	msg.text = text
	msg_t = secs

func set_hint(text: String) -> void:
	hint.text = text

func set_status(text: String) -> void:
	status.text = text

func set_lives(n: int) -> void:
	lives_label.text = "x %d" % n

func set_life_icon(tex: Texture2D) -> void:
	if tex != null:
		life_icon.texture = tex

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
	time_label.text = "%d:%02d" % [int(sec / 60.0), int(sec) % 60]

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
