
extends CharacterBody2D
# Pemadam (pemain) - 2D side scrolling.
# Kontrol: A/D jalan, W/Spasi lompat & naik tangga, S turun/merunduk,
# Shift merunduk, E interaksi, F (tahan) menyemprot dengan APAR.

signal died
signal message(text: String, secs: float)
signal hint_changed(text: String)
signal inventory_changed(items: Array)
signal life_lost(lives_left: int, reason: String)
signal lives_changed(lives_left: int)

const SPEED := 100.0
const JUMP := -280.0
const GRAVITY := 900.0
const CLIMB := 70.0
const MAX_LIVES := 3

# false = jangan ganti animasi "spray" dengan sprite nozzle pemadam (dipakai pemain Tim SAR di Level 2).
@export var use_nozzle_anim := true

# true = bunyi langkah & lompat (dipakai Level 2).
@export var footsteps := false

# Pengali ukuran gambar karakter (collision tidak berubah).
@export var sprite_scale := 1.0

const Sfx = preload("res://scripts/shared/sfx.gd")

var _step_t := 0.0
var _spray_sfx: AudioStreamPlayer = null

# true = pemain tidak menerima input gerak/aksi (misalnya saat dialog NPC berlangsung).
var input_locked := false

var lives := MAX_LIVES
var spawn_point := Vector2.ZERO
var invuln := 0.0
var dead := false
var crouching := false
var climbing := false
var ladder: Node = null
var items: Array[String] = []
var carrying: Node = null
var facing := 1
var flash := 0.0
var nearest: Node = null
var last_hint := ""
var _prev := {}
var ladder_lock := 0.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var cam: Camera2D = $Camera2D
@onready var interactor: Area2D = $Interactor
@onready var spray_area: Area2D = $SprayArea
@onready var water: CPUParticles2D = $SprayArea/Water


func _ready() -> void:
	add_to_group("player")
	spawn_point = global_position
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if use_nozzle_anim:
		_setup_nozzle_anim()

	anim.play("idle")


func _setup_nozzle_anim() -> void:
	var tex_path := _find_nozzle_texture()

	if tex_path == "":
		return

	var raw_tex := load(tex_path) as Texture2D

	if raw_tex == null:
		return

	var img := raw_tex.get_image()

	if img == null:
		return

	if img.is_compressed():
		img.decompress()

	img.convert(Image.FORMAT_RGBA8)

	# Jika latar belakangnya masih putih solid, otomatis dibuat transparan
	var c0 := img.get_pixel(0, 0)

	if c0.a > 0.9 and c0.r > 0.92 and c0.g > 0.92 and c0.b > 0.92:
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c := img.get_pixel(x, y)

				if c.r > 0.92 and c.g > 0.92 and c.b > 0.92:
					img.set_pixel(x, y, Color(0, 0, 0, 0))

	var clean_tex := ImageTexture.create_from_image(img)

	if anim.sprite_frames == null:
		anim.sprite_frames = SpriteFrames.new()

	var sf := anim.sprite_frames

	if sf.has_animation("spray"):
		sf.remove_animation("spray")

	sf.add_animation("spray")
	sf.set_animation_loop("spray", true)
	sf.set_animation_speed("spray", 8.0)

	var fw := int(img.get_width() / 4)
	var fh := img.get_height()

	for i in range(4):
		var at := AtlasTexture.new()
		at.atlas = clean_tex
		at.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame("spray", at)


func _find_nozzle_texture() -> String:
	for p in [
		"res://assets/pemadam_pegang_nozzle.png",
		"res://assets/Firefighter/pemadam_pegang_nozzle.png"
	]:
		if ResourceLoader.exists(p):
			return p

	return _scan_asset("res://assets", "pemadam_pegang_nozzle.png")


func _scan_asset(folder: String, target_name: String) -> String:
	var dir := DirAccess.open(folder)

	if dir == null:
		return ""

	dir.list_dir_begin()
	var entry := dir.get_next()

	while entry != "":
		if not entry.begins_with("."):
			var full := folder + "/" + entry

			if dir.current_is_dir():
				var found := _scan_asset(full, target_name)

				if found != "":
					return found

			elif entry.to_lower() == target_name:
				return full

		entry = dir.get_next()

	return ""


func set_limits(r: Rect2) -> void:
	cam.limit_left = int(r.position.x)
	cam.limit_top = int(r.position.y)
	cam.limit_right = int(r.end.x)
	cam.limit_bottom = int(r.end.y)


# ------------------------------------------------------------
# STATUS DAN NYAWA

func hurt(_amount: float = 1.0) -> void:
	# Kena damage langsung mengurangi 1 nyawa di tempat tanpa balik ke checkpoint.
	kill("Kamu terluka!", false, false)


func kill(reason := "Kamu terluka!", force := false, reset_pos := false) -> void:
	if dead:
		return

	if invuln > 0.0 and not force:
		return

	lives -= 1
	flash = 0.4
	invuln = 1.2
	water.emitting = false

	if _spray_sfx != null and is_instance_valid(_spray_sfx):
		Sfx.stop(_spray_sfx, 0.1)

	_spray_sfx = null

	if lives <= 0:
		lives = 0
		dead = true

		var v := drop_victim()

		if v != null and v.has_method("release"):
			v.release()

		life_lost.emit(lives, reason)
		died.emit()
		return

	life_lost.emit(lives, reason)

	if reset_pos:
		respawn()


func respawn() -> void:
	global_position = spawn_point
	velocity = Vector2.ZERO
	climbing = false
	ladder_lock = 0.5
	invuln = 1.6
	cam.reset_smoothing()


# FITUR BARU: MENAMBAH NYAWA DARI HEART PICKUP
func add_life(amount: int = 1) -> bool:
	if dead or amount <= 0:
		return false

	var old_lives := lives
	lives = mini(lives + amount, MAX_LIVES)

	# Jika nyawa sudah penuh, hati tidak diambil.
	if lives == old_lives:
		return false

	lives_changed.emit(lives)
	message.emit("Nyawa bertambah!", 2.0)
	Sfx.play(self, "pickup", -5.0)

	return true


func add_item(item: String, label := "") -> void:
	items.append(item)
	Sfx.play(self, "pickup", -5.0)
	inventory_changed.emit(items)

	if label != "":
		message.emit("%s didapat!" % label, 2.5)


func has_item(item: String) -> bool:
	return items.has(item)


func use_item(item: String) -> void:
	items.erase(item)
	inventory_changed.emit(items)


func pick_victim(v: Node) -> void:
	if carrying != null:
		message.emit("Antar korban yang digendong ke luar dulu.", 2.5)
		return

	carrying = v
	v.set_carried(self)
	Sfx.play(self, "carry", -4.0)

	message.emit(
		"%s digendong. Bawa keluar ke area aman / pintu keluar di sebelah kiri!" % v.victim_name,
		3.5
	)


func drop_victim() -> Node:
	var v := carrying
	carrying = null
	return v


# ------------------------------------------------------------
# INPUT

func _edge(key: Key) -> bool:
	var now := Input.is_key_pressed(key)
	var was: bool = _prev.get(key, false)
	_prev[key] = now

	return now and not was


func _unhandled_input(event: InputEvent) -> void:
	if dead or input_locked:
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if nearest != null and is_instance_valid(nearest):
			nearest.interact(self)


func _physics_process(delta: float) -> void:
	if dead:
		return

	flash = max(0.0, flash - delta)
	invuln = max(0.0, invuln - delta)

	anim.modulate.a = 0.4 if (invuln > 0.0 and int(invuln * 10.0) % 2 == 0) else 1.0

	ladder_lock = max(0.0, ladder_lock - delta)

	var controls_on := not input_locked

	var left := controls_on and (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var right := controls_on and (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	var up := controls_on and (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var down := controls_on and (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))

	var jump_pressed := _edge(KEY_SPACE) or _edge(KEY_W) or _edge(KEY_UP)
	var jump_edge := controls_on and jump_pressed

	var dirx := float(right) - float(left)

	if dirx != 0.0:
		facing = 1 if dirx > 0.0 else -1

	if ladder != null and not climbing and ladder_lock <= 0.0 and (up or (down and not is_on_floor())):
		climbing = true

	if climbing and ladder == null:
		climbing = false

	if climbing:
		var diry := float(down) - float(up)
		velocity = Vector2(dirx * SPEED * 0.35, diry * CLIMB)

		if jump_edge and (left or right):
			climbing = false
			velocity = Vector2(dirx * SPEED, JUMP * 0.7)

		elif up and ladder != null and ladder.global_position.y - global_position.y >= ladder.top_offset:
			climbing = false
			ladder_lock = 0.5
			global_position = Vector2(
				ladder.global_position.x + 26.0 * facing,
				ladder.global_position.y - ladder.top_offset - 2.0
			)
			velocity = Vector2.ZERO

		elif down and is_on_floor():
			climbing = false

	else:
		velocity.y += GRAVITY * delta

		if is_on_floor() and jump_edge:
			velocity.y = JUMP

			if footsteps:
				Sfx.play(self, "jump", -6.0)

		crouching = is_on_floor() and (
			(controls_on and Input.is_key_pressed(KEY_SHIFT))
			or (down and ladder == null)
		)

		var spd := SPEED

		if crouching:
			spd *= 0.5

		if carrying != null:
			spd *= 0.85

		velocity.x = dirx * spd

	move_and_slide()

	if footsteps:
		_step_t -= delta

		if _step_t <= 0.0:
			if climbing and absf(velocity.y) > 5.0:
				Sfx.play(self, "ladder", -8.0, randf_range(0.9, 1.1))
				_step_t = 0.24

			elif is_on_floor() and absf(velocity.x) > 5.0:
				Sfx.play(self, "step", -10.0, randf_range(0.85, 1.15))
				_step_t = 0.28 if not crouching else 0.4

	# semprot
	var spraying := false

	if controls_on and Input.is_key_pressed(KEY_F):
		if has_item("apar"):
			spraying = true

			for a in spray_area.get_overlapping_areas():
				if a.has_method("spray"):
					a.spray(delta)

		elif _edge(KEY_F):
			message.emit("Butuh APAR untuk memadamkan api.", 2.5)

	else:
		_prev[KEY_F] = false

	water.emitting = spraying

	if spraying:
		if _spray_sfx == null or not is_instance_valid(_spray_sfx):
			_spray_sfx = Sfx.loop(self, "@water_flow_loop", -9.0)

	else:
		if _spray_sfx != null and is_instance_valid(_spray_sfx):
			Sfx.stop(_spray_sfx, 0.18)

		_spray_sfx = null

	spray_area.scale.x = float(facing)

	# animasi
	anim.flip_h = facing < 0

	var want := "idle"

	if spraying:
		want = "spray"

	elif absf(velocity.x) > 5.0 or (climbing and absf(velocity.y) > 5.0) or not is_on_floor():
		want = "run"

	if anim.animation != want:
		anim.play(want)

	anim.scale = Vector2(sprite_scale, sprite_scale * (0.82 if crouching else 1.0))

	_update_interact()


func _update_interact() -> void:
	var best: Node = null
	var bd := 1.0e9

	for a in interactor.get_overlapping_areas():
		if a.has_method("prompt"):
			var p: String = a.prompt()

			if p == "":
				continue

			var d := a.global_position.distance_to(global_position + Vector2(0, -14))

			if d < bd:
				bd = d
				best = a

	nearest = best

	var txt := ""

	if best != null:
		txt = "[E] " + str(best.prompt())

	if txt != last_hint:
		last_hint = txt
		hint_changed.emit(txt)


func _exit_tree() -> void:
	if _spray_sfx != null and is_instance_valid(_spray_sfx):
		Sfx.stop(_spray_sfx, 0.1)
