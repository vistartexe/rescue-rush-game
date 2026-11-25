extends "res://scripts/victim.gd"
# Korban Level 2. Bisa tertimpa reruntuhan (trapped) sampai penghalangnya disingkirkan.

var trapped := false

func prompt() -> String:
	if trapped:
		return ""
	return super.prompt()

func interact(p: Node) -> void:
	if trapped:
		return
	super.interact(p)

func free_up() -> void:
	trapped = false
	var lvl := get_tree().get_first_node_in_group("level")
	if lvl != null and lvl.has_method("on_victim_freed"):
		lvl.on_victim_freed(self)
