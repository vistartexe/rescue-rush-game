extends Area2D
# Barang yang diambil otomatis saat disentuh: kunci, kapak, APAR.

const Sfx = preload("res://scripts/shared/sfx.gd")

@export var item := "kunci"
@export var label := "Kunci"

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body)

func _on_body(b: Node) -> void:
	if b.is_in_group("player"):
		b.add_item(item, label)
		Sfx.play(b, "pickup", -4.0)
		queue_free()
