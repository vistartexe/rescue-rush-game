extends Node2D
# Penghalang (balok, puing). Singkirkan dengan kapak.

@export var needs_axe := true
@export var hits_needed := 3
var hits := 0

func prompt() -> String:
	return "Singkirkan penghalang"

func interact(player: Node) -> void:
	if needs_axe and not player.has_item("kapak"):
		player.message.emit("Penghalang ini berat. Butuh kapak!", 3.0)
		return
	hits += 1
	var tw := create_tween()
	tw.tween_property(self, "rotation", 0.04, 0.04)
	tw.tween_property(self, "rotation", -0.04, 0.04)
	tw.tween_property(self, "rotation", 0.0, 0.04)
	if hits >= hits_needed:
		player.message.emit("Penghalang disingkirkan!", 2.0)
		queue_free()
	else:
		player.message.emit("Hantam! (%d/%d)" % [hits, hits_needed], 1.0)
