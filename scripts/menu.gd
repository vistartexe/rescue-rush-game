extends Control

const Util = preload("res://scripts/util.gd")

func _label(text: String, y: float, size: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(960, 60)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1a1018")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label("RESCUE RUSH", 50, 56, Color("f08a22"))
	_label("Selamatkan keluarga dari rumah yang terbakar", 125, 22)
	var ff := AnimatedSprite2D.new()
	ff.sprite_frames = Util.make_frames("res://assets/firefighter.png", 32, 32, [["idle", 0, 0, 8, 6.0]])
	ff.scale = Vector2(4, 4)
	ff.position = Vector2(480, 270)
	add_child(ff)
	ff.play("idle")
	_label("WASD / Panah = jalan     E = interaksi     Shift (tahan) = merunduk", 340, 18, Color("c8c8d0"))
	_label("Tahap 1: cari kunci, kapak, dan APAR, lalu selamatkan 3 korban", 370, 18, Color("c8c8d0"))
	var b := Button.new()
	b.text = "MULAI"
	b.size = Vector2(200, 50)
	b.position = Vector2(380, 430)
	b.pressed.connect(_start)
	add_child(b)
	b.grab_focus()

func _start() -> void:
	get_tree().change_scene_to_file("res://scenes/cutscene_intro.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_start()
