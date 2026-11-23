extends Node2D
## Posko evakuasi (Level 3). Perahu mengantar korban ke sini.

@export var delivery_range: float = 70.0   # jarak perahu agar korban bisa diturunkan

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	sprite.play("idle")


func is_boat_in_range(boat: Node2D) -> bool:
	return absf(boat.global_position.x - global_position.x) <= delivery_range
