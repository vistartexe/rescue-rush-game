extends Node2D
## Latar Level 3 (pixel): langit, awan, air banjir, bendungan jauh, rumah terendam.

const AP := "res://assets/RESCUE_RUSH_assets/pix_v2/"

@export var world_min_x: float = -1400.0
@export var world_max_x: float = 3000.0
@export var cloud_speed: float = 9.0
@export var water_scale: float = 2.0     # skala tile air
@export var water_fps: float = 4.0       # kecepatan ganti frame air
@export var gush_fps: float = 8.0

var _cloud_far: Sprite2D
var _cloud_near: Sprite2D
var _water: Sprite2D
var _water_frames: Array[Texture2D] = []
var _water_t: float = 0.0


func _ready() -> void:
	_build_sky()
	_build_clouds()
	_build_dam()
	_build_far_houses()
	_build_near_houses()
	_build_water()


func _process(delta: float) -> void:
	_scroll(_cloud_far, cloud_speed * 0.5, delta)
	_scroll(_cloud_near, cloud_speed, delta)
	_water_t += delta
	if _water != null:
		_water.texture = _water_frames[int(_water_t * water_fps) % _water_frames.size()]


func _scroll(s: Sprite2D, speed: float, delta: float) -> void:
	if s == null:
		return
	var r: Rect2 = s.region_rect
	r.position.x = fposmod(r.position.x + speed * delta, float(s.texture.get_width()))
	s.region_rect = r


func _tiled(file: String, sc: float, y: float, alpha: float = 1.0) -> Sprite2D:
	var tex := load(AP + file) as Texture2D
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.scale = Vector2(sc, sc)
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0.0, 0.0, (world_max_x - world_min_x) / sc, tex.get_height())
	s.position = Vector2(world_min_x, y)
	s.modulate = Color(1, 1, 1, alpha)
	add_child(s)
	return s


func _build_sky() -> void:
	_tiled("sky_tile.png", 4.0, -330.0)


func _build_clouds() -> void:
	_cloud_far = _tiled("cloud_tile.png", 4.0, -330.0, 0.55)
	_cloud_near = _tiled("cloud_tile.png", 4.0, -290.0, 0.8)


func _build_water() -> void:
	for i in range(4):
		_water_frames.append(load(AP + "flood_water_%d.png" % i))
	_water = Sprite2D.new()
	_water.texture = _water_frames[0]
	_water.centered = false
	_water.scale = Vector2(water_scale, water_scale)
	_water.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_water.region_enabled = true
	_water.region_rect = Rect2(0.0, 0.0, (world_max_x - world_min_x) / water_scale, 32.0)
	_water.position = Vector2(world_min_x, 0.0)   # permukaan air = y 0
	add_child(_water)


func _build_dam() -> void:
	var holder := Node2D.new()
	holder.position = Vector2(-820.0, -172.0)
	holder.scale = Vector2(2.0, 2.0)
	holder.modulate = Color(0.8, 0.84, 0.9)
	add_child(holder)
	var dam := Sprite2D.new()
	dam.texture = load(AP + "dam_burst.png")
	dam.centered = false
	holder.add_child(dam)
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", gush_fps)
	for i in range(4):
		frames.add_frame("default", load(AP + "gush_%d.png" % i))
	var gush := AnimatedSprite2D.new()
	gush.sprite_frames = frames
	gush.centered = false
	holder.add_child(gush)
	gush.play("default")


# Rumah korban (yang ada di level_3_flood.tscn) tidak boleh ditimpa rumah hiasan.
const RUMAH_KORBAN_ATAS_X := [700.0, 1250.0, 1800.0]
const RUMAH_KORBAN_BAWAH_X := [900.0, 1450.0, 2000.0]
const JARAK_RUMAH := 100.0


func _build_far_houses() -> void:
	var variants: Array = ["A", "B", "C"]
	var x: float = 90.0
	var i: int = 0
	while x < world_max_x - 100.0:
		if not _dekat(x, RUMAH_KORBAN_ATAS_X):
			var s := Sprite2D.new()
			s.texture = load(AP + "house_roof_%s.png" % variants[(i * 7) % 3])
			s.centered = false
			s.scale = Vector2(2.0, 2.0)
			s.flip_h = (i % 2) == 1
			s.position = Vector2(x - 44.0, -39.0)   # garis air rumah (baris 20) jatuh di y = 1
			s.modulate = Color(0.75, 0.8, 0.88)     # agak pudar karena jauh
			add_child(s)
		x += JARAK_RUMAH
		i += 1


# Deretan rumah di sisi depan (di bawah jalur 3). Digambar di atas air (z_index) dan dipotong di garis air.
func _build_near_houses() -> void:
	var variants: Array = ["A", "B", "C"]
	var x: float = world_min_x + 50.0
	var i: int = 0
	while x < world_max_x - 100.0:
		if not _dekat(x, RUMAH_KORBAN_BAWAH_X):
			var s := Sprite2D.new()
			s.texture = load(AP + "house_roof_%s.png" % variants[(i * 5 + 1) % 3])
			s.centered = false
			s.scale = Vector2(2.0, 2.0)
			s.flip_h = (i % 2) == 0
			s.region_enabled = true
			s.region_rect = Rect2(0.0, 0.0, 44.0, 20.0)   # buang bagian di bawah garis air
			s.position = Vector2(x - 44.0, 106.0)         # garis air rumah jatuh di y = 146
			s.z_index = 6
			add_child(s)
		x += JARAK_RUMAH
		i += 1


func _dekat(x: float, daftar: Array) -> bool:
	for dx in daftar:
		if absf(x - dx) < 60.0:
			return true
	return false
