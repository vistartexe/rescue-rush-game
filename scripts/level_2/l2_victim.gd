extends "res://scripts/shared/victim.gd"
# Korban Level 2. Bisa tertimpa reruntuhan (trapped) sampai penghalangnya disingkirkan.

const Util = preload("res://scripts/shared/util.gd")

@export var trapped := false
@export var sheet_row := 1   # baris sprite pada rescue_rush_npc_sheet.png (juga dipakai untuk potret dialog)

func _ready() -> void:
	if portrait_row < 0:
		portrait_row = sheet_row
	if sheet_row != 1:
		spr.sprite_frames = Util.make_frames(NPC_SHEET, 40, 40, [["faint", sheet_row, 4, 2, 2.0], ["idle", sheet_row, 0, 2, 2.0]])
	super._ready()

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
