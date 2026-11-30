@tool
extends Area2D
# Tangga vertikal. Posisi node = kaki di dasar tangga. Tekan W/S saat berada di tangga.

@export var height := 120.0:
	set(v):
		height = v
		_apply()
@export var top_offset := 112.0   # tinggi kaki pemain saat dianggap sudah sampai atas

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_apply()
	if not Engine.is_editor_hint():
		body_entered.connect(_in)
		body_exited.connect(_out)

func _apply() -> void:
	if not is_inside_tree():
		return
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs != null:
		var r := RectangleShape2D.new()
		r.size = Vector2(20, height)
		cs.shape = r
		cs.position = Vector2(0, -height / 2.0)
	queue_redraw()

func _in(b: Node) -> void:
	if b.is_in_group("player"):
		b.ladder = self

func _out(b: Node) -> void:
	if b.is_in_group("player") and b.ladder == self:
		b.ladder = null
		b.climbing = false

func _draw() -> void:
	var wood := Color("8b5a2b")
	draw_rect(Rect2(-10, -height, 3, height), wood)
	draw_rect(Rect2(7, -height, 3, height), wood)
	var y := -6.0
	while y > -height:
		draw_rect(Rect2(-8, y, 16, 2), Color("a8743e"))
		y -= 9.0
