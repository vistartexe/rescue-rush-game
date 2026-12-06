
extends Area2D

@export var heal_amount: int = 1

var collected := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if collected:
		return

	if not body is CharacterBody2D:
		return

	if not body.has_method("add_life"):
		return

	var success: bool = body.add_life(heal_amount)

	if success:
		collected = true
		queue_free()
