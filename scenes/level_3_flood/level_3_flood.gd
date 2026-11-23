extends Node2D
## Pengatur Level 3 (Bendungan Jebol dan Banjir).
## Tahap 4: korban diantar ke posko dan dihitung selamat.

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
	boat.passengers_changed.connect(_update_status)
	boat.message.connect(_show_message)
	_update_status(0, boat.capacity)
	_show_message("Tolong korban dengan E, lalu antar ke posko di sebelah kiri.", 6.0)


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
		_update_status(boat.passengers.size(), boat.capacity)
		_show_message("%d korban diantar ke posko!" % delivered, 3.0)
		if saved_victims >= total_victims:
			finished = true
			_show_message("MISI SELESAI! Semua korban selamat.", 10.0)


func _update_status(count: int, capacity: int) -> void:
	status_label.text = "Di perahu: %d/%d    Selamat: %d/%d" % [count, capacity, saved_victims, total_victims]


func _show_message(text: String, seconds: float = 2.5) -> void:
	message_label.text = text
	_message_time = seconds
