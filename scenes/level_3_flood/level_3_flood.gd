extends Node2D
## Pengatur Level 3 (Bendungan Jebol dan Banjir).
## Tahap 6: rintangan, nyawa perahu, dan ulang misi dengan tombol R.

@onready var boat = $Boat
@onready var posko = $Posko
@onready var status_label: Label = $HUD/StatusLabel
@onready var message_label: Label = $HUD/MessageLabel

var total_victims: int = 0
var saved_victims: int = 0
var finished: bool = false
var _message_time: float = 0.0


func _ready() -> void:
	total_victims = get_tree().get_nodes_in_group("flood_victim").size()
	boat.passengers_changed.connect(_on_boat_changed)
	boat.health_changed.connect(_on_boat_changed)
	boat.message.connect(_show_message)
	boat.destroyed.connect(_on_boat_destroyed)
	_refresh_status()
	_show_message("A/D gerak, W/S pindah jalur, E tolong korban. Hindari rintangan!", 7.0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_R:
		get_tree().reload_current_scene()


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			message_label.text = ""

	if finished:
		return

	# Perahu tiba di posko membawa korban -> turunkan dan hitung selamat.
	if boat.passengers.size() > 0 and posko.is_boat_in_range(boat):
		var delivered: int = boat.unload_passengers()
		saved_victims += delivered
		_refresh_status()
		_show_message("%d korban diantar ke posko!" % delivered, 3.0)
		if saved_victims >= total_victims:
			finished = true
			_show_message("MISI SELESAI! Semua korban selamat. Tekan R untuk main lagi.", 30.0)


func _on_boat_changed(_a: int, _b: int) -> void:
	_refresh_status()


func _on_boat_destroyed() -> void:
	finished = true
	_show_message("PERAHU HANCUR! Misi gagal. Tekan R untuk mengulang.", 30.0)


func _refresh_status() -> void:
	status_label.text = "Di perahu: %d/%d    Selamat: %d/%d    Nyawa: %d/%d" % [
		boat.passengers.size(), boat.capacity,
		saved_victims, total_victims,
		boat.health, boat.max_health
	]


func _show_message(text: String, seconds: float = 2.5) -> void:
	message_label.text = text
	_message_time = seconds
