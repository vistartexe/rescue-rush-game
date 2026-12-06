
extends Node2D

const SAVE_PATH := "user://rescue_rush.cfg"
const PAR_3 := 150.0
const PAR_2 := 240.0

@export var next_scene := "res://scenes/level_1/cutscene_end.tscn"
@export var level_rect := Rect2(-420, 0, 2240, 340)
@export var rescue_spot := Vector2(-90, 300)

var delivered := 0
var total := 0
var finished := false
var elapsed := 0.0

@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = $HUD

func _ready() -> void:
	add_to_group("level")

	total = get_tree().get_nodes_in_group("victim").size()

	player.set_limits(level_rect)
	player.footsteps = true

	# Ambience api selama gameplay Level 1
	Audio1.fire_start("big", -11.0)

	# Koneksi sinyal Player
	player.message.connect(hud.say)
	player.hint_changed.connect(hud.set_hint)

	player.inventory_changed.connect(func(i: Array) -> void:
		hud.set_items(i)
	)

	player.life_lost.connect(_on_life_lost)

	# Update HUD ketika nyawa bertambah dari Heart Pickup
	player.lives_changed.connect(hud.set_lives)

	player.died.connect(_on_died)

	hud.set_lives(player.lives)
	hud.set_items(player.items)
	hud.set_stars(3)

	_status()

	hud.say(
		"Selamatkan %d korban! A/D jalan, W lompat/tangga, E interaksi, F semprot APAR, Shift merunduk. Kamu punya 3 nyawa!" % total,
		7.0
	)

func _status() -> void:
	hud.set_status("Korban: %d/%d" % [delivered, total])

func _stars_for(t: float) -> int:
	if t <= PAR_3:
		return 3
	if t <= PAR_2:
		return 2
	return 1

func _process(delta: float) -> void:
	hud.set_flash(player.flash)

	if player.dead or finished:
		return

	# Hentikan ambience jika semua api padam
	if get_tree().get_nodes_in_group("fire").is_empty():
		Audio1.stop_fire()

	elapsed += delta
	hud.set_time(elapsed)
	hud.set_stars(_stars_for(elapsed))

	if player.global_position.y > level_rect.end.y + 120.0:
		player.kill("Kamu terjatuh!", true)

func _on_life_lost(lives_left: int, reason: String) -> void:
	hud.set_lives(lives_left)

	if lives_left > 0:
		hud.say(
			"%s Nyawa tersisa: %d. Kembali ke titik awal." % [reason, lives_left],
			3.5
		)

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
	_status()

	# SFX keberhasilan penyelamatan
	Audio1.play_sfx(
		"res://assets/RESCUE_RUSH_assets/audio/rescue_success.wav",
		-4.0
	)

	hud.say(
		"%s selamat! (%d/%d)" % [v.victim_name, delivered, total],
		3.0
	)

	if delivered >= total and not finished:
		finished = true
		Audio1.stop_fire()
		_save_result(_stars_for(elapsed))

		await get_tree().create_timer(1.8).timeout
		get_tree().change_scene_to_file(next_scene)

func _on_died() -> void:
	Audio1.stop_fire()

	hud.show_end(
		"GAME OVER\n\nNyawa kamu habis.\nAsap kebakaran sangat berbahaya, bahkan lebih berbahaya daripada api.\nMerunduklah, dan tutup hidung dengan kain basah.\n\n[R] Coba lagi    [Esc] Menu"
	)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")

func _exit_tree() -> void:
	Audio1.stop_fire()
