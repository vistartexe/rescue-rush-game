extends Area2D
# Menghubungkan area interaksi ke node induknya (pintu, balok, dll).

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0

func prompt() -> String:
	var p := get_parent()
	return str(p.prompt()) if p.has_method("prompt") else ""

func interact(player: Node) -> void:
	var p := get_parent()
	if p.has_method("interact"):
		p.interact(player)
