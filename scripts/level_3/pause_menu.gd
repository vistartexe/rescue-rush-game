extends CanvasLayer
## Menu jeda Level 3. Esc = jeda/lanjut, R = main ulang, M = kembali ke menu.

@export_file("*.tscn") var menu_scene: String = "res://scenes/shared/menu.tscn"

var _root: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # tetap menerima tombol saat game dijeda
	layer = 20

	_root = Control.new()
	_root.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.size = Vector2(960.0, 540.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(280.0, 170.0)
	panel.size = Vector2(400.0, 200.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.16, 0.33, 0.95)
	style.border_color = Color(0.97, 0.91, 0.79)
	style.set_border_width_all(4)
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)

	var title := Label.new()
	title.position = Vector2(0.0, 18.0)
	title.size = Vector2(400.0, 36.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "DIJEDA"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("ffb55a"))
	panel.add_child(title)

	var body := Label.new()
	body.position = Vector2(0.0, 70.0)
	body.size = Vector2(400.0, 110.0)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.text = "Esc  -  lanjut main\nR  -  main ulang\nM  -  kembali ke menu"
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color("f7e9c9"))
	panel.add_child(body)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	# Tidak bisa dijeda saat laporan hasil atau saat misi sudah berakhir.
	if Engine.has_meta("level3_result"):
		return
	var level := get_tree().current_scene   # PauseMenu ada di dalam HUD, jadi get_parent() bukan level
	if level != null and level.get("finished") == true:
		return

	if key.keycode == KEY_ESCAPE:
		_set_paused(not get_tree().paused)
	elif get_tree().paused and key.keycode == KEY_R:
		_set_paused(false)
		get_tree().reload_current_scene()
	elif get_tree().paused and key.keycode == KEY_M:
		_set_paused(false)
		Audio.stop_all()
		for meta_name in ["level3_result", "level3_intro_done"]:
			if Engine.has_meta(meta_name):
				Engine.remove_meta(meta_name)
		if ResourceLoader.exists(menu_scene):
			get_tree().change_scene_to_file(menu_scene)


func _set_paused(value: bool) -> void:
	get_tree().paused = value
	_root.visible = value
