extends Area2D
# Korban pingsan. Tekan E untuk menggendong, bawa ke pintu depan.

const Sfx = preload("res://scripts/shared/sfx.gd")
const NPC_SHEET := "res://assets/rescue_rush_npc_sheet.png"

@export var victim_name := "Korban"
@export var portrait_row := -1   # -1 = otomatis deteksi dari nama (Ayah/Ibu/Kakek/Kakak/Adik)
@export var pickup_dialog: Array[String] = []   # Kosong = otomatis pakai dialog bawaan untuk Ayah

var carried := false
var delivered := false
var player: Node = null
var home := Vector2.ZERO

var _dialog_shown := false
var _talking := false
var _line_idx := 0
var _open_frame := -1
var _dialog_layer: CanvasLayer
var _dialog_box: Panel
var _portrait_rect: TextureRect
var _name_lbl: Label
var _text_lbl: Label

@onready var spr: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("victim")
	home = global_position
	collision_layer = 4
	collision_mask = 0
	spr.play("faint")
	_init_default_dialog()
	_build_dialog_ui()

func _init_default_dialog() -> void:
	var n := victim_name.to_lower()
	if portrait_row < 0:
		if "ayah" in n:
			portrait_row = 5
		elif "ibu" in n:
			portrait_row = 3
		elif "kakek" in n:
			portrait_row = 0
		elif "kakak" in n:
			portrait_row = 1
		elif "adik" in n or "anak" in n:
			portrait_row = 6
		else:
			portrait_row = 5

	if pickup_dialog.is_empty() and "ayah" in n:
		pickup_dialog = [
			"Uhuk... uhuk... Terima kasih sudah datang, Pak Pemadam!",
			"Tolong selamatkan istri, kakek, dan anak-anak saya! Mereka masih terjebak di dalam!"
		]

func _make_portrait() -> AtlasTexture:
	if not ResourceLoader.exists(NPC_SHEET):
		return null
	var tex := load(NPC_SHEET) as Texture2D
	if tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, portrait_row * 40, 40, 40)
	return at

func _build_dialog_ui() -> void:
	_dialog_layer = CanvasLayer.new()
	_dialog_layer.layer = 26
	_dialog_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_dialog_layer)

	_dialog_box = Panel.new()
	_dialog_box.position = Vector2(16, 424)
	_dialog_box.size = Vector2(928, 100)
	_dialog_box.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.95)
	sb.border_color = Color("7dd3fc")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	_dialog_box.add_theme_stylebox_override("panel", sb)
	_dialog_layer.add_child(_dialog_box)

	var p_frame := Panel.new()
	p_frame.position = Vector2(12, 12)
	p_frame.size = Vector2(76, 76)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.12, 0.16, 0.24, 1.0)
	p_sb.border_color = Color("94a3b8")
	p_sb.set_border_width_all(2)
	p_sb.set_corner_radius_all(6)
	p_frame.add_theme_stylebox_override("panel", p_sb)
	_dialog_box.add_child(p_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.position = Vector2(4, 4)
	_portrait_rect.size = Vector2(68, 68)
	_portrait_rect.texture = _make_portrait()
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_frame.add_child(_portrait_rect)

	_name_lbl = Label.new()
	_name_lbl.position = Vector2(102, 10)
	_name_lbl.size = Vector2(800, 26)
	_name_lbl.text = victim_name
	_name_lbl.add_theme_font_size_override("font_size", 18)
	_name_lbl.add_theme_color_override("font_color", Color("7dd3fc"))
	_dialog_box.add_child(_name_lbl)

	_text_lbl = Label.new()
	_text_lbl.position = Vector2(102, 36)
	_text_lbl.size = Vector2(810, 48)
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text_lbl.add_theme_font_size_override("font_size", 18)
	_text_lbl.add_theme_color_override("font_color", Color.WHITE)
	_dialog_box.add_child(_text_lbl)

	var hint_lbl := Label.new()
	hint_lbl.position = Vector2(640, 74)
	hint_lbl.text = "[E / Spasi] Lanjut    [Enter] Lewati"
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.modulate = Color(1, 1, 1, 0.75)
	_dialog_box.add_child(hint_lbl)

func prompt() -> String:
	if carried or delivered:
		return ""
	return "Gendong " + victim_name

func interact(p: Node) -> void:
	if carried or delivered:
		return
	p.pick_victim(self)
	if carried and not _dialog_shown and not pickup_dialog.is_empty():
		_dialog_shown = true
		_start_pickup_dialog()

func _start_pickup_dialog() -> void:
	_talking = true
	_line_idx = 0
	_open_frame = Engine.get_process_frames()
	# Node victim wajib PROCESS_MODE_ALWAYS selama dialog agar _input tetap terbaca saat tree di-pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	_name_lbl.text = victim_name
	_text_lbl.text = "\"%s\"" % pickup_dialog[_line_idx]
	_dialog_box.visible = true
	get_tree().paused = true

func _input(event: InputEvent) -> void:
	if not _talking:
		return
	if Engine.get_process_frames() == _open_frame:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		# E / Spasi = lanjut dialog, Enter = lewati seluruh dialog.
		var is_next: bool = event.keycode == KEY_E or event.keycode == KEY_SPACE
		var is_skip: bool = event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER
		if is_next or is_skip:
			get_viewport().set_input_as_handled()
			Sfx.play(self, "select", -8.0)
			_line_idx += 1
			if is_next and _line_idx < pickup_dialog.size():
				_text_lbl.text = "\"%s\"" % pickup_dialog[_line_idx]
			else:
				_talking = false
				_dialog_box.visible = false
				process_mode = Node.PROCESS_MODE_INHERIT
				get_tree().paused = false
				_on_dialog_end()

func _on_dialog_end() -> void:
	# Hook untuk turunan (Level 2 menggendong korban setelah dialog selesai).
	pass

func set_carried(p: Node) -> void:
	carried = true
	player = p
	collision_layer = 0
	z_index = 2

func release() -> void:
	# Dipanggil saat pemain kehilangan nyawa: korban dikembalikan ke tempat semula.
	carried = false
	player = null
	collision_layer = 4
	z_index = 0
	global_position = home

func deliver(pos: Vector2) -> void:
	carried = false
	delivered = true
	player = null
	z_index = 0
	global_position = pos
	spr.play("idle")

func _physics_process(_delta: float) -> void:
	if carried and player != null:
		global_position = player.global_position + Vector2(-6.0 * player.facing, -12)
