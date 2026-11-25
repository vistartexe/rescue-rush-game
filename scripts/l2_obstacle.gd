extends Node2D
# Penghalang Level 2: butuh alat tertentu (linggis / dongkrak) untuk disingkirkan.
# Posisi node = titik tengah-bawah penghalang.

const Fx = preload("res://scripts/l2_fx.gd")

signal cleared

@export var needs_item := "linggis"
@export var tool_name := "Linggis"
@export var hits_needed := 4
@export var prompt_text := "Singkirkan beton"
@export var tex_path := ""
@export var solid := true
@export var body_size := Vector2(28, 48)

var hits := 0
var done := false
var sprite: Sprite2D = null
var body: StaticBody2D = null

func _ready() -> void:
	if tex_path != "" and ResourceLoader.exists(tex_path):
		var tex := load(tex_path) as Texture2D
		sprite = Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
		add_child(sprite)
	if solid:
		body = StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = body_size
		cs.shape = rs
		cs.position = Vector2(0, -body_size.y * 0.5)
		body.add_child(cs)
		add_child(body)
	var h := maxf(body_size.y, 30.0)
	var area := Area2D.new()
	area.set_script(load("res://scripts/interact_proxy.gd"))
	var acs := CollisionShape2D.new()
	var ars := RectangleShape2D.new()
	ars.size = Vector2(body_size.x + 40.0, h + 8.0)
	acs.shape = ars
	acs.position = Vector2(0, -h * 0.5)
	area.add_child(acs)
	add_child(area)

func prompt() -> String:
	if done:
		return ""
	return prompt_text

func interact(player: Node) -> void:
	if done:
		return
	if not player.has_item(needs_item):
		player.message.emit("Butuh %s untuk ini! Cari alatnya di sekitar sekolah." % tool_name, 3.0)
		return
	hits += 1
	var tw := create_tween()
	tw.tween_property(self, "rotation", 0.04, 0.04)
	tw.tween_property(self, "rotation", -0.04, 0.04)
	tw.tween_property(self, "rotation", 0.0, 0.04)
	Fx.puff(get_parent(), global_position + Vector2(0, -10), 0.8)
	if hits >= hits_needed:
		done = true
		player.message.emit("Berhasil disingkirkan!", 2.0)
		if body != null:
			for c in body.get_children():
				if c is CollisionShape2D:
					(c as CollisionShape2D).set_deferred("disabled", true)
		cleared.emit()
		var fade := create_tween()
		fade.tween_property(self, "modulate:a", 0.0, 0.5)
		fade.tween_callback(queue_free)
	else:
		player.message.emit("%s... (%d/%d)" % [tool_name, hits, hits_needed], 1.0)
