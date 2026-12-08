extends Node2D
# Skrip level. Tambahkan Player, HUD, korban, pintu, dll sebagai node di editor.

const SAVE_PATH := "user://rescue_rush.cfg"
# Batas waktu bintang (detik): 3 bintang <= PAR_3, 2 bintang <= PAR_2,
# dan 1 bintang setelah semua korban selamat.
const PAR_3 := 240.0   # 4:00  (3 bintang = lebih cepat, lebih sulit)
const PAR_2 := 300.0   # 5:00  (2 bintang = lebih longgar)

const Sfx = preload("res://scripts/shared/sfx.gd")
# Suara tangisan korban per jenis (nama korban -> berkas @victim_help_cry_<jenis>)
const VICTIM_CRY := {"Ayah": "man", "Kakek": "man", "Ibu": "woman", "Kakak": "woman", "Korban": "woman", "Anak": "kid"}
const FIRE_AMB_DB := -9.0

@export var next_scene := "res://scenes/level_1/cutscene_end.tscn"
@export var level_rect := Rect2(-420, 0, 2240, 340)
@export var rescue_spot := Vector2(-90, 300)

var delivered := 0
var total := 0
var finished := false
var elapsed := 0.0
var _spray_snd: AudioStreamPlayer = null
var _fire_loop_on := false
var _fire_check_t := 0.0
var _cry_t := 5.0

@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = $HUD

func _ready() -> void:
	add_to_group("level")
	total = get_tree().get_nodes_in_group("victim").size()
	player.set_limits(level_rect)
	player.footsteps = true      # bunyi langkah, lompat, dan naik tangga
	player.message.connect(hud.say)
	player.hint_changed.connect(hud.set_hint)
	player.inventory_changed.connect(func(i: Array) -> void:
		hud.set_items(i))
	player.life_lost.connect(_on_life_lost)
	player.died.connect(_on_died)
	hud.set_lives(player.lives)
	hud.set_items(player.items)
	hud.set_stars(3)
	_status()
	_start_ambience()
	hud.say("Selamatkan %d korban! A/D jalan, W lompat/tangga, E interaksi, F semprot APAR, Shift merunduk. Kamu punya 3 nyawa!" % total, 7.0)

func _status() -> void:
	hud.set_status("Korban: %d/%d" % [delivered, total])

func _stars_for(t: float) -> int:
	if t <= PAR_3:
		return 3
	if t <= PAR_2:
		return 2
	return 1

func _start_ambience() -> void:
	var amb := get_node_or_null("/root/Audio1")
	if amb != null:
		amb.fire_start("medium", FIRE_AMB_DB)       # api menyala sepanjang level
		_fire_loop_on = true
	# sirene truk damkar di kejauhan, memudar setelah beberapa detik
	var sir := Sfx.loop(self, "@alarm_siren_loop", -26.0)
	if sir != null:
		var tw := create_tween()
		tw.tween_interval(6.0)
		tw.tween_callback(func() -> void: Sfx.stop(sir, 3.0))

func _stop_ambience() -> void:
	var amb := get_node_or_null("/root/Audio1")
	if amb != null:
		amb.stop_fire()
	_fire_loop_on = false
	if _spray_snd != null:
		Sfx.stop(_spray_snd, 0.1)
		_spray_snd = null

func _exit_tree() -> void:
	_stop_ambience()

func _update_fire_loop() -> void:
	if not _fire_loop_on:
		return
	for f in get_tree().get_nodes_in_group("fire"):
		if not bool(f.get("out")):
			return
	_stop_ambience()      # semua api padam -> suara api berhenti

func _update_spray_sound() -> void:
	var spraying: bool = player.water.emitting and not player.dead
	if spraying and _spray_snd == null:
		_spray_snd = Sfx.loop(self, "@water_flow_loop", -10.0)
	elif not spraying and _spray_snd != null:
		Sfx.stop(_spray_snd, 0.15)
		_spray_snd = null

func _victim_cry() -> void:
	var best: Node2D = null
	var best_d := 600.0
	for v in get_tree().get_nodes_in_group("victim"):
		if bool(v.get("delivered")) or bool(v.get("carried")):
			continue
		var d := absf((v as Node2D).global_position.x - player.global_position.x)
		if d < best_d:
			best_d = d
			best = v as Node2D
	if best == null:
		return
	var kind: String = VICTIM_CRY.get(String(best.get("victim_name")), "man")
	Sfx.play(self, "@victim_help_cry_" + kind, -6.0 - best_d / 90.0)

func _process(delta: float) -> void:
	hud.set_flash(player.flash)
	_update_spray_sound()
	if player.dead or finished:
		return
	elapsed += delta
	_fire_check_t -= delta
	if _fire_check_t <= 0.0:
		_fire_check_t = 0.5
		_update_fire_loop()
	_cry_t -= delta
	if _cry_t <= 0.0:
		_cry_t = randf_range(9.0, 14.0)
		_victim_cry()
	hud.set_time(elapsed)
	hud.set_stars(_stars_for(elapsed))
	if player.global_position.y > level_rect.end.y + 120.0:
		player.kill("Kamu terjatuh!", true)

func _on_life_lost(lives_left: int, reason: String) -> void:
	Sfx.play(self, "hurt", -2.0)
	hud.set_lives(lives_left)
	if lives_left > 0:
		hud.say("%s Nyawa tersisa: %d. Kembali ke titik awal." % [reason, lives_left], 3.5)

func _save_result(stars: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var best: int = int(cfg.get_value("level1", "stars", 0))
	var best_t: float = float(cfg.get_value("level1", "best_time", 99999.0))
	if stars > best:
		cfg.set_value("level1", "stars", stars)
	if elapsed < best_t:
		cfg.set_value("level1", "best_time", elapsed)
	cfg.set_value("level1", "last_stars", stars)
	cfg.set_value("level1", "last_time", elapsed)
	cfg.save(SAVE_PATH)

func on_delivered(v: Node) -> void:
	v.deliver(rescue_spot + Vector2(-36.0 * delivered, 0))
	delivered += 1
	if delivered >= total:
		Sfx.play(self, "@win_jingle", -5.0)
	else:
		Sfx.play(self, "@rescue_success", -7.0)
	_status()
	hud.say("%s selamat! (%d/%d)" % [v.victim_name, delivered, total], 3.0)
	if delivered >= total and not finished:
		finished = true
		_save_result(_stars_for(elapsed))
		await get_tree().create_timer(1.8).timeout
		get_tree().change_scene_to_file(next_scene)

func _on_died() -> void:
	_stop_ambience()
	Sfx.play(self, "@lose_jingle", -4.0)
	hud.show_end("GAME OVER\n\nNyawa kamu habis.\nAsap kebakaran sangat berbahaya, bahkan lebih berbahaya daripada api.\nMerunduklah, dan tutup hidung dengan kain basah.\n\n[R] Coba lagi    [Esc] Menu")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")
