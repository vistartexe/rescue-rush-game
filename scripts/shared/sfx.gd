extends RefCounted
# Pemutar efek suara sederhana.
#   Sfx.play(node, "pickup")            -> sekali main, dibersihkan otomatis
#   Sfx.loop(node, "wind_loop", -14)    -> diulang terus, hilang bersama node induknya
# Nama biasa = assets/level2/audio/<nama>.wav ; awalan "@" = assets/RESCUE_RUSH_assets/audio/<nama>.wav
# File yang tidak ada diabaikan (game tetap jalan).

const DIR := "res://assets/level2/audio/"
const SHARED := "res://assets/RESCUE_RUSH_assets/audio/"

static var _cache := {}

static func _stream(sound: String) -> AudioStream:
	if _cache.has(sound):
		return _cache[sound]
	var path := SHARED + sound.substr(1) + ".wav" if sound.begins_with("@") else DIR + sound + ".wav"
	if not ResourceLoader.exists(path):
		return null
	var s := load(path) as AudioStream
	_cache[sound] = s
	return s

static func play(node: Node, sound: String, vol_db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	if node == null or not node.is_inside_tree():
		return null
	var s := _stream(sound)
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	node.get_tree().root.add_child.call_deferred(p)
	p.finished.connect(p.queue_free)
	p.play.call_deferred()
	return p

static func loop(node: Node, sound: String, vol_db := 0.0) -> AudioStreamPlayer:
	if node == null:
		return null
	var s := _stream(sound)
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol_db
	node.add_child(p)
	p.finished.connect(p.play)
	p.play()
	return p

static func stop(p: AudioStreamPlayer, fade := 0.4) -> void:
	if p == null or not is_instance_valid(p):
		return
	if p.finished.is_connected(p.play):
		p.finished.disconnect(p.play)
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, fade)
	tw.tween_callback(p.queue_free)
