extends Area2D
# Semburan api berkala: menyembur selama `durasi_nyembur`, lalu berhenti selama `durasi_jeda`
# agar pemain harus memanfaatkan momen saat api selesai menyembur untuk cepat lewat.

const SND_PERINGATAN := "res://assets/RESCUE_RUSH_assets/traplvl3/audio/trap_warning.wav"
const SND_SEMBUR := "res://assets/RESCUE_RUSH_assets/traplvl3/audio/trap_erupt.wav"
const JARAK_DENGAR := 480.0

@export var durasi_nyembur := 2.0
@export var durasi_jeda := 2.0
@export var mulai_menyembur := true
@export var pesan_peringatan := "Api sedang menyembur! Tunggu berhenti lalu cepat lewat!"
@export var jeda_pesan := 2.5
var _sedang_nyembur := true
var _timer := 0.0
var _cooldown_pesan := 0.0
var _sudah_peringatan := false
var _visuals: Array[CanvasItem] = []
@onready var _shape: CollisionShape2D = _cari_shape()
func _kumpulkan_visual() -> void:
	_visuals.clear()
	for c in get_children():
		if c is Sprite2D or c is AnimatedSprite2D or c is ColorRect or c is Polygon2D or c is CPUParticles2D or c is GPUParticles2D:
			_visuals.append(c as CanvasItem)
func _cari_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c as CollisionShape2D
	return null
func _ready() -> void:
	collision_mask = 0xFFFFFFFF
	monitoring = true
	monitorable = true
	_kumpulkan_visual()
	_sedang_nyembur = mulai_menyembur
	_timer = durasi_nyembur if _sedang_nyembur else durasi_jeda
	_terapkan_status_api(true)

# Suara makin pelan kalau pemain jauh dari api.
func _suara(path: String, vol_db: float) -> void:
	var amb := get_node_or_null("/root/Audio1")
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if amb == null or p == null:
		return
	var jarak := global_position.distance_to(p.global_position)
	if jarak > JARAK_DENGAR:
		return
	amb.play_sfx(path, vol_db - jarak / 55.0)

func _physics_process(delta: float) -> void:
	if _cooldown_pesan > 0.0:
		_cooldown_pesan -= delta
	_timer -= delta
	if not _sedang_nyembur and not _sudah_peringatan and _timer <= 0.8:
		_sudah_peringatan = true
		_suara(SND_PERINGATAN, -8.0)       # peringatan sesaat sebelum menyembur
	if _timer <= 0.0:
		_sedang_nyembur = not _sedang_nyembur
		_timer = durasi_nyembur if _sedang_nyembur else durasi_jeda
		_sudah_peringatan = false
		_terapkan_status_api()
	if not _sedang_nyembur:
		return
	for b in get_overlapping_bodies():
		if not b.is_in_group("player"):
			continue
		if b.has_method("hurt"):
			b.hurt(1.0)
		_kirim_pesan(b)
func _terapkan_status_api(awal := false) -> void:
	if _sedang_nyembur and not awal:
		_suara(SND_SEMBUR, -6.0)
	if _shape != null:
		_shape.set_deferred("disabled", not _sedang_nyembur)
	for v in _visuals:
		if v == null or not is_instance_valid(v):
			continue
		if v is CPUParticles2D:
			var p := v as CPUParticles2D
			p.emitting = _sedang_nyembur
			if _sedang_nyembur:
				p.visible = true
				p.restart()
			else:
				p.visible = false
		elif v is GPUParticles2D:
			var gp := v as GPUParticles2D
			gp.emitting = _sedang_nyembur
			if _sedang_nyembur:
				gp.visible = true
				gp.restart()
			else:
				gp.visible = false
		elif v is AnimatedSprite2D:
			var anim_s := v as AnimatedSprite2D
			anim_s.visible = _sedang_nyembur
			if _sedang_nyembur:
				_sinkron_animasi(anim_s)
				anim_s.frame = 0
				anim_s.play()
			else:
				anim_s.stop()
		else:
			v.visible = _sedang_nyembur
func _kirim_pesan(p: Node) -> void:
	if _cooldown_pesan > 0.0 or pesan_peringatan == "":
		return
	_cooldown_pesan = jeda_pesan
	if p.has_signal("message"):
		p.message.emit(pesan_peringatan, 2.5)

# Samakan kecepatan animasi dengan durasi semburan: 1 semburan = 1 kali putar animasi.
func _sinkron_animasi(a: AnimatedSprite2D) -> void:
	var sf := a.sprite_frames
	if sf == null:
		return
	var nama := a.animation
	var n := sf.get_frame_count(nama)
	var fps := sf.get_animation_speed(nama)
	if n <= 0 or fps <= 0.0 or durasi_nyembur <= 0.0:
		return
	sf.set_animation_loop(nama, false)
	a.speed_scale = (float(n) / fps) / durasi_nyembur
