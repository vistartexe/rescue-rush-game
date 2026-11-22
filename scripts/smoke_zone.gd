@tool
extends Area2D
# Zona asap. Merunduk (Shift / S) mengurangi damage. Atur "size" di Inspector.

@export var size := Vector2(256, 96):
	set(v):
		size = v
		_apply()
@export var damage := 5.0
@export var crouch_damage := 1.2
var _hint_shown := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_apply()

func _apply() -> void:
	if not is_inside_tree():
		return
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs != null:
		var r := RectangleShape2D.new()
		r.size = size
		cs.shape = r
		cs.position = size / 2.0
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.25, 0.3, 0.3))

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			b.hurt((crouch_damage if b.crouching else damage) * delta)
			if not _hint_shown and not b.crouching:
				_hint_shown = true
				b.message.emit("Asap tebal! Tahan Shift atau S untuk merunduk, udara lebih bersih di dekat lantai.", 5.0)
