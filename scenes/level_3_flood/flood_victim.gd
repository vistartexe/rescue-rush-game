extends Area2D
## Korban banjir yang hanyut di air (Level 3).

signal rescued(victim: Node)

@export var victim_name: String = "Warga"
@export var animation_name: String = "floating"   # "floating" atau "waving"
@export var drift_speed: float = 6.0              # laju hanyut ke kanan (arus)
@export var bob_height: float = 2.0
@export var bob_speed: float = 2.0

var is_rescued: bool = false
var _time: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("flood_victim")
	# Korban ada di layer 2 dan tidak mendeteksi apa-apa.
	collision_layer = 2
	collision_mask = 0
	_time = randf() * TAU   # supaya tiap korban bergoyang tidak serempak
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)
	else:
		push_warning("Animasi '%s' tidak ada di SpriteFrames korban." % animation_name)


func _process(delta: float) -> void:
	if is_rescued:
		return
	position.x += drift_speed * delta
	_time += delta
	sprite.position.y = sin(_time * bob_speed) * bob_height


func can_be_rescued() -> bool:
	return not is_rescued


func rescue() -> void:
	if is_rescued:
		return
	is_rescued = true
	rescued.emit(self)
	# Memudar lalu dihapus dari level.
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)
