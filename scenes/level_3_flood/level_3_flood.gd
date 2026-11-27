extends Node2D
## Pengatur Level 3 (Bendungan Jebol dan Banjir).
## Timer, sistem 3 bintang, dan panel hasil.

@export var time_limit: float = 240.0    # batas waktu misi (detik). Habis = misi berakhir
@export var star_time: float = 150.0     # semua selamat sebelum detik ini = bintang "Cepat"
@export var star_on_texture: Texture2D   # gambar bintang menyala (star_rating_00)
@export var star_off_texture: Texture2D  # gambar bintang mati (star_rating_01)
@export_file("*.tscn") var edukasi_scene: String = "res://scenes/level_3_flood/edukasi_level_3.tscn"
@export var play_intro_first: bool = true   # matikan kalau mau langsung tes gameplay
@export_file("*.tscn") var intro_scene: String = "res://scenes/level_3_flood/cutscene_level_3.tscn"

@onready var boat = $Boat
@onready var posko = $Posko
@onready var status_label: Label = $HUD/StatusLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var timer_label: Label = $HUD/TimerLabel
@onready var result_panel: Node2D = $HUD/ResultPanel
@onready var title_label: Label = $HUD/ResultPanel/TitleLabel
@onready var detail_label: Label = $HUD/ResultPanel/DetailLabel
@onready var stars: Array = [
	$HUD/ResultPanel/Star1,
	$HUD/ResultPanel/Star2,
	$HUD/ResultPanel/Star3,
]

var total_victims: int = 0
var saved_victims: int = 0
var elapsed: float = 0.0
var finished: bool = false
var _message_time: float = 0.0


func _ready() -> void:
	# Kalau intro belum ditonton, putar cutscene dulu.
	if play_intro_first and not Engine.has_meta("level3_intro_done") and ResourceLoader.exists(intro_scene):
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(intro_scene)
		return

	total_victims = get_tree().get_nodes_in_group("flood_victim").size()
	_layout_result_panel()
	result_panel.visible = false
	boat.passengers_changed.connect(_on_boat_changed)
	boat.health_changed.connect(_on_boat_changed)
	boat.message.connect(_show_message)
	boat.destroyed.connect(_on_boat_destroyed)
	_refresh_status()
	_update_timer_label()
	_show_message("A/D gerak, W/S pindah jalur, E tolong korban. Waktu terbatas!", 7.0)


# Mengatur posisi, ukuran, font, dan warna isi panel hasil.
func _layout_result_panel() -> void:
	var background = get_node_or_null("HUD/ResultPanel/Background")
	if background != null:
		background.position = Vector2(480.0, 270.0)
		background.scale = Vector2(4.0, 4.0)

	for i in range(stars.size()):
		stars[i].position = Vector2(416.0 + 64.0 * i, 236.0)
		stars[i].scale = Vector2(2.5, 2.5)

	var dark_brown := Color(0.17, 0.1, 0.05)

	title_label.position = Vector2(292.0, 150.0)
	title_label.size = Vector2(376.0, 40.0)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.add_theme_color_override("font_color", Color.WHITE)
	title_label.add_theme_color_override("font_outline_color", dark_brown)
	title_label.add_theme_constant_override("outline_size", 4)

	detail_label.position = Vector2(292.0, 268.0)
	detail_label.size = Vector2(376.0, 112.0)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_label.add_theme_font_size_override("font_size", 14)
	detail_label.add_theme_color_override("font_color", dark_brown)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_R:
		get_tree().reload_current_scene()
	elif finished and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER):
		if ResourceLoader.exists(edukasi_scene):
			get_tree().change_scene_to_file(edukasi_scene)


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			message_label.text = ""

	if finished:
		return

	elapsed += delta
	_update_timer_label()
	if elapsed >= time_limit:
		_end_mission(false)
		return

	# Perahu tiba di posko membawa korban -> turunkan dan hitung selamat.
	if boat.passengers.size() > 0 and posko.is_boat_in_range(boat):
		var delivered: int = boat.unload_passengers()
		saved_victims += delivered
		_refresh_status()
		_show_message("%d korban diantar ke posko!" % delivered, 3.0)
		if saved_victims >= total_victims:
			_end_mission(false)


func _on_boat_changed(_a: int, _b: int) -> void:
	_refresh_status()


func _on_boat_destroyed() -> void:
	_end_mission(true)


# Mengakhiri misi, menghitung bintang, lalu menampilkan panel hasil.
func _end_mission(destroyed: bool) -> void:
	if finished:
		return
	finished = true

	# Bekukan perahu, korban, dan rintangan (kalau node-nya ada).
	for node_name in ["Boat", "Korban", "Rintangan"]:
		var node := get_node_or_null(node_name)
		if node != null:
			node.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			push_warning("Node '%s' tidak ditemukan di Level3." % node_name)

	var all_saved: bool = saved_victims >= total_victims
	var star_done: bool = (not destroyed) and saved_victims >= 1
	var star_all: bool = (not destroyed) and all_saved
	var star_fast: bool = star_all and elapsed <= star_time
	var earned: Array = [star_done, star_all, star_fast]

	for i in range(stars.size()):
		if star_on_texture != null and star_off_texture != null:
			stars[i].texture = star_on_texture if earned[i] else star_off_texture

	if destroyed:
		title_label.text = "PERAHU HANCUR - MISI GAGAL"
	elif all_saved:
		title_label.text = "MISI SELESAI"
	elif saved_victims >= 1:
		title_label.text = "WAKTU HABIS"
	else:
		title_label.text = "MISI GAGAL"

	detail_label.text = "1. Misi selesai: %s\n2. Semua selamat (%d/%d): %s\n3. Cepat (maks %d dtk): %s\nWaktumu: %d dtk\nTekan R untuk main lagi" % [
		_yes_no(star_done),
		saved_victims, total_victims, _yes_no(star_all),
		int(star_time), _yes_no(star_fast),
		int(elapsed),
	]

	message_label.text = ""
	result_panel.visible = true


func _yes_no(value: bool) -> String:
	return "YA" if value else "BELUM"


func _update_timer_label() -> void:
	var t: int = maxi(ceili(time_limit - elapsed), 0)
	var minutes: int = floori(t / 60.0)
	var seconds: int = t % 60
	timer_label.text = "Waktu: %d:%02d" % [minutes, seconds]
	if t <= 30:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))


func _refresh_status() -> void:
	status_label.text = "Di perahu: %d/%d    Selamat: %d/%d    Nyawa: %d/%d" % [
		boat.passengers.size(), boat.capacity,
		saved_victims, total_victims,
		boat.health, boat.max_health
	]


func _show_message(text: String, seconds: float = 2.5) -> void:
	message_label.text = text
	_message_time = seconds
