extends Area2D
# Korban pingsan. Tekan E untuk menggendong, bawa ke pintu depan.

@export var victim_name := "Korban"
var carried := false
var delivered := false
var player: Node = null
var home := Vector2.ZERO

@onready var spr: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("victim")
	home = global_position
	collision_layer = 4
	collision_mask = 0
	spr.play("faint")

func prompt() -> String:
	if carried or delivered:
		return ""
	return "Gendong " + victim_name

func interact(p: Node) -> void:
	if carried or delivered:
		return
	p.pick_victim(self)

func set_carried(p: Node) -> void:
	carried = true
	player = p
	collision_layer = 0
	z_index = 2

func release() -> void:
	# Dipanggil saat pemain kehilangan nyawa: korban dikembalikan ke tempat semula.
	carried = false
	player = null
	collision_layer = 4
	z_index = 0
	global_position = home

func deliver(pos: Vector2) -> void:
	carried = false
	delivered = true
	player = null
	z_index = 0
	global_position = pos
	spr.play("idle")

func _physics_process(_delta: float) -> void:
	if carried and player != null:
		global_position = player.global_position + Vector2(-6.0 * player.facing, -2)
