extends CharacterBody2D
## Perahu karet pemain (Level 3).
## Bergerak kiri-kanan di air dan menolong korban dengan tombol E.

signal passengers_changed(count: int, capacity: int)
signal message(text: String)

@export var capacity: int = 3             # jumlah korban maksimal di perahu
@export var rescue_range_x: float = 90.0  # jangkauan menolong ke kiri/kanan
@export var rescue_range_y: float = 60.0  # jangkauan menolong ke atas/bawah
@export var max_speed: float = 140.0
@export var acceleration: float = 260.0
@export var water_drag: float = 180.0
@export var bob_height: float = 2.0
@export var bob_speed: float = 3.0
@export var min_x: float = -300.0
@export var max_x: float = 2500.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var passengers: Array[String] = []        # nama korban yang sedang di perahu
var _time: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_try_rescue()


func _physics_process(delta: float) -> void:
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

	global_position.x = clampf(global_position.x, min_x, max_x)

	_time += delta
	sprite.position.y = sin(_time * bob_speed) * bob_height


func _try_rescue() -> void:
	var victims := get_tree().get_nodes_in_group("flood_victim")

	# Cari korban terdekat yang masih bisa ditolong dan ada dalam jangkauan.
	var nearest = null
	var best_dx: float = 1.0e9
	for v in victims:
		var victim = v   # tanpa tipe, supaya tidak perlu class_name
		if not victim.can_be_rescued():
			continue
		var dx: float = absf(victim.global_position.x - global_position.x)
		var dy: float = absf(victim.global_position.y - global_position.y)
		if dx <= rescue_range_x and dy <= rescue_range_y and dx < best_dx:
			nearest = victim
			best_dx = dx

	if nearest == null:
		message.emit("Tidak ada korban dalam jangkauan.")
		return
	if passengers.size() >= capacity:
		message.emit("Perahu penuh! Antar korban ke posko dulu.")
		return

	nearest.rescue()
	passengers.append(nearest.victim_name)
	passengers_changed.emit(passengers.size(), capacity)
	message.emit("%s dinaikkan ke perahu!" % nearest.victim_name)


# Dipanggil level saat perahu tiba di posko. Mengembalikan jumlah korban yang diturunkan.
func unload_passengers() -> int:
	var count: int = passengers.size()
	passengers.clear()
	passengers_changed.emit(0, capacity)
	return count
