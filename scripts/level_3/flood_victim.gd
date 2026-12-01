extends Area2D
## Korban banjir (Level 3). Bisa hanyut di air atau terjebak di atap rumah.
## Berteriak minta tolong saat perahu mendekat.

const BUBBLE_TEX: Texture2D = preload("res://assets/RESCUE_RUSH_assets/pix_v2/bubble_tolong.png")

signal rescued(victim: Node)

@export var victim_name: String = "Warga"
## Pilihan animasi: floating, waving, roof_standing, atau roof_sitting
@export var animation_name: String = "floating"
@export var drift_speed: float = 6.0              # laju hanyut ke kanan (0 = diam)
@export var bob_height: float = 2.0               # gerak naik-turun (0 = diam)
@export var bob_speed: float = 2.0
## Dari jalur mana korban bisa dijangkau. Atas = rumah seberang, Tengah = sungai (korban hanyut), Bawah = rumah depan
@export_enum("Bebas", "Jalur Atas", "Jalur Tengah", "Jalur Bawah") var required_lane: int = 0
## Jenis suara teriakan: man (pria), kid (anak), woman (wanita)
@export_enum("man", "kid", "woman") var cry_kind: String = "man"
@export var cry_range: float = 300.0              # jarak perahu agar korban berteriak
@export var show_bubble: bool = true              # gelembung "TOLONG!" di atas kepala

var is_rescued: bool = false
var _time: float = 0.0
var _cry_wait: float = 0.0          # jeda sebelum boleh berteriak lagi
var _cry_check: float = 0.0         # pengatur seberapa sering jarak dicek
var _bubble: Sprite2D = null
var _bubble_y: float = -40.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("flood_victim")
	# Urutan gambar: jalur atas paling belakang, jalur bawah paling depan (sama dengan perahu).
	z_index = [2, 0, 2, 6][required_lane]
	# Korban ada di layer 2 dan tidak mendeteksi apa-apa.
	collision_layer = 2
	collision_mask = 0
	_time = randf() * TAU   # supaya tiap korban bergoyang tidak serempak
	_cry_wait = randf_range(0.0, 2.0)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)
	else:
		push_warning("Animasi '%s' tidak ada di SpriteFrames korban." % animation_name)
	if show_bubble:
		_make_bubble()


func _process(delta: float) -> void:
	if is_rescued:
		return
	position.x += drift_speed * delta
	_time += delta
	sprite.position.y = sin(_time * bob_speed) * bob_height
	_update_bubble()
	_update_cry(delta)


# Berteriak kalau perahu ada dalam jarak cry_range (maksimal sekali per 6 detik).
func _update_cry(delta: float) -> void:
	_cry_wait -= delta
	_cry_check -= delta
	if _cry_check > 0.0 or _cry_wait > 0.0:
		return
	_cry_check = 0.4   # cek jarak dua kali per detik saja
	var boat = get_tree().get_first_node_in_group("boat")
	if boat == null:
		return
	if absf(boat.global_position.x - global_position.x) <= cry_range:
		if Audio.victim_cry(cry_kind):
			_cry_wait = randf_range(6.0, 8.0)


# Gelembung "TOLONG!" tepat di atas kepala korban (mengikuti bagian gambar yang terisi).
func _make_bubble() -> void:
	_bubble = Sprite2D.new()
	_bubble.texture = BUBBLE_TEX
	_bubble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bubble.z_index = 10
	var top: float = -20.0
	var frames := sprite.sprite_frames
	if frames != null and frames.has_animation(animation_name) and frames.get_frame_count(animation_name) > 0:
		var tex: Texture2D = frames.get_frame_texture(animation_name, 0)
		if tex != null:
			var img: Image = tex.get_image()
			if img != null:
				top = img.get_used_rect().position.y - tex.get_height() * 0.5
	_bubble_y = top - BUBBLE_TEX.get_height() * 0.5 - 6.0
	_bubble.position = Vector2(0.0, _bubble_y)
	add_child(_bubble)


# Gelembung bergoyang pelan; membesar sedikit saat perahu sudah dekat.
func _update_bubble() -> void:
	if _bubble == null:
		return
	_bubble.position.y = _bubble_y + sin(_time * 3.0) * 2.0
	var near: bool = false
	var boat = get_tree().get_first_node_in_group("boat")
	if boat != null:
		near = absf(boat.global_position.x - global_position.x) <= cry_range
	var target: float = 1.0 + (0.15 + 0.06 * sin(_time * 6.0) if near else 0.0)
	_bubble.scale = _bubble.scale.lerp(Vector2(target, target), 0.2)


func can_be_rescued() -> bool:
	return not is_rescued


# boat_lane: 0 = jalur atas, 1 = tengah, 2 = bawah (sama dengan lane di boat.gd).
func lane_ok(boat_lane: int) -> bool:
	return required_lane == 0 or required_lane - 1 == boat_lane


func rescue() -> void:
	if is_rescued:
		return
	is_rescued = true
	if _bubble != null:
		_bubble.queue_free()
		_bubble = null
	rescued.emit(self)
	var target: Vector2 = global_position + Vector2(0.0, -20.0)
	var boat := get_tree().get_first_node_in_group("boat") as Node2D
	if boat != null:
		target = boat.global_position + Vector2(0.0, -14.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position", target, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.4).set_delay(0.12)
	tw.chain().tween_callback(queue_free)
