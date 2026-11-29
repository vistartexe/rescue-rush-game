@tool
extends Node2D
# NPC pemadam yang memegang nozzle/tools dan fokus menyemprotkan air ke arah rumah terbakar.

const FF_NOZZLE_PATHS := [
	"res://assets/pemadam_pegang_nozzle.png",
	"res://assets/Firefighter/pemadam_pegang_nozzle.png"
]
const FF_IDLE_SHEET := "res://assets/Firefighter/FiremanIdle.png"

@export var hadap_kiri := false:
	set(v):
		hadap_kiri = v
		if is_inside_tree():
			_setup_visuals()

@export var warna_tint := Color("bae6fd"):
	set(v):
		warna_tint = v
		if sprite != null:
			sprite.modulate = warna_tint

var sprite: AnimatedSprite2D
var water_spray: CPUParticles2D

func _ready() -> void:
	_setup_visuals()

func _setup_visuals() -> void:
	for c in get_children():
		if c is AnimatedSprite2D or c is CPUParticles2D:
			c.queue_free()

	sprite = AnimatedSprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false

	var sheet_tex := _load_clean_sheet()
	if sheet_tex != null:
		var fw := sheet_tex.get_width() / 4.0
		var fh := float(sheet_tex.get_height())
		var sf := SpriteFrames.new()
		sf.add_animation("spray")
		sf.set_animation_loop("spray", true)
		sf.set_animation_speed("spray", 8.0)
		for i in range(4):
			var at := AtlasTexture.new()
			at.atlas = sheet_tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame("spray", at)
		sprite.sprite_frames = sf
		sprite.offset = Vector2(-fw * 0.5, -fh)
		sprite.play("spray")

	sprite.flip_h = hadap_kiri
	sprite.modulate = warna_tint
	add_child(sprite)

	var dir_x := -1.0 if hadap_kiri else 1.0
	water_spray = CPUParticles2D.new()
	# Posisi semprotan disejajarkan dengan ujung nozzle yang dipegang NPC
	water_spray.position = Vector2(18.0 * dir_x, -12.0)
	water_spray.amount = 26
	water_spray.lifetime = 0.65
	water_spray.direction = Vector2(dir_x, -0.80)
	water_spray.spread = 14.0
	water_spray.initial_velocity_min = 95.0
	water_spray.initial_velocity_max = 145.0
	water_spray.gravity = Vector2(0, 220)
	water_spray.scale_amount_min = 2.0
	water_spray.scale_amount_max = 3.5
	water_spray.color = Color("bae6fd")
	add_child(water_spray)

func _load_clean_sheet() -> Texture2D:
	var path := ""
	for p in FF_NOZZLE_PATHS:
		if ResourceLoader.exists(p):
			path = p
			break
	if path == "":
		path = _scan_asset("res://assets", "pemadam_pegang_nozzle.png")
	if path == "" and ResourceLoader.exists(FF_IDLE_SHEET):
		path = FF_IDLE_SHEET
	if path == "":
		return null

	var raw_tex := load(path) as Texture2D
	if raw_tex == null:
		return null

	var img := raw_tex.get_image()
	if img == null:
		return raw_tex
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)

	# Otomatis bersihkan latar putih jika file nozzle masih berlatar putih
	var c0 := img.get_pixel(0, 0)
	if c0.a > 0.9 and c0.r > 0.92 and c0.g > 0.92 and c0.b > 0.92:
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c := img.get_pixel(x, y)
				if c.r > 0.92 and c.g > 0.92 and c.b > 0.92:
					img.set_pixel(x, y, Color(0, 0, 0, 0))

	return ImageTexture.create_from_image(img)

func _scan_asset(folder: String, target_name: String) -> String:
	var dir := DirAccess.open(folder)
	if dir == null:
		return ""
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full := folder + "/" + entry
			if dir.current_is_dir():
				var found := _scan_asset(full, target_name)
				if found != "":
					return found
			elif entry.to_lower() == target_name:
				return full
		entry = dir.get_next()
	return ""
