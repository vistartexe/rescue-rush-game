extends Node2D
# Skrip level. Tambahkan Player, HUD, korban, pintu, dll sebagai node di editor.

@export var next_scene := "res://scenes/cutscene_end.tscn"
@export var level_rect := Rect2(-420, 0, 2240, 340)
@export var rescue_spot := Vector2(-90, 300)

var delivered := 0
var total := 0
var finished := false

@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = $HUD

func _ready() -> void:
	add_to_group("level")
	total = get_tree().get_nodes_in_group("victim").size()
	player.set_limits(level_rect)
	player.message.connect(hud.say)
	player.hint_changed.connect(hud.set_hint)
	player.inventory_changed.connect(func(_i: Array) -> void: _status())
	player.died.connect(_on_died)
	_status()
	hud.say("Selamatkan %d korban! A/D jalan, W lompat/tangga, E interaksi, F semprot APAR, Shift merunduk." % total, 7.0)

func _status() -> void:
	var inv := PackedStringArray()
	for i in player.items:
		inv.append(str(i).capitalize())
	hud.set_status("Korban: %d/%d    Barang: %s" % [delivered, total, ", ".join(inv) if inv.size() > 0 else "-"])

func _process(delta: float) -> void:
	hud.set_health(player.health)
	hud.set_flash(player.flash)
	if not player.dead and player.global_position.x < -10.0:
		player.health = minf(100.0, player.health + 6.0 * delta)

func on_delivered(v: Node) -> void:
	v.deliver(rescue_spot + Vector2(-36.0 * delivered, 0))
	delivered += 1
	_status()
	hud.say("%s selamat! (%d/%d)" % [v.victim_name, delivered, total], 3.0)
	if delivered >= total and not finished:
		finished = true
		await get_tree().create_timer(1.8).timeout
		get_tree().change_scene_to_file(next_scene)

func _on_died() -> void:
	hud.show_end("KAMU PINGSAN!\n\nAsap kebakaran sangat berbahaya, bahkan lebih berbahaya daripada api.\nMerunduklah, dan tutup hidung dengan kain basah.\n\n[R] Coba lagi    [Esc] Menu")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
