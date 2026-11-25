extends Node2D
# Jurang lebar yang tidak bisa dilompati. Pasang papan kayu (item "papan") untuk menyeberang.
# Posisi node = tepi kiri jurang, di permukaan tanah.

const Fx = preload("res://scripts/l2_fx.gd")

signal built

@export var span := 120.0
var done := false

func _ready() -> void:
	var area := Area2D.new()
	area.set_script(load("res://scripts/interact_proxy.gd"))
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(56, 40)
	cs.shape = rs
	cs.position = Vector2(-16, -20)
	area.add_child(cs)
	add_child(area)

func prompt() -> String:
	if done:
		return ""
	return "Pasang papan penyeberangan"

func interact(player: Node) -> void:
	if done:
		return
	if not player.has_item("papan"):
		player.message.emit("Jurang terlalu lebar untuk dilompati. Cari papan kayu di sekitar sini!", 3.5)
		return
	player.use_item("papan")
	done = true
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(span, 10)
	cs.shape = rs
	cs.position = Vector2(span * 0.5, 5)
	body.add_child(cs)
	add_child(body)
	var tex_path := "res://assets/level2/plank.png"
	if ResourceLoader.exists(tex_path):
		var spr := Sprite2D.new()
		spr.texture = load(tex_path)
		spr.centered = false
		spr.position = Vector2(0, -3)
		spr.scale = Vector2(span / 40.0, 1.0)
		spr.z_index = 1
		add_child(spr)
	Fx.puff(get_parent(), global_position + Vector2(span * 0.5, -6), 1.2)
	player.message.emit("Papan terpasang! Jembatan darurat siap dipakai.", 3.0)
	built.emit()
