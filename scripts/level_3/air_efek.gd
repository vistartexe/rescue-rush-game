extends Node2D
## Efek permukaan air Level 3: garis ombak di horizon + busa yang hanyut mengikuti arus.

const WD := "res://assets/RESCUE_RUSH_assets/RESCUE_RUSH_water_brown/sprites/"

@export var world_min_x: float = -1400.0
@export var world_max_x: float = 3000.0
@export var jumlah_busa: int = 70

var _crest: Sprite2D
var _crest_frames: Array[Texture2D] = []
var _t: float = 0.0
var _busa: Array = []   # tiap isi: [sprite, kecepatan]


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Garis ombak di horizon (menutupi dasar rumah yang dipotong di garis air).
	for i in range(8):
		_crest_frames.append(load(WD + "edge_crest_loop_%02d.png" % i))
	_crest = Sprite2D.new()
	_crest.texture = _crest_frames[0]
	_crest.centered = false
	_crest.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_crest.region_enabled = true
	_crest.region_rect = Rect2(0.0, 0.0, world_max_x - world_min_x, 16.0)
	_crest.position = Vector2(world_min_x, -4.0)
	add_child(_crest)
	# Busa hanyut: makin ke bawah (makin dekat) makin cepat.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var jenis: Array = [["foam_patch_a", 4, 36], ["foam_patch_b", 4, 36], ["drift_foam_streak", 6, 72]]
	for i in range(jumlah_busa):
		var j: Array = jenis[rng.randi_range(0, 2)]
		var frames := SpriteFrames.new()
		frames.set_animation_speed("default", 6.0)
		for k in range(j[1]):
			frames.add_frame("default", load(WD + "%s_%02d.png" % [j[0], k]))
		var s := AnimatedSprite2D.new()
		s.sprite_frames = frames
		s.centered = false
		s.position = Vector2(rng.randf_range(world_min_x, world_max_x), rng.randf_range(10.0, 190.0))
		s.modulate = Color(1.0, 1.0, 1.0, 0.75)
		add_child(s)
		s.play("default")
		s.frame = rng.randi_range(0, j[1] - 1)
		_busa.append([s, lerpf(10.0, 30.0, s.position.y / 190.0)])


func _process(delta: float) -> void:
	_t += delta
	_crest.texture = _crest_frames[int(_t * 8.0) % _crest_frames.size()]
	var lebar: float = world_max_x - world_min_x
	for b in _busa:
		var s: AnimatedSprite2D = b[0]
		s.position.x += float(b[1]) * delta          # arah arus: ke kanan (sama dengan rintangan)
		if s.position.x > world_max_x:
			s.position.x -= lebar
