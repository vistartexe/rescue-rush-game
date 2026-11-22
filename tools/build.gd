extends SceneTree
# Alat pembuat scene. Jalankan: godot --headless --path . -s res://tools/build.gd
# (Sudah dijalankan; file .tscn hasilnya ada di folder scenes/. Tidak perlu dijalankan lagi.)

const Util = preload("res://scripts/util.gd")

func _own(n: Node, root: Node) -> void:
	n.owner = root

func _add(parent: Node, n: Node, nm: String, root: Node) -> Node:
	parent.add_child(n)
	n.name = nm
	n.owner = root
	return n

func _rect_shape(w: float, h: float) -> RectangleShape2D:
	var r := RectangleShape2D.new()
	r.size = Vector2(w, h)
	return r

func _cs(parent: Node, root: Node, w: float, h: float, pos: Vector2, nm := "CollisionShape2D") -> CollisionShape2D:
	var c := CollisionShape2D.new()
	c.shape = _rect_shape(w, h)
	c.position = pos
	return _add(parent, c, nm, root) as CollisionShape2D

func _atlas(path: String, col: int, row: int, cw := 32) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = load(path)
	a.region = Rect2(col * cw, row * cw, cw, cw)
	return a

func _sprite(parent: Node, root: Node, tex: Texture2D, off := Vector2(-16, -31)) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = off
	return _add(parent, s, "Sprite2D", root) as Sprite2D

func _save(root: Node, path: String) -> void:
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, path)
	print(path, " -> ", err)
	root.free()

func _inst(path: String) -> Node:
	return (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()

# --------------------------------------------------------------- scenes
func build_player() -> void:
	var root := CharacterBody2D.new()
	root.name = "Player"
	root.set_script(load("res://scripts/player.gd"))
	root.collision_layer = 2
	root.collision_mask = 1
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Util.make_frames("res://assets/firefighter.png", 32, 32, [
		["idle", 0, 0, 8, 6.0], ["run", 1, 2, 6, 10.0], ["spray", 1, 8, 2, 8.0]])
	a.centered = false
	a.offset = Vector2(-16, -31)
	_add(root, a, "AnimatedSprite2D", root)
	_cs(root, root, 12, 26, Vector2(0, -13))
	var cam := Camera2D.new()
	cam.zoom = Vector2(2.4, 2.4)
	cam.position = Vector2(0, -30)
	cam.position_smoothing_enabled = true
	_add(root, cam, "Camera2D", root)
	var inter := Area2D.new()
	inter.collision_layer = 0
	inter.collision_mask = 4
	_add(root, inter, "Interactor", root)
	var c := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 22.0
	c.shape = circ
	c.position = Vector2(0, -14)
	_add(inter, c, "CollisionShape2D", root)
	var sp := Area2D.new()
	sp.collision_layer = 0
	sp.collision_mask = 8
	_add(root, sp, "SprayArea", root)
	_cs(sp, root, 64, 22, Vector2(38, -14))
	var w := CPUParticles2D.new()
	w.emitting = false
	w.amount = 28
	w.lifetime = 0.45
	w.direction = Vector2(1, -0.12)
	w.spread = 6.0
	w.initial_velocity_min = 130.0
	w.initial_velocity_max = 170.0
	w.gravity = Vector2(0, 260)
	w.scale_amount_min = 2.0
	w.scale_amount_max = 3.0
	w.color = Color(0.55, 0.8, 1.0, 0.9)
	w.local_coords = false
	w.position = Vector2(16, -14)
	_add(sp, w, "Water", root)
	_save(root, "res://scenes/player.tscn")

func build_door() -> void:
	var root := Node2D.new()
	root.name = "Door"
	root.set_script(load("res://scripts/door.gd"))
	var body := StaticBody2D.new()
	body.collision_layer = 1
	_add(root, body, "Body", root)
	_cs(body, root, 10, 32, Vector2(0, -16))
	var s := Sprite2D.new()
	s.texture = load("res://assets/objects.png")
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 32, 32)
	s.centered = false
	s.offset = Vector2(-16, -31)
	_add(root, s, "Sprite2D", root)
	var ia := Area2D.new()
	ia.set_script(load("res://scripts/interact_proxy.gd"))
	ia.collision_layer = 4
	ia.collision_mask = 0
	_add(root, ia, "InteractArea", root)
	_cs(ia, root, 34, 36, Vector2(0, -18))
	_save(root, "res://scenes/door.tscn")

func build_debris() -> void:
	var root := Node2D.new()
	root.name = "Debris"
	root.set_script(load("res://scripts/debris.gd"))
	var body := StaticBody2D.new()
	body.collision_layer = 1
	_add(root, body, "Body", root)
	_cs(body, root, 14, 32, Vector2(0, -16))
	var s := Sprite2D.new()
	s.texture = load("res://assets/objects.png")
	s.region_enabled = true
	s.region_rect = Rect2(0, 64, 32, 32)
	s.centered = false
	s.offset = Vector2(-16, -31)
	_add(root, s, "Sprite2D", root)
	var ia := Area2D.new()
	ia.set_script(load("res://scripts/interact_proxy.gd"))
	ia.collision_layer = 4
	ia.collision_mask = 0
	_add(root, ia, "InteractArea", root)
	_cs(ia, root, 36, 36, Vector2(0, -18))
	_save(root, "res://scenes/debris.tscn")

func build_pickup(nm: String, item: String, label: String, col: int, row: int) -> void:
	var root := Area2D.new()
	root.name = nm
	root.set_script(load("res://scripts/pickup.gd"))
	root.set("item", item)
	root.set("label", label)
	root.collision_layer = 0
	root.collision_mask = 2
	_sprite(root, root, _atlas("res://assets/objects.png", col, row))
	_cs(root, root, 22, 26, Vector2(0, -13))
	_save(root, "res://scenes/%s.tscn" % nm.to_lower())

func build_fire() -> void:
	var root := Area2D.new()
	root.name = "Fire"
	root.set_script(load("res://scripts/fire.gd"))
	root.collision_layer = 8
	root.collision_mask = 2
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Util.make_frames("res://assets/fire.png", 32, 32, [["burn", 0, 0, 5, 8.0]])
	a.centered = false
	a.offset = Vector2(-16, -31)
	a.autoplay = "burn"
	_add(root, a, "AnimatedSprite2D", root)
	_cs(root, root, 18, 24, Vector2(0, -12))
	_save(root, "res://scenes/fire.tscn")

func build_victim(nm: String, vname: String, row: int) -> void:
	var root := Area2D.new()
	root.name = nm
	root.set_script(load("res://scripts/victim.gd"))
	root.set("victim_name", vname)
	root.collision_layer = 4
	root.collision_mask = 0
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Util.make_frames("res://assets/npc.png", 40, 40, [["faint", row, 4, 2, 2.0], ["idle", row, 0, 2, 2.0]])
	a.centered = false
	a.offset = Vector2(-20, -39)
	a.autoplay = "faint"
	_add(root, a, "AnimatedSprite2D", root)
	_cs(root, root, 34, 16, Vector2(0, -8))
	_save(root, "res://scenes/victim_%s.tscn" % nm.to_lower().replace("victim", ""))

func build_zone(nm: String, script_path: String, w: float, h: float, mask: int) -> void:
	var root := Area2D.new()
	root.name = nm
	root.set_script(load(script_path))
	root.collision_layer = 0
	root.collision_mask = mask
	_cs(root, root, w, h, Vector2(w / 2.0, h / 2.0))
	_save(root, "res://scenes/%s.tscn" % nm.to_lower())

func build_ladder() -> void:
	var root := Area2D.new()
	root.name = "Ladder"
	root.set_script(load("res://scripts/ladder.gd"))
	root.collision_layer = 0
	root.collision_mask = 2
	_cs(root, root, 20, 120, Vector2(0, -60))
	_save(root, "res://scenes/ladder.tscn")

func build_block() -> void:
	var root := StaticBody2D.new()
	root.name = "Block"
	root.set_script(load("res://scripts/block.gd"))
	root.collision_layer = 1
	root.collision_mask = 0
	_cs(root, root, 64, 16, Vector2(32, 8))
	_save(root, "res://scenes/block.tscn")

func _label(parent: Node, root: Node, nm: String, pos: Vector2, size: Vector2, fs: int, center := false) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return _add(parent, l, nm, root) as Label

func build_hud() -> void:
	var root := CanvasLayer.new()
	root.name = "HUD"
	root.set_script(load("res://scripts/hud.gd"))
	var f := ColorRect.new()
	f.color = Color(1, 0, 0, 0)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(root, f, "HurtFlash", root)
	_label(root, root, "Status", Vector2(14, 8), Vector2(700, 26), 18)
	var bar := ProgressBar.new()
	bar.position = Vector2(14, 38)
	bar.size = Vector2(220, 16)
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	_add(root, bar, "HealthBar", root)
	_label(root, root, "Hint", Vector2(0, 400), Vector2(960, 30), 20, true)
	_label(root, root, "Message", Vector2(130, 448), Vector2(700, 80), 18, true)
	var o := ColorRect.new()
	o.color = Color(0, 0, 0, 0.82)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.visible = false
	_add(root, o, "EndOverlay", root)
	var t := Label.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	t.add_theme_font_size_override("font_size", 20)
	_add(o, t, "EndText", root)
	_save(root, "res://scenes/hud.tscn")

# --------------------------------------------------------------- level 1
func blk(parent: Node, root: Node, nm: String, pos: Vector2, size: Vector2, col: Color, solid := true, z := 0) -> void:
	var b := _inst("res://scenes/block.tscn")
	b.position = pos
	b.set("size", size)
	b.set("color", col)
	b.set("solid", solid)
	b.z_index = z
	_add(parent, b, nm, root)

func put(parent: Node, root: Node, scene: String, nm: String, pos: Vector2, props := {}) -> Node:
	var n := _inst("res://scenes/%s.tscn" % scene)
	if n is Node2D:
		n.position = pos
	for k in props:
		n.set(k, props[k])
	return _add(parent, n, nm, root)

func deco(parent: Node, root: Node, nm: String, col: int, row: int, pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = _atlas("res://assets/objects.png", col, row)
	s.centered = false
	s.offset = Vector2(-16, -31)
	s.position = pos
	s.z_index = -5
	_add(parent, s, nm, root)

func build_level1() -> void:
	var root := Node2D.new()
	root.name = "Level1"
	root.set_script(load("res://scripts/level.gd"))
	var bg := Node2D.new()
	_add(root, bg, "Latar", root)
	blk(bg, root, "Langit", Vector2(-420, 0), Vector2(2240, 340), Color("14182e"), false, -20)
	blk(bg, root, "RuangTamu", Vector2(0, 202), Vector2(650, 98), Color("b59a78"), false, -10)
	blk(bg, root, "Dapur", Vector2(650, 202), Vector2(650, 98), Color("c8bca0"), false, -10)
	blk(bg, root, "RuangBelakang", Vector2(1300, 202), Vector2(484, 98), Color("a89880"), false, -10)
	blk(bg, root, "KamarAnak", Vector2(0, 100), Vector2(800, 90), Color("a68a98"), false, -10)
	blk(bg, root, "KamarTidur", Vector2(800, 100), Vector2(984, 90), Color("8c8098"), false, -10)
	var wall := Node2D.new()
	_add(root, wall, "Struktur", root)
	var brown := Color("6a4a38")
	blk(wall, root, "LantaiBawah", Vector2(0, 300), Vector2(1800, 40), brown)
	blk(wall, root, "Halaman", Vector2(-420, 300), Vector2(420, 40), Color("3a6a3a"))
	blk(wall, root, "LantaiAtasKiri", Vector2(0, 190), Vector2(1136, 12), brown)
	blk(wall, root, "LantaiAtasKanan", Vector2(1184, 190), Vector2(616, 12), brown)
	blk(wall, root, "Atap", Vector2(0, 84), Vector2(1800, 16), Color("7a3430"))
	blk(wall, root, "DindingKanan", Vector2(1784, 84), Vector2(16, 216), Color("4a3328"))
	blk(wall, root, "DindingKiriAtas", Vector2(0, 84), Vector2(16, 118), Color("4a3328"))
	blk(wall, root, "BatasKiri", Vector2(-440, -100), Vector2(20, 500), Color(0, 0, 0, 0))
	blk(wall, root, "BatasKanan", Vector2(1800, -100), Vector2(20, 500), Color(0, 0, 0, 0))
	blk(wall, root, "AmbangPintuDobrak", Vector2(646, 202), Vector2(8, 64), Color("4a3328"))
	blk(wall, root, "AmbangPintuKunci", Vector2(796, 100), Vector2(8, 58), Color("4a3328"))
	blk(wall, root, "AmbangBalok", Vector2(1296, 202), Vector2(8, 64), Color("4a3328"))
	var zones := Node2D.new()
	_add(root, zones, "Asap", root)
	put(zones, root, "smoke_zone", "AsapRuangTamu", Vector2(420, 202), {"size": Vector2(230, 98)})
	put(zones, root, "smoke_zone", "AsapDapur", Vector2(650, 202), {"size": Vector2(650, 98)})
	put(zones, root, "smoke_zone", "AsapBelakang", Vector2(1300, 202), {"size": Vector2(484, 98)})
	put(zones, root, "smoke_zone", "AsapKamarAnak", Vector2(0, 100), {"size": Vector2(800, 90), "damage": 3.5})
	put(zones, root, "smoke_zone", "AsapKamarTidur", Vector2(800, 100), {"size": Vector2(984, 90)})
	var props := Node2D.new()
	_add(root, props, "Dekorasi", root)
	deco(props, root, "Rak1", 4, 2, Vector2(120, 300))
	deco(props, root, "Meja1", 5, 2, Vector2(170, 300))
	deco(props, root, "Kursi1", 7, 3, Vector2(205, 300))
	deco(props, root, "Gorden1", 0, 3, Vector2(560, 300))
	deco(props, root, "MejaDapur", 5, 2, Vector2(860, 300))
	deco(props, root, "KursiDapur", 7, 3, Vector2(895, 300))
	deco(props, root, "RakAtas", 4, 2, Vector2(90, 190))
	deco(props, root, "MejaAtas", 5, 2, Vector2(560, 190))
	deco(props, root, "GordenAtas", 0, 3, Vector2(1450, 190))
	var truck := Sprite2D.new()
	truck.texture = _atlas64("res://assets/truck.png")
	truck.centered = false
	truck.offset = Vector2(-32, -32)
	truck.scale = Vector2(1.3, 1.3)
	truck.position = Vector2(-340, 300)
	truck.z_index = -4
	_add(props, truck, "TrukDamkar", root)
	var obj := Node2D.new()
	_add(root, obj, "Objek", root)
	put(obj, root, "door", "PintuDepan", Vector2(8, 300), {"start_open": true})
	put(obj, root, "door", "PintuDapurMacet", Vector2(650, 300), {"kick_to_open": true})
	put(obj, root, "door", "PintuKamarAnak", Vector2(800, 190), {"locked": true})
	put(obj, root, "debris", "BalokJatuh", Vector2(1300, 300))
	put(obj, root, "ladder", "Tangga", Vector2(1160, 300), {"height": 120.0})
	put(obj, root, "extinguisher", "APAR", Vector2(240, 300))
	put(obj, root, "axe", "Kapak", Vector2(470, 300))
	put(obj, root, "key", "Kunci", Vector2(900, 300))
	put(obj, root, "exit_zone", "ZonaKeluar", Vector2(-20, 200), {"size": Vector2(60, 100)})
	var fires := Node2D.new()
	_add(root, fires, "Api", root)
	for i in [[400, 300], [760, 300], [1010, 300], [1420, 300], [560, 190], [1000, 190], [1350, 190]]:
		put(fires, root, "fire", "Api%d_%d" % [i[0], i[1]], Vector2(i[0], i[1]))
	var vic := Node2D.new()
	_add(root, vic, "Korban", root)
	put(vic, root, "victim_kakek", "Kakek", Vector2(1600, 300))
	put(vic, root, "victim_ibu", "Ibu", Vector2(1500, 190))
	put(vic, root, "victim_anak", "Anak", Vector2(260, 190))
	put(root, root, "player", "Player", Vector2(300, 300))
	put(root, root, "hud", "HUD", Vector2.ZERO)
	_save(root, "res://scenes/level_1.tscn")

func _atlas64(path: String) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = load(path)
	a.region = Rect2(0, 0, 64, 32)
	return a

func _init() -> void:
	build_block()
	build_player()
	build_door()
	build_debris()
	build_pickup("Key", "kunci", "Kunci", 5, 1)
	build_pickup("Axe", "kapak", "Kapak", 6, 4)
	build_pickup("Extinguisher", "apar", "APAR", 4, 4)
	build_fire()
	build_victim("VictimAnak", "Anak", 6)
	build_victim("VictimIbu", "Ibu", 3)
	build_victim("VictimKakek", "Kakek", 0)
	build_zone("Smoke_Zone", "res://scripts/smoke_zone.gd", 256, 96, 2)
	build_zone("Exit_Zone", "res://scripts/exit_zone.gd", 48, 100, 2)
	build_ladder()
	build_hud()
	build_level1()
	quit()
