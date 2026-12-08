extends Node2D
# TAHAP 2 - Gempa Bumi di Sekolah.
# Dunia dibangun di scenes/level_2/level_2.tscn (lihat tree: Latar, Struktur, Ruangan, Barang, Tangga,
# Rintangan, Korban, Catatan, TitikPulih, ZonaKeluar, Pemain, HUD). Script ini hanya mengatur aturan permainan.
# Kontrol: A/D jalan, W/Spasi lompat & naik tangga, E interaksi (gendong / pakai alat).
# Tujuan: masuk ke gedung sekolah yang runtuh, cari semua korban, evakuasi ke posko (kiri).

const Fx = preload("res://scripts/level_2/l2_fx.gd")
const Sfx = preload("res://scripts/shared/sfx.gd")

const L2 := "res://assets/level2/"
const LEVEL_RECT := Rect2(-160, -120, 1960, 460)
const SAVE_PATH := "user://rescue_rush.cfg"
const GY := 300.0
const KILL_Y := 372.0

# Batas waktu bintang (detik), hanya berlaku jika semua korban selamat.
const PAR_3 := 240.0   # 4:00  (3 bintang = lebih cepat, lebih sulit)
const PAR_2 := 300.0   # 5:00  (2 bintang = lebih longgar)

const RESCUE_X := -140.0   # posisi korban pertama setelah diselamatkan (di depan tenda)

@onready var player: CharacterBody2D = $Pemain
@onready var hud: CanvasLayer = $HUD
@onready var checkpoints: Node2D = $TitikPulih
@onready var world: Node2D = self
var cam: Camera2D
var result_layer: CanvasLayer
var ambience: AudioStreamPlayer

var delivered := 0
var total := 0
var finished := false
var running := true
var elapsed := 0.0
var shake := 0.0
var quake_timer := 7.0
var stars := 0
var results_shown := false

func _ready() -> void:
	add_to_group("level")
	total = $Korban.get_child_count()
	cam = player.cam
	player.set_limits(LEVEL_RECT)
	player.message.connect(hud.say)
	player.hint_changed.connect(hud.set_hint)
	player.inventory_changed.connect(func(i: Array) -> void:
		hud.set_items(i))
	player.life_lost.connect(_on_life_lost)
	player.died.connect(_on_died)
	var icon := load(L2 + "sar/sar_icon.png") as Texture2D
	if icon != null:
		hud.set_life_icon(icon)
	# Penghalang -> korban yang tertimpa: korban baru bisa digendong setelah penghalangnya disingkirkan.
	$Rintangan/BetonBuSari.cleared.connect($Korban/BuSari.free_up)
	$Rintangan/BalokDito.cleared.connect($Korban/Dito.free_up)
	ambience = Sfx.loop(self, "wind_loop", -16.0)
	Sfx.play(self, "quake_big", -6.0)
	_status()
	hud.set_lives(player.lives)
	hud.set_items(player.items)
	hud.set_stars(3)
	hud.say("Gempa meruntuhkan sekolah! Masuk ke gedung dan cari %d korban di lorong, kelas, UKS, kantin, lantai 2, dan lantai 3. A/D jalan, W lompat/naik tangga, E interaksi." % total, 8.0)

func _tex(name: String) -> Texture2D:
	var p := L2 + name
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

func _fmt(t: float) -> String:
	return "%d:%02d" % [int(t / 60.0), int(t) % 60]

func _status() -> void:
	hud.set_status("Korban: %d/%d" % [delivered, total])

# ============================================================ loop
func _update_checkpoint() -> void:
	if not player.is_on_floor():
		return
	var best: Node2D = null
	for m in checkpoints.get_children():
		var mk := m as Node2D
		if absf(mk.global_position.y - player.global_position.y) < 30.0 and player.global_position.x >= mk.global_position.x:
			if best == null or mk.global_position.x > best.global_position.x:
				best = mk
	if best != null:
		player.spawn_point = best.global_position

func _process(delta: float) -> void:
	hud.set_flash(player.flash)
	if player.dead or finished:
		cam.offset = Vector2.ZERO
		return
	if running:
		elapsed += delta
		hud.set_time(elapsed)
		hud.set_stars(_stars_for(elapsed))
	_update_checkpoint()
	# jatuh ke retakan = kehilangan 1 nyawa, kembali ke titik pulih terakhir
	if player.global_position.y > KILL_Y:
		player.kill("Kamu jatuh ke retakan lantai!", true, true)
	quake_timer -= delta
	if quake_timer <= 0.0:
		quake_timer = randf_range(6.5, 9.5)
		_aftershock()
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * minf(shake, 1.0) * 6.0
	else:
		cam.offset = Vector2.ZERO

func _on_life_lost(lives_left: int, reason: String) -> void:
	hud.set_lives(lives_left)
	Sfx.play(self, "hurt")
	if lives_left > 0:
		hud.say("%s Nyawa tersisa: %d. Kembali ke titik pulih terakhir." % [reason, lives_left], 3.5)

# ============================================================ gempa susulan
func _ground_y_at(x: float, from_y: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, from_y), Vector2(x, 420), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return 9999.0
	return float((hit["position"] as Vector2).y)

func _wall_between(x: float, y: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(Vector2(player.global_position.x, y), Vector2(x, y), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _aftershock() -> void:
	shake = 1.8
	Sfx.play(self, "aftershock_alert", -6.0)
	Sfx.play(self, "quake_big", -2.0)
	hud.say("GEMPA SUSULAN! Hindari tanda peringatan merah!", 3.0)
	var base := player.global_position.x
	var fy := player.global_position.y - 60.0
	var my_floor := _ground_y_at(base, fy)
	var dir := -1.0 if player.facing < 0 else 1.0
	var placed: Array[float] = []
	# Sebagian besar batu dijatuhkan di depan arah hadap pemain dan dekat dengannya.
	for i in range(10):
		if placed.size() >= 4:
			break
		var offset := 0.0
		if i < 7:
			offset = dir * randf_range(22.0, 118.0)
		else:
			offset = randf_range(-70.0, 70.0)
		var x := base + offset
		if absf(_ground_y_at(x, fy) - my_floor) > 6.0 or _wall_between(x, fy):
			continue
		var too_close := false
		for px in placed:
			if absf(px - x) < 18.0:
				too_close = true
				break
		if too_close:
			continue
		placed.append(x)
		_drop_rock(x, my_floor)

func _drop_rock(x: float, land_y: float) -> void:
	var marker: Sprite2D = null
	var wtex := _tex("warning.png")
	Sfx.play(self, "warning_beep", -6.0)
	if wtex != null and land_y < 9000.0:
		marker = Sprite2D.new()
		marker.texture = wtex
		marker.region_enabled = true
		marker.region_rect = Rect2(0, 0, 16, 16)
		marker.position = Vector2(x, land_y - 9.0)
		marker.z_index = 4
		world.add_child(marker)
		var mt := marker.create_tween().set_loops()
		mt.tween_property(marker, "modulate:a", 0.25, 0.15)
		mt.tween_property(marker, "modulate:a", 1.0, 0.15)
	var rock := Sprite2D.new()
	var rtex := _tex("falling_rock.png")
	rock.texture = rtex
	rock.region_enabled = true
	rock.region_rect = Rect2((randi() % 4) * 16, 0, 16, 16)
	rock.position = Vector2(x, land_y - 100.0)
	rock.z_index = 6
	world.add_child(rock)
	var tw := rock.create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(rock, "position:y", land_y - 8.0 if land_y < 9000.0 else 420.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if marker != null:
			marker.queue_free()
		if land_y < 9000.0:
			Fx.puff(world, Vector2(x, land_y - 6.0), 0.9)
			Sfx.play(self, "rock_hit", 0.0, randf_range(0.85, 1.1))
			shake = maxf(shake, 0.35)
			if not player.dead and absf(player.global_position.x - x) < 14.0 and absf(player.global_position.y - land_y) < 34.0:
				player.kill("Tertimpa batu!"))
	tw.tween_property(rock, "modulate:a", 0.0, 0.6)
	tw.tween_callback(rock.queue_free)

# ============================================================ menang / kalah
func on_victim_freed(v: Node) -> void:
	Sfx.play(self, "freed")
	Sfx.play(self, "@victim_help_cry_woman" if v.victim_name == "Bu Sari" else "@victim_help_cry_kid", -6.0)
	hud.say("%s berhasil dibebaskan! Tekan E untuk menggendong." % v.victim_name, 3.0)

func on_delivered(v: Node) -> void:
	v.deliver(Vector2(RESCUE_X + 24.0 * delivered, GY))
	Sfx.play(self, "@rescue_success", -4.0)
	delivered += 1
	_status()
	hud.say("%s selamat! (%d/%d)" % [v.victim_name, delivered, total], 3.0)
	if delivered >= total and not finished:
		finished = true
		running = false
		await get_tree().create_timer(1.5).timeout
		_show_results()

func _stars_for(t: float) -> int:
	if t <= PAR_3:
		return 3
	if t <= PAR_2:
		return 2
	return 1

func _save_result(s: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var best: int = int(cfg.get_value("level2", "stars", 0))
	var best_t: float = float(cfg.get_value("level2", "best_time", 99999.0))
	if s > best:
		cfg.set_value("level2", "stars", s)
	if elapsed < best_t:
		cfg.set_value("level2", "best_time", elapsed)
	cfg.save(SAVE_PATH)

func _show_results() -> void:
	results_shown = true
	Sfx.stop(ambience, 1.0)
	Sfx.play(self, "@win_jingle", -2.0)
	stars = _stars_for(elapsed)
	_save_result(stars)
	player.set_physics_process(false)
	result_layer = CanvasLayer.new()
	result_layer.layer = 20
	add_child(result_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.09, 0.88)
	result_layer.add_child(dim)
	# Semua konten dipusatkan di tengah layar (x = 480) dan tersusun rapi dari atas ke bawah.
	var title := _result_label("MISI SELESAI!", Vector2(0, 92), Vector2(960, 64), 46, Color("f5a623"))
	title.name = "Title"
	_result_label("Semua korban gempa berhasil dievakuasi.", Vector2(0, 162), Vector2(960, 32), 21, Color("c8d0dc"))
	_result_label("Waktu: %s" % _fmt(elapsed), Vector2(0, 202), Vector2(960, 36), 28, Color.WHITE)
	var full := _tex("star_full.png")
	var empty := _tex("star_empty.png")
	for i in range(3):
		var star := TextureRect.new()
		star.texture = full if i < stars else empty
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.size = Vector2(96, 96)
		star.position = Vector2(480 - 168 + i * 120, 252)   # 3 bintang x 96 + 2 celah 24 = 336, tepat di tengah
		star.pivot_offset = Vector2(48, 48)
		star.scale = Vector2.ZERO
		result_layer.add_child(star)
		var tw := star.create_tween()
		tw.tween_interval(0.35 * i + 0.2)
		tw.tween_property(star, "scale", Vector2(1.25, 1.25), 0.18)
		tw.tween_property(star, "scale", Vector2.ONE, 0.12)
	var rule := "3 bintang: semua selamat <= %s   |   2 bintang: semua selamat <= %s   |   1 bintang: semua selamat" % [_fmt(PAR_3), _fmt(PAR_2)]
	_result_label(rule, Vector2(0, 372), Vector2(960, 28), 17, Color("9eb0cf"))
	_result_label("[E / Spasi / Enter] Lanjut     [R] Main lagi     [Esc] Menu", Vector2(0, 440), Vector2(960, 32), 20, Color("f5a623"))

func _result_label(text: String, pos: Vector2, sz: Vector2, font_sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	l.add_theme_constant_override("outline_size", 4)
	result_layer.add_child(l)
	return l

func _on_died() -> void:
	running = false
	Sfx.stop(ambience, 0.5)
	Sfx.play(self, "@lose_jingle")
	hud.show_end("GAME OVER\n\nNyawa kamu habis.\nTim SAR harus menjaga diri: hindari batu jatuh saat gempa susulan\ndan jangan jatuh ke retakan lantai.\n\n[R] Coba lagi    [Esc] Menu")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")
		elif results_shown and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_E or event.keycode == KEY_SPACE):
			get_tree().change_scene_to_file("res://scenes/level_2/cutscene_quake_3.tscn")
