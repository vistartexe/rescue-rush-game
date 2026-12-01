extends Node2D
## Cutscene Level 3 (Bendungan Jebol dan Banjir).
## mode "intro"   : Scene 1-6 (desa normal sampai tim SAR di atas perahu), lalu masuk ke level.
## mode "edukasi" : Scene 8 (pesan edukasi setelah misi), lalu kembali ke menu.
## Semua visual dibuat lewat kode dari aset di BASE_PATH.

const BASE_PATH := "res://assets/RESCUE_RUSH_assets/"
const SCREEN := Vector2(960.0, 540.0)

# Folder gambar di dalam BASE_PATH.
const P_VILL := "01_characters_villagers/sprites/"
const P_SAR := "02_characters_sar_team/sprites/"
const P_VIC := "03_characters_victims/sprites/"
const P_ENV := "04_env_village_before/sprites/"
const P_FLOOD := "05_env_village_flood/sprites/"
const P_DAM := "06_env_dam/sprites/"
const P_VFX := "07_vfx/sprites/"
const P_EQ := "08_vehicles_equipment/sprites/"
const P_OBS := "09_obstacles/sprites/"
const P_OBJ := "10_interactive_objects/sprites/"
const P_UI := "11_ui_hud/sprites/"

@export_enum("intro", "edukasi") var mode: String = "intro"
@export_file("*.tscn") var next_scene_after_intro: String = "res://scenes/level_3/level_3_flood.tscn"
@export_file("*.tscn") var next_scene_after_edukasi: String = "res://scenes/shared/menu.tscn"

var _world: Node2D
var _icon_holder: Node2D
var _ui: CanvasLayer
var _panel: Panel
var _title_label: Label
var _text_label: Label
var _hint_label: Label
var _flash: ColorRect
var _fade: ColorRect

var _builders: Array = []
var _scene_index: int = -1
var _scene_title: String = ""
var _steps: Array = []
var _step_index: int = -1
var _typing: Tween
var _busy: bool = true
var _rain_sprites: Array = []

# Objek yang diubah selama cutscene berjalan.
var _dam: Sprite2D
var _water: Node2D
var _water_tiles: Array = []   # semua tile air yang ganti frame tiap saat
var _flood_frames: Array[Texture2D] = []
var _flood_t: float = 0.0
var _gush: AnimatedSprite2D
var _boat5: AnimatedSprite2D
var _boat6: AnimatedSprite2D
var _eq_items: Array = []
var _team5: Array = []


func _ready() -> void:
	_world = Node2D.new()
	add_child(_world)
	_build_ui()
	if mode == "edukasi":
		_builders = [_build_edukasi]
	else:
		_builders = [_build_s1, _build_s2, _build_s3, _build_s4, _build_s5, _build_s6]
	_next_scene()


func _process(delta: float) -> void:
	# Permukaan air banjir bergelombang (ganti 4 frame).
	if not _water_tiles.is_empty() and not _flood_frames.is_empty():
		_flood_t += delta
		var frame: Texture2D = _flood_frames[int(_flood_t * 4.0) % _flood_frames.size()]
		for tile in _water_tiles:
			if is_instance_valid(tile):
				tile.texture = frame
				var r: Rect2 = tile.region_rect          # gelombang bergeser pelan ke kanan
				r.position.x = fposmod(_flood_t * 10.0, 64.0)
				tile.region_rect = r

	# Hujan bergulir ke bawah (kalau scene aktif punya hujan).
	for i in range(_rain_sprites.size()):
		var rain: Sprite2D = _rain_sprites[i]
		var speed: float = 520.0 if i % 2 == 0 else 360.0
		var r: Rect2 = rain.region_rect
		var tex_size: Vector2 = rain.texture.get_size()
		r.position.y = fposmod(r.position.y - speed * delta, tex_size.y)
		r.position.x = fposmod(r.position.x - speed * 0.12 * delta, tex_size.x)
		rain.region_rect = r


# ---------------------------------------------------------------- Antarmuka

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)

	# Kotak teks di bagian bawah layar.
	_panel = Panel.new()
	_panel.position = Vector2(40.0, 385.0)
	_panel.size = Vector2(880.0, 135.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.16, 0.33, 0.92)
	style.border_color = Color(0.97, 0.91, 0.79)
	style.set_border_width_all(4)
	_panel.add_theme_stylebox_override("panel", style)
	_ui.add_child(_panel)

	_title_label = Label.new()
	_title_label.position = Vector2(20.0, 8.0)
	_title_label.size = Vector2(840.0, 26.0)
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color("ffb55a"))
	_panel.add_child(_title_label)

	_text_label = Label.new()
	_text_label.position = Vector2(20.0, 38.0)
	_text_label.size = Vector2(840.0, 70.0)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 18)
	_text_label.add_theme_color_override("font_color", Color("f7e9c9"))
	_panel.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.position = Vector2(470.0, 110.0)
	_hint_label.size = Vector2(390.0, 20.0)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.text = "[E / Spasi / klik] lanjut    [Enter] lewati"
	_hint_label.add_theme_font_size_override("font_size", 12)
	_hint_label.add_theme_color_override("font_color", Color("a8a08c"))
	_panel.add_child(_hint_label)

	# Kilat putih (efek petir) dan layar hitam (transisi).
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.size = SCREEN
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_flash)

	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade.size = SCREEN
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)


# ------------------------------------------------------------ Alur cutscene

func _next_scene() -> void:
	_busy = true
	_scene_index += 1
	if _scene_index >= _builders.size():
		_finish()
		return

	if _scene_index > 0:
		var fade_out := create_tween()
		fade_out.tween_property(_fade, "color:a", 1.0, 0.4)
		await fade_out.finished

	_clear_world()
	var builder: Callable = _builders[_scene_index]
	_steps = builder.call()
	_step_index = -1

	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 0.5)
	await fade_in.finished

	_busy = false
	_next_step()


func _next_step() -> void:
	_step_index += 1
	if _step_index >= _steps.size():
		_next_scene()
		return

	var step: Dictionary = _steps[_step_index]
	var text: String = step["text"]
	_title_label.text = step.get("title", _scene_title)
	_text_label.text = text
	_text_label.visible_ratio = 0.0
	if _typing != null:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_text_label, "visible_ratio", 1.0, maxf(0.5, text.length() * 0.02))

	if step.has("do"):
		var action: Callable = step["do"]
		action.call()


func _finish() -> void:
	_busy = true
	var path: String = next_scene_after_intro if mode == "intro" else next_scene_after_edukasi
	if mode == "intro":
		Engine.set_meta("level3_intro_done", true)
	elif Engine.has_meta("level3_intro_done"):
		Engine.remove_meta("level3_intro_done")   # main berikutnya mulai dengan cutscene lagi
	var fade_out := create_tween()
	fade_out.tween_property(_fade, "color:a", 1.0, 0.5)
	await fade_out.finished
	if ResourceLoader.exists(path):
		get_tree().change_scene_to_file(path)
	else:
		_fade.color.a = 0.0
		_title_label.text = "Selesai"
		_text_label.text = "Scene tujuan belum ditemukan: " + path
		_text_label.visible_ratio = 1.0
		
func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	var advance: bool = false

	# Kontrol dialog (sama untuk semua level):
	#   E / Spasi / klik = lanjut dialog,  Enter = lewati cutscene.
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_ESCAPE:
			_finish()
			return
		if key.keycode == KEY_E or key.keycode == KEY_SPACE:
			advance = true

	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		advance = true

	if not advance:
		return
	# Tekan saat teks masih mengetik = tampilkan teks penuh dulu.
	if _typing != null and _typing.is_running():
		_typing.kill()
		_text_label.visible_ratio = 1.0
		return
	_next_step()


func _clear_world() -> void:
	for child in _world.get_children():
		child.queue_free()
	_rain_sprites.clear()
	_water_tiles.clear()
	_world.position = Vector2.ZERO


# ------------------------------------------------------------------ Pembantu

func _tex(rel: String) -> Texture2D:
	var path: String = BASE_PATH + rel
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	push_warning("Cutscene: gambar tidak ditemukan: " + path)
	return null


func _rect(color: Color, x: float, y: float, w: float, h: float, parent: Node = null) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p: Node = parent if parent != null else _world
	p.add_child(r)
	return r


# Gambar diam. Posisi (x, ground_y) = tengah-bawah gambar.
func _add_sprite(rel: String, x: float, ground_y: float, sc: float = 3.0, parent: Node = null) -> Sprite2D:
	var tex := _tex(rel)
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2(sc, sc)
	var h: float = 0.0
	if tex != null:
		h = tex.get_height()
	s.position = Vector2(x, ground_y - h * sc * 0.5)
	var p: Node = parent if parent != null else _world
	p.add_child(s)
	return s


# Animasi dari beberapa file bernomor: prefix_00.png, prefix_01.png, dan seterusnya.
func _add_anim(prefix: String, first: int, count: int, fps: float, x: float, ground_y: float, sc: float = 3.0, parent: Node = null) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", fps)
	var h: float = 0.0
	for i in range(count):
		var tex := _tex("%s_%02d.png" % [prefix, first + i])
		if tex != null:
			frames.add_frame("default", tex)
			h = tex.get_height()
	var a := AnimatedSprite2D.new()
	a.sprite_frames = frames
	a.scale = Vector2(sc, sc)
	a.position = Vector2(x, ground_y - h * sc * 0.5)
	var p: Node = parent if parent != null else _world
	p.add_child(a)
	if frames.get_frame_count("default") > 0:
		a.play("default")
	return a


# Mencari baris pertama di gambar rumah yang berisi air (biru).
func _waterline_row(tex: Texture2D) -> float:
	var img: Image = tex.get_image()
	if img != null:
		for y in range(img.get_height()):
			var c: Color = img.get_pixel(2, y)
			if c.a > 0.5 and c.b > 0.85 and c.r < 0.65:
				return float(y)
	return tex.get_height() * 0.6


# Rumah terendam, garis airnya disejajarkan dengan permukaan air (water_y).
func _add_house_on_water(rel: String, x: float, water_y: float, sc: float) -> Sprite2D:
	var tex := _tex(rel)
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2(sc, sc)
	if tex != null:
		var row: float = _waterline_row(tex)
		s.position = Vector2(x, water_y + (tex.get_height() * 0.5 - row) * sc)
	_world.add_child(s)
	return s

const WATER_DIR := "res://assets/RESCUE_RUSH_assets/RESCUE_RUSH_water_brown/"
const AP := "res://assets/RESCUE_RUSH_assets/pix_v2/"

func _ptex(file: String) -> Texture2D:
	return load(AP + file) as Texture2D


# Gambar pixel. Posisi (x, bottom_y) = tengah-bawah gambar.
func _add_px(file: String, x: float, bottom_y: float, sc: float = 1.0, parent: Node = null) -> Sprite2D:
	var tex := _ptex(file)
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2(sc, sc)
	var h: float = 0.0
	if tex != null:
		h = tex.get_height()
	s.position = Vector2(x, bottom_y - h * sc * 0.5)
	var p: Node = parent if parent != null else _world
	p.add_child(s)
	return s


func _add_storm_background(sky_y: float = 0.0) -> void:
	_rect(Color("17261c"), 0, 470, 960, 70)
	var sky := Sprite2D.new()
	sky.texture = _ptex("sky_cut.png")
	sky.centered = false
	sky.scale = Vector2(4.0, 4.0)
	sky.position = Vector2(0.0, sky_y)
	_world.add_child(sky)


func _add_ground(y: float = 322.0) -> void:
	var g := Sprite2D.new()
	g.texture = _ptex("ground_wet.png")
	g.centered = false
	g.scale = Vector2(4.0, 4.0)
	g.position = Vector2(0.0, y)
	_world.add_child(g)


# Air banjir pixel. Permukaan air berada di y node pembawa.
func _make_water(x: float, surface_y: float, w: float) -> Node2D:
	var holder := Node2D.new()
	holder.position = Vector2(x, surface_y)
	if _flood_frames.is_empty():
		for i in range(8):
			_flood_frames.append(load(WATER_DIR + "sprites/edge_crest_loop_%02d.png" % i))
	# Badan air: tile arus cokelat yang diulang.
	var body := Sprite2D.new()
	body.texture = load(WATER_DIR + "tiles_static/water_flow_static.png")
	body.centered = false
	body.position = Vector2(0.0, 11.0)
	body.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	body.region_enabled = true
	body.region_rect = Rect2(0.0, 0.0, w, 420.0)
	holder.add_child(body)
	# Permukaan: garis ombak (crest) yang beranimasi.
	var tile := Sprite2D.new()
	tile.texture = _flood_frames[0]
	_water_tiles.append(tile)
	tile.centered = false
	tile.position = Vector2(0.0, -5.0)
	tile.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tile.region_enabled = true
	tile.region_rect = Rect2(0.0, 0.0, w, 16.0)
	holder.add_child(tile)
	_world.add_child(holder)
	return holder


# Orang saja di atap, kaki di (x, feet_y).
func _add_roof_person(kind: String, x: float, feet_y: float, sc: float) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 6.0)
	var h: float = 29.0
	for i in range(4):
		var tex := _ptex("vic_roof_%s_%02d.png" % [kind, i])
		if tex != null:
			frames.add_frame("default", tex)
			h = tex.get_height()
	var a := AnimatedSprite2D.new()
	a.sprite_frames = frames
	a.scale = Vector2(sc, sc)
	a.position = Vector2(x, feet_y - h * sc * 0.5)
	_world.add_child(a)
	a.play("default")
	return a

func _add_rain(alpha: float = 0.55) -> void:
	var files: Array = [P_VFX + "rain_heavy_loop_00.png", P_VFX + "rain_heavy_loop_02.png"]
	for i in range(files.size()):
		var tex := _tex(files[i])
		if tex == null:
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(32.0 * i, 21.0 * i, SCREEN.x + 64.0, SCREEN.y + 64.0)
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.modulate = Color(1.0, 1.0, 1.0, alpha)
		s.z_index = 2   # hujan selalu di depan air dan bendungan
		_world.add_child(s)
		_rain_sprites.append(s)


# Karakter berjalan bolak-balik. Awali dengan x_to > x_from.
func _patrol(node: AnimatedSprite2D, x_from: float, x_to: float, seconds: float) -> void:
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:x", x_to, seconds)
	tw.tween_callback(_set_flip.bind(node, true))
	tw.tween_property(node, "position:x", x_from, seconds)
	tw.tween_callback(_set_flip.bind(node, false))


func _set_flip(node: AnimatedSprite2D, value: bool) -> void:
	node.flip_h = value


# Bergoyang naik-turun pelan (efek terapung).
func _bob(node: Node2D, amount: float, seconds: float) -> void:
	var base: float = node.position.y
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:y", base + amount, seconds).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:y", base - amount, seconds).set_trans(Tween.TRANS_SINE)


func _flash_screen() -> void:
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.7, 0.05)
	tw.tween_property(_flash, "color:a", 0.0, 0.4)


func _shake(strength: float, seconds: float) -> void:
	var tw := create_tween()
	for i in range(int(seconds / 0.05)):
		tw.tween_property(_world, "position", Vector2(randf_range(-strength, strength), randf_range(-strength, strength)), 0.05)
	tw.tween_property(_world, "position", Vector2.ZERO, 0.05)


# ------------------------------------------------------------ Scene 1 sampai 6

func _build_s1() -> Array:
	_scene_title = "Scene 1 - Kehidupan Normal"
	_rect(Color("8fd3ff"), 0, 0, 960, 380)    # langit
	_rect(Color("6dbb4f"), 0, 230, 960, 150)  # rumput
	_add_sprite(P_ENV + "houses_wood_00.png", 150, 280, 3.0)
	_add_sprite(P_ENV + "houses_concrete_00.png", 400, 280, 3.0)
	_add_sprite(P_ENV + "houses_wood_01.png", 650, 280, 3.0)
	_add_sprite(P_ENV + "houses_concrete_01.png", 880, 280, 3.0)
	_add_sprite(P_ENV + "trees_00.png", 40, 290, 3.0)
	_add_sprite(P_ENV + "trees_01.png", 525, 290, 3.0)
	_add_sprite(P_ENV + "street_lamps_00.png", 275, 300, 3.0)
	for i in range(11):
		_add_sprite(P_ENV + "roads_00.png", 48.0 + 96.0 * i, 335, 3.0)

	# Warga yang berjalan (frame 4-7) dan yang berdiri/bermain (frame 0-3).
	var walker := _add_anim(P_VILL + "adult_male", 4, 4, 6.0, 120, 340, 3.0)
	_patrol(walker, 120.0, 760.0, 8.0)
	var walker2 := _add_anim(P_VILL + "farmer", 4, 4, 6.0, 300, 340, 3.0)
	_patrol(walker2, 300.0, 880.0, 10.0)
	_add_anim(P_VILL + "adult_female", 0, 4, 4.0, 360, 345, 3.0)
	_add_anim(P_VILL + "village_worker", 0, 4, 4.0, 480, 345, 3.0)
	_add_anim(P_VILL + "young_boy", 0, 4, 4.0, 560, 345, 3.0)
	_add_anim(P_VILL + "young_girl", 0, 4, 4.0, 620, 345, 3.0)
	_add_anim(P_VILL + "elderly_woman", 0, 4, 4.0, 760, 345, 3.0)
	return [
		{"text": "Desa A, pagi hari. Warga beraktivitas seperti biasa: berjalan, bekerja, dan anak-anak bermain di jalan desa."},
		{"text": "Suasana desa terasa damai. Di hulu sungai, sebuah bendungan menahan air untuk kebutuhan desa ini."},
	]


func _build_s2() -> Array:
	_scene_title = "Scene 2 - Hujan Deras"
	_add_storm_background()
	_add_ground()
	_dam = _add_px("dam_intact.png", 316.0, 346.0, 4.0)   # mentok kiri: tepi kiri bendungan di luar layar
	_add_rain(0.6)
	return [
		{"text": "Langit berubah mendung. Hujan deras turun terus-menerus, dan permukaan air di bendungan semakin naik."},
		{"text": "Dinding bendungan tidak kuat menahan tekanan air. Retakan mulai muncul dan air merembes keluar.", "do": _s2_crack},
	]


func _s2_crack() -> void:
	_dam.texture = _ptex("dam_cracked.png")
	_flash_screen()


func _build_s3() -> Array:
	_scene_title = "Scene 3 - Bendungan Jebol"
	_add_storm_background()
	_add_ground()
	_dam = _add_px("dam_cracked.png", 240.0, 346.0, 3.0)
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 8.0)
	for i in range(4):
		frames.add_frame("default", _ptex("gush_%d.png" % i))
	_gush = AnimatedSprite2D.new()
	_gush.sprite_frames = frames
	_gush.centered = false
	_gush.scale = Vector2(3.0, 3.0)
	_gush.position = Vector2(240.0 - 81.0 * 3.0, 346.0 - 87.0 * 3.0)
	_gush.visible = false
	_world.add_child(_gush)
	_add_px("house_A.png", 545.0, 346.0, 3.0)
	_add_px("house_B.png", 705.0, 346.0, 3.0)
	_add_px("house_C.png", 865.0, 346.0, 3.0)
	_add_anim(P_VILL + "adult_female", 12, 4, 6.0, 480, 366, 2.2)
	_add_anim(P_VILL + "young_boy", 12, 4, 6.0, 610, 366, 2.2)
	_add_anim(P_VILL + "elderly_man", 12, 4, 6.0, 760, 366, 2.2)
	_add_anim(P_VILL + "village_worker", 12, 4, 6.0, 900, 366, 2.2)
	_water = _make_water(0.0, 560.0, 960.0)   # mulai di bawah layar, lalu naik memenuhi seluruh lebar layar
	_dam.z_index = 1     # bendungan dan semburan tetap di depan air
	_gush.z_index = 1
	_add_rain(0.5)
	return [
		{"text": "Bendungan jebol! Dinding beton runtuh dan air bah mengalir deras menuju Desa A.", "do": _s3_break},
		{"text": "Air menerjang desa. Rumah-rumah mulai terendam, sebagian warga terseret arus, sebagian lain naik ke atap rumah.", "do": _s3_flood},
	]


func _s3_break() -> void:
	_dam.texture = _ptex("dam_burst.png")
	_gush.visible = true
	_gush.play("default")
	_flash_screen()
	_shake(6.0, 1.2)


# Air naik pelan-pelan dari bawah, memenuhi seluruh lebar layar (sampai kiri).
func _s3_flood() -> void:
	var tw := _water.create_tween()
	tw.tween_property(_water, "position:y", 282.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_s3_roof_victims)


# Dua warga naik ke atap (rumahnya tetap ada).
func _s3_roof_victims() -> void:
	_add_roof_person("standing", 705.0, 252.0, 1.8)
	_add_roof_person("sitting", 865.0, 252.0, 1.8)


func _build_s4() -> Array:
	_scene_title = "Scene 4 - Pusat Komando SAR"
	_rect(Color("2b3a67"), 0, 0, 960, 300)    # dinding
	_rect(Color("1f2a4d"), 0, 290, 960, 20)   # papan bawah dinding
	_rect(Color("4a3b2e"), 0, 310, 960, 70)   # lantai
	# Papan peta dengan penanda bahaya banjir.
	_rect(Color("1d1d1d"), 56, 36, 368, 208)
	_rect(Color("e8dcc0"), 60, 40, 360, 200)
	_rect(Color("4aa8e8"), 100, 150, 280, 40)
	_add_anim(P_UI + "flood_danger_indicator", 0, 3, 3.0, 240, 150, 3.0)
	# Meja, radio, dan senter.
	_rect(Color("6b4a2f"), 500, 250, 400, 20)
	_rect(Color("4a3220"), 520, 270, 20, 50)
	_rect(Color("4a3220"), 860, 270, 20, 50)
	_add_sprite(P_EQ + "equipment_05.png", 590, 250, 4.0)
	_add_sprite(P_EQ + "equipment_06.png", 700, 250, 4.0)
	# Anggota tim.
	_add_anim(P_SAR + "sar_leader", 0, 4, 4.0, 300, 370, 3.0)
	_add_anim(P_SAR + "boat_operator", 0, 4, 4.0, 420, 370, 3.0)
	_add_anim(P_SAR + "medic", 0, 4, 4.0, 640, 370, 3.0)
	_add_anim(P_SAR + "sar_rescuer_male", 0, 4, 4.0, 780, 370, 3.0)
	return [
		{"text": "Radio darurat berbunyi di pusat komando SAR: bendungan jebol, dan Desa A dilanda banjir. Warga membutuhkan pertolongan!"},
		{"title": "Ketua Tim SAR", "text": "\"Semua unit siaga! Banyak warga terseret arus dan terjebak di atap rumah. Siapkan perahu karet, kita berangkat sekarang!\""},
	]


func _build_s5() -> Array:
	_scene_title = "Scene 5 - Persiapan dan Keberangkatan"
	_eq_items.clear()
	_team5.clear()
	_rect(Color("5d6b7a"), 0, 0, 960, 290)    # dinding gudang
	_rect(Color("3f444d"), 0, 290, 960, 90)   # lantai
	# Meja perlengkapan.
	_rect(Color("6b4a2f"), 40, 215, 440, 14)
	_rect(Color("4a3220"), 60, 229, 16, 61)
	_rect(Color("4a3220"), 444, 229, 16, 61)
	var item_files: Array = ["equipment_00.png", "equipment_01.png", "equipment_02.png", "equipment_03.png", "equipment_05.png", "equipment_04.png"]
	for i in range(item_files.size()):
		_eq_items.append(_add_sprite(P_EQ + item_files[i], 110.0 + 72.0 * i, 215, 3.0))
	# Perahu karet dan tim.
	_boat5 = _add_anim(P_EQ + "boat_orange", 0, 2, 2.0, 760, 345, 3.0)
	_team5.append(_add_anim(P_SAR + "sar_rescuer_female", 0, 4, 4.0, 250, 372, 3.0))
	_team5.append(_add_anim(P_SAR + "medic", 0, 4, 4.0, 350, 372, 3.0))
	_team5.append(_add_anim(P_SAR + "sar_leader", 0, 4, 4.0, 450, 372, 3.0))
	return [
		{"text": "Tim SAR mengambil perlengkapan: pelampung, tali penyelamat, radio komunikasi, dan kotak P3K."},
		{"text": "Perahu karet dan semua perlengkapan dinaikkan. Tim bergegas berangkat menuju Desa A.", "do": _s5_depart},
	]


func _s5_depart() -> void:
	var target := Vector2(760.0, 300.0)
	for i in range(_eq_items.size()):
		var item: Sprite2D = _eq_items[i]
		var tw := item.create_tween()
		tw.tween_interval(0.2 * i)
		tw.tween_property(item, "position", target, 0.8)
		tw.parallel().tween_property(item, "modulate:a", 0.0, 0.8)
	var boat_tween := _boat5.create_tween()
	boat_tween.tween_interval(2.5)
	boat_tween.tween_property(_boat5, "position:x", 1300.0, 3.0)
	for i in range(_team5.size()):
		var member: AnimatedSprite2D = _team5[i]
		var t := member.create_tween()
		t.tween_interval(2.5)
		t.tween_property(member, "position:x", member.position.x + 900.0, 3.0)

func _build_s6() -> Array:
	_scene_title = "Scene 6 - Tim SAR di Atas Perahu"
	var water_y: float = 250.0
	_add_storm_background(-90.0)
	_make_water(0.0, water_y, 960.0)
	var roof_x: Array = [120.0, 340.0, 580.0, 820.0]
	var roof_v: Array = ["A", "B", "C", "A"]
	for i in range(roof_x.size()):
		var roof := Sprite2D.new()
		roof.texture = _ptex("house_roof_%s.png" % roof_v[i])
		roof.centered = false
		roof.scale = Vector2(3.0, 3.0)
		roof.flip_h = (i == 3)
		roof.position = Vector2(roof_x[i] - 22.0 * 3.0, water_y - 21.0 * 3.0 + 2.0)
		_world.add_child(roof)
	# Puing yang hanyut.
	var debris_files: Array = ["obstacles_01.png", "obstacles_02.png", "obstacles_07.png"]
	var debris_x: Array = [240.0, 620.0, 880.0]
	for i in range(debris_files.size()):
		var d := _add_sprite(P_OBS + debris_files[i], debris_x[i], water_y + 12.0, 3.0)
		var dx: float = d.position.x
		var dtw := d.create_tween().set_loops()
		dtw.tween_property(d, "position:x", dx + 120.0, 6.0)
		dtw.tween_property(d, "position:x", dx, 6.0)
	# Perahu masuk dari kiri.
	_boat6 = _add_anim(P_EQ + "boat_with_sar", 0, 4, 6.0, -160, water_y + 16.0, 3.0)
	_bob(_boat6, 4.0, 0.9)
	_add_rain(0.4)
	return [
		{"text": "Perahu karet memasuki wilayah banjir. Desa A sudah dipenuhi air dan banyak rumah terendam.", "do": _s6_boat_in},
		{"title": "Misi Dimulai", "text": "Selamatkan semua warga dan antar ke posko. Hindari kayu dan puing yang hanyut. Kontrol: A/D gerak, W/S pindah jalur, E menolong korban."},
	]


func _s6_boat_in() -> void:
	var tw := _boat6.create_tween()
	tw.tween_property(_boat6, "position:x", 480.0, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ Scene 8

func _build_edukasi() -> Array:
	_scene_title = "Scene 8 - Pelajaran dari Misi"
	_rect(Color("1d2b53"), 0, 0, 960, 540)
	_rect(Color("26397a"), 0, 0, 960, 60)
	_icon_holder = Node2D.new()
	_world.add_child(_icon_holder)
	return [
		{"title": "Pentingnya Peringatan Dini",
		 "text": "Peringatan dini memberi waktu untuk bersiap. Saat sirene atau pengumuman resmi terdengar, segera ikuti arahan dan jangan menunggu air datang.",
		 "do": _edu_icon.bind(0)},
		{"title": "Kenali Tanda Bahaya Bendungan",
		 "text": "Retakan pada tubuh bendungan, rembesan air, dan debit sungai yang naik mendadak adalah tanda bahaya. Segera laporkan kepada petugas atau pihak berwenang.",
		 "do": _edu_icon.bind(1)},
		{"title": "Segera Evakuasi",
		 "text": "Jika ada peringatan, segera menuju posko atau titik evakuasi lewat jalur yang aman. Siapkan tas siaga bencana berisi dokumen penting, obat, dan air minum.",
		 "do": _edu_icon.bind(2)},
		{"title": "Cari Tempat Tinggi dan Aman",
		 "text": "Jika belum sempat dievakuasi, naiklah ke tempat yang tinggi dan kokoh, seperti lantai atas atau atap rumah, lalu beri tanda agar terlihat oleh tim SAR.",
		 "do": _edu_icon.bind(3)},
		{"title": "Jangan Menerobos Arus Banjir",
		 "text": "Arus banjir bisa menyeret orang dewasa dan kendaraan. Hindari berjalan atau berkendara menerobos arus, meskipun air terlihat dangkal.",
		 "do": _edu_icon.bind(4)},
		{"title": "Gunakan Alat Keselamatan dan Ikuti Arahan SAR",
		 "text": "Kenakan pelampung, tetap tenang di perahu, dan ikuti arahan petugas SAR. Keselamatan bersama dimulai dari kepatuhan pada petunjuk yang benar.",
		 "do": _edu_icon.bind(5)},
		{"title": "Misi Selesai",
		 "text": "Terima kasih sudah menjadi bagian dari tim SAR! Tekan E / Spasi untuk kembali ke menu.",
		 "do": _edu_icon.bind(-1)},
	]


func _edu_icon(page: int) -> void:
	for child in _icon_holder.get_children():
		child.queue_free()
	match page:
		0:
			_add_anim(P_UI + "flood_danger_indicator", 0, 3, 3.0, 480, 350, 8.0, _icon_holder)
		1:
			_add_px("dam_cracked.png", 480.0, 350.0, 3.0, _icon_holder)
		2:
			_add_anim(P_OBJ + "evacuation_area_marker", 0, 2, 2.0, 480, 350, 6.0, _icon_holder)
		3:
			_add_anim(P_VIC + "rooftop_sitting", 0, 4, 6.0, 480, 355, 5.0, _icon_holder)
		4:
			_add_anim(P_DAM + "floodwater_rushing", 0, 4, 6.0, 480, 300, 5.0, _icon_holder)
		5:
			_add_sprite(P_EQ + "equipment_00.png", 360, 330, 6.0, _icon_holder)
			_add_sprite(P_EQ + "equipment_01.png", 480, 330, 6.0, _icon_holder)
			_add_sprite(P_EQ + "equipment_04.png", 600, 330, 6.0, _icon_holder)
		_:
			pass
