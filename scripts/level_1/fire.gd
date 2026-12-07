extends Area2D
# Api: melukai pemain bila disentuh. Padamkan dengan APAR (tahan F).

const Sfx = preload("res://scripts/shared/sfx.gd")

signal extinguished
@export var health := 1.2
@export var spray_speed := 1.8 # Pengali kecepatan padam (makin besar makin cepat padam)

var _max_health := 1.2
var out := false


func _ready() -> void:
	add_to_group("fire")
	collision_layer = 8
	collision_mask = 2
	_max_health = maxf(health, 0.1)
	$AnimatedSprite2D.play("burn")
	$AnimatedSprite2D.frame = randi() % 5


func spray(delta: float) -> void:
	if out:
		return
	health -= delta * spray_speed
	$AnimatedSprite2D.scale = Vector2.ONE * clampf(health / _max_health, 0.3, 1.0)
	if health <= 0.0:
		out = true
		Sfx.play(self, "@splash_small", -8.0, randf_range(1.2, 1.5))   # desis saat api padam
		extinguished.emit()
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.2)
		tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if out:
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			b.hurt(30.0 * delta)
