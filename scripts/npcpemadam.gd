extends Area2D
# NPC rekan pemadam di halaman: menyiram rumah terbakar / siaga evakuasi & dialog singkat.

const FF_IDLE_SHEET := "res://assets/Firefighter/FiremanIdle.png"

@export var npc_name := "Petugas Damkar"
@export_enum("penyiram", "medis") var peran := "penyiram"
@export var hadap_kiri := false
@export var dialog_lines: Array[String] = []

var talked := false
var talking := false
var line_idx := 0
var _active_lines: Array[String] = []

var sprite: AnimatedSprite2D
var water_spray: CPUParticles2D
var dialog_layer: CanvasLayer
var dialog_box: Panel
var name_lbl: Label
var text_lbl: Label
var _player_ref: Node = null

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = true

	if dialog_lines.is_empty():
		if peran == "penyiram":
			_active_lines = [
				"Saya tahan perambatan api dari luar supaya tidak menyebar ke rumah sebelah!",
				"Pintu depan rumah macet terkunci dan seluruh keluarga masih terjebak di dalam.",
				"Cepat dobrak pintunya, ambil APAR di dalam, dan bawa mereka keluar ke arah ambulans!"
			]
		else:
			_active_lines = [
				"Tim medis dan ambulans sudah siap di belakang!",
				"Bawa setiap korban yang kamu temukan ke halaman ini agar langsung kami tangani."
			]
	else:
		_active_lines = dialog_lines

	# Sprite pemadam (anchor di telapak kaki y = 0)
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
		sf.set_animation_speed("idle", 6.0)
		for i in range(4):
			var at := AtlasTexture.new()
			at.atlas = idle_tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame("idle", at)
		sprite.sprite_frames = sf
		sprite.offset = Vector2(-fw * 0.5, -fh)
		sprite.play("idle")
	sprite.flip_h = hadap_kiri
	sprite.modulate = Color("fde047") if peran == "penyiram" else Color("7dd3fc")
	add_child(sprite)

	# Semprotan selang air ke rumah jika peran == "penyiram"
	if peran == "penyiram":
		var dir_x := -1.0 if hadap_kiri else 1.0
		water_spray = CPUParticles2D.new()
		water_spray.position = Vector2(10.0 * dir_x, -16.0)
		water_spray.amount = 24
		water_spray.lifetime = 0.65
		water_spray.direction = Vector2(dir_x, -0.45)
		water_spray.spread = 14.0
		water_spray.initial_velocity_min = 95.0
		water_spray.initial_velocity_max = 145.0
		water_spray.gravity = Vector2(0, 220)
		water_spray.scale_amount_min = 2.0
		water_spray.scale_amount_max = 3.5
		water_spray.color = Color("bae6fd")
		add_child(water_spray)

	_build_dialog_ui()

func _build_dialog_ui() -> void:
	dialog_layer = CanvasLayer.new()
	dialog_layer.layer = 15
	add_child(dialog_layer)

	dialog_box = Panel.new()
	dialog_box.position = Vector2(140, 395)
	dialog_box.size = Vector2(680, 110)
	dialog_box.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.14, 0.92)
	sb.border_color = Color("f5a623") if peran == "penyiram" else Color("38bdf8")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	dialog_box.add_theme_stylebox_override("panel", sb)
	dialog_layer.add_child(dialog_box)

	name_lbl = Label.new()
	name_lbl.position = Vector2(18, 10)
	name_lbl.size = Vector2(640, 24)
	name_lbl.text = npc_name
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color("ffd166") if peran == "penyiram" else Color("7dd3fc"))
	dialog_box.add_child(name_lbl)

	text_lbl = Label.new()
	text_lbl.position = Vector2(18, 38)
	text_lbl.size = Vector2(644, 46)
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	text_lbl.add_theme_font_size_override("font_size", 17)
	dialog_box.add_child(text_lbl)

	var hint_lbl := Label.new()
	hint_lbl.position = Vector2(490, 84)
	hint_lbl.text = "[E] Lanjut percakapan"
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.modulate = Color(1, 1, 1, 0.7)
	dialog_box.add_child(hint_lbl)

func prompt() -> String:
	if talking:
		return "Lanjut bicara"
	return "Bicara dengan %s" % npc_name

func interact(p: Node) -> void:
	_player_ref = p
	if not talking:
		talking = true
		line_idx = 0
		sprite.flip_h = p.global_position.x < global_position.x
		if water_spray != null:
			water_spray.emitting = false
		dialog_box.visible = true
		text_lbl.text = "\"%s\"" % _active_lines[line_idx]
		return

	line_idx += 1
	if line_idx < _active_lines.size():
		text_lbl.text = "\"%s\"" % _active_lines[line_idx]
	else:
		_finish_dialog()

func _finish_dialog() -> void:
	talking = false
	talked = true
	dialog_box.visible = false
	sprite.flip_h = hadap_kiri
	if water_spray != null:
		water_spray.emitting = true
	if _player_ref != null and is_instance_valid(_player_ref) and peran == "penyiram":
		if _player_ref.has_signal("message"):
			_player_ref.message.emit("Dekati pintu depan rumah lalu tekan [E] untuk mendobrak!", 3.5)
