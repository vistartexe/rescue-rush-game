extends Node2D
## Cutscene Level 3 (Bendungan Jebol dan Banjir).
## mode "intro"   : Scene 1-6 (desa normal sampai tim SAR di atas perahu), lalu masuk ke level.
## mode "edukasi" : Scene 8 (pesan edukasi setelah misi), lalu kembali ke menu.
## Semua visual dibuat lewat kode dari aset di BASE_PATH.

const Sfx = preload("res://scripts/shared/sfx.gd")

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
@export_file("*.tscn") var next_scene_after_intro: String = "res://scenes/level_3_flood/level_3_flood.tscn"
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
var _last_blip_char: int = 0
var _busy: bool = true
var _leaving: bool = false
var _rain_sprites: Array = []

# Loop Audio
var _ambient_snd: AudioStreamPlayer
var _rain_snd: AudioStreamPlayer
var _siren_snd: AudioStreamPlayer
var _static_snd: AudioStreamPlayer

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

# Percakapan (gelembung ucapan)
var _chat_node: Node2D = null          # pemilik timer percakapan (ikut hilang saat scene diganti)
var _chat_lines: Array = []
var _chat_i: int = 0
var _chat_loop: bool = true
var _chat_actors: Array = []           # tokoh yang saling menoleh saat ada yang bicara
var _bubble: Node2D = null
var _cast: Dictionary = {}             # nama tokoh -> node
var _car: Sprite2D = null
var _leader: AnimatedSprite2D = null

# Kuis
var _quiz_active: bool = false
var _quiz_done: bool = false
var _quiz_layer: Control
var _quiz_header: Label
var _quiz_question: Label
var _quiz_feedback: Label
var _quiz_hint: Label
var _quiz_next_btn: Button
var _quiz_buttons: Array = []
var _quiz_i: int = 0
var _quiz_score: int = 0
var _quiz_answered: bool = false
var _quiz_map: Array = []


func _ready() -> void:
	_world = Node2D.new()
	add_child(_world)
	_build_ui()
	if mode == "edukasi":
		_builders = [_build_edukasi]
	else:
		_builders = [_build_s1, _build_s2, _build_s3, _build_s4, _build_s5, _build_s6]
	_next_scene()


func _stop_all_audio(fade_dur: float = 0.25) -> void:
	Sfx.stop(_ambient_snd, fade_dur)
	Sfx.stop(_rain_snd, fade_dur)
	Sfx.stop(_siren_snd, fade_dur)
	Sfx.stop(_static_snd, fade_dur)
	_ambient_snd = null
	_rain_snd = null
	_siren_snd = null
	_static_snd = null


func _start_rain_audio(db: float) -> void:
	Sfx.stop(_rain_snd, 0.15)
	_rain_snd = Sfx.loop(self, "rain_loop", db)
	if _rain_snd != null:
		return
	# Cadangan suara hujan otomatis jika kunci "rain_loop" belum ada di sfx.gd
	var rate := 22050
	var samples := rate * 2
	var data := PackedByteArray()
	data.resize(samples * 2)
	var prev := 0.0
	var lp := 0.0
	for i in range(samples):
		var white := randf_range(-1.0, 1.0)
		lp = lp * 0.65 + white * 0.35
		var drop := white * 0.45 if randf() < 0.035 else 0.0
		var sample := clampf((lp - prev * 0.45) * 0.55 + drop, -1.0, 1.0)
		prev = lp
		data.encode_s16(i * 2, int(sample * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples
	wav.data = data
	var p := AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = db
	add_child(p)
	p.play()
	_rain_snd = p


func _process(delta: float) -> void:
	# Suara ketikan dialog (blip) setiap 3 huruf muncul.
	if _text_label != null and _text_label.visible_ratio < 1.0 and not _text_label.text.is_empty():
		var cur_char: int = int(_text_label.visible_ratio * _text_label.text.length())
		if cur_char / 3 != _last_blip_char / 3:
			_last_blip_char = cur_char
			Sfx.play(self, "blip", -14.0, randf_range(0.9, 1.15))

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
	_hint_label.text = "[Spasi / klik] lanjut    [Esc] lewati"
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
	_title_label.visible = _title_label.text != ""
	_text_label.position.y = 38.0 if _title_label.visible else 18.0
	_text_label.text = text
	_text_label.visible_ratio = 0.0
	_last_blip_char = 0
	if _typing != null:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_text_label, "visible_ratio", 1.0, maxf(0.5, text.length() * 0.02))

	if step.has("do"):
		var action: Callable = step["do"]
		action.call()


func _finish() -> void:
	if _leaving:
		return
	_leaving = true
	_busy = true
	get_tree().paused = false
	_stop_all_audio(0.25)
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
		_leaving = false
		_fade.color.a = 0.0
		_title_label.text = "Selesai"
		_text_label.text = "Scene tujuan belum ditemukan: " + path
		_text_label.visible_ratio = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if _quiz_active:
		_quiz_input(event)
		return
	if _busy:
		return
	var advance: bool = false

	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_ESCAPE:
			Sfx.play(self, "select", -8.0)
			_finish()
			return
		if key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
			advance = true

	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		advance = true

	if not advance:
		return
	Sfx.play(self, "select", -8.0)
	# Tekan saat teks masih mengetik = tampilkan teks penuh dulu.
	if _typing != null and _typing.is_running():
		_typing.kill()
		_text_label.visible_ratio = 1.0
		return
	_next_step()


func _clear_world() -> void:
	_stop_all_audio(0.2)
	_stop_chat()
	_chat_actors.clear()
	_cast.clear()
	_car = null
	_leader = null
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
	var rain_db: float = lerpf(-18.0, -9.0, clampf(alpha, 0.0, 1.0))
	_start_rain_audio(rain_db)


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
	Sfx.play(self, "crash", -11.0, 0.45)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.7, 0.05)
	tw.tween_property(_flash, "color:a", 0.0, 0.4)


func _shake(strength: float, seconds: float) -> void:
	var tw := create_tween()
	for i in range(int(seconds / 0.05)):
		tw.tween_property(_world, "position", Vector2(randf_range(-strength, strength), randf_range(-strength, strength)), 0.05)
	tw.tween_property(_world, "position", Vector2.ZERO, 0.05)


# ------------------------------------------------ Percakapan: gelembung ucapan

# Tokoh warga yang ikut percakapan (saling menoleh, melompat kecil saat bicara).
func _actor(prefix: String, first: int, count: int, fps: float, x: float, ground_y: float, sc: float = 3.0) -> AnimatedSprite2D:
	var a := _add_anim(P_VILL + prefix, first, count, fps, x, ground_y, sc)
	a.set_meta("prefix", prefix)
	a.set_meta("base_y", a.position.y)
	_chat_actors.append(a)
	return a


# Ganti animasi tokoh (mis. panik = frame 12-15).
func _set_frames(node: AnimatedSprite2D, first: int, count: int, fps: float) -> void:
	var prefix: String = node.get_meta("prefix", "")
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", fps)
	for i in range(count):
		var tex := _tex("%s%s_%02d.png" % [P_VILL, prefix, first + i])
		if tex != null:
			frames.add_frame("default", tex)
	node.sprite_frames = frames
	node.play("default")


# lines: [{"who": node, "text": "...", "do": Callable (opsional)}]
func _start_chat(lines: Array, loop: bool = true, delay: float = 0.6) -> void:
	_stop_chat()
	_chat_lines = lines
	_chat_i = 0
	_chat_loop = loop
	_chat_node = Node2D.new()
	_world.add_child(_chat_node)
	var tw := _chat_node.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(_chat_tick)


func _stop_chat() -> void:
	if _chat_node != null and is_instance_valid(_chat_node):
		_chat_node.queue_free()
	_chat_node = null
	if _bubble != null and is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = null


func _chat_tick() -> void:
	if _chat_node == null or not is_instance_valid(_chat_node):
		return
	if _chat_i >= _chat_lines.size():
		if not _chat_loop:
			return
		_chat_i = 0
	var line: Dictionary = _chat_lines[_chat_i]
	_chat_i += 1
	var text: String = line["text"]
	var dur: float = maxf(3.0, text.length() * 0.075)
	if line.has("do"):
		var action: Callable = line["do"]
		action.call()
	var who = line["who"]
	if is_instance_valid(who):
		_say(who, text, dur)
	var tw := _chat_node.create_tween()
	tw.tween_interval(dur + 0.5)
	tw.tween_callback(_chat_tick)


func _say(who: AnimatedSprite2D, text: String, seconds: float) -> void:
	if _bubble != null and is_instance_valid(_bubble):
		_bubble.queue_free()
	for other in _chat_actors:
		if is_instance_valid(other) and other != who:
			other.flip_h = other.position.x > who.position.x    # lawan bicara menoleh
	_hop(who)
	Sfx.play(self, "blip", -12.0, randf_range(0.95, 1.25))
	var frame_h: float = 32.0
	if who.sprite_frames != null and who.sprite_frames.get_frame_count("default") > 0:
		var tex: Texture2D = who.sprite_frames.get_frame_texture("default", 0)
		if tex != null:
			frame_h = tex.get_height()
	var top_y: float = who.position.y - frame_h * who.scale.y * 0.5 - 4.0
	_bubble = _make_bubble(text, Vector2(who.position.x, top_y), seconds)


# Loncat kecil (tanda sedang bicara / bereaksi).
func _hop(node: Node2D) -> void:
	var base: float = node.get_meta("base_y", node.position.y)
	var tw := node.create_tween()
	tw.tween_property(node, "position:y", base - 8.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", base, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "position:y", base - 4.0, 0.08)
	tw.tween_property(node, "position:y", base, 0.08)


# Gelembung ucapan; ujung ekornya (tip) menunjuk kepala pembicara.
func _make_bubble(text: String, tip: Vector2, seconds: float) -> Node2D:
	var width: float = 240.0
	var lines: int = maxi(1, int(ceil(text.length() / 27.0)))
	var height: float = 20.0 + 19.0 * lines
	var root := Node2D.new()
	root.position = tip
	root.z_index = 50
	var left: float = clampf(tip.x - width * 0.5, 8.0, SCREEN.x - width - 8.0) - tip.x
	var top: float = maxf(-height - 10.0, 8.0 - tip.y)
	var panel := Panel.new()
	panel.position = Vector2(left, top)
	panel.size = Vector2(width, height)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.99, 0.95)
	st.border_color = Color(0.1, 0.09, 0.16)
	st.set_border_width_all(3)
	st.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", st)
	root.add_child(panel)
	var label := Label.new()
	label.position = Vector2(10.0, 7.0)
	label.size = Vector2(width - 20.0, height - 12.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.1, 0.09, 0.16))
	panel.add_child(label)
	# ekor gelembung
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(-6.0, top + height - 3.0), Vector2(6.0, top + height - 3.0), Vector2(0.0, 0.0)])
	tail.color = Color(1.0, 0.99, 0.95)
	root.add_child(tail)
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(-6.0, top + height - 1.0), Vector2(0.0, 0.0), Vector2(6.0, top + height - 1.0)])
	edge.width = 3.0
	edge.default_color = Color(0.1, 0.09, 0.16)
	root.add_child(edge)
	_world.add_child(root)
	root.scale = Vector2(0.4, 0.4)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.2, seconds))
	tw.tween_property(root, "modulate:a", 0.0, 0.25)
	tw.tween_callback(root.queue_free)
	return root


# ------------------------------------------------------------ Scene 1 sampai 6

func _build_s1() -> Array:
	_scene_title = ""
	_ambient_snd = Sfx.loop(self, "wind_loop", -28.0)
	_rect(Color("8fd3ff"), 0, 0, 960, 380)    # langit
	_rect(Color("6dbb4f"), 0, 230, 960, 150)  # rumput
	_add_sprite(P_ENV + "houses_wood_00.png", 120, 280, 3.0)
	_add_sprite(P_ENV + "houses_wood_01.png", 690, 280, 3.0)
	_add_sprite(P_ENV + "houses_concrete_01.png", 900, 280, 3.0)
	_add_sprite(P_ENV + "trees_00.png", 40, 290, 3.0)
	_add_sprite(P_ENV + "trees_01.png", 595, 290, 3.0)
	_add_sprite(P_ENV + "street_lamps_00.png", 250, 300, 3.0)
	for i in range(11):
		_add_sprite(P_ENV + "roads_00.png", 48.0 + 96.0 * i, 335, 3.0)

	# Warung Mbah Tini berdiri di rumput di tepi jalan (sejajar dengan rumah), bukan di tengah jalan.
	# Urutan gambar: bagian belakang -> Mbah Tini -> meja depan (Mbah Tini terlihat di belakang meja).
	var wx: float = 420.0
	var wy: float = 284.0
	_add_px("warung_back.png", wx, wy, 2.0)
	_cast["mbah"] = _actor("elderly_woman", 0, 4, 4.0, wx, wy - 18.0, 3.0)
	_add_px("warung_front.png", wx, wy, 2.0)

	# Pembeli ngobrol di pinggir jalan, tepat di depan warung (bukan di badan jalan).
	_cast["dedi"] = _actor("adult_male", 0, 4, 4.0, 335, 300, 3.0)
	_cast["sri"] = _actor("adult_female", 0, 4, 4.0, 480, 304, 3.0)
	_cast["joko"] = _actor("farmer", 0, 4, 4.0, 568, 300, 3.0)
	_cast["dedi"].flip_h = false
	_cast["joko"].flip_h = true

	# Anak-anak berlarian, warga lain berjalan.
	var boy := _add_anim(P_VILL + "young_boy", 4, 4, 8.0, 650, 352, 3.0)
	_patrol(boy, 640.0, 900.0, 4.0)
	_cast["boy"] = boy
	var girl := _add_anim(P_VILL + "young_girl", 4, 4, 8.0, 880, 356, 3.0)
	_patrol(girl, 700.0, 880.0, 3.5)
	var walker := _add_anim(P_VILL + "village_worker", 4, 4, 6.0, 90, 372, 3.0)
	_patrol(walker, 90.0, 800.0, 9.0)

	# Mobil lewat (aset mobil yang nanti jadi rintangan hanyut), muncul di tengah percakapan.
	_car = _add_sprite(P_OBS + "obstacles_07.png", -150, 384, 3.0)
	_car.z_index = 5
	_bob(_car, 1.5, 0.12)
	return [
		{"text": "Pagi di Desa Ngaliyan. Di warung Mbah Tini, warga sarapan sambil ngobrol santai. Ada yang cerita soal lomba, ada yang bahas panen.", "do": _s1_chat},
		{"text": "Anak-anak berlarian di jalan, sesekali mobil lewat. Desa terasa damai. Di hulu sungai, sebuah bendungan menahan air untuk kebutuhan warga."},
	]


func _s1_chat() -> void:
	var c: Dictionary = _cast
	_start_chat([
		{"who": c["mbah"], "text": "Pagi, Pak Dedi! Kopi hitam seperti biasa?"},
		{"who": c["dedi"], "text": "Iya, Mbah. Sama pisang goreng dua ya. Dingin-dingin begini enaknya yang hangat."},
		{"who": c["sri"], "text": "Pak Joko, kemarin anak saya juara dua lomba lari, lho!"},
		{"who": c["joko"], "text": "Wah, hebat, Bu! Anak saya cuma juara makan kerupuk, hahaha."},
		{"who": c["dedi"], "text": "Hahaha! Tapi serius, padi sudah mulai menguning. Panen kali ini pasti bagus."},
		{"who": c["mbah"], "text": "Alhamdulillah. Air bendungan juga lancar, semua sawah kebagian."},
		{"who": c["boy"], "text": "Ibu, lihat! Ada mobil lewat, kencang banget!", "do": _s1_car_pass},
		{"who": c["sri"], "text": "Hati-hati, Nak! Jangan main di tengah jalan!"},
		{"who": c["joko"], "text": "Mbah, tambah teh manis satu ya. Gorengannya enak betul."},
		{"who": c["mbah"], "text": "Sebentar, Pak. Hati-hati, masih panas."},
	])


func _s1_car_pass() -> void:
	if _car == null or not is_instance_valid(_car):
		return
	Sfx.play(self, "rock_hit", -18.0, 0.55)
	_car.position.x = -150.0
	var tw := _car.create_tween()
	tw.tween_property(_car, "position:x", 1120.0, 6.0)


func _build_s2() -> Array:
	_scene_title = ""
	_ambient_snd = Sfx.loop(self, "wind_loop", -18.0)
	_add_storm_background()
	_add_ground()
	_dam = _add_px("dam_intact.png", 316.0, 346.0, 4.0)   # mentok kiri: tepi kiri bendungan di luar layar
	# Warga dan petugas yang cemas melihat bendungan.
	_cast["joko"] = _actor("farmer", 0, 4, 4.0, 690, 374, 3.0)
	_cast["anton"] = _actor("village_worker", 0, 4, 4.0, 795, 374, 3.0)
	_cast["sri"] = _actor("adult_female", 0, 4, 4.0, 895, 374, 3.0)
	for key in _cast:
		_cast[key].flip_h = true      # menghadap ke bendungan
	_add_rain(0.6)
	return [
		{"text": "Hujan deras tak kunjung berhenti. Di dekat bendungan, warga dan petugas mulai cemas melihat air waduk yang terus naik.", "do": _s2_chat},
		{"text": "Tiba-tiba, retakan muncul di dinding bendungan dan air merembes keluar!", "do": _s2_crack},
	]


func _s2_chat() -> void:
	var c: Dictionary = _cast
	_start_chat([
		{"who": c["joko"], "text": "Hujannya nggak berhenti-berhenti dari semalam, Pak Anton."},
		{"who": c["anton"], "text": "Iya, Pak. Semua pintu air sudah dibuka, tapi air waduk masih naik terus."},
		{"who": c["sri"], "text": "Aduh, semoga tembok bendungannya kuat ya. Rumah saya persis di bawah sana."},
		{"who": c["anton"], "text": "Tenang, Bu. Biar saya periksa tembok bendungan sekali lagi."},
		{"who": c["joko"], "text": "Saya ikut, Pak. Perasaan saya nggak enak dari tadi."},
	])


func _s2_crack() -> void:
	Sfx.play(self, "rock_hit", -3.0, 0.75)
	Sfx.play(self, "crash", -5.0, 1.1)
	if _siren_snd == null:
		_siren_snd = Sfx.loop(self, "@alarm_siren_loop", -20.0)
	_dam.texture = _ptex("dam_cracked.png")
	_flash_screen()
	_shake(3.0, 0.5)
	var c: Dictionary = _cast
	for key in c:
		if is_instance_valid(c[key]):
			_set_frames(c[key], 12, 4, 6.0)     # panik, tangan di atas kepala
			_hop(c[key])
	_start_chat([
		{"who": c["anton"], "text": "Astaga! Ada retakan di tembok bendungan, dan airnya merembes!"},
		{"who": c["sri"], "text": "Cepat kabari warga! Suruh semuanya mengungsi sekarang juga!"},
		{"who": c["joko"], "text": "Saya lari ke desa dulu! Bunyikan sirene, Pak Anton!"},
	], false, 0.4)


func _build_s3() -> Array:
	_scene_title = ""
	_ambient_snd = Sfx.loop(self, "wind_loop", -16.0)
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
		{"text": "Bendungan jebol! Dinding beton runtuh dan air bah mengalir deras menuju Desa Ngaliyan.", "do": _s3_break},
		{"text": "Air menerjang desa. Rumah-rumah mulai terendam, sebagian warga terseret arus, sebagian lain naik ke atap rumah.", "do": _s3_flood},
	]


func _s3_break() -> void:
	Sfx.play(self, "crash", -1.0, 0.7)
	Sfx.play(self, "rock_hit", -2.0, 0.65)
	if _siren_snd == null:
		_siren_snd = Sfx.loop(self, "@alarm_siren_loop", -18.0)
	_dam.texture = _ptex("dam_burst.png")
	_gush.visible = true
	_gush.play("default")
	_flash_screen()
	_shake(6.0, 1.2)


# Air naik pelan-pelan dari bawah, memenuhi seluruh lebar layar (sampai kiri).
func _s3_flood() -> void:
	Sfx.play(self, "crash", -4.0, 0.85)
	Sfx.play(self, "@victim_help_cry_kid", -6.0)
	var tw := _water.create_tween()
	tw.tween_property(_water, "position:y", 282.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_s3_roof_victims)


# Dua warga naik ke atap (rumahnya tetap ada).
func _s3_roof_victims() -> void:
	_add_roof_person("standing", 705.0, 252.0, 1.8)
	_add_roof_person("sitting", 865.0, 252.0, 1.8)


func _build_s4() -> Array:
	_scene_title = ""
	Sfx.play(self, "radio_ring", -4.0)
	_static_snd = Sfx.loop(self, "radio_static", -14.0)
	_siren_snd = Sfx.loop(self, "@alarm_siren_loop", -22.0)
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
		{"text": "Radio darurat berbunyi di pusat komando SAR: bendungan jebol, dan Desa Ngaliyan dilanda banjir. Warga membutuhkan pertolongan!"},
		{"title": "Ketua Tim SAR", "text": "\"Semua unit siaga! Banyak warga terseret arus dan terjebak di atap rumah. Siapkan perahu karet, kita berangkat sekarang!\"", "do": _s4_command},
	]


func _s4_command() -> void:
	Sfx.stop(_static_snd, 0.4)
	_static_snd = null


func _build_s5() -> Array:
	_scene_title = ""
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
		{"text": "Perahu karet dan semua perlengkapan dinaikkan. Tim bergegas berangkat menuju Desa Ngaliyan.", "do": _s5_depart},
	]


func _s5_depart() -> void:
	var target := Vector2(760.0, 300.0)
	for i in range(_eq_items.size()):
		var item: Sprite2D = _eq_items[i]
		var tw := item.create_tween()
		tw.tween_interval(0.2 * i)
		tw.tween_callback(func() -> void:
			if is_instance_valid(self):
				Sfx.play(self, "select", -9.0, 0.95 + i * 0.06)
		)
		tw.tween_property(item, "position", target, 0.8)
		tw.parallel().tween_property(item, "modulate:a", 0.0, 0.8)
	var boat_tween := _boat5.create_tween()
	boat_tween.tween_interval(2.5)
	boat_tween.tween_callback(func() -> void:
		if is_instance_valid(self):
			Sfx.play(self, "step", -11.0, 0.9)
	)
	boat_tween.tween_property(_boat5, "position:x", 1300.0, 3.0)
	for i in range(_team5.size()):
		var member: AnimatedSprite2D = _team5[i]
		var t := member.create_tween()
		t.tween_interval(2.5)
		t.tween_property(member, "position:x", member.position.x + 900.0, 3.0)


func _build_s6() -> Array:
	_scene_title = ""
	_ambient_snd = Sfx.loop(self, "wind_loop", -20.0)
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
		{"text": "Perahu karet memasuki wilayah banjir. Desa Ngaliyan sudah dipenuhi air dan banyak rumah terendam.", "do": _s6_boat_in},
		{"title": "Misi Dimulai", "text": "Selamatkan semua warga dan antar ke posko. Hindari kayu dan puing yang hanyut. Kontrol: A/D gerak, W/S pindah jalur, E menolong korban.", "do": _s6_ready},
	]


func _s6_boat_in() -> void:
	var tw := _boat6.create_tween()
	tw.tween_property(_boat6, "position:x", 480.0, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _s6_ready() -> void:
	Sfx.play(self, "radio_ring", -7.0)


# ------------------------------------------------------------------ Scene 8

func _build_edukasi() -> Array:
	_scene_title = "Pelajaran dari Misi"
	Sfx.play(self, "@win_jingle", -6.0)
	_rect(Color("1d2b53"), 0, 0, 960, 540)
	_rect(Color("26397a"), 0, 0, 960, 60)
	_icon_holder = Node2D.new()
	_world.add_child(_icon_holder)
	# Kapten Raka, pemandu edukasi: melompat kecil tiap ganti halaman.
	_leader = _add_anim(P_SAR + "sar_leader", 0, 4, 4.0, 140, 366, 5.0)
	_leader.set_meta("base_y", _leader.position.y)
	return [
		{"title": "Kapten Raka: Sirene Bunyi? Jangan Nunggu!",
		 "text": "Dengar ya, sirene atau pengumuman resmi itu bukan basa-basi. Artinya kita punya waktu buat siap-siap. Begitu bunyi, langsung ikuti arahan petugas. Jangan nunggu air datang dulu, nanti keburu terlambat!",
		 "do": _edu_icon.bind(0)},
		{"title": "Kapten Raka: Bendungan Juga Kasih Kode",
		 "text": "Bendungan bisa 'ngasih kode' lho: ada retakan di tembok, air merembes keluar, atau sungai tiba-tiba meluap. Kalau lihat tanda itu, jangan cuma difoto. Langsung lapor ke petugas, ya!",
		 "do": _edu_icon.bind(1)},
		{"title": "Kapten Raka: Kabur ke Posko, Bawa Tas Siaga",
		 "text": "Kalau disuruh mengungsi, langsung menuju posko lewat jalur yang aman. Dari sekarang siapkan tas siaga bencana: dokumen penting, obat, senter, dan air minum. Taruh dekat pintu biar gampang disambar.",
		 "do": _edu_icon.bind(2)},
		{"title": "Kapten Raka: Belum Sempat Kabur? Naik ke Atas!",
		 "text": "Kalau air sudah naik dan kamu belum sempat pergi, naiklah ke tempat tinggi yang kokoh, seperti lantai atas atau atap. Lambaikan kain terang biar tim SAR cepat menemukanmu.",
		 "do": _edu_icon.bind(3)},
		{"title": "Kapten Raka: Air Dangkal Pun Bisa Berbahaya",
		 "text": "Kelihatannya cuma semata kaki? Jangan salah. Arus banjir bisa menyeret orang dewasa sampai mobil. Jadi jangan nekat jalan atau nyetir menerobos arus, ya.",
		 "do": _edu_icon.bind(4)},
		{"title": "Kapten Raka: Di Perahu SAR, Tetap Tenang",
		 "text": "Pakai pelampung, duduk yang tenang, dan dengarkan arahan petugas. Jangan panik atau berdiri tiba-tiba, karena perahu bisa oleng. Kita selamat bareng-bareng.",
		 "do": _edu_icon.bind(5)},
		{"title": "Kapten Raka: Siap Uji Ingatan?",
		 "text": "Nah, itu tadi bekal penting dari tim SAR. Yuk uji ingatanmu lewat 3 soal singkat. Santai aja, ini bukan ujian sekolah!",
		 "do": _edu_icon.bind(-1)},
		{"title": "Kuis Kilat",
		 "text": "Pilih jawaban dengan klik atau tekan angka 1-4.",
		 "do": _start_quiz},
	]


func _edu_icon(page: int) -> void:
	for child in _icon_holder.get_children():
		child.queue_free()
	if _leader != null and is_instance_valid(_leader):
		_hop(_leader)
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


# ------------------------------------------------------------------ Kuis

const QUIZ := [
	{
		"q": "Sirene peringatan dini dari bendungan berbunyi. Apa yang paling tepat kamu lakukan?",
		"options": [
			"Menunggu sampai air benar-benar masuk rumah",
			"Mengikuti arahan petugas dan segera menuju posko lewat jalur aman",
			"Pergi ke bendungan untuk melihat keadaan",
			"Menganggap itu cuma latihan lalu tidur lagi",
		],
		"correct": 1,
		"why": "Peringatan dini memberi kita waktu untuk bersiap. Jangan menunggu air datang dulu.",
	},
	{
		"q": "Mana yang termasuk tanda bahaya pada bendungan?",
		"options": [
			"Cuaca cerah sepanjang hari",
			"Retakan di dinding, air merembes, dan debit sungai naik mendadak",
			"Burung beterbangan di sekitar bendungan",
			"Suara kendaraan lewat di dekat bendungan",
		],
		"correct": 1,
		"why": "Retakan, rembesan, dan debit sungai yang naik tiba-tiba harus segera dilaporkan ke petugas.",
	},
	{
		"q": "Rumahmu sudah dikepung air dan kamu belum sempat mengungsi. Sebaiknya kamu...",
		"options": [
			"Naik ke lantai atas atau atap, lalu beri tanda agar terlihat tim SAR",
			"Berenang menyeberangi arus menuju posko",
			"Menyetir mobil menerobos banjir",
			"Bersembunyi di kolong tempat tidur",
		],
		"correct": 0,
		"why": "Tempat tinggi yang kokoh lebih aman. Beri tanda supaya tim SAR cepat menemukanmu.",
	},
]


func _quiz_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(3)
	st.set_corner_radius_all(6)
	st.content_margin_left = 16.0
	st.content_margin_right = 16.0
	return st


func _quiz_paint(btn: Button, bg: Color, border: Color) -> void:
	btn.add_theme_stylebox_override("normal", _quiz_style(bg, border))
	btn.add_theme_stylebox_override("hover", _quiz_style(bg.lightened(0.12), border))
	btn.add_theme_stylebox_override("pressed", _quiz_style(bg.darkened(0.1), border))
	btn.add_theme_stylebox_override("disabled", _quiz_style(bg, border))


func _quiz_label(x: float, y: float, w: float, h: float, size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quiz_layer.add_child(l)
	return l


func _start_quiz() -> void:
	_quiz_active = true
	_quiz_done = false
	_quiz_i = 0
	_quiz_score = 0
	_panel.visible = false
	_quiz_layer = Control.new()
	_quiz_layer.size = SCREEN
	_quiz_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_quiz_layer)
	_ui.move_child(_quiz_layer, _flash.get_index())      # di bawah kilat dan layar transisi
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.10, 0.22, 1.0)
	bg.size = SCREEN
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quiz_layer.add_child(bg)
	var frame := Panel.new()
	frame.position = Vector2(30.0, 24.0)
	frame.size = Vector2(900.0, 492.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fst := StyleBoxFlat.new()
	fst.bg_color = Color(0.11, 0.16, 0.33, 1.0)
	fst.border_color = Color(0.97, 0.91, 0.79)
	fst.set_border_width_all(4)
	frame.add_theme_stylebox_override("panel", fst)
	_quiz_layer.add_child(frame)
	_quiz_header = _quiz_label(60.0, 40.0, 840.0, 30.0, 20, Color("ffb55a"))
	_quiz_question = _quiz_label(60.0, 84.0, 840.0, 90.0, 22, Color("f7e9c9"))
	_quiz_buttons.clear()
	for b in range(4):
		var btn := Button.new()
		btn.position = Vector2(60.0, 180.0 + b * 60.0)
		btn.size = Vector2(840.0, 52.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 17)
		btn.add_theme_color_override("font_color", Color("f7e9c9"))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.pressed.connect(_quiz_pick.bind(b))
		_quiz_layer.add_child(btn)
		_quiz_buttons.append(btn)
	_quiz_feedback = _quiz_label(60.0, 428.0, 700.0, 70.0, 16, Color.WHITE)
	_quiz_hint = _quiz_label(60.0, 492.0, 840.0, 20.0, 12, Color("a8a08c"))
	_quiz_next_btn = Button.new()
	_quiz_next_btn.position = Vector2(780.0, 440.0)
	_quiz_next_btn.size = Vector2(120.0, 44.0)
	_quiz_next_btn.focus_mode = Control.FOCUS_NONE
	_quiz_next_btn.text = "Lanjut"
	_quiz_next_btn.add_theme_font_size_override("font_size", 17)
	_quiz_paint(_quiz_next_btn, Color(0.85, 0.45, 0.12), Color(0.97, 0.91, 0.79))
	_quiz_next_btn.pressed.connect(_quiz_advance)
	_quiz_next_btn.visible = false
	_quiz_layer.add_child(_quiz_next_btn)
	_quiz_show()


func _quiz_show() -> void:
	var item: Dictionary = QUIZ[_quiz_i]
	_quiz_answered = false
	_quiz_header.text = "KUIS KILAT  -  Soal %d dari %d" % [_quiz_i + 1, QUIZ.size()]
	_quiz_question.text = item["q"]
	_quiz_feedback.text = ""
	_quiz_next_btn.visible = false
	_quiz_map = [0, 1, 2, 3]
	_quiz_map.shuffle()                  # urutan pilihan diacak tiap kali main
	var options: Array = item["options"]
	for b in range(4):
		var btn: Button = _quiz_buttons[b]
		btn.visible = true
		btn.text = "%d.  %s" % [b + 1, options[_quiz_map[b]]]
		_quiz_paint(btn, Color(0.16, 0.22, 0.46), Color(0.97, 0.91, 0.79))
	_quiz_hint.text = "[1-4] atau klik untuk memilih jawaban    [Esc] lewati"


func _quiz_pick(b: int) -> void:
	if _quiz_answered or _quiz_done:
		return
	_quiz_answered = true
	var item: Dictionary = QUIZ[_quiz_i]
	var correct_btn: int = _quiz_map.find(item["correct"])
	for k in range(4):
		var btn: Button = _quiz_buttons[k]
		if k == correct_btn:
			_quiz_paint(btn, Color(0.15, 0.50, 0.25), Color("9be39b"))
		elif k == b:
			_quiz_paint(btn, Color(0.60, 0.18, 0.16), Color("ffb3a0"))
		else:
			_quiz_paint(btn, Color(0.12, 0.15, 0.28), Color(0.45, 0.45, 0.5))
	if b == correct_btn:
		_quiz_score += 1
		Sfx.play(self, "freed", -6.0)
		_quiz_feedback.text = "Benar! " + String(item["why"])
		_quiz_feedback.add_theme_color_override("font_color", Color("9be39b"))
	else:
		Sfx.play(self, "rock_hit", -6.0, 0.75)
		_quiz_feedback.text = "Kurang tepat. " + String(item["why"])
		_quiz_feedback.add_theme_color_override("font_color", Color("ffb3a0"))
	_quiz_next_btn.text = "Lanjut" if _quiz_i < QUIZ.size() - 1 else "Lihat hasil"
	_quiz_next_btn.visible = true
	_quiz_hint.text = "[Spasi / Enter] lanjut"


func _quiz_advance() -> void:
	Sfx.play(self, "select", -8.0)
	if _quiz_done:
		_quiz_active = false
		_finish()
		return
	if not _quiz_answered:
		return
	_quiz_i += 1
	if _quiz_i >= QUIZ.size():
		_quiz_result()
	else:
		_quiz_show()


func _quiz_result() -> void:
	_quiz_done = true
	for btn in _quiz_buttons:
		btn.visible = false
	_quiz_header.text = "HASIL KUIS"
	_quiz_question.text = "Skor kamu: %d dari %d" % [_quiz_score, QUIZ.size()]
	var msg: String = ""
	if _quiz_score >= QUIZ.size():
		Sfx.play(self, "@win_jingle", -6.0)
		msg = "Sempurna! Kamu siap jadi relawan tanggap bencana. Terima kasih sudah menjadi bagian dari tim SAR!"
	elif _quiz_score == QUIZ.size() - 1:
		Sfx.play(self, "freed", -6.0)
		msg = "Bagus sekali! Tinggal sedikit lagi. Terima kasih sudah menjadi bagian dari tim SAR!"
	else:
		msg = "Tidak apa-apa, belajar itu proses. Baca ulang materinya, lalu coba lagi di misi berikutnya, ya!"
	_quiz_feedback.text = msg
	_quiz_feedback.add_theme_color_override("font_color", Color("f7e9c9"))
	_quiz_feedback.position = Vector2(60.0, 200.0)
	_quiz_feedback.size = Vector2(840.0, 120.0)
	_quiz_feedback.add_theme_font_size_override("font_size", 22)
	_quiz_next_btn.text = "Selesai"
	_quiz_next_btn.position = Vector2(780.0, 440.0)
	_quiz_next_btn.visible = true
	_quiz_hint.text = "[Spasi / Enter] kembali ke menu"


func _quiz_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		Sfx.play(self, "select", -8.0)
		_quiz_active = false
		_finish()
		return
	if key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_quiz_advance()
		return
	var idx: int = -1
	if key.keycode >= KEY_1 and key.keycode <= KEY_4:
		idx = key.keycode - KEY_1
	elif key.keycode >= KEY_KP_1 and key.keycode <= KEY_KP_4:
		idx = key.keycode - KEY_KP_1
	if idx >= 0:
		_quiz_pick(idx)
