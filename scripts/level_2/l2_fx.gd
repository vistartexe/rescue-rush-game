extends RefCounted
# Efek kecil Level 2: kepulan debu.

const DUST := "res://assets/level2/dust.png"

static func puff(parent: Node, pos: Vector2, sc: float = 1.0, z: int = 5) -> void:
	if not ResourceLoader.exists(DUST):
		return
	var s := Sprite2D.new()
	s.texture = load(DUST)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 32, 32)
	s.position = pos
	s.scale = Vector2(sc, sc)
	s.z_index = z
	parent.add_child(s)
	var tw := s.create_tween()
	tw.tween_method(func(f: float) -> void: s.region_rect = Rect2(int(f) * 32, 0, 32, 32), 0.0, 3.99, 0.55)
	tw.parallel().tween_property(s, "position:y", pos.y - 14.0 * sc, 0.55)
	tw.tween_callback(s.queue_free)
