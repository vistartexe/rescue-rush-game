extends Area2D
# NPC anggota tim SAR di Level 2. Tekan E di dekatnya untuk mendengar dialog singkat.
# Sub-node: AnimatedSprite2D (dibuat dari sheet peran) dan CollisionShape2D (area interaksi).

const Sfx = preload("res://scripts/shared/sfx.gd")
const Util = preload("res://scripts/shared/util.gd")
const SAR_DIR := "res://assets/level2/sar/"

@export var npc_name := "Anggota Tim SAR"
@export_enum("Leader", "Medic", "RescuerM", "RescuerF") var role := "RescuerM"
@export var face_left := false
@export var lines: Array[String] = ["Semangat! Cari semua korban dan bawa ke posko."]

var _talking := false
var _idx := 0
var _open_frame := -1
var _layer: CanvasLayer
var _box: Panel
var _name_lbl: Label
var _text_lbl: Label
var _portrait: TextureRect

@onready var spr: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var ip := SAR_DIR + role + "Idle.png"
	if ResourceLoader.exists(ip):
		spr.sprite_frames = Util.make_frames(ip, 32, 32, [["idle", 0, 0, 4, 5.0]])
		spr.play("idle")
	spr.flip_h = face_left
	_build_ui()

func _make_portrait() -> Texture2D:
	var ip := SAR_DIR + role + "Idle.png"
	if not ResourceLoader.exists(ip):
		return null
	var at := AtlasTexture.new()
	at.atlas = load(ip)
	at.region = Rect2(2, 0, 28, 26)
	return at

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 26
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	_box = Panel.new()
	_box.position = Vector2(16, 424)
	_box.size = Vector2(928, 100)
	_box.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.95)
	sb.border_color = Color("f5a623")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	_box.add_theme_stylebox_override("panel", sb)
	_layer.add_child(_box)
	var frame := Panel.new()
	frame.position = Vector2(12, 12)
	frame.size = Vector2(76, 76)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.12, 0.16, 0.24, 1.0)
	fsb.border_color = Color("94a3b8")
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", fsb)
	_box.add_child(frame)
	_portrait = TextureRect.new()
	_portrait.position = Vector2(4, 4)
	_portrait.size = Vector2(68, 68)
	_portrait.texture = _make_portrait()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_portrait)
	_name_lbl = Label.new()
	_name_lbl.position = Vector2(102, 10)
	_name_lbl.size = Vector2(800, 26)
	_name_lbl.add_theme_font_size_override("font_size", 18)
	_name_lbl.add_theme_color_override("font_color", Color("f5a623"))
	_box.add_child(_name_lbl)
	_text_lbl = Label.new()
	_text_lbl.position = Vector2(102, 36)
	_text_lbl.size = Vector2(810, 48)
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text_lbl.add_theme_font_size_override("font_size", 18)
	_box.add_child(_text_lbl)
	var hint := Label.new()
	hint.position = Vector2(640, 74)
	hint.text = "[E / Spasi] Lanjut    [Enter] Lewati"
	hint.add_theme_font_size_override("font_size", 13)
	hint.modulate = Color(1, 1, 1, 0.75)
	_box.add_child(hint)

func prompt() -> String:
	return "Bicara dengan " + npc_name

func interact(_p: Node) -> void:
	if _talking or lines.is_empty():
		return
	_talking = true
	_idx = 0
	_open_frame = Engine.get_process_frames()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_name_lbl.text = npc_name
	_text_lbl.text = "\"%s\"" % lines[0]
	_box.visible = true
	Sfx.play(self, "radio_ring", -14.0, 1.6)
	get_tree().paused = true

func _input(event: InputEvent) -> void:
	if not _talking or Engine.get_process_frames() == _open_frame:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var is_next: bool = event.keycode == KEY_E or event.keycode == KEY_SPACE
		var is_skip: bool = event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER
		if is_next or is_skip:
			get_viewport().set_input_as_handled()
			Sfx.play(self, "select", -8.0)
			_idx += 1
			if is_next and _idx < lines.size():
				_text_lbl.text = "\"%s\"" % lines[_idx]
			else:
				_talking = false
				_box.visible = false
				process_mode = Node.PROCESS_MODE_INHERIT
				get_tree().paused = false
