extends Node2D
# Kotak P3K (First Aid) Level 2.
# Ditekan E oleh player untuk menambah 1 nyawa (maksimal MAX_LIVES = 3).
# Hilang (queue_free) setelah digunakan sekali.

signal used

@export var prompt_text := "Gunakan kotak P3K (+1 Nyawa)"
@export var full_text := "Nyawa sudah penuh"

var done := false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

func prompt() -> String:
	if done:
		return "Sudah digunakan"
	return prompt_text

func interact(player: Node) -> void:
	if done:
		return
	if not player.has_method("add_life"):
		return

	var result = player.call("add_life", 1)
	var added: bool = bool(result)
	if added:
		done = true
		used.emit()
		if sprite != null:
			sprite.modulate = Color(0.5, 0.5, 0.5, 0.6)
		# Tunggu satu frame agar audio/pesan terkirim sebelum hilang.
		call_deferred("queue_free")
	else:
		player.message.emit(full_text, 2.0)
