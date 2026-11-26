extends CanvasLayer
## Cuaca Level 3: hujan deras dan petir. Semua elemen dibuat lewat kode.

@export var rain_texture_a: Texture2D                   # rain_heavy_loop_00.png
@export var rain_texture_b: Texture2D                   # rain_heavy_loop_02.png
@export var lightning_textures: Array[Texture2D] = []   # lightning_strike_00 sampai _03
@export var rain_speed_a: float = 520.0                 # kecepatan hujan lapisan depan
@export var rain_speed_b: float = 360.0                 # kecepatan hujan lapisan belakang
@export var rain_alpha: float = 0.55                    # kepekatan hujan (0 sampai 1)
@export var lightning_min_wait: float = 6.0             # jeda minimal antar petir (detik)
@export var lightning_max_wait: float = 14.0            # jeda maksimal antar petir (detik)

var _rain_a: Sprite2D
var _rain_b: Sprite2D
var _flash: ColorRect
var _bolt: Sprite2D
var _next_lightning: float = 5.0


func _ready() -> void:
	layer = 0   # di bawah HUD supaya tulisan tidak tertutup hujan
	var screen: Vector2 = get_viewport().get_visible_rect().size

	_rain_a = _make_rain(rain_texture_a, screen, Vector2.ZERO)
	_rain_b = _make_rain(rain_texture_b, screen, Vector2(32.0, 21.0))

	_bolt = Sprite2D.new()
	_bolt.centered = false
	_bolt.scale = Vector2(3.0, 3.0)
	_bolt.visible = false
	add_child(_bolt)

	# Layar memutih sesaat saat petir menyambar.
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.size = screen
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _process(delta: float) -> void:
	_scroll_rain(_rain_a, rain_speed_a, delta)
	_scroll_rain(_rain_b, rain_speed_b, delta)

	_next_lightning -= delta
	if _next_lightning <= 0.0:
		_next_lightning = randf_range(lightning_min_wait, lightning_max_wait)
		_strike()


func _make_rain(tex: Texture2D, screen: Vector2, start_offset: Vector2) -> Sprite2D:
	if tex == null:
		push_warning("Cuaca: gambar hujan belum diisi.")
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(start_offset.x, start_offset.y, screen.x + 64.0, screen.y + 64.0)
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.modulate = Color(1.0, 1.0, 1.0, rain_alpha)
	add_child(s)
	return s


func _scroll_rain(rain: Sprite2D, speed: float, delta: float) -> void:
	if rain == null:
		return
	var r: Rect2 = rain.region_rect
	var tex_size: Vector2 = rain.texture.get_size()
	r.position.y = fposmod(r.position.y - speed * delta, tex_size.y)
	r.position.x = fposmod(r.position.x - speed * 0.12 * delta, tex_size.x)
	rain.region_rect = r


func _strike() -> void:
	# Kilat putih memenuhi layar sesaat.
	var flash_tween := create_tween()
	flash_tween.tween_property(_flash, "color:a", 0.45, 0.05)
	flash_tween.tween_property(_flash, "color:a", 0.0, 0.35)

	# Sambaran petir (kalau gambarnya diisi).
	if lightning_textures.is_empty():
		return
	_bolt.position = Vector2(randf_range(120.0, 840.0), 0.0)
	_bolt.visible = true
	var bolt_tween := create_tween()
	for tex in lightning_textures:
		bolt_tween.tween_callback(_bolt.set_texture.bind(tex))
		bolt_tween.tween_interval(0.07)
	bolt_tween.tween_callback(_bolt.hide)
