extends Area2D

@export var heal_amount: int = 1
@export var prompt_text: String = "Ambil Medkit"
@export var require_interact: bool = true
@export var interact_radius: float = 48.0

var collected: bool = false
var _target_in_range: Node = null


func _ready() -> void:
	monitoring = true
	monitorable = true
	for child in get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			child.disabled = false
	body_entered.connect(_on_entered)
	area_entered.connect(_on_entered)
	body_exited.connect(_on_exited)
	area_exited.connect(_on_exited)
	call_deferred("_sync_interactor")


func _sync_interactor() -> void:
	# Samakan Collision Layer hearth dengan Collision Mask milik Interactor pemain
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_node("Interactor"):
		var interactor := player.get_node("Interactor") as Area2D
		if interactor != null and interactor.collision_mask != 0:
			collision_layer |= interactor.collision_mask

	# Pastikan kotak deteksi cukup lebar agar pasti bersentuhan dengan Interactor
	for child in get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D:
			var rect := child.shape.duplicate() as RectangleShape2D
			rect.size = Vector2(maxf(rect.size.x, 36.0), maxf(rect.size.y, 40.0))
			child.shape = rect


# Dipanggil otomatis oleh _update_interact() di npcpemadam.gd untuk memunculkan [E]
func prompt() -> String:
	if collected or not require_interact:
		return ""
	return prompt_text


# Dipanggil otomatis oleh npcpemadam.gd saat tombol E ditekan
func interact(player: Node = null) -> void:
	if collected:
		return
	var target: Node = player if player != null else _get_nearby_player()
	if target != null:
		_try_collect(target)


# Cadangan jika pemain menekan E dari jarak dekat
func _unhandled_input(event: InputEvent) -> void:
	if collected or not require_interact:
		return
	var key := event as InputEventKey
	var press_e: bool = key != null and key.pressed and not key.echo and key.keycode == KEY_E
	if not (event.is_action_pressed("interact") or press_e):
		return

	var target: Node = _get_nearby_player()
	if target != null:
		get_viewport().set_input_as_handled()
		_try_collect(target)


func _get_nearby_player() -> Node:
	if _target_in_range != null and is_instance_valid(_target_in_range):
		return _target_in_range

	for body in get_overlapping_bodies():
		var found: Node = _find_player(body)
		if found != null:
			return found

	for area in get_overlapping_areas():
		var found: Node = _find_player(area)
		if found != null:
			return found

	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player != null and global_position.distance_to(player.global_position) <= interact_radius:
		return player

	return null


func _on_entered(node: Node) -> void:
	if collected:
		return
	var target: Node = _find_player(node)
	if target == null:
		return
	_target_in_range = target
	if not require_interact:
		_try_collect(target)


func _on_exited(node: Node) -> void:
	var target: Node = _find_player(node)
	if target != null and target == _target_in_range:
		_target_in_range = null


func _find_player(node: Node) -> Node:
	for candidate in [node, node.get_parent()]:
		if candidate == null:
			continue
		if candidate.is_in_group("player") or candidate.has_method("add_life"):
			return candidate
	return null


func _try_collect(target: Node) -> void:
	if collected or not target.has_method("add_life"):
		return

	var success: bool = target.call("add_life", heal_amount)
	if success:
		collected = true
		get_tree().call_group("hud", "set_lives", target.lives)
		queue_free()
	else:
		if target.has_signal("message"):
			target.emit_signal("message", "Nyawa sudah penuh!", 2.0)
