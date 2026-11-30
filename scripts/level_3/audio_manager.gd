extends Node
## Pengelola audio global (autoload "Audio"): hujan, petir, mesin perahu, dan efek suara.
## Kalau sebuah file suara tidak ditemukan, game tetap jalan (hanya ada peringatan di Output).

signal thunder_flashed   # dipancarkan saat petir menyambar, dipakai efek visual cuaca

const DIR := "res://assets/RESCUE_RUSH_assets/audio/"

var _rain: AudioStreamPlayer
var _engine_idle: AudioStreamPlayer
var _engine_move: AudioStreamPlayer
var _water: AudioStreamPlayer
var _siren: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _thunder_timer: Timer
var _storm_on: bool = false
var _last_cry_time: float = -100.0
var _cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_rain = _make_loop("rain_medium_loop", -8.0)
	_engine_idle = _make_loop("boat_engine_idle_loop", -10.0)
	_engine_move = _make_loop("boat_engine_move_loop", -60.0)
	_water = _make_loop("water_flow_loop", -18.0)
	_siren = _make_loop("alarm_siren_loop", -12.0)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	_thunder_timer = Timer.new()
	_thunder_timer.one_shot = true
	_thunder_timer.timeout.connect(_on_thunder_timer)
	add_child(_thunder_timer)


# ---------------------------------------------------------------- pembantu

func _load(sound_name: String) -> AudioStream:
	if _cache.has(sound_name):
		return _cache[sound_name] as AudioStream
	var path: String = sound_name if sound_name.begins_with("res://") else DIR + sound_name + ".wav"
	if not ResourceLoader.exists(path):
		push_warning("Audio: file tidak ditemukan: " + path)
		return null
	var stream := load(path) as AudioStream
	_cache[sound_name] = stream
	return stream


# Salinan suara yang diputar berulang tanpa putus.
func _loop_stream(sound_name: String) -> AudioStream:
	var base := _load(sound_name) as AudioStreamWAV
	if base == null:
		return null
	var looped := base.duplicate() as AudioStreamWAV
	looped.loop_mode = AudioStreamWAV.LOOP_FORWARD
	looped.loop_begin = 0
	looped.loop_end = int(looped.get_length() * looped.mix_rate)
	return looped


func _make_loop(sound_name: String, volume_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _loop_stream(sound_name)
	p.volume_db = volume_db
	add_child(p)
	return p


func play_sfx(sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream := _load(sound_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[0]
	for p in _sfx_pool:
		if not p.playing:
			player = p
			break
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


# Menghentikan semua suara (dipanggil saat keluar dari level).
func stop_all() -> void:
	_storm_on = false
	_thunder_timer.stop()
	for p in [_rain, _water, _siren, _engine_idle, _engine_move]:
		p.stop()
	for p in _sfx_pool:
		p.stop()


# ----------------------------------------------------------- hujan dan petir

func start_storm(rain_level: int = 2) -> void:
	var names: Array = ["rain_light_loop", "rain_medium_loop", "rain_heavy_loop"]
	_rain.stream = _loop_stream(names[clampi(rain_level - 1, 0, 2)])
	_rain.volume_db = -8.0
	_rain.play()
	_water.play()
	_storm_on = true
	_schedule_thunder()


func stop_storm() -> void:
	_storm_on = false
	_rain.stop()
	_water.stop()
	_thunder_timer.stop()


func _schedule_thunder() -> void:
	if _storm_on:
		_thunder_timer.start(_rng.randf_range(5.0, 12.0))


func _on_thunder_timer() -> void:
	thunder()
	_schedule_thunder()


func thunder() -> void:
	thunder_flashed.emit()                        # kilat muncul dulu
	await get_tree().create_timer(0.35).timeout   # guntur terdengar sedikit terlambat
	if not _storm_on:
		return
	var names: Array = ["thunder_01_crack", "thunder_02_distant", "thunder_03_rolling"]
	play_sfx(names[_rng.randi() % names.size()], _rng.randf_range(-6.0, 0.0), _rng.randf_range(0.9, 1.1))


# ------------------------------------------------------------- mesin perahu

func engine_start() -> void:
	play_sfx("boat_engine_start", -6.0)
	_engine_idle.play()
	_engine_move.play()


func engine_stop() -> void:
	_engine_idle.stop()
	_engine_move.stop()


# speed: 0.0 (diam) sampai 1.0 (ngebut). Dipanggil tiap frame dari perahu.
func set_engine_speed(speed: float) -> void:
	speed = clampf(speed, 0.0, 1.0)
	_engine_idle.volume_db = lerpf(-10.0, -24.0, speed)
	_engine_move.volume_db = lerpf(-60.0, -7.0, speed)
	_engine_move.pitch_scale = lerpf(0.85, 1.25, speed)
	_engine_idle.pitch_scale = lerpf(1.0, 1.15, speed)


# ------------------------------------------------------------- event game

# kind: "man", "kid", atau "woman". Mengembalikan true kalau suaranya benar-benar diputar.
func victim_cry(kind: String = "man") -> bool:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_cry_time < 1.5:   # jangan ada dua teriakan bertumpuk
		return false
	_last_cry_time = now
	play_sfx("victim_help_cry_" + kind, -3.0, _rng.randf_range(0.95, 1.05))
	return true


func collide(heavy: bool = false) -> void:
	play_sfx("boat_collide_heavy" if heavy else "boat_collide_light", -2.0, _rng.randf_range(0.92, 1.08))


func splash(big: bool = false) -> void:
	play_sfx("splash_large" if big else "splash_small", -6.0, _rng.randf_range(0.9, 1.1))


func rescue_success() -> void:
	play_sfx("rescue_success", -4.0)


func win() -> void:
	engine_stop()
	_siren.stop()
	_rain.volume_db = -20.0
	play_sfx("win_jingle", -2.0)


func lose() -> void:
	engine_stop()
	_siren.stop()
	play_sfx("lose_jingle", -2.0)


func flood_alarm(on: bool) -> void:
	if on:
		_siren.play()
	else:
		_siren.stop()
