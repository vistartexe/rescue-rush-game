extends Node2D
# Penghalang Level 2: butuh alat tertentu (linggis / dongkrak) untuk disingkirkan.
# Posisi node = titik tengah-bawah penghalang.
# Sub-node (diatur di scene): Sprite2D (gambar), Body (StaticBody2D, opsional = penghalang padat), Interact (Area2D).

const Fx = preload("res://scripts/level_2/l2_fx.gd")
const Sfx = preload("res://scripts/shared/sfx.gd")

signal cleared

@export var needs_item := "linggis"
@export var tool_name := "Linggis"
@export var hits_needed := 4
@export var prompt_text := "Singkirkan beton"
@export var open_frame := -1   # >= 0: pintu, tampilkan frame ini saat terbuka (tidak memudar)

var hits := 0
var done := false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var body: StaticBody2D = get_node_or_null("Body")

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
	Sfx.play(self, "clank", -3.0, randf_range(0.9, 1.1))
	var tw := create_tween()
	tw.tween_property(self, "rotation", 0.04, 0.04)
	tw.tween_property(self, "rotation", -0.04, 0.04)
	tw.tween_property(self, "rotation", 0.0, 0.04)
	Fx.puff(get_parent(), position + Vector2(0, -10), 0.8)
	if hits >= hits_needed:
		done = true
		player.message.emit("Berhasil disingkirkan!", 2.0)
		if body != null:
			for c in body.get_children():
				if c is CollisionShape2D:
					(c as CollisionShape2D).set_deferred("disabled", true)
		Sfx.play(self, "door_creak" if open_frame >= 0 else "crumble", -2.0)
		cleared.emit()
		if open_frame >= 0 and sprite != null:
			sprite.frame = open_frame
		else:
			var fade := create_tween()
			fade.tween_property(self, "modulate:a", 0.0, 0.5)
			fade.tween_callback(queue_free)
	else:
		player.message.emit("%s... (%d/%d)" % [tool_name, hits, hits_needed], 1.0)
