extends CharacterBody2D
## Perahu karet pemain (Level 3).
## A/D atau panah kiri/kanan = bergerak, W/S atau panah atas/bawah = pindah jalur (ada 3 jalur),
## E = menolong korban.
## Jalur 0 = atas (rumah di sisi seberang), 1 = tengah (sungai, korban hanyut), 2 = bawah (rumah di sisi depan).

signal passengers_changed(count: int, capacity: int)
signal message(text: String)
signal health_changed(current: int, maximum: int)
signal destroyed

# Posisi Y tiap jalur: 0 = atas (jauh), 1 = tengah, 2 = bawah (dekat).
# Angka ini HARUS sama dengan LANE_Y di obstacle.gd.
const LANE_Y = [2.0, 38.0, 74.0]

@export var capacity: int = 2               # perahu hanya bisa angkut 1 korban
@export var max_health: int = 3             # nyawa perahu
@export var hit_half_width: float = 28.0    # setengah lebar area tabrakan perahu
@export var invulnerable_time: float = 1.5  # kebal sebentar setelah tertabrak
@export var lane_speed: float = 120.0       # kecepatan pindah jalur
@export var rescue_range_x: float = 90.0
@export var rescue_range_y: float = 100.0      # cukup tinggi untuk korban di atap rumah
@export var max_speed: float = 140.0
@export var acceleration: float = 260.0
@export var water_drag: float = 180.0
@export var bob_height: float = 2.0
@export var bob_speed: float = 3.0
@export var min_x: float = -300.0
@export var max_x: float = 2500.0
@export var camera_zoom: float = 1.5            # perbesaran tampilan (semua aset ikut lebih besar)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D

var lane: int = 0   # mulai di jalur 1 (atas)
var health: int = 3
var passengers: Array[String] = []
var _invulnerable: float = 0.0
var _dead: bool = false
var _time: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("boat")
	camera.zoom = Vector2(camera_zoom, camera_zoom)
	health = max_health
	_set_lane(lane)
	global_position.y = LANE_Y[lane]
	Audio.engine_start()


func _unhandled_input(event: InputEvent) -> void:
	if _dead:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_E:
			_try_rescue()
		KEY_W, KEY_UP:
			_set_lane(lane - 1)
		KEY_S, KEY_DOWN:
			_set_lane(lane + 1)


func _set_lane(new_lane: int) -> void:
	lane = clampi(new_lane, 0, LANE_Y.size() - 1)
	z_index = 1 + lane * 2   # jalur bawah digambar di depan jalur atas


func _physics_process(delta: float) -> void:
	if _dead:
		return

	var dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0

	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * max_speed, acceleration * delta)
		sprite.flip_h = dir < 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, water_drag * delta)

	velocity.y = 0.0
	move_and_slide()
	Audio.set_engine_speed(absf(velocity.x) / max_speed)

	global_position.x = clampf(global_position.x, min_x, max_x)
	# Bergeser pelan menuju jalur yang dipilih.
	global_position.y = move_toward(global_position.y, LANE_Y[lane], lane_speed * delta)

	_time += delta
	sprite.position.y = sin(_time * bob_speed) * bob_height

	# Berkedip selama kebal setelah tertabrak.
	if _invulnerable > 0.0:
		_invulnerable -= delta
		if _invulnerable > 0.0:
			sprite.modulate.a = 0.35 if int(_invulnerable * 10.0) % 2 == 0 else 1.0
		else:
			sprite.modulate = Color.WHITE


func _try_rescue() -> void:
	var victims := get_tree().get_nodes_in_group("flood_victim")

	# Cari korban terdekat yang masih bisa ditolong, ada dalam jangkauan,
	# dan bisa dijangkau dari jalur perahu saat ini.
	var nearest = null
	var best_dx: float = 1.0e9
	var wrong_lane: bool = false
	for v in victims:
		var victim = v   # tanpa tipe, supaya tidak perlu class_name
		if not victim.can_be_rescued():
			continue
		var dx: float = absf(victim.global_position.x - global_position.x)
		var dy: float = absf(victim.global_position.y - global_position.y)
		if dx > rescue_range_x or dy > rescue_range_y:
			continue
		if not victim.lane_ok(lane):
			wrong_lane = true
			continue
		if dx < best_dx:
			nearest = victim
			best_dx = dx

	if nearest == null:
		if wrong_lane:
			message.emit("Korban ini ada di jalur lain! Pindah jalur dengan W / S.")
		else:
			message.emit("Tidak ada korban dalam jangkauan.")
		return
	if passengers.size() >= capacity:
		message.emit("Perahu penuh! Antar korban ke posko dulu.")
		return

	nearest.rescue()
	Audio.rescue_success()
	passengers.append(nearest.victim_name)
	passengers_changed.emit(passengers.size(), capacity)
	message.emit("%s dinaikkan ke perahu!" % nearest.victim_name)


# Dipanggil level saat perahu tiba di posko. Mengembalikan jumlah korban yang diturunkan.
func unload_passengers() -> int:
	var count: int = passengers.size()
	passengers.clear()
	passengers_changed.emit(0, capacity)
	return count


# Dipanggil rintangan saat menabrak perahu.
func take_damage(amount: int) -> void:
	if _dead or _invulnerable > 0.0:
		return
	health = maxi(health - amount, 0)
	_invulnerable = invulnerable_time
	health_changed.emit(health, max_health)
	message.emit("Perahu menabrak rintangan!")
	Audio.collide(health <= 1)
	Audio.splash(health <= 1)

	if health <= 0:
		_dead = true
		velocity = Vector2.ZERO
		sprite.modulate = Color(1.0, 0.4, 0.4)
		destroyed.emit()
