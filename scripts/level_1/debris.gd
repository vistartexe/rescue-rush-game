extends Node2D
# Penghalang (balok, puing). Singkirkan dengan kapak.

const Sfx = preload("res://scripts/shared/sfx.gd")

@export var needs_axe := true
@export var hits_needed := 3
@export var obstacle_name := "penghalang"

var hits := 0
var _cleared := false

func prompt() -> String:
	if _cleared:
		return ""
	if needs_axe:
		return "Singkirkan %s (Butuh Kapak)" % obstacle_name
	return "Singkirkan %s" % obstacle_name

func interact(player: Node) -> void:
	if _cleared:
		return
	if needs_axe and not player.has_item("kapak"):
		Sfx.play(self, "clank", -8.0, 0.8)
		if player.has_signal("message"):
			player.message.emit("Penghalang ini berat. Butuh kapak!", 3.0)
		return

	hits += 1
	Sfx.play(self, "rock_hit" if hits < hits_needed else "crumble", -3.0, randf_range(0.85, 1.05))
	var tw := create_tween()
	tw.tween_property(self, "rotation", 0.04, 0.04)
	tw.tween_property(self, "rotation", -0.04, 0.04)
	tw.tween_property(self, "rotation", 0.0, 0.04)

	if hits >= hits_needed:
		_cleared = true
		if player.has_signal("message"):
			player.message.emit("Penghalang disingkirkan!", 2.0)
		# Nonaktifkan collision sebelum dihapus agar tidak memblokir di frame berikutnya
		for c in get_children():
			if c is CollisionObject2D:
				c.set_deferred("monitoring", false)
				c.set_deferred("monitorable", false)
			for child in c.get_children():
				if child is CollisionShape2D:
					child.set_deferred("disabled", true)
		queue_free()
	else:
		if player.has_signal("message"):
			player.message.emit("Hantam! (%d/%d)" % [hits, hits_needed], 1.0)
