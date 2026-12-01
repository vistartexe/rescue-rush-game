extends Node
## Pengelola audio global (autoload "Audio"):
## - "small" dipakai di cutscene
## - "medium" dan "big" dipakai di level 1

const AUDIO_DIR := "res://assets/RESCUE_RUSH_assets/audio/"
const FIRE_DIR := "res://assets/Vefects/Free Fire VFX/Audio/"

var _fire_small: AudioStreamPlayer
var _fire_medium: AudioStreamPlayer
var _fire_big: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_fire_small = _make_loop(FIRE_DIR + "SFX_FireSmall_L.wav", -4.0)
	_fire_medium = _make_loop(FIRE_DIR + "SFX_FireMedium_L.wav", -4.0)
	_fire_big = _make_loop(FIRE_DIR + "SFX_FireBig_L.wav", -2.0)

	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)


func _resolve_path(sound_name: String) -> String:
	if sound_name.begins_with("res://"):
		return sound_name
	var fire_path := FIRE_DIR + sound_name + ".wav"
	if ResourceLoader.exists(fire_path):
		return fire_path
	return AUDIO_DIR + sound_name + ".wav"


func _load(sound_name: String) -> AudioStream:
	if _cache.has(sound_name):
		return _cache[sound_name] as AudioStream
	var path := _resolve_path(sound_name)
	if not ResourceLoader.exists(path):
		push_warning("Audio: file tidak ditemukan: " + path)
		return null
	var stream := load(path) as AudioStream
	_cache[sound_name] = stream
	return stream


func _loop_stream(sound_name: String) -> AudioStream:
	var base := _load(sound_name)
	if base == null:
		return null
	if base is AudioStreamWAV:
		var wav := base.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		return wav
	if base is AudioStreamOggVorbis:
		var ogg := base.duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		return ogg
	return base.duplicate() as AudioStream


func _make_loop(sound_path: String, volume_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _loop_stream(sound_path)
	p.volume_db = volume_db
	add_child(p)
	return p


func _get_fire_player(size: String) -> AudioStreamPlayer:
	match size.to_lower():
		"medium":
			return _fire_medium
		"big":
			return _fire_big
		_:
			return _fire_small


# Putar suara api berulang ("small" untuk cutscene; "medium" / "big" untuk level 1).
func fire_start(size: String = "medium", volume_db: float = -4.0) -> void:
	stop_fire()
	var player := _get_fire_player(size)
	if player != null and player.stream != null:
		player.volume_db = volume_db
		player.play()


# Putar suara api sekali ("small", "medium", atau "big").
func fire_burst(size: String = "medium", volume_db: float = -2.0, pitch: float = 1.0) -> void:
	var filename := "SFX_FireMedium_L"
	match size.to_lower():
		"small":
			filename = "SFX_FireSmall_L"
		"big":
			filename = "SFX_FireBig_L"
	play_sfx(filename, volume_db, pitch)


func stop_fire() -> void:
	for p in [_fire_small, _fire_medium, _fire_big]:
		if p != null and p.playing:
			p.stop()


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


func stop_all() -> void:
	stop_fire()
	for p in _sfx_pool:
		p.stop()
		
