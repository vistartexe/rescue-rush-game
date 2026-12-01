extends Node2D
## Rintangan di sungai banjir (Level 3): kayu, pohon tumbang, mobil, dan lainnya.
## Hanyut ke kanan mengikuti arus. Kalau menyentuh perahu di jalur yang sama,
## perahu rusak. Setelah lewat batas kanan, rintangan muncul lagi dari kiri.

# Posisi Y tiap jalur. HARUS sama dengan LANE_Y di boat.gd.
const LANE_Y = [2.0, 38.0, 74.0]

@export var texture: Texture2D                       # gambar rintangan
@export_enum("Atas", "Tengah", "Bawah") var lane: int = 1   # jalur tempat rintangan berada
@export var drift_speed: float = 65.0                # kecepatan hanyut ke kanan (makin besar makin cepat)
@export var hit_half_width: float = 20.0             # setengah lebar area tabrakan
@export var damage: int = 1
@export var wrap_min_x: float = -500.0               # titik muncul lagi (kiri)
@export var wrap_max_x: float = 2600.0               # batas kanan sebelum muncul lagi
@export var bob_height: float = 1.5
@export var bob_speed: float = 2.0

@onready var sprite: Sprite2D = $Sprite2D

var _time: float = 0.0
var _already_hit: bool = false   # supaya satu rintangan tidak melukai berkali-kali


func _ready() -> void:
	position.y = LANE_Y[lane]
	z_index = 1 + lane * 2   # sama dengan rumus z perahu di boat.gd
	_time = randf() * TAU
	if texture != null:
		sprite.texture = texture
		# Dasar gambar sejajar dengan garis air perahu.
		sprite.position.y = 22.0 - texture.get_height() / 2.0
	else:
		push_warning("Obstacle '%s' belum diberi Texture." % name)


func _process(delta: float) -> void:
	position.x += drift_speed * delta
	if position.x > wrap_max_x:
		position.x = wrap_min_x

	_time += delta
	sprite.offset.y = sin(_time * bob_speed) * bob_height

	var boat = get_tree().get_first_node_in_group("boat")
	if boat == null or boat.lane != lane:
		_already_hit = false
		return

	var overlapping: bool = absf(boat.global_position.x - global_position.x) <= hit_half_width + boat.hit_half_width
	if overlapping and not _already_hit:
		_already_hit = true
		boat.take_damage(damage)
	elif not overlapping:
		_already_hit = false
