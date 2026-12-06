extends Node2D
# Pintu: biasa, terkunci (butuh kunci), atau macet (didobrak dengan E beberapa kali).

const Sfx = preload("res://scripts/shared/sfx.gd")

@export var locked := false
@export var kick_to_open := false
@export var hits_needed := 3
@export var start_open := false
var hits := 0
var opened := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var shape: CollisionShape2D = $Body/CollisionShape2D

func _ready() -> void:
	_refresh()
	if start_open:
		_open(false, true)

func _frame(i: int) -> void:
	sprite.region_rect = Rect2(i * 32, 0, 32, 32)

func _refresh() -> void:
	_frame(2 if locked else 0)

func prompt() -> String:
	if opened:
		return ""
	if locked:
		return "Buka pintu (terkunci)"
	if kick_to_open:
		return "Dobrak pintu"
	return "Buka pintu"

func _open(broken := false, quiet := false) -> void:
	opened = true
	if not quiet:
		Sfx.play(self, "crash" if broken else "door_creak", -2.0 if broken else -4.0)
	_frame(3 if broken else 1)
	shape.set_deferred("disabled", true)

func interact(player: Node) -> void:
	if opened:
		return
	if locked:
		if player.has_item("kunci"):
			player.use_item("kunci")
			Sfx.play(self, "clank", -4.0)
			locked = false
			_open()
			player.message.emit("Pintu terbuka dengan kunci!", 2.5)
		else:
			Sfx.play(self, "clank", -8.0, 0.8)
			player.message.emit("Pintu terkunci. Cari kuncinya, mungkin di dapur.", 3.0)
		return
	if kick_to_open:
		hits += 1
		if hits < hits_needed:
			Sfx.play(self, "rock_hit", -4.0, randf_range(0.8, 1.0))
		var tw := create_tween()
		tw.tween_property(sprite, "position:x", 2.0, 0.04)
		tw.tween_property(sprite, "position:x", -2.0, 0.04)
		tw.tween_property(sprite, "position:x", 0.0, 0.04)
		if hits >= hits_needed:
			_open(true)
			player.message.emit("Pintu berhasil didobrak!", 2.5)
		else:
			player.message.emit("Dobrak! (%d/%d)" % [hits, hits_needed], 1.2)
		return
	_open()
