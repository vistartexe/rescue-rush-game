extends CharacterBody2D
# Pemadam (pemain) - 2D side scrolling.
# Kontrol: A/D jalan, W/Spasi lompat & naik tangga, S turun/merunduk,
# Shift merunduk, E interaksi, F (tahan) menyemprot dengan APAR.

signal died
signal message(text: String, secs: float)
signal hint_changed(text: String)
signal inventory_changed(items: Array)
signal life_lost(lives_left: int, reason: String)

const SPEED := 100.0
const JUMP := -280.0
const GRAVITY := 900.0
const CLIMB := 70.0

const MAX_LIVES := 3

var lives := MAX_LIVES
var spawn_point := Vector2.ZERO
var invuln := 0.0
var dead := false   # true = game over (nyawa habis)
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
	anim.play("idle")

func set_limits(r: Rect2) -> void:
	cam.limit_left = int(r.position.x)
	cam.limit_top = int(r.position.y)
	cam.limit_right = int(r.end.x)
	cam.limit_bottom = int(r.end.y)

# ------------------------------------------------------------ status
func hurt(_amount: float = 1.0) -> void:
	# Semua bahaya (api, batu jatuh, dll) langsung mematikan: kurangi 1 nyawa.
	kill("Kamu terluka!")

func kill(reason := "Kamu terluka!", force := false) -> void:
	if dead:
		return
	if invuln > 0.0 and not force:
		return
	lives -= 1
	flash = 0.4
	water.emitting = false
	var v := drop_victim()
	if v != null and v.has_method("release"):
		v.release()
	if lives <= 0:
		lives = 0
		dead = true
		life_lost.emit(lives, reason)
		died.emit()
		return
	life_lost.emit(lives, reason)
	respawn()

func respawn() -> void:
	global_position = spawn_point
	velocity = Vector2.ZERO
	climbing = false
	ladder_lock = 0.5
	invuln = 1.6
	cam.reset_smoothing()

func add_item(item: String, label := "") -> void:
	items.append(item)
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
	message.emit("%s digendong. Bawa keluar ke area aman / pintu keluar di sebelah kiri!" % v.victim_name, 3.5)

func drop_victim() -> Node:
	var v := carrying
	carrying = null
	return v

# ------------------------------------------------------------ input
func _edge(key: Key) -> bool:
	var now := Input.is_key_pressed(key)
	var was: bool = _prev.get(key, false)
	_prev[key] = now
	return now and not was

func _unhandled_input(event: InputEvent) -> void:
	if dead:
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
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var up := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var down := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var jump_edge := _edge(KEY_SPACE) or _edge(KEY_W) or _edge(KEY_UP)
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
			global_position = Vector2(ladder.global_position.x + 26.0 * facing, ladder.global_position.y - ladder.top_offset - 2.0)
			velocity = Vector2.ZERO
		elif down and is_on_floor():
			climbing = false
	else:
		velocity.y += GRAVITY * delta
		if is_on_floor() and jump_edge:
			velocity.y = JUMP
		crouching = is_on_floor() and (Input.is_key_pressed(KEY_SHIFT) or (down and ladder == null))
		var spd := SPEED
		if crouching:
			spd *= 0.5
		if carrying != null:
			spd *= 0.85
		velocity.x = dirx * spd
	move_and_slide()

	# semprot
	var spraying := false
	if Input.is_key_pressed(KEY_F):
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
	anim.scale.y = 0.82 if crouching else 1.0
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
