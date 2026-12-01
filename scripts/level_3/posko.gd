extends Area2D
## Posko evakuasi. Korban yang diantar perahu muncul dan menetap di bawah tenda.
## Titik (0,0) node ini = ujung dermaga di garis air. Perahu menurunkan korban saat
## jaraknya (sumbu X) dari ujung dermaga <= delivery_range.

const EV := "res://assets/RESCUE_RUSH_assets/pix_v2/"

@export var delivery_range: float = 90.0

# Posisi kaki tiap korban (koordinat lokal). Gambar posko ditampilkan skala 2 (lihat Posko.tscn),
# jadi semua angka di sini setengah dari angka untuk skala 4. Baris belakang dulu, lalu depan.
const SLOTS: Array[Vector2] = [
	Vector2(-129.0, -11.0), Vector2(-95.0, -11.0), Vector2(-61.0, -11.0),
	Vector2(-112.0, -11.0), Vector2(-78.0, -11.0), Vector2(-44.0, -11.0),
	Vector2(-120.5, -7.0), Vector2(-86.5, -7.0), Vector2(-52.5, -7.0),
	Vector2(-103.5, -7.0), Vector2(-69.5, -7.0), Vector2(-35.5, -7.0),
]
# Urutan pengisian supaya posko terisi merata kiri-kanan.
const ORDER: Array[int] = [0, 7, 2, 9, 4, 11, 1, 6, 3, 8, 5, 10]

var evacuees: int = 0
var _textures: Dictionary = {}

@onready var count_label: Label = $CountLabel
@onready var people: Node2D = $Evakuasi


func _ready() -> void:
	_update_label()


func is_boat_in_range(boat: Node2D) -> bool:
	return absf(boat.global_position.x - global_position.x) <= delivery_range


# Dipanggil level saat perahu menurunkan korban.
func add_evacuees(count: int) -> void:
	for i in range(count):
		_spawn_evacuee(evacuees)
		evacuees += 1
	_update_label()


func _frames(kind: String, variant: int) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 1.6)   # napas pelan
	for f in range(2):
		var path: String = EV + "evac_%s_%d_%d.png" % [kind, variant, f]
		if not _textures.has(path):
			if ResourceLoader.exists(path):
				_textures[path] = load(path)
			else:
				push_warning("Gambar korban posko tidak ditemukan: " + path)
				_textures[path] = null
		var tex: Texture2D = _textures[path]
		if tex != null:
			frames.add_frame("default", tex)
	if frames.get_frame_count("default") == 0:
		# cadangan: pakai sprite warga biasa kalau gambar baru belum ada
		var fallback: String = "res://assets/RESCUE_RUSH_assets/01_characters_villagers/sprites/adult_female_00.png"
		if ResourceLoader.exists(fallback):
			frames.add_frame("default", load(fallback))
	return frames


func _spawn_evacuee(index: int) -> void:
	var slot_i: int = ORDER[index % ORDER.size()]
	var slot: Vector2 = SLOTS[slot_i]
	var kind: String = "sit" if slot_i % 2 == 0 else "stand"
	var variant: int = index % 6
	var frames := _frames(kind, variant)
	var person := AnimatedSprite2D.new()
	person.sprite_frames = frames
	person.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var h: float = 32.0
	if frames.get_frame_count("default") > 0:
		var tex: Texture2D = frames.get_frame_texture("default", 0)
		if tex != null:
			h = tex.get_height()
	person.offset = Vector2(0.0, -h * 0.5 + 1.0)   # titik kaki = posisi node
	person.position = slot
	person.z_index = 1 if slot.y > -9.0 else 0      # baris depan di depan baris belakang
	person.modulate.a = 0.0
	people.add_child(person)
	if frames.get_frame_count("default") > 0:
		person.frame = index % frames.get_frame_count("default")
		person.play("default")
	var tw := person.create_tween()
	tw.set_parallel(true)
	tw.tween_property(person, "modulate:a", 1.0, 0.35)
	tw.tween_property(person, "position:y", slot.y, 0.35).from(slot.y - 10.0).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _update_label() -> void:
	count_label.text = "Di posko: %d" % evacuees
