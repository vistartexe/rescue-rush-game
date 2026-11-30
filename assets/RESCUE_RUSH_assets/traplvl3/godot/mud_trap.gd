extends Node2D
## Jebakan lumpur Level 3: DORMANT -> WARNING -> ERUPT -> COOLDOWN -> DORMANT
## Pasang sebagai Node2D biasa di level. Semua anak node dibuat lewat kode.
## Posisi Y diatur otomatis dari "lane", jadi di level cukup atur X.

enum State { DORMANT, WARNING, ERUPT, COOLDOWN }

const SP := "res://assets/RESCUE_RUSH_assets/traplvl3/sprites/"
const AU := "res://assets/RESCUE_RUSH_assets/traplvl3/audio/"
const LANE_Y := [2.0, 38.0, 74.0]   # HARUS sama dengan LANE_Y di boat.gd

@export_enum("Jalur 1 (atas)", "Jalur 2 (tengah)", "Jalur 3 (bawah)") var lane: int = 1
@export var trigger_range: float = 110.0     # perahu sedekat ini (di jalur yang sama) memicu peringatan
@export var hit_range: float = 45.0          # jarak horizontal yang kena semburan
@export var warn_time: float = 1.3           # detik peringatan sebelum meletus
@export var min_boat_speed: float = 60.0     # perahu pelan/berhenti tidak memicu
@export var cooldown_time: float = 3.0
@export var one_shot: bool = false           # hilang setelah meletus
@export var hit_frame_from: int = 4          # frame letusan mulai berbahaya
@export var hit_frame_to: int = 15
@export var heavy_hit: bool = false          # true = damage 2, false = damage 1

var state: State = State.DORMANT
var _sprite: AnimatedSprite2D
var _zone: AnimatedSprite2D
var _icon: AnimatedSprite2D
var _t: float = 0.0
var _hit_done: bool = false


func _ready() -> void:
	position.y = LANE_Y[lane] + 22.0          # garis air jalur (sama dengan rintangan)
	z_index = 1 + lane * 2                    # sama dengan rumus z perahu
	_zone = _make_sprite(_single("trap_danger_zone_loop", 4, 8.0), Vector2(0.0, -8.0), -1)
	_sprite = _make_sprite(_build_main(), Vector2(0.0, -20.0), 0)
	_icon = _make_sprite(_single("trap_warning_icon", 3, 6.0), Vector2(0.0, -52.0), 20)
	_zone.visible = false
	_icon.visible = false
	_sprite.animation_finished.connect(_on_anim_finished)
	_sprite.play("idle")


func _make_sprite(frames: SpriteFrames, off: Vector2, z: int) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.position = off
	s.z_index = z
	add_child(s)
	return s


func _single(prefix: String, count: int, fps: float) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", true)
	for i in range(count):
		sf.add_frame("default", load("%s%s_%02d.png" % [SP, prefix, i]))
	return sf


func _build_main() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for a in [["idle", "trap_idle_loop", 4, 4.0, true],
			["warning", "trap_warning_loop", 6, 12.0, true],
			["erupt", "trap_eruption", 20, 18.0, false]]:
		sf.add_animation(a[0])
		sf.set_animation_speed(a[0], a[3])
		sf.set_animation_loop(a[0], a[4])
		for i in range(a[2]):
			sf.add_frame(a[0], load("%s%s_%02d.png" % [SP, a[1], i]))
	return sf


# Perahu yang masih hidup (null kalau belum ada / sudah dibuang).
func _get_boat() -> Node2D:
	var b := get_tree().get_first_node_in_group("boat") as Node2D
	return b if is_instance_valid(b) else null


# Perahu ada di jalur yang sama dan dalam jarak horizontal tertentu?
func _boat_near(b: Node2D, range_x: float) -> bool:
	return int(b.get("lane")) == lane and absf(b.global_position.x - global_position.x) <= range_x


func _physics_process(delta: float) -> void:
	var b := _get_boat()
	match state:
		State.DORMANT:
			if b != null and _boat_near(b, trigger_range) and absf(b.velocity.x) >= min_boat_speed:
				_start_warning(b)
		State.WARNING:
			_t += delta
			_sprite.speed_scale = lerpf(0.8, 1.8, clampf(_t / warn_time, 0.0, 1.0))
			if _t >= warn_time:
				_erupt(b)
		State.ERUPT:
			# Berbahaya hanya pada rentang frame tertentu; kena sekali per letusan.
			if b != null and not _hit_done and _sprite.frame >= hit_frame_from and _sprite.frame <= hit_frame_to:
				if _boat_near(b, hit_range):
					_hit_done = true
					b.take_damage(2 if heavy_hit else 1)   # kebal sementara diurus boat.gd
		State.COOLDOWN:
			_t += delta
			if _t >= cooldown_time:
				state = State.DORMANT


func _start_warning(b: Node2D) -> void:
	state = State.WARNING
	_t = 0.0
	_sprite.play("warning")
	_zone.visible = true
	_zone.play("default")
	_icon.visible = true
	_icon.play("default")
	Audio.play_sfx(AU + "trap_warning.wav", -4.0)    # sekali per siklus
	b.message.emit("Awas! Lumpur akan menyembur di jalur ini!")


func _erupt(b: Node2D) -> void:
	state = State.ERUPT
	_hit_done = false
	_sprite.speed_scale = 1.0
	_zone.visible = false
	_icon.visible = false
	_sprite.play("erupt")
	Audio.play_sfx(AU + "trap_erupt.wav", -2.0)
	if b != null and absf(b.global_position.x - global_position.x) < 220.0:
		_shake(b)


# Getaran kamera kecil kalau perahu dekat.
func _shake(b: Node2D) -> void:
	var cam := b.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var tw := cam.create_tween()   # ikut hilang bersama kamera, tidak yatim
	for i in range(5):
		tw.tween_property(cam, "offset", Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0)), 0.05)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


func _on_anim_finished() -> void:
	if state != State.ERUPT:
		return
	if one_shot:
		queue_free()
		return
	state = State.COOLDOWN
	_t = 0.0
	_sprite.play("idle")
