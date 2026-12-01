	# water_lanes.gd  (Godot 4.x)
# Air banjir cokelat (#7b5c2f) yang mengalir per jalur. Pasang pada Node2D di belakang perahu & rintangan.
# Menggulirkan tile statis (seamless) dengan kecepatan beda tiap jalur -> efek arus + parallax.
# Tile statis: res://assets/RESCUE_RUSH_assets/<folder>/tiles_static/water_calm_static.png, water_flow_static.png, water_rapid_static.png
# Import PNG: Filter = Nearest.
extends Node2D

const DIR := "res://assets/RESCUE_RUSH_assets/RESCUE_RUSH_water_brown/tiles_static/"

@export var tiles: Array[Texture2D] = []           # kosong = otomatis (calm, flow, lalu rapid)
@export var view_width := 4400                     # selebar dunia level 3 (-1400 sampai 3000)
@export var lane_top_y := 0.0                      # y awal jalur pertama (posisi node sudah di y = 1)
@export var lane_height := 36                      # tinggi tiap pita air (px)
@export var lane_speeds: Array[float] = [12.0, 20.0, 28.0]   # px/detik, makin dekat makin cepat
@export var flow_dir := -1                         # -1 = air bergeser ke kanan, 1 = ke kiri
@export var world_speed := 0.0

var _lanes: Array[Sprite2D] = []
var _offsets: Array[float] = []
var _intensity := 1.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tiles.is_empty():
		for n in ["water_calm_static", "water_flow_static", "water_rapid_static",
				"water_rapid_static", "water_rapid_static", "water_rapid_static"]:
			tiles.append(load(DIR + n + ".png"))
	for i in tiles.size():
		var s := Sprite2D.new()
		s.centered = false
		s.texture = tiles[i]
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, view_width, lane_height)
		s.position = Vector2(0, lane_top_y + i * lane_height)
		add_child(s)
		_lanes.append(s)
		_offsets.append(0.0)

func _process(delta: float) -> void:
	for i in _lanes.size():
		var spd: float = lane_speeds[min(i, lane_speeds.size() - 1)] * _intensity
		_offsets[i] += (spd * flow_dir + world_speed) * delta
		var tw: int = _lanes[i].texture.get_width()
		var x: float = float(int(round(_offsets[i])) % tw)   # dibulatkan agar tetap pixel-perfect
		if x < 0.0:
			x += tw
		_lanes[i].region_rect = Rect2(x, 0, view_width, lane_height)

# 0.0 = tenang ... 1.0 = normal ... 2.0 = banjir ngebut (mis. saat bendungan jebol)
func set_flood_intensity(v: float) -> void:
	_intensity = clampf(v, 0.0, 3.0)

# Efek permukaan: letakkan AnimatedSprite2D dengan frame whirlpool_loop / foam_patch / ripple_ring di jalur,
# lalu geser x mereka mengikuti arus: node.position.x += lane_speeds[i] * flow_dir * delta
