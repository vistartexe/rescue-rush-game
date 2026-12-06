extends Area2D
# Rintangan batu/puing jatuh dari atas hanya saat pemain masuk radius dekat di bawahnya.

const Sfx = preload("res://scripts/shared/sfx.gd")

@export var radius_picu := 48.0
@export var batas_tinggi_pemain := 160.0
@export var kecepatan_jatuh := 220.0
@export var jarak_jatuh_maks := 280.0
@export var jeda_muncul_lagi := 3.5
@export var pesan_peringatan := "Hati-hati batu jatuh dari atas!"

var _posisi_awal := Vector2.ZERO
var _sedang_jatuh := false
var _cooldown := 0.0
var _jeda_pesan := 0.0

@onready var _visual: CanvasItem = _cari_visual()

func _cari_visual() -> CanvasItem:
	for c in get_children():
		if c is Sprite2D or c is AnimatedSprite2D or c is ColorRect or c is CPUParticles2D or c is GPUParticles2D:
			return c as CanvasItem
	return null

func _ready() -> void:
	_posisi_awal = global_position
	collision_mask = 0xFFFFFFFF
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _jeda_pesan > 0.0:
		_jeda_pesan -= delta

	if _cooldown > 0.0:
		_cooldown -= delta
		if _cooldown <= 0.0:
			global_position = _posisi_awal
			_sedang_jatuh = false
			if _visual != null:
				_visual.visible = true
		return

	if not _sedang_jatuh:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p != null and not bool(p.get("dead")):
			var dx := absf(p.global_position.x - _posisi_awal.x)
			var dy := p.global_position.y - _posisi_awal.y
			if dx <= radius_picu and dy >= 0.0 and dy <= batas_tinggi_pemain:
				_sedang_jatuh = true
				Sfx.play(self, "crumble", -6.0)
				_kirim_pesan(p)
	else:
		global_position.y += kecepatan_jatuh * delta
		# Cek overlap aktif agar benturan dengan player tetap terdeteksi meski sudah overlap
		for b in get_overlapping_bodies():
			if b.is_in_group("player"):
				_kenai_player(b)
				_reset_batu()
				return
		if global_position.y >= _posisi_awal.y + jarak_jatuh_maks:
			_reset_batu()

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if _sedang_jatuh:
		_kenai_player(body)
		_reset_batu()

func _kenai_player(body: Node) -> void:
	Sfx.play(self, "rock_hit", -2.0)
	if body.has_method("hurt"):
		body.hurt(1.0)
	_kirim_pesan(body)

func _reset_batu() -> void:
	_sedang_jatuh = false
	_cooldown = jeda_muncul_lagi
	if _visual != null:
		_visual.visible = false

func _kirim_pesan(p: Node) -> void:
	if _jeda_pesan > 0.0 or pesan_peringatan == "":
		return
	_jeda_pesan = 2.5
	if p.has_signal("message"):
		p.message.emit(pesan_peringatan, 2.5)
