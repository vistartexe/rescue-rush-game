extends Node2D
## Pengatur Level 3 (Bendungan Jebol dan Banjir).
## Alur: cutscene intro -> game -> laporan hasil (Restart / Lanjutkan) -> edukasi -> menu.

const SAVE_PATH := "user://rescue_rush.cfg"

@export var time_limit: float = 300.0    # batas waktu misi (detik). Habis = misi berakhir
@export var star_time: float = 300.0      # 3 bintang: semua selamat <= 5:00
@export var star_time_2: float = 360.0    # 2 bintang: semua selamat <= 6:00
@export var star_on_texture: Texture2D   # gambar bintang menyala (star_rating_00)
@export var star_off_texture: Texture2D  # gambar bintang mati (star_rating_01)
@export_file("*.tscn") var edukasi_scene: String = "res://scenes/level_3_flood/edukasi_level_3.tscn"
@export_file("*.tscn") var intro_scene: String = "res://scenes/level_3_flood/cutscene_level_3.tscn"
@export_file("*.tscn") var menu_scene: String = "res://scenes/shared/menu.tscn"
@export var play_intro_first: bool = true   # matikan kalau mau langsung tes gameplay

@onready var boat = $Boat
@onready var posko = $Posko
@onready var hud_visual = get_node_or_null("HUD/HudVisual")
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
var _leaving: bool = false       # sedang pindah scene, abaikan tombol
var _report_open: bool = false   # laporan hasil sudah bisa dipakai
var _restart_button: Button
var _continue_button: Button
var _message_time: float = 0.0


func _ready() -> void:
	# Intro belum ditonton: putar cutscene dulu.
	if play_intro_first and not Engine.has_meta("level3_intro_done") and ResourceLoader.exists(intro_scene):
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(intro_scene)
		return

	# Suara: hujan, petir acak, aliran air, dan mesin perahu.
	Audio.stop_all()
	Audio.start_storm(2)
	Audio.engine_start()

	total_victims = get_tree().get_nodes_in_group("flood_victim").size()
	_layout_result_panel()
	_build_report_buttons()
	result_panel.visible = false
	boat.passengers_changed.connect(_on_boat_changed)
	boat.health_changed.connect(_on_boat_changed)
	boat.message.connect(_show_message)
	boat.destroyed.connect(_on_boat_destroyed)
	_refresh_status()
	_update_timer_label()
	_show_message("A/D gerak, W/S pindah antar 3 jalur, E tolong korban. Waktu terus berjalan, cepatlah!", 7.0)

# Mengatur posisi, ukuran, font, dan warna isi panel hasil.
# Mengatur posisi, ukuran, font, dan warna isi panel hasil.
func _layout_result_panel() -> void:
	var cx: float = 480.0   # tengah layar = tengah panel

	var background = get_node_or_null("HUD/ResultPanel/Background")
	if background != null:
		background.position = Vector2(cx, 270.0)
		background.scale = Vector2(5.0, 5.0)

	# Tiga bintang di bawah strip judul.
	for i in range(stars.size()):
		stars[i].position = Vector2(cx - 70.0 + 70.0 * i, 214.0)
		stars[i].scale = Vector2(3.0, 3.0)

	var dark_brown := Color(0.17, 0.1, 0.05)

	# Judul tepat di tengah strip oranye.
	title_label.size = Vector2(456.0, 40.0)
	title_label.position = Vector2(cx - 228.0, 128.0)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", Color.WHITE)
	title_label.add_theme_color_override("font_outline_color", dark_brown)
	title_label.add_theme_constant_override("outline_size", 4)

	# Empat baris hasil di bawah bintang, dengan jarak antar baris.
	detail_label.size = Vector2(480.0, 100.0)
	detail_label.position = Vector2(cx - 240.0, 256.0)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_label.add_theme_font_size_override("font_size", 14)
	detail_label.add_theme_constant_override("line_spacing", 6)
	detail_label.add_theme_color_override("font_color", dark_brown)


# Membuat tombol Restart dan Lanjutkan di dalam panel hasil.
func _build_report_buttons() -> void:
	var cx: float = 480.0
	var button_size := Vector2(190.0, 34.0)
	var gap: float = 20.0   # jarak antar tombol
	_restart_button = _make_button("Restart (R)", Vector2(cx - gap * 0.5 - button_size.x, 362.0), button_size, Color("8a5a2b"))
	_continue_button = _make_button("Lanjutkan (Enter)", Vector2(cx + gap * 0.5, 362.0), button_size, Color("e07b1a"))
	_restart_button.pressed.connect(_on_restart)
	_continue_button.pressed.connect(_on_continue)


func _make_button(label_text: String, pos: Vector2, button_size: Vector2, color: Color) -> Button:
	var b := Button.new()
	b.text = label_text
	b.position = pos
	b.size = button_size
	b.focus_mode = Control.FOCUS_NONE   # supaya Spasi/Enter tidak menekan tombol dua kali
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1.0, 1.0, 1.0, 0.5))
	b.add_theme_stylebox_override("normal", _button_style(color))
	b.add_theme_stylebox_override("hover", _button_style(color.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", _button_style(color.darkened(0.2)))
	b.add_theme_stylebox_override("disabled", _button_style(color.darkened(0.4)))
	result_panel.add_child(b)
	return b


func _button_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = Color(0.17, 0.1, 0.05)
	s.set_border_width_all(3)
	return s


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _leaving:
		return
	if finished:
		# Laporan hasil: R = Restart, Enter = Lanjutkan.
		if not _report_open:
			return
		if key.keycode == KEY_R:
			_on_restart()
		elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
			_on_continue()
	elif key.keycode == KEY_R:
		_on_restart()


func _on_restart() -> void:
	if _leaving:
		return
	_leaving = true
	Audio.stop_all()
	get_tree().reload_current_scene()


func _on_continue() -> void:
	if _leaving:
		return
	_leaving = true
	Audio.stop_all()
	if ResourceLoader.exists(edukasi_scene):
		get_tree().change_scene_to_file(edukasi_scene)
	elif ResourceLoader.exists(menu_scene):
		get_tree().change_scene_to_file(menu_scene)
	else:
		_leaving = false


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
	# Perahu tiba di posko membawa korban -> turunkan dan hitung selamat.
	if boat.passengers.size() > 0 and posko.is_boat_in_range(boat):
		var delivered: int = boat.unload_passengers()
		posko.add_evacuees(delivered)
		saved_victims += delivered
		_refresh_status()
		_show_message("%d korban diantar ke posko!" % delivered, 3.0)
		Audio.rescue_success()
		if saved_victims >= total_victims:
			_end_mission(false)


func _on_boat_changed(_a: int, _b: int) -> void:
	_refresh_status()


func _on_boat_destroyed() -> void:
	_end_mission(true)


# Mengakhiri misi: bekukan permainan lalu tampilkan laporan hasil.
func _end_mission(destroyed: bool) -> void:
	if finished:
		return
	finished = true

	# Bekukan perahu, korban, dan rintangan (kalau node-nya ada).
	for node_name in ["Boat", "Korban", "Rintangan", "Posko", "Rumah"]:
		var node := get_node_or_null(node_name)
		if node != null:
			node.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			push_warning("Node '%s' tidak ditemukan di Level3." % node_name)

	message_label.text = ""
	if destroyed or saved_victims < total_victims:
		Audio.lose()
	else:
		Audio.win()
	_fill_report(destroyed, saved_victims, total_victims, elapsed)
	_enable_report_buttons()

# Tombol baru aktif sebentar setelah laporan muncul, supaya tidak tertekan tidak sengaja.
func _enable_report_buttons() -> void:
	await get_tree().create_timer(0.8).timeout
	_report_open = true
	_restart_button.disabled = false
	_continue_button.disabled = false


# Menghitung bintang dan mengisi panel laporan hasil.
func _fill_report(destroyed: bool, saved: int, total: int, time_used: float) -> void:
	var all_saved: bool = (not destroyed) and saved >= total
	var star_2: bool = all_saved and time_used <= star_time_2
	var star_3: bool = all_saved and time_used <= star_time
	var earned: Array = [all_saved, star_2, star_3]
	var count: int = 0
	for ok in earned:
		if ok:
			count += 1
	_save_result(count, time_used)

	for i in range(stars.size()):
		if star_on_texture != null and star_off_texture != null:
			stars[i].texture = star_on_texture if earned[i] else star_off_texture

	if destroyed:
		title_label.text = "PERAHU HANCUR - MISI GAGAL"
	elif all_saved:
		title_label.text = "MISI SELESAI"
	elif saved >= 1:
		title_label.text = "WAKTU HABIS"
	else:
		title_label.text = "MISI GAGAL"

	detail_label.text = "1. Semua selamat (%d/%d): %s\n2. Semua selamat dalam %s: %s\n3. Semua selamat dalam %s: %s\nWaktumu: %s" % [
		saved, total, _yes_no(all_saved),
		_fmt(star_time_2), _yes_no(star_2),
		_fmt(star_time), _yes_no(star_3),
		_fmt(time_used),
	]

	_restart_button.disabled = true
	_continue_button.disabled = true
	result_panel.visible = true


# Simpan bintang terbaik Level 3 supaya muncul di halaman pilih misi.
func _save_result(n: int, time_used: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var best: int = int(cfg.get_value("level3", "stars", 0))
	var best_t: float = float(cfg.get_value("level3", "best_time", 99999.0))
	if n > best:
		cfg.set_value("level3", "stars", n)
	if n > 0 and time_used < best_t:
		cfg.set_value("level3", "best_time", time_used)
	cfg.set_value("level3", "last_stars", n)
	cfg.set_value("level3", "last_time", time_used)
	cfg.save(SAVE_PATH)


func _yes_no(value: bool) -> String:
	return "YA" if value else "BELUM"


func _fmt(t: float) -> String:
	return "%d:%02d" % [int(t / 60.0), int(t) % 60]


func _update_timer_label() -> void:
	# Timer menghitung naik dari 0:00 sesuai lama waktu bermain.
	var shown: int = int(elapsed)
	var minutes: int = floori(shown / 60.0)
	var seconds: int = shown % 60
	var remaining: float = time_limit - elapsed
	timer_label.text = "Waktu: %d:%02d" % [minutes, seconds]
	timer_label.visible = hud_visual == null   # label lama disembunyikan kalau HUD baru ada
	if remaining <= 30.0:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	if hud_visual != null:
		hud_visual.set_time("%d:%02d" % [minutes, seconds], remaining <= 30.0)


func _refresh_status() -> void:
	status_label.text = "Di perahu: %d/%d    Selamat: %d/%d    Nyawa: %d/%d" % [
		boat.passengers.size(), boat.capacity,
		saved_victims, total_victims,
		boat.health, boat.max_health
	]
	status_label.visible = hud_visual == null   # label lama disembunyikan kalau HUD baru ada
	if hud_visual != null:
		hud_visual.set_health(boat.health, boat.max_health)
		hud_visual.set_progress(saved_victims, total_victims)
		hud_visual.set_carry(boat.passengers.size(), boat.capacity)


func _show_message(text: String, seconds: float = 2.5) -> void:
	message_label.text = text
	_message_time = seconds
