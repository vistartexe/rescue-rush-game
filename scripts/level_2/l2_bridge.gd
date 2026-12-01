extends Node2D
# Jurang lebar yang tidak bisa dilompati. Pasang papan kayu (item "papan") untuk menyeberang.
# Posisi node = tepi kiri jurang, di permukaan lantai.
# Sub-node: Interact (Area2D), Papan (Sprite2D, tersembunyi), Body (StaticBody2D, nonaktif sampai dipasang).

const Fx = preload("res://scripts/level_2/l2_fx.gd")
const Sfx = preload("res://scripts/shared/sfx.gd")

signal built

@export var span := 120.0
var done := false

@onready var papan: Sprite2D = $Papan
@onready var shape: CollisionShape2D = $Body/CollisionShape2D

func _ready() -> void:
	papan.visible = false
	shape.disabled = true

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
	Sfx.play(self, "plank_place")
	papan.visible = true
	shape.set_deferred("disabled", false)
	Fx.puff(get_parent(), position + Vector2(span * 0.5, -6), 1.2)
	player.message.emit("Papan terpasang! Jembatan darurat siap dipakai.", 3.0)
	built.emit()
