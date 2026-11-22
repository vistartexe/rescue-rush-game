extends RefCounted
# Helper: bikin SpriteFrames dari spritesheet.
# defs: [[nama, baris, frame_awal, jumlah, fps], ...]

static func make_frames(path: String, cw: int, ch: int, defs: Array) -> SpriteFrames:
	var tex: Texture2D = load(path)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for d in defs:
		var nm: String = d[0]
		sf.add_animation(nm)
		sf.set_animation_speed(nm, float(d[4]))
		sf.set_animation_loop(nm, true)
		for i in range(int(d[3])):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((int(d[2]) + i) * cw, int(d[1]) * ch, cw, ch)
			sf.add_frame(nm, at)
	return sf
