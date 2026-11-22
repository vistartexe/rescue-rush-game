extends Node2D
# Cutscene: mode "intro" (anak main api -> kebakaran) dan "end" (rumah rubuh).

const Util = preload("res://scripts/util.gd")
@export var mode := "intro"
const GROUND := 470.0
const HX := 572.0        # posisi kiri rumah
const S := 4.0           # skala rumah

var objtex: Texture2D
var world: Node2D
var house: Sprite2D
var fires: Array = []
var steps: Array = []
var step_i := 0
var t := 0.0
var shake := 0.0
var label: Label
var overlay: ColorRect
var l_edu: Label
var kid: AnimatedSprite2D
var siren: Sprite2D
var phone: Sprite2D
var done := false

func _ready() -> void:
	objtex = load("res://assets/objects.png")
	world = Node2D.new()
	add_child(world)
	_rect(Vector2(0, 0), Vector2(960, 540), Color("14182e"))
	_rect(Vector2(0, GROUND - 6), Vector2(960, 120), Color("2a4a2a"))
	_rect(Vector2(0, GROUND - 6), Vector2(960, 6), Color("3a6a3a"))
	house = Sprite2D.new()
	house.texture = load("res://assets/house_kuning.png")
	house.region_enabled = true
	house.centered = false
	house.scale = Vector2(S, S)
	house.position = Vector2(HX, GROUND - 96.0 * S)
	world.add_child(house)
	_stage(0)
	_build_ui()
	if mode == "intro":
		_setup_intro()
	else:
		_setup_end()

func _rect(pos: Vector2, size: Vector2, col: Color) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = col
	world.add_child(r)

func _stage(i: int) -> void:
	house.region_rect = Rect2(i * 64, 0, 64, 96)

func _anim(path: String, cw: int, defs: Array, pos: Vector2, sc: float, off: Vector2) -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Util.make_frames(path, cw, cw if cw != 40 else 40, defs)
	a.centered = false
	a.offset = off
	a.scale = Vector2(sc, sc)
	a.position = pos
	world.add_child(a)
	a.play(defs[0][0])
	return a

func _add_fire(lx: float, ly: float, sc: float) -> void:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Util.make_frames("res://assets/fire.png", 32, 32, [["burn", 0, 0, 5, 8.0]])
	a.centered = false
	a.offset = Vector2(-16, -31)
	a.scale = Vector2(sc, sc)
	a.position = house.position + Vector2(lx, ly) * S
	world.add_child(a)
	a.play("burn")
	a.frame = randi() % 5
	fires.append(a)

func _clear_fires(keep := 0) -> void:
	while fires.size() > keep:
		var f: AnimatedSprite2D = fires.pop_back()
		var tw := f.create_tween()
		tw.tween_property(f, "modulate:a", 0.0, 0.6)
		tw.tween_callback(f.queue_free)

func _smoke(pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = objtex
	s.region_enabled = true
	s.region_rect = Rect2((randi() % 4) * 32, 128, 32, 32)
	s.scale = Vector2(S, S)
	world.add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_callback(func() -> void:
		s.position = pos
		s.modulate.a = 0.55)
	tw.tween_property(s, "position:y", pos.y - 190.0, 3.2)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 3.2)

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var panel := ColorRect.new()
	panel.color = Color(0, 0, 0, 0.6)
	panel.position = Vector2(0, 452)
	panel.size = Vector2(960, 88)
	ui.add_child(panel)
	label = Label.new()
	label.position = Vector2(40, 462)
	label.size = Vector2(880, 70)
	label.add_theme_font_size_override("font_size", 22)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	ui.add_child(label)
	var hint := Label.new()
	hint.text = "Enter / Spasi: lewati"
	hint.position = Vector2(760, 10)
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1, 1, 1, 0.6)
	ui.add_child(hint)
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.85)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	ui.add_child(overlay)
	l_edu = Label.new()
	l_edu.set_anchors_preset(Control.PRESET_FULL_RECT)
	l_edu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_edu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_edu.autowrap_mode = TextServer.AUTOWRAP_WORD
	l_edu.add_theme_font_size_override("font_size", 22)
	overlay.add_child(l_edu)

func _say(text: String) -> void:
	label.text = text

func _at(time: float, fn: Callable) -> void:
	steps.append({"t": time, "fn": fn})

# ------------------------------------------------------------ intro
func _setup_intro() -> void:
	kid = _anim("res://assets/npc.png", 40, [["play", 6, 10, 4, 6.0], ["panic", 6, 2, 2, 6.0]], Vector2(430, GROUND), 4.0, Vector2(-20, -39))
	siren = Sprite2D.new()
	siren.texture = load("res://assets/scene_ui.png")
	siren.region_enabled = true
	siren.region_rect = Rect2(0, 0, 32, 32)
	siren.scale = Vector2(4, 4)
	siren.position = Vector2(70, 80)
	siren.visible = false
	world.add_child(siren)
	phone = Sprite2D.new()
	phone.texture = load("res://assets/scene_ui.png")
	phone.region_enabled = true
	phone.region_rect = Rect2(0, 32, 32, 32)
	phone.scale = Vector2(4, 4)
	phone.position = Vector2(180, 80)
	phone.visible = false
	world.add_child(phone)
	_at(0.2, func() -> void: _say("Di sebuah rumah, seorang anak bermain korek api sendirian..."))
	_at(3.5, func() -> void:
		_say("Api menyambar gorden!")
		kid.play("panic")
		_add_fire(20, 56, 3.2)
		shake = 0.3)
	_at(6.0, func() -> void:
		_say("Api menyebar dengan cepat. Keluarga terjebak di dalam rumah!")
		_stage(1)
		_add_fire(42, 52, 3.6)
		_add_fire(40, 82, 3.0)
		_smoke(house.position + Vector2(20, 40) * S))
	_at(9.0, func() -> void:
		_say("Orang tua terlalu banyak menghirup asap lalu pingsan. Asap lebih berbahaya daripada api!")
		_add_fire(30, 30, 4.4)
		_smoke(house.position + Vector2(44, 30) * S)
		shake = 0.4)
	_at(12.5, func() -> void:
		_say("Tetangga syok dan langsung menelepon pemadam kebakaran: 113!")
		phone.visible = true)
	_at(15.5, func() -> void:
		_say("Sirine berbunyi. Pemadam kebakaran, bergegas!")
		siren.visible = true)
	_at(18.5, func() -> void: _go_level())

func _go_level() -> void:
	if done:
		return
	done = true
	get_tree().change_scene_to_file("res://scenes/level_1.tscn")

# ------------------------------------------------------------ ending
func _setup_end() -> void:
	var truck := Sprite2D.new()
	truck.texture = load("res://assets/truck.png")
	truck.region_enabled = true
	truck.region_rect = Rect2(0, 0, 64, 32)
	truck.centered = false
	truck.scale = Vector2(3, 3)
	truck.position = Vector2(24, GROUND - 96.0)
	world.add_child(truck)
	var rows := [6, 3, 0]
	for i in range(3):
		_anim("res://assets/npc.png", 40, [["idle", rows[i], 0, 2, 2.0]], Vector2(300 + i * 70, GROUND), 3.0, Vector2(-20, -39))
	_anim("res://assets/firefighter.png", 32, [["idle", 0, 0, 8, 6.0]], Vector2(515, GROUND), 3.0, Vector2(-16, -31))
	_stage(1)
	for p in [Vector2(20, 56), Vector2(42, 52), Vector2(40, 82), Vector2(18, 88), Vector2(30, 30), Vector2(46, 32)]:
		_add_fire(p.x, p.y, 3.6)
	_at(0.2, func() -> void: _say("Semua korban berhasil diselamatkan!"))
	_at(3.0, func() -> void:
		_say("Api terus membesar dan melahap seluruh rumah...")
		_stage(2)
		_smoke(house.position + Vector2(34, 28) * S)
		shake = 0.3)
	_at(6.0, func() -> void:
		_stage(3)
		shake = 0.5)
	_at(8.0, func() -> void:
		_say("Lantai atas runtuh...")
		_stage(4)
		_clear_fires(3)
		shake = 1.2)
	_at(9.6, func() -> void:
		_stage(5)
		_clear_fires(0)
		shake = 1.0
		_add_fire(30, 90, 2.2)
		_add_fire(44, 92, 1.6)
		_smoke(house.position + Vector2(32, 70) * S))
	_at(11.5, func() -> void: _say("Rumah itu rubuh, tetapi semua orang selamat."))
	_at(15.0, func() -> void: _edu())

func _edu() -> void:
	done = true
	overlay.visible = true
	l_edu.text = "MISI SELESAI!\n\nIngat saat terjadi kebakaran:\n- Tetap tenang, merunduk, dan hindari asap\n- Keluar lewat jalan teraman, jangan kembali ke dalam\n- Segera telepon pemadam kebakaran: 113\n- Jangan bermain korek api dan lilin\n\n[R] Main lagi     [Esc] Menu"

# ------------------------------------------------------------ loop
func _process(delta: float) -> void:
	t += delta
	while step_i < steps.size() and t >= float(steps[step_i]["t"]):
		(steps[step_i]["fn"] as Callable).call()
		step_i += 1
	if shake > 0.0:
		shake = max(0.0, shake - delta)
		world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 10.0
	else:
		world.position = Vector2.ZERO
	if siren != null and siren.visible:
		siren.region_rect = Rect2((int(t * 6.0) % 4) * 32, 0, 32, 32)
	if phone != null and phone.visible:
		phone.region_rect = Rect2((int(t * 4.0) % 3) * 32, 32, 32, 32)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if mode == "intro" and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_go_level()
	elif mode == "end" and not overlay.visible and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_edu()
	elif mode == "end" and overlay.visible and event.keycode == KEY_R:
		get_tree().change_scene_to_file("res://scenes/cutscene_intro.tscn")
	elif event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
