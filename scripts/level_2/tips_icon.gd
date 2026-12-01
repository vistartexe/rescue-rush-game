extends Control
# Gambar piktogram sederhana (digambar dengan kode) untuk layar tips gempa.
# kind: drop | cover | hold | out | car | shore | check

@export var kind := "drop"

const SKIN := Color("ecb884")
const SHIRT := Color("ee7a1c")
const PANTS := Color("3f5d94")
const WOOD := Color("9b6a38")
const WOOD_D := Color("6a4223")
const LINE := Color("fff3c4")

func _ready() -> void:
	custom_minimum_size = Vector2(150, 110)
	size = Vector2(150, 110)

func _person(c: Vector2, crouch := 0.0) -> void:
	# c = titik tengah kaki. crouch 0 = berdiri, 1 = berjongkok
	var h := lerpf(46.0, 26.0, crouch)
	draw_rect(Rect2(c.x - 8, c.y - 16, 7, 16), PANTS)
	draw_rect(Rect2(c.x + 1, c.y - 16, 7, 16), PANTS)
	draw_rect(Rect2(c.x - 10, c.y - h, 20, h - 14), SHIRT)
	draw_circle(Vector2(c.x, c.y - h - 8), 9.0, SKIN)
	draw_arc(Vector2(c.x, c.y - h - 10), 10.0, PI, TAU, 12, Color("ffffff"), 4.0)

func _shake(x0: float, y: float) -> void:
	for s: int in [-1, 1]:
		var x: float = x0 + float(s) * 62.0

		draw_polyline(
			PackedVector2Array([
				Vector2(x, y),
				Vector2(x + 6.0 * s, y + 8.0),
				Vector2(x, y + 16.0),
				Vector2(x + 6.0 * s, y + 24.0)
			]),
			LINE,
			2.0
		)

func _table(x: float, y: float) -> void:
	draw_rect(Rect2(x - 44, y - 46, 88, 8), WOOD)
	draw_rect(Rect2(x - 40, y - 38, 6, 38), WOOD_D)
	draw_rect(Rect2(x + 34, y - 38, 6, 38), WOOD_D)

func _draw() -> void:
	var gy := 100.0
	draw_rect(Rect2(0, gy, 150, 4), Color("5b3b26"))
	match kind:
		"drop":
			# merangkak: badan horizontal, kepala di depan, tangan menopang
			draw_rect(Rect2(52, gy - 38, 44, 18), SHIRT)
			draw_rect(Rect2(56, gy - 20, 6, 20), PANTS)
			draw_rect(Rect2(86, gy - 20, 6, 20), PANTS)
			draw_rect(Rect2(92, gy - 24, 5, 24), SKIN)
			draw_circle(Vector2(104, gy - 36), 10.0, SKIN)
			draw_arc(Vector2(104, gy - 38), 11.0, PI, TAU, 12, Color.WHITE, 4.0)
			_shake(75.0, gy - 56)
		"cover":
			_table(75.0, gy)
			draw_rect(Rect2(58, gy - 30, 18, 24), SHIRT)
			draw_circle(Vector2(67, gy - 38), 9.0, SKIN)
			draw_arc(Vector2(67, gy - 40), 10.0, PI, TAU, 12, Color.WHITE, 4.0)
			draw_rect(Rect2(60, gy - 6, 16, 6), PANTS)
			draw_rect(Rect2(62, gy - 52, 18, 5), SKIN)   # lengan melindungi kepala
			_shake(75.0, gy - 70)
		"hold":
			_table(75.0, gy)
			draw_rect(Rect2(58, gy - 30, 18, 24), SHIRT)
			draw_circle(Vector2(67, gy - 38), 9.0, SKIN)
			draw_arc(Vector2(67, gy - 40), 10.0, PI, TAU, 12, Color.WHITE, 4.0)
			draw_rect(Rect2(60, gy - 6, 16, 6), PANTS)
			draw_rect(Rect2(74, gy - 30, 22, 5), SKIN)   # tangan memegang kaki meja
			draw_circle(Vector2(97, gy - 27), 4.0, SKIN)
			draw_rect(Rect2(110, gy - 38, 6, 38), Color("ffd166"))
			_shake(75.0, gy - 74)
		"out":
			_person(Vector2(55, gy))
			draw_rect(Rect2(96, gy - 70, 36, 70), Color("6f737d"))     # gedung
			for i in range(3):
				draw_rect(Rect2(102 + (i % 2) * 14, gy - 62 + i * 18, 8, 10), Color("9ecbe8"))
			draw_line(Vector2(82, gy - 40), Vector2(70, gy - 40), Color("ff6b6b"), 3.0)
			draw_line(Vector2(76, gy - 46), Vector2(70, gy - 40), Color("ff6b6b"), 3.0)
			draw_line(Vector2(76, gy - 34), Vector2(70, gy - 40), Color("ff6b6b"), 3.0)
		"car":
			draw_rect(Rect2(34, gy - 30, 82, 20), Color("d2342f"))
			draw_rect(Rect2(50, gy - 46, 46, 18), Color("d2342f"))
			draw_rect(Rect2(55, gy - 43, 16, 12), Color("9ecbe8"))
			draw_rect(Rect2(75, gy - 43, 16, 12), Color("9ecbe8"))
			draw_circle(Vector2(54, gy - 8), 8.0, Color("23272f"))
			draw_circle(Vector2(98, gy - 8), 8.0, Color("23272f"))
			draw_rect(Rect2(4, gy - 12, 26, 12), Color("ffd166"))    # rambu berhenti
		"shore":
			draw_rect(Rect2(0, gy - 20, 150, 20), Color("3f8fd8"))
			for i in range(5):
				draw_arc(Vector2(14 + i * 30, gy - 20), 10.0, PI, TAU, 8, Color("bfe3ff"), 2.0)
			_person(Vector2(112, gy - 24))
			draw_rect(Rect2(120, gy - 90, 4, 66), Color("ffd166"))
			draw_line(Vector2(96, gy - 60), Vector2(70, gy - 60), Color("ff6b6b"), 3.0)
			draw_line(Vector2(76, gy - 66), Vector2(70, gy - 60), Color("ff6b6b"), 3.0)
			draw_line(Vector2(76, gy - 54), Vector2(70, gy - 60), Color("ff6b6b"), 3.0)
		"check":
			draw_circle(Vector2(75, 52), 38.0, Color("2f9e5b"))
			draw_polyline(PackedVector2Array([Vector2(56, 54), Vector2(70, 68), Vector2(97, 38)]), Color.WHITE, 7.0)
