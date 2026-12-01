@tool
extends StaticBody2D
# Balok/lantai/dinding. Atur "size" dan "color" di Inspector. Posisi node = pojok kiri-atas.

@export var size := Vector2(64, 16):
	set(v):
		size = v
		_apply()
@export var color := Color("6a4a38"):
	set(v):
		color = v
		queue_redraw()
@export var solid := true:
	set(v):
		solid = v
		_apply()

func _ready() -> void:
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
		cs.disabled = not solid
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	if solid:
		draw_rect(Rect2(0, 0, size.x, minf(3.0, size.y)), color.lightened(0.25))
