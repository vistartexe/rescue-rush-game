extends Node2D
## Latar belakang Level 3: langit, awan badai, bendungan jebol, rumah terendam,
## dan permukaan air bergelombang. Semua dibuat lewat kode.

@export var cloud_texture: Texture2D                 # dark_storm_clouds_00.png
@export var dam_texture: Texture2D                   # dam_conditions_02.png (bendungan jebol)
@export var wave_texture: Texture2D                  # water_waves_loop_00.png
@export var house_textures: Array[Texture2D] = []    # rumah terendam (5 gambar, lihat panduan)
@export var world_min_x: float = -1400.0             # tepi kiri dunia game
@export var world_max_x: float = 3000.0              # tepi kanan dunia game
@export var cloud_speed: float = 6.0                 # kecepatan awan bergeser ke kiri
@export var wave_speed: float = 18.0                 # kecepatan gelombang mengalir ke kanan

var _clouds: Array = []
var _wave: Sprite2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 12345   # angka tetap supaya tata letaknya selalu sama
	_build_sky()
	_build_clouds()
	_build_dam()
	_build_houses()
	_build_waves()


func _process(delta: float) -> void:
	var width: float = world_max_x - world_min_x

	# Awan bergeser pelan, lalu muncul lagi dari kanan.
	for cloud in _clouds:
		cloud.position.x -= cloud_speed * delta
		if cloud.position.x < world_min_x - 200.0:
			cloud.position.x += width

	# Gelombang mengalir ke kanan mengikuti arus.
	if _wave != null and wave_texture != null:
		var r: Rect2 = _wave.region_rect
		r.position.x = fposmod(r.position.x - wave_speed * delta, float(wave_texture.get_width()))
		_wave.region_rect = r


func _build_sky() -> void:
	var sky := ColorRect.new()
	sky.color = Color("3a4560")
	sky.position = Vector2(world_min_x, -700.0)
	sky.size = Vector2(world_max_x - world_min_x, 700.0)
	add_child(sky)


func _build_clouds() -> void:
	if cloud_texture == null:
		push_warning("Latar: Cloud Texture belum diisi.")
		return
	var count: int = 12
	var width: float = world_max_x - world_min_x
	for i in range(count):
		var cloud := Sprite2D.new()
		cloud.texture = cloud_texture
		cloud.scale = Vector2(2.0, 2.0)
		cloud.position = Vector2(world_min_x + width * i / count, _rng.randf_range(-260.0, -170.0))
		cloud.modulate = Color(0.75, 0.78, 0.85, 0.95)
		add_child(cloud)
		_clouds.append(cloud)


func _build_dam() -> void:
	if dam_texture == null:
		push_warning("Latar: Dam Texture belum diisi.")
		return
	var dam := Sprite2D.new()
	dam.texture = dam_texture
	dam.scale = Vector2(2.0, 2.0)
	# Dasar bendungan sedikit di bawah permukaan air (y = 20).
	dam.position = Vector2(-640.0, 20.0 - dam_texture.get_height())
	add_child(dam)


func _build_houses() -> void:
	if house_textures.is_empty():
		push_warning("Latar: House Textures belum diisi.")
		return
	var xs: Array[float] = [300.0, 650.0, 1000.0, 1250.0, 1600.0, 1950.0, 2300.0, 2650.0]
	for i in range(xs.size()):
		var tex: Texture2D = house_textures[i % house_textures.size()]
		if tex == null:
			continue
		var house := Sprite2D.new()
		house.texture = tex
		house.scale = Vector2(2.0, 2.0)
		# Sejajarkan garis air di dalam gambar rumah dengan permukaan air (y = 0).
		var water_row: float = _waterline_row(tex)
		house.position = Vector2(xs[i], (tex.get_height() * 0.5 - water_row) * 2.0)
		house.flip_h = _rng.randf() < 0.5
		house.modulate = Color(0.82, 0.85, 0.92)
		add_child(house)


func _build_waves() -> void:
	if wave_texture == null:
		push_warning("Latar: Wave Texture belum diisi.")
		return
	_wave = Sprite2D.new()
	_wave.texture = wave_texture
	_wave.centered = false
	_wave.region_enabled = true
	# Ambil bagian puncak gelombang saja (baris 4 sampai 14 dari gambar).
	_wave.region_rect = Rect2(0.0, 4.0, world_max_x - world_min_x, 11.0)
	_wave.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_wave.position = Vector2(world_min_x, 0.0)
	_wave.z_index = 1   # digambar di depan air dan perahu jalur atas
	add_child(_wave)


# Mencari baris pertama di gambar rumah yang berisi air (biru).
func _waterline_row(tex: Texture2D) -> float:
	var img: Image = tex.get_image()
	if img != null:
		for y in range(img.get_height()):
			var c: Color = img.get_pixel(2, y)
			if c.a > 0.5 and c.b > 0.85 and c.r < 0.65:
				return float(y)
	return tex.get_height() * 0.6
