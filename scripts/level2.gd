extends Node2D
# TAHAP 2 - Gempa Bumi di Sekolah.
# Seluruh dunia dibangun lewat kode supaya mudah diatur: ubah angka di _build_*().
# Kontrol sama seperti Tahap 1: A/D jalan, W/Spasi lompat, E interaksi (gendong / pakai alat).
# Tujuan: evakuasi semua korban ke posko (kiri). Bintang diberikan berdasarkan waktu.

const Util = preload("res://scripts/util.gd")
const Fx = preload("res://scripts/l2_fx.gd")

const L2 := "res://assets/level2/"
const NPC_SHEET := "res://assets/rescue_rush_npc_sheet.png"
const SAR_DIR := "res://assets/RESCUE_RUSH_assets/02_characters_sar_team/sprites/"
const GY := 300.0
const LEVEL_RECT := Rect2(-160, -40, 1700, 380)
const SAVE_PATH := "user://rescue_rush.cfg"

# Batas waktu bintang (detik)
const PAR_3 := 180.0
const PAR_2 := 270.0

const RESCUE_X := -140.0   # posisi korban pertama setelah diselamatkan (di depan tenda)

var world: Node2D
var player: CharacterBody2D
var hud: CanvasLayer
var cam: Camera2D
var result_layer: CanvasLayer

var delivered := 0
var total := 0
var finished := false
var running := true
var elapsed := 0.0
var shake := 0.0
var quake_timer := 12.0
var stars := 0
var results_shown := false

func _ready() -> void:
	add_to_group("level")
	world = Node2D.new()
	add_child(world)
	_build_background()
	_build_ground()
	_build_platforms()
	_build_items()
	_build_obstacles()
	_build_victims()
	_build_exit()
	_build_notes()
	_build_player_and_hud()
	_status()
	hud.set_lives(player.lives)
	hud.set_items(player.items)
	hud.set_stars(3)
	hud.say("Gempa menghancurkan sekolah! Selamatkan %d korban. A/D jalan, W lompat, E interaksi. Kamu punya 3 nyawa, waspada gempa susulan!" % total, 8.0)

# ============================================================ helper
func _tex(name: String) -> Texture2D:
	var p := L2 + name
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

func _sprite(name: String, pos: Vector2, z: int = 0, bottom := true, parent: Node = null) -> Sprite2D:
	var tex := _tex(name)
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	if bottom:
		s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	s.position = pos
	s.z_index = z
	if parent != null:
		parent.add_child(s)
	else:
		world.add_child(s)
	return s

func _rect(r: Rect2, col: Color, z: int = 0) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = col
	c.z_index = z
	world.add_child(c)
	return c

func _solid(r: Rect2, one_way := false) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.position = r.position
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	cs.shape = rs
	cs.position = r.size * 0.5
	cs.one_way_collision = one_way
	b.add_child(cs)
	world.add_child(b)
	return b

func _note(text: String, pos: Vector2, width := 150.0) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos - Vector2(width * 0.5, 0)
	l.size = Vector2(width, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color("ffe9a8"))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 3
	world.add_child(l)

# ============================================================ dunia
func _build_background() -> void:
	_rect(Rect2(-500, -300, 2800, 700), Color("a9c3d6"), -30)
	_rect(Rect2(-500, -300, 2800, 700), Color(0.78, 0.68, 0.5, 0.28), -29)   # debu gempa
	_rect(Rect2(-500, -300, 2800, 330), Color(0.45, 0.55, 0.68, 0.35), -29)
	# gedung sekolah di latar, sebagian runtuh
	var i := 0
	var x := -160.0
	while x < 1540.0:
		var nm := "school_wall_ruined.png" if i % 3 == 1 else "school_wall.png"
		var s := _sprite(nm, Vector2(x + 32.0, GY), -20)
		if s != null:
			s.modulate = Color(0.78, 0.8, 0.9)
		x += 64.0
		i += 1
	# tembok batas
	_solid(Rect2(-170, -200, 10, 600))
	_solid(Rect2(1520, -200, 40, 600))
	var end_rubble := _sprite("rubble_1.png", Vector2(1500, GY), 1)
	if end_rubble != null:
		end_rubble.scale = Vector2(1.6, 2.0)
	# posko
	_sprite("tent.png", Vector2(-110, GY), -2)
	_sprite("flag.png", Vector2(-44, GY), -2)
	_sprite("sign_evac.png", Vector2(26, GY), -2)
	_sprite("stretcher.png", Vector2(-20, GY), -1)

func _ground(x0: float, x1: float, left_edge := false, right_edge := false) -> void:
	_solid(Rect2(x0, GY, x1 - x0, 32))
	var tile := _tex("ground_tile.png")
	var broken := _tex("ground_broken.png")
	var sx := x0 + (32.0 if left_edge and broken != null else 0.0)
	var ex := x1 - (32.0 if right_edge and broken != null else 0.0)
	var x := sx
	while x < ex:
		var s := Sprite2D.new()
		s.centered = false
		s.position = Vector2(x, GY)
		s.z_index = -1
		s.texture = tile
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, minf(32.0, ex - x), 32)
		world.add_child(s)
		x += 32.0
	if broken != null:
		if left_edge:
			var l := Sprite2D.new()
			l.texture = broken
			l.centered = false
			l.flip_h = true
			l.position = Vector2(x0, GY)
			l.z_index = -1
			world.add_child(l)
		if right_edge:
			var r := Sprite2D.new()
			r.texture = broken
			r.centered = false
			r.position = Vector2(x1 - 32.0, GY)
			r.z_index = -1
			world.add_child(r)

func _pit(x0: float, x1: float) -> void:
	_rect(Rect2(x0, GY, x1 - x0, 80), Color("17131f"), -3)
	_rect(Rect2(x0, GY + 20, x1 - x0, 60), Color("0c0a12"), -3)

func _build_ground() -> void:
	_ground(-160, 300, false, true)
	_pit(300, 340)
	_ground(340, 660, true, false)
	_pit(660, 780)
	_ground(780, 1100, true, true)
	_pit(1100, 1140)
	_ground(1140, 1520, true, false)

func _platform(x: float, y: float, w: float) -> void:
	_solid(Rect2(x, y, w, 8), true)
	var tex := _tex("slab.png")
	if tex == null:
		_rect(Rect2(x, y, w, 12), Color("7d838c"), 0)
		return
	var px := x
	while px < x + w:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = Vector2(px, y - 4)
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, minf(64.0, x + w - px), 20)
		world.add_child(s)
		px += 64.0
	# tiang penyangga retak
	var h := GY - (y + 8.0)
	if h > 4.0:
		for px2 in [x + 12.0, x + w - 12.0]:
			var pil := _sprite("slab_tall.png", Vector2(px2, GY), -2)
			if pil != null:
				pil.scale = Vector2(0.6, h / 48.0)

func _build_platforms() -> void:
	_platform(830, 264, 64)
	_platform(900, 228, 128)

# ============================================================ barang & rintangan
func _pickup(item: String, label: String, tex_name: String, pos: Vector2) -> void:
	var a := Area2D.new()
	a.set_script(load("res://scripts/pickup.gd"))
	a.set("item", item)
	a.set("label", label)
	a.position = pos
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(22, 26)
	cs.shape = rs
	a.add_child(cs)
	var s := Sprite2D.new()
	s.texture = _tex(tex_name)
	a.add_child(s)
	world.add_child(a)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "position:y", -3.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "position:y", 3.0, 0.6).set_trans(Tween.TRANS_SINE)

func _build_items() -> void:
	_pickup("linggis", "Linggis", "crowbar.png", Vector2(385, GY - 15))
	_pickup("papan", "Papan kayu", "plank.png", Vector2(600, GY - 10))
	_pickup("dongkrak", "Dongkrak hidrolik", "jack.png", Vector2(915, 228 - 16))

func _obstacle(pos: Vector2, props: Dictionary) -> Node2D:
	var o := Node2D.new()
	o.set_script(load("res://scripts/l2_obstacle.gd"))
	o.position = pos
	for k in props:
		o.set(k, props[k])
	world.add_child(o)
	return o

func _low_rubble(x: float, variant: int) -> void:
	# Reruntuhan pendek: tidak perlu alat, cukup dilompati.
	var o := Node2D.new()
	o.position = Vector2(x, GY)
	world.add_child(o)
	var s := _sprite("rubble_%d.png" % variant, Vector2.ZERO, 1, true, o)
	if s != null:
		s.scale = Vector2(1.0, 1.0)
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(24, 18)
	cs.shape = rs
	cs.position = Vector2(0, -9)
	b.add_child(cs)
	o.add_child(b)

func _build_obstacles() -> void:
	_low_rubble(450, 1)
	_low_rubble(800, 0)
	_low_rubble(1350, 2)
	# Beton besar menutup jalan: butuh linggis
	_obstacle(Vector2(640, GY), {"needs_item": "linggis", "tool_name": "Linggis", "hits_needed": 4,
		"prompt_text": "Hancurkan beton (Linggis)", "tex_path": L2 + "slab_tall.png", "body_size": Vector2(28, 48)})
	_obstacle(Vector2(1200, GY), {"needs_item": "linggis", "tool_name": "Linggis", "hits_needed": 4,
		"prompt_text": "Hancurkan beton (Linggis)", "tex_path": L2 + "slab_tall.png", "body_size": Vector2(28, 48)})
	# Jurang lebar: papan penyeberangan
	var br := Node2D.new()
	br.set_script(load("res://scripts/l2_bridge.gd"))
	br.position = Vector2(660, GY)
	br.set("span", 120.0)
	world.add_child(br)

# ============================================================ korban
func _victim(nm: String, row: int, pos: Vector2, trapped := false) -> Area2D:
	var v := Area2D.new()
	v.set_script(load("res://scripts/l2_victim.gd"))
	v.set("victim_name", nm)
	v.set("trapped", trapped)
	v.position = pos
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = Util.make_frames(NPC_SHEET, 40, 40, [["faint", row, 4, 2, 2.0], ["idle", row, 0, 2, 2.0]])
	spr.centered = false
	spr.offset = Vector2(-20, -39)
	v.add_child(spr)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(34, 16)
	cs.shape = rs
	cs.position = Vector2(0, -8)
	v.add_child(cs)
	world.add_child(v)
	total += 1
	return v

func _build_victims() -> void:
	_victim("Rani", 1, Vector2(520, GY))
	_victim("Sinta", 2, Vector2(975, 228))
	var guru := _victim("Bu Sari", 3, Vector2(1060, GY), true)
	var ob1 := _obstacle(Vector2(1060, GY), {"needs_item": "dongkrak", "tool_name": "Dongkrak", "hits_needed": 3,
		"prompt_text": "Angkat beton (Dongkrak)", "tex_path": L2 + "slab.png", "solid": false, "body_size": Vector2(64, 24)})
	ob1.z_index = 2
	ob1.connect("cleared", Callable(guru, "free_up"))
	_victim("Ayu", 6, Vector2(1290, GY))
	var dito := _victim("Dito", 4, Vector2(1440, GY), true)
	var ob2 := _obstacle(Vector2(1440, GY), {"needs_item": "dongkrak", "tool_name": "Dongkrak", "hits_needed": 4,
		"prompt_text": "Angkat balok runtuhan (Dongkrak)", "tex_path": L2 + "beam_fallen.png", "solid": false, "body_size": Vector2(72, 28)})
	ob2.z_index = 2
	ob2.connect("cleared", Callable(dito, "free_up"))

func _build_exit() -> void:
	var ez := (load("res://scenes/exit_zone.tscn") as PackedScene).instantiate()
	ez.position = Vector2(-50, 200)
	ez.set("size", Vector2(70, 100))
	world.add_child(ez)

func _build_notes() -> void:
	_note("Retakan tanah! Lompati dengan W / Spasi", Vector2(300, 228), 170)
	_note("Linggis: untuk menghancurkan beton besar", Vector2(385, 250), 150)
	_note("Reruntuhan rendah: lompati saja", Vector2(450, 250), 120)
	_note("Jurang lebar! Pakai papan kayu", Vector2(700, 215), 150)
	_note("Dongkrak: untuk mengangkat beton berat", Vector2(915, 175), 150)
	_note("Posko Evakuasi", Vector2(-110, 225), 100)

# ============================================================ pemain & HUD
func _make_sar_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var defs := {"idle": [0, 1, 2, 3], "run": [4, 5, 6, 7, 8, 9], "spray": [0]}
	var speeds := {"idle": 5.0, "run": 11.0, "spray": 5.0}
	for nm in defs:
		sf.add_animation(nm)
		sf.set_animation_loop(nm, true)
		sf.set_animation_speed(nm, speeds[nm])
		for i in defs[nm]:
			var p := SAR_DIR + "sar_rescuer_male_%02d.png" % i
			if not ResourceLoader.exists(p):
				return null
			sf.add_frame(nm, load(p) as Texture2D)
	return sf

func _build_player_and_hud() -> void:
	player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.position = Vector2(40, GY)
	add_child(player)
	var sf := _make_sar_frames()
	if sf != null:
		player.anim.sprite_frames = sf
		player.anim.play("idle")
	cam = player.cam
	player.set_limits(LEVEL_RECT)
	hud = (load("res://scenes/hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	player.message.connect(hud.say)
	player.hint_changed.connect(hud.set_hint)
	player.inventory_changed.connect(func(i: Array) -> void:
		hud.set_items(i))
	player.life_lost.connect(_on_life_lost)
	player.died.connect(_on_died)
	var life_tex := _sar_icon()
	if life_tex != null:
		hud.set_life_icon(life_tex)

func _fmt(t: float) -> String:
	return "%d:%02d" % [int(t / 60.0), int(t) % 60]

func _status() -> void:
	hud.set_status("Korban: %d/%d" % [delivered, total])

func _sar_icon() -> Texture2D:
	var p := SAR_DIR + "sar_rescuer_male_00.png"
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

# ============================================================ loop
func _process(delta: float) -> void:
	hud.set_flash(player.flash)
	if player.dead or finished:
		cam.offset = Vector2.ZERO
		return
	if running:
		elapsed += delta
		hud.set_time(elapsed)
		hud.set_stars(_stars_for(elapsed))
	# jatuh ke jurang = kehilangan 1 nyawa, kembali ke titik awal
	if player.global_position.y > 372.0:
		player.kill("Kamu jatuh ke retakan tanah!", true)
	# gempa susulan
	quake_timer -= delta
	if quake_timer <= 0.0:
		quake_timer = randf_range(13.0, 18.0)
		_aftershock()
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * minf(shake, 1.0) * 6.0
	else:
		cam.offset = Vector2.ZERO

func _on_life_lost(lives_left: int, reason: String) -> void:
	hud.set_lives(lives_left)
	if lives_left > 0:
		hud.say("%s Nyawa tersisa: %d. Kembali ke titik awal." % [reason, lives_left], 3.5)

# ============================================================ gempa susulan
func _ground_y_at(x: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -60), Vector2(x, 420), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return 9999.0
	return float((hit["position"] as Vector2).y)

func _aftershock() -> void:
	shake = 1.6
	hud.say("GEMPA SUSULAN! Hindari tanda peringatan merah!", 3.0)
	var base := player.global_position.x
	for i in range(3):
		var x := clampf(base + randf_range(-110.0, 130.0), -140.0, 1490.0)
		_drop_rock(x, _ground_y_at(x))

func _drop_rock(x: float, land_y: float) -> void:
	var marker: Sprite2D = null
	var wtex := _tex("warning.png")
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
	rock.position = Vector2(x, land_y - 280.0 if land_y < 9000.0 else 80.0)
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
			shake = maxf(shake, 0.35)
			if not player.dead and absf(player.global_position.x - x) < 14.0 and absf(player.global_position.y - land_y) < 34.0:
				player.kill("Tertimpa batu!"))
	tw.tween_property(rock, "modulate:a", 0.0, 0.6)
	tw.tween_callback(rock.queue_free)

# ============================================================ menang / kalah
func on_victim_freed(v: Node) -> void:
	hud.say("%s berhasil dibebaskan! Tekan E untuk menggendong." % v.victim_name, 3.0)

func on_delivered(v: Node) -> void:
	v.deliver(Vector2(RESCUE_X + 24.0 * delivered, GY))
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
	var title := _result_label("MISI SELESAI!", Vector2(0, 40), Vector2(960, 60), 44, Color("f5a623"))
	title.name = "Title"
	_result_label("Semua korban gempa berhasil dievakuasi.", Vector2(0, 104), Vector2(960, 30), 20, Color("c8d0dc"))
	_result_label("Waktu: %s" % _fmt(elapsed), Vector2(0, 142), Vector2(960, 34), 26, Color.WHITE)
	var full := _tex("star_full.png")
	var empty := _tex("star_empty.png")
	for i in range(3):
		var star := TextureRect.new()
		star.texture = full if i < stars else empty
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.size = Vector2(96, 96)
		star.position = Vector2(480 - 168 + i * 120, 192)
		star.pivot_offset = Vector2(48, 48)
		star.scale = Vector2.ZERO
		result_layer.add_child(star)
		var tw := star.create_tween()
		tw.tween_interval(0.35 * i + 0.2)
		tw.tween_property(star, "scale", Vector2(1.25, 1.25), 0.18)
		tw.tween_property(star, "scale", Vector2.ONE, 0.12)
	var rule := "3 bintang: selesai dalam %s   |   2 bintang: dalam %s   |   1 bintang: selesai" % [_fmt(PAR_3), _fmt(PAR_2)]
	_result_label(rule, Vector2(0, 300), Vector2(960, 26), 16, Color("9eb0cf"))
	_result_label("Saat gempa: lindungi kepala, berlindung di bawah meja yang kokoh, jangan berlari keluar saat tanah masih berguncang.\nSetelah reda, keluar lewat jalur evakuasi dan menuju lapangan terbuka.",
		Vector2(80, 340), Vector2(800, 80), 17, Color("dfe6f2"))
	_result_label("[Enter] Lanjut     [R] Main lagi     [Esc] Menu", Vector2(0, 470), Vector2(960, 30), 20, Color("f5a623"))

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
	hud.show_end("GAME OVER\n\nNyawa kamu habis.\nTim SAR harus menjaga diri: hindari batu jatuh saat gempa susulan\ndan jangan jatuh ke retakan tanah.\n\n[R] Coba lagi    [Esc] Menu")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
		elif event.keycode == KEY_ENTER and results_shown:
			get_tree().change_scene_to_file("res://scenes/cutscene_quake_3.tscn")
