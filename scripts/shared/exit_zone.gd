@tool
extends Area2D
# Zona keluar (pintu depan). Korban yang digendong diantar ke sini.

@export var size := Vector2(48, 100):
	set(v):
		size = v
		_apply()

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
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 1, 0.3, 0.25))

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player") and b.carrying != null:
			var v: Node = b.drop_victim()
			var lvl := get_tree().get_first_node_in_group("level")
			if lvl != null:
				lvl.on_delivered(v)
