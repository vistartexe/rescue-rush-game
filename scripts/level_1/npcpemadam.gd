@tool
extends Area2D
# NPC rekan pemadam yang menyemprotkan air dan bisa diajak bicara dengan tombol [E].

const FF_IDLE_SHEET := "res://assets/Firefighter/FiremanIdle.png"

@export var npc_name := "Rekan Damkar"
@export var hadap_kiri := false:
	set(v):
		hadap_kiri = v
		if sprite != null:
			sprite.flip_h = hadap_kiri
		_update_water_dir()
@export var nyiram_air := true:
	set(v):
		nyiram_air = v
		if water != null and is_instance_valid(water):
			water.emitting = nyiram_air
@export var dialog_lines: Array[String] = [
	"Jalur sisi kiri sudah kami amankan! Hati-hati dengan reruntuhan dan api di dalam.",
	"Kalau ada korban pingsan, gendong pakai [E] lalu bawa ke area aman."
]

var talked := false
var talking := false
var line_idx := 0
var _open_frame := -1

var sprite: AnimatedSprite2D
var water: CPUParticles2D
var float_hint: Label
var dialog_layer: CanvasLayer
var dialog_box: Panel
var portrait_rect: TextureRect
var name_lbl: Label
var text_lbl: Label
var _player_ref: Node = null

func _ready() -> void:
	collision_layer = 0xFFFFFFFF
	collision_mask = 0xFFFFFFFF
	monitoring = true
	monitorable = true

	_ensure_collision()
	_setup_visuals()

	if Engine.is_editor_hint():
		return

	_build_dialog_ui()

func _ensure_collision() -> void:
	var cs: CollisionShape2D = null
	for c in get_children():
		if c is CollisionShape2D:
			cs = c
			break
	if cs == null:
		cs = CollisionShape2D.new()
		add_child(cs)
	if cs.shape == null:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(48, 48)
		cs.shape = rect
		cs.position = Vector2(0, -18)
	cs.disabled = false

func _setup_visuals() -> void:
	if sprite != null and is_instance_valid(sprite):
		sprite.queue_free()
	if water != null and is_instance_valid(water):
		water.queue_free()
	if float_hint != null and is_instance_valid(float_hint):
		float_hint.queue_free()

	sprite = AnimatedSprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	if ResourceLoader.exists(FF_IDLE_SHEET):
		var idle_tex := load(FF_IDLE_SHEET) as Texture2D
		var fw := idle_tex.get_width() / 4.0
		var fh := idle_tex.get_height()
		var sf := SpriteFrames.new()
		sf.add_animation("idle")
		sf.set_animation_loop("idle", true)
		sf.set_animation_speed("idle", 5.0)
		for i in range(4):
			var at := AtlasTexture.new()
			at.atlas = idle_tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame("idle", at)
		sprite.sprite_frames = sf
		sprite.offset = Vector2(-fw * 0.5, -fh)
		sprite.play("idle")
	sprite.flip_h = hadap_kiri
	add_child(sprite)

	# Partikel semprotan air dari selang/nozzle NPC
	water = CPUParticles2D.new()
	water.amount = 28
	water.lifetime = 0.55
	water.emitting = nyiram_air
	water.position = Vector2(-12.0 if hadap_kiri else 12.0, -16.0)
	water.gravity = Vector2(0.0, 120.0)
	water.initial_velocity_min = 95.0
	water.initial_velocity_max = 145.0
	water.spread = 14.0
	water.scale_amount_min = 2.0
	water.scale_amount_max = 3.5
	water.color = Color("7dd3fc")
	_update_water_dir()
	add_child(water)

	float_hint = Label.new()
	float_hint.text = "[E] Bicara"
	float_hint.size = Vector2(100, 16)
	float_hint.scale = Vector2(0.55, 0.55)
	float_hint.position = Vector2(-22.5, -42)
	float_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	float_hint.add_theme_font_size_override("font_size", 10)
	float_hint.add_theme_color_override("font_color", Color("7dd3fc"))
	float_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	float_hint.add_theme_constant_override("outline_size", 2)
	float_hint.visible = false
	add_child(float_hint)

func _update_water_dir() -> void:
	if water == null or not is_instance_valid(water):
		return
	var dir_x := -1.0 if hadap_kiri else 1.0
	water.position = Vector2(12.0 * dir_x, -16.0)
	water.direction = Vector2(dir_x, -0.18).normalized()

func _make_portrait() -> AtlasTexture:
	if not ResourceLoader.exists(FF_IDLE_SHEET):
		return null
	var idle_tex := load(FF_IDLE_SHEET) as Texture2D
	if idle_tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = idle_tex
	var fw := idle_tex.get_width() / 4.0
	var fh := float(idle_tex.get_height())
	at.region = Rect2(0, 0, fw, fh)
	return at

func _build_dialog_ui() -> void:
	dialog_layer = CanvasLayer.new()
	dialog_layer.layer = 25
	add_child(dialog_layer)

	dialog_box = Panel.new()
	dialog_box.position = Vector2(16, 424)
	dialog_box.size = Vector2(928, 100)
	dialog_box.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.95)
	sb.border_color = Color("7dd3fc")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	dialog_box.add_theme_stylebox_override("panel", sb)
	dialog_layer.add_child(dialog_box)

	var p_frame := Panel.new()
	p_frame.position = Vector2(12, 12)
	p_frame.size = Vector2(76, 76)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.12, 0.16, 0.24, 1.0)
	p_sb.border_color = Color("94a3b8")
	p_sb.set_border_width_all(2)
	p_sb.set_corner_radius_all(6)
	p_frame.add_theme_stylebox_override("panel", p_sb)
	dialog_box.add_child(p_frame)

	portrait_rect = TextureRect.new()
	portrait_rect.position = Vector2(4, 4)
	portrait_rect.size = Vector2(68, 68)
	portrait_rect.texture = _make_portrait()
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_frame.add_child(portrait_rect)

	name_lbl = Label.new()
	name_lbl.position = Vector2(102, 10)
	name_lbl.size = Vector2(800, 26)
	name_lbl.text = npc_name
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", Color("7dd3fc"))
	dialog_box.add_child(name_lbl)

	text_lbl = Label.new()
	text_lbl.position = Vector2(102, 36)
	text_lbl.size = Vector2(810, 48)
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	text_lbl.add_theme_font_size_override("font_size", 18)
	text_lbl.add_theme_color_override("font_color", Color.WHITE)
	dialog_box.add_child(text_lbl)

	var hint_lbl := Label.new()
	hint_lbl.position = Vector2(752, 74)
	hint_lbl.text = "[E] Lanjut percakapan"
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.modulate = Color(1, 1, 1, 0.75)
	dialog_box.add_child(hint_lbl)

func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not talking:
		return
	if Engine.get_process_frames() == _open_frame:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
			get_viewport().set_input_as_handled()
			_advance_dialog()

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or float_hint == null:
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var is_target: bool = (p != null and p.get("nearest") == self)
	float_hint.visible = is_target and not talking
	if talking and p != null and global_position.distance_to(p.global_position) > 130.0:
		talking = false
		dialog_box.visible = false
		sprite.flip_h = hadap_kiri

func prompt() -> String:
	if dialog_lines.is_empty() or talking:
		return ""
	return "Bicara dengan %s" % npc_name

func interact(p: Node) -> void:
	if dialog_lines.is_empty():
		return
	_player_ref = p
	if not talking:
		talking = true
		line_idx = 0
		_open_frame = Engine.get_process_frames()
		float_hint.visible = false
		dialog_box.visible = true
		text_lbl.text = "\"%s\"" % dialog_lines[line_idx]
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.has_signal("message"):
			_player_ref.message.emit("", 0.01)
		return

	_advance_dialog()

func _advance_dialog() -> void:
	line_idx += 1
	if line_idx < dialog_lines.size():
		text_lbl.text = "\"%s\"" % dialog_lines[line_idx]
	else:
		_finish_dialog()

func _finish_dialog() -> void:
	talking = false
	talked = true
	dialog_box.visible = false
	sprite.flip_h = hadap_kiri
