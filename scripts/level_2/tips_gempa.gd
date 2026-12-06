extends Node2D
# Layar edukasi setelah Level 2: apa yang harus dilakukan saat (dan sesudah) gempa bumi.
# E / Spasi / panah kanan = halaman berikutnya, A / panah kiri = sebelumnya, Enter = lewati ke pilih misi.

const Sfx = preload("res://scripts/shared/sfx.gd")
const Icon = preload("res://scripts/level_2/tips_icon.gd")
const NEXT_SCENE := "res://scenes/shared/level_select.tscn"

const PAGES := [
	{
		"title": "SAAT GEMPA TERJADI",
		"sub": "Ingat tiga langkah: DROP - COVER - HOLD ON",
		"cards": [
			{"icon": "drop", "head": "1. DROP", "col": "ffb347", "body": "Segera merunduk dengan tangan dan lutut. Posisi ini mencegah kamu terjatuh, tetapi tetap bisa bergerak."},
			{"icon": "cover", "head": "2. COVER", "col": "7dd3fc", "body": "Lindungi kepala dan leher. Berlindung di bawah meja yang kokoh. Tidak ada meja? Merunduk di sudut ruangan, jauh dari kaca."},
			{"icon": "hold", "head": "3. HOLD ON", "col": "86efac", "body": "Berpegangan pada kaki meja dan ikuti jika meja bergeser. Bertahan sampai guncangan benar-benar berhenti."},
		],
		"foot": "Jangan berlari keluar saat tanah masih berguncang. Reruntuhan bisa jatuh kapan saja (seperti yang dialami Dito).",
	},
	{
		"title": "DI MANA PUN KAMU BERADA",
		"sub": "Sesuaikan tindakan dengan tempatmu",
		"cards": [
			{"icon": "out", "head": "Di luar ruangan", "col": "ffb347", "body": "Menjauh dari gedung, tiang listrik, papan reklame dan pohon besar. Menuju lapangan terbuka lalu merunduk."},
			{"icon": "car", "head": "Di dalam kendaraan", "col": "7dd3fc", "body": "Berhenti di tempat terbuka, jauh dari jembatan dan terowongan. Tetap di dalam mobil sampai guncangan reda."},
			{"icon": "shore", "head": "Di dekat pantai", "col": "86efac", "body": "Setelah gempa kuat, segera menuju tempat tinggi tanpa menunggu peringatan. Tsunami bisa datang dalam hitungan menit."},
		],
		"foot": "Di gedung bertingkat: jangan pakai lift dan jangan menyerbu tangga saat guncangan. Tunggu reda, baru turun tertib.",
	},
	{
		"title": "SETELAH GUNCANGAN BERHENTI",
		"sub": "Lakukan berurutan dan tetap tenang",
		"list": [
			["Periksa dirimu dan orang di sekitar", "Beri pertolongan pertama. Jangan memindahkan korban patah tulang tanpa keahlian."],
			["Keluar lewat jalur evakuasi", "Pakai tangga, lindungi kepala dengan tas atau tangan, dan jauhi kaca pecah."],
			["Berkumpul di titik kumpul", "Hitung teman dan keluarga. Laporkan yang masih terjebak kepada petugas."],
			["Matikan listrik dan kompor / gas", "Cegah kebakaran. Jangan menyalakan api jika tercium bau gas."],
			["Waspada gempa susulan", "Jangan masuk gedung yang retak. Ikuti arahan BPBD, BNPB dan petugas SAR."],
		],
	},
]

var page := 0
var holder: Control
var hint: Label
var dots: Array = []
var _built_t := 0.0

func _ready() -> void:
	var cl := CanvasLayer.new()
	cl.name = "Layar"
	add_child(cl)
	var bg := ColorRect.new()
	bg.name = "Latar"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("111827")
	cl.add_child(bg)
	var band := ColorRect.new()
	band.name = "Pita"
	band.size = Vector2(960, 88)
	band.color = Color("1f2a44")
	cl.add_child(band)
	var stripe := ColorRect.new()
	stripe.name = "Strip"
	stripe.position = Vector2(0, 88)
	stripe.size = Vector2(960, 4)
	stripe.color = Color("f5a623")
	cl.add_child(stripe)
	holder = Control.new()
	holder.name = "Halaman"
	holder.size = Vector2(960, 540)
	cl.add_child(holder)
	hint = _label(cl, "", Vector2(0, 504), Vector2(960, 26), 16, Color("f5a623"), HORIZONTAL_ALIGNMENT_CENTER)
	hint.name = "Petunjuk"
	for i in range(PAGES.size()):
		var d := ColorRect.new()
		d.name = "Titik%d" % i
		d.size = Vector2(10, 10)
		d.position = Vector2(480 - PAGES.size() * 11 + i * 22, 486)
		cl.add_child(d)
		dots.append(d)
	_show(0)
	Sfx.loop(self, "wind_loop", -26.0)

func _fit(l: Label, fs: int, min_fs := 9) -> void:
	# Kecilkan huruf sampai teks (dengan word wrap) muat di dalam kotak label.
	# Sisa ruang untuk outline & descender ikut diperhitungkan agar huruf tidak terpotong.
	var font := l.get_theme_font("font")
	if font == null:
		return
	var outline := float(l.get_theme_constant("outline_size"))
	var w := maxf(8.0, l.size.x - outline * 2.0 - 4.0)
	var h := maxf(8.0, l.size.y - outline * 2.0 - 2.0)
	var fsz := fs
	while fsz > min_fs:
		var need := font.get_multiline_string_size(l.text, l.horizontal_alignment, w, fsz).y
		if need <= h:
			break
		fsz -= 1
	l.add_theme_font_size_override("font_size", fsz)

func _label(parent: Node, text: String, pos: Vector2, sz: Vector2, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = false
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	parent.add_child(l)
	_fit(l, fs)
	return l

func _panel(parent: Node, pos: Vector2, sz: Vector2, border: Color, fill := Color(0.09, 0.12, 0.2, 0.96)) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p

func _show(i: int) -> void:
	page = clampi(i, 0, PAGES.size() - 1)
	for c in holder.get_children():
		c.queue_free()
	var pg: Dictionary = PAGES[page]
	_label(holder, pg["title"], Vector2(0, 8), Vector2(960, 46), 34, Color("f5a623"), HORIZONTAL_ALIGNMENT_CENTER).name = "Judul"
	_label(holder, pg["sub"], Vector2(0, 54), Vector2(960, 26), 18, Color("c8d0dc"), HORIZONTAL_ALIGNMENT_CENTER).name = "Subjudul"
	if pg.has("cards"):
		_cards(pg["cards"])
	elif pg.has("list"):
		_list(pg["list"])
	if pg.has("foot"):
		_footer(pg["foot"])
	for k in range(dots.size()):
		(dots[k] as ColorRect).color = Color("f5a623") if k == page else Color("475569")
	var last := page == PAGES.size() - 1
	hint.text = "[A / D] Ganti halaman    [E / Spasi] %s    [Enter] Pilih Misi    [R] Main Tahap 2 lagi" % ("Mulai kuis" if last else "Lanjut")
	holder.modulate.a = 0.0
	var tw := holder.create_tween()
	tw.tween_property(holder, "modulate:a", 1.0, 0.25)

func _footer(text: String) -> void:
	var p := _panel(holder, Vector2(40, 420), Vector2(880, 56), Color("f5a623"), Color(0.25, 0.17, 0.05, 0.92))
	p.name = "Catatan"
	_label(p, text, Vector2(16, 5), Vector2(848, 46), 15, Color("fff3d0"), HORIZONTAL_ALIGNMENT_CENTER)

func _cards(cards: Array) -> void:
	for i in range(cards.size()):
		var c: Dictionary = cards[i]
		var col := Color(c["col"])
		var p := _panel(holder, Vector2(40 + i * 300, 108), Vector2(280, 302), col)
		p.name = "Kartu%d" % (i + 1)
		var ic := Control.new()
		ic.set_script(Icon)
		ic.set("kind", c["icon"])
		ic.position = Vector2(65, 12)
		p.add_child(ic)
		_label(p, c["head"], Vector2(0, 126), Vector2(280, 32), 24, col, HORIZONTAL_ALIGNMENT_CENTER)
		_label(p, c["body"], Vector2(16, 160), Vector2(248, 140), 15, Color("e5e9f2"), HORIZONTAL_ALIGNMENT_CENTER)

func _list(items: Array) -> void:
	for i in range(items.size()):
		var it: Array = items[i]
		var y := 104.0 + i * 64.0
		var p := _panel(holder, Vector2(40, y), Vector2(880, 58), Color("3b82f6"))
		p.name = "Langkah%d" % (i + 1)
		var badge := _panel(p, Vector2(10, 9), Vector2(40, 40), Color("86efac"), Color("14532d"))
		_label(badge, str(i + 1), Vector2(0, 2), Vector2(40, 35), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_label(p, it[0], Vector2(64, 2), Vector2(800, 25), 19, Color("ffd166"))
		_label(p, it[1], Vector2(64, 28), Vector2(800, 28), 14, Color("d7dde8"))

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if quiz_on:
		_quiz_input(k)
		return
	if k == KEY_E or k == KEY_SPACE or k == KEY_D or k == KEY_RIGHT:
		if page >= PAGES.size() - 1:
			if k == KEY_E or k == KEY_SPACE:
				Sfx.play(self, "select", -6.0)
				_start_quiz()
			return
		Sfx.play(self, "select", -6.0)
		_show(page + 1)
	elif k == KEY_A or k == KEY_LEFT:
		if page > 0:
			Sfx.play(self, "select", -6.0, 0.9)
			_show(page - 1)
	elif k == KEY_ENTER or k == KEY_KP_ENTER:
		_leave()
	elif k == KEY_R:
		get_tree().change_scene_to_file("res://scenes/level_2/level_2.tscn")
	elif k == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/shared/menu.tscn")

func _leave() -> void:
	get_tree().change_scene_to_file(NEXT_SCENE)

# ------------------------------------------------------------------ Kuis gempa bumi

const QUIZ := [
	{
		"q": "Guncangan gempa kuat terjadi saat kamu berada di dalam kelas. Apa yang paling tepat dilakukan?",
		"options": [
			"Segera berlari keluar lewat tangga",
			"DROP, COVER, HOLD ON: merunduk dan berlindung di bawah meja yang kokoh",
			"Berdiri di dekat jendela agar bisa melihat keluar",
			"Naik lift supaya cepat sampai di bawah",
		],
		"correct": 1,
		"why": "Merunduk, melindungi kepala, dan berpegangan pada meja mengurangi risiko tertimpa benda jatuh.",
	},
	{
		"q": "Guncangan sudah berhenti. Apa langkah yang benar selanjutnya?",
		"options": [
			"Kembali ke kelas untuk mengambil tas",
			"Keluar lewat jalur evakuasi dan menuju lapangan terbuka",
			"Naik ke lantai atas untuk melihat keadaan",
			"Berdiam di dekat dinding yang retak",
		],
		"correct": 1,
		"why": "Jalur evakuasi dan lapangan terbuka menjauhkan kita dari reruntuhan dan gempa susulan.",
	},
	{
		"q": "Kamu sedang berkendara ketika gempa terjadi. Sebaiknya kamu...",
		"options": [
			"Terus melaju kencang agar cepat menjauh",
			"Berhenti di tempat terbuka, jauh dari jembatan, tiang, dan gedung",
			"Berhenti tepat di bawah jembatan layang",
			"Keluar dari mobil lalu berlari ke gedung terdekat",
		],
		"correct": 1,
		"why": "Tempat terbuka lebih aman. Tetap di dalam kendaraan sampai guncangan benar-benar reda.",
	},
	{
		"q": "Mengapa kita tetap waspada setelah gempa utama berhenti?",
		"options": [
			"Karena gempa susulan bisa terjadi dan merobohkan bangunan yang sudah rusak",
			"Karena gempa tidak mungkin terjadi lagi",
			"Karena bangunan retak pasti aman dimasuki",
			"Karena gempa susulan hanya terjadi di laut",
		],
		"correct": 0,
		"why": "Gempa susulan bisa datang kapan saja. Jangan masuk ke bangunan yang retak atau miring.",
	},
]

var quiz_on := false
var quiz_done := false
var quiz_i := 0
var quiz_score := 0
var quiz_answered := false
var quiz_map: Array = []
var quiz_box: Control
var quiz_head: Label
var quiz_q: Label
var quiz_fb: Label
var quiz_btns: Array = []
var quiz_next: Button

func _qstyle(bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(3)
	st.set_corner_radius_all(8)
	st.content_margin_left = 16.0
	st.content_margin_right = 16.0
	return st

func _qpaint(btn: Button, bg: Color, border: Color) -> void:
	btn.add_theme_stylebox_override("normal", _qstyle(bg, border))
	btn.add_theme_stylebox_override("hover", _qstyle(bg.lightened(0.12), border))
	btn.add_theme_stylebox_override("pressed", _qstyle(bg.darkened(0.1), border))
	btn.add_theme_stylebox_override("disabled", _qstyle(bg, border))

func _start_quiz() -> void:
	quiz_on = true
	quiz_done = false
	quiz_i = 0
	quiz_score = 0
	holder.visible = false
	hint.visible = false
	for d in dots:
		(d as ColorRect).visible = false
	quiz_box = Control.new()
	quiz_box.name = "Kuis"
	quiz_box.size = Vector2(960, 540)
	holder.get_parent().add_child(quiz_box)
	var frame := _panel(quiz_box, Vector2(30, 104), Vector2(900, 400), Color("f5a623"), Color(0.09, 0.12, 0.2, 0.97))
	frame.name = "Bingkai"
	quiz_head = _label(quiz_box, "", Vector2(60, 112), Vector2(840, 28), 20, Color("f5a623"))
	quiz_q = _label(quiz_box, "", Vector2(60, 142), Vector2(840, 64), 21, Color("fff3d0"))
	quiz_btns.clear()
	for b in range(4):
		var btn := Button.new()
		btn.position = Vector2(60, 210 + b * 53)
		btn.size = Vector2(840, 50)
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.clip_text = false
		btn.add_theme_font_size_override("font_size", 17)
		btn.add_theme_color_override("font_color", Color("e5e9f2"))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.pressed.connect(_quiz_pick.bind(b))
		quiz_box.add_child(btn)
		quiz_btns.append(btn)
	quiz_fb = _label(quiz_box, "", Vector2(60, 428), Vector2(690, 64), 17, Color.WHITE)
	quiz_next = Button.new()
	quiz_next.position = Vector2(780, 436)
	quiz_next.size = Vector2(120, 46)
	quiz_next.focus_mode = Control.FOCUS_NONE
	quiz_next.add_theme_font_size_override("font_size", 18)
	_qpaint(quiz_next, Color(0.85, 0.45, 0.12), Color("ffd166"))
	quiz_next.pressed.connect(_quiz_advance)
	quiz_next.visible = false
	quiz_box.add_child(quiz_next)
	var t := _label(quiz_box, "KUIS KILAT GEMPA BUMI", Vector2(0, 8), Vector2(960, 46), 34, Color("f5a623"), HORIZONTAL_ALIGNMENT_CENTER)
	t.name = "JudulKuis"
	_label(quiz_box, "Uji apa yang sudah kamu pelajari", Vector2(0, 54), Vector2(960, 26), 18, Color("c8d0dc"), HORIZONTAL_ALIGNMENT_CENTER)
	var band := ColorRect.new()
	band.size = Vector2(960, 4)
	band.position = Vector2(0, 88)
	band.color = Color("f5a623")
	quiz_box.add_child(band)
	_quiz_show()

func _quiz_show() -> void:
	var item: Dictionary = QUIZ[quiz_i]
	quiz_answered = false
	quiz_head.text = "Soal %d dari %d" % [quiz_i + 1, QUIZ.size()]
	quiz_q.text = item["q"]
	_fit(quiz_q, 21)
	quiz_fb.text = ""
	quiz_next.visible = false
	quiz_map = [0, 1, 2, 3]
	quiz_map.shuffle()
	var options: Array = item["options"]
	for b in range(4):
		var btn: Button = quiz_btns[b]
		btn.visible = true
		btn.text = "%d.  %s" % [b + 1, options[quiz_map[b]]]
		btn.add_theme_font_size_override("font_size", 17)
		_fit_button(btn, 17)
		_qpaint(btn, Color(0.13, 0.19, 0.34), Color("7dd3fc"))
	hint.visible = true
	hint.text = "[1-4] atau klik untuk memilih jawaban    [Esc] lewati"

func _fit_button(btn: Button, fs: int) -> void:
	# Teks pilihan boleh turun ke baris kedua; huruf dikecilkan sampai
	# seluruh teks (lebar + tinggi) muat di dalam tombol.
	var font := btn.get_theme_font("font")
	if font == null:
		return
	var w := maxf(8.0, btn.size.x - 52.0)
	var h := maxf(8.0, btn.size.y - 12.0)
	var fsz := fs
	while fsz > 9:
		var need := font.get_multiline_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, w, fsz)
		if need.y <= h:
			break
		fsz -= 1
	btn.add_theme_font_size_override("font_size", fsz)

func _quiz_pick(b: int) -> void:
	if quiz_answered or quiz_done:
		return
	quiz_answered = true
	var item: Dictionary = QUIZ[quiz_i]
	var correct_btn: int = quiz_map.find(item["correct"])
	for k in range(4):
		var btn: Button = quiz_btns[k]
		if k == correct_btn:
			_qpaint(btn, Color(0.15, 0.5, 0.25), Color("9be39b"))
		elif k == b:
			_qpaint(btn, Color(0.6, 0.18, 0.16), Color("ffb3a0"))
		else:
			_qpaint(btn, Color(0.1, 0.13, 0.22), Color(0.4, 0.43, 0.5))
	if b == correct_btn:
		quiz_score += 1
		Sfx.play(self, "freed", -6.0)
		quiz_fb.text = "Benar! " + String(item["why"])
		quiz_fb.add_theme_color_override("font_color", Color("9be39b"))
	else:
		Sfx.play(self, "rock_hit", -6.0, 0.75)
		quiz_fb.text = "Kurang tepat. " + String(item["why"])
		quiz_fb.add_theme_color_override("font_color", Color("ffb3a0"))
	_fit(quiz_fb, 17)
	quiz_next.text = "Lanjut" if quiz_i < QUIZ.size() - 1 else "Hasil"
	quiz_next.visible = true
	hint.text = "[Spasi / Enter] lanjut"

func _quiz_advance() -> void:
	Sfx.play(self, "select", -8.0)
	if quiz_done:
		_leave()
		return
	if not quiz_answered:
		return
	quiz_i += 1
	if quiz_i >= QUIZ.size():
		_quiz_result()
	else:
		_quiz_show()

func _quiz_result() -> void:
	quiz_done = true
	for btn in quiz_btns:
		btn.visible = false
	quiz_head.text = "HASIL KUIS"
	quiz_q.text = "Skor kamu: %d dari %d" % [quiz_score, QUIZ.size()]
	_fit(quiz_q, 21)
	var msg := ""
	if quiz_score >= QUIZ.size():
		Sfx.play(self, "@win_jingle", -6.0)
		msg = "Sempurna! Kamu siap menghadapi gempa dengan tenang. Terima kasih sudah menjadi bagian dari tim SAR!"
	elif quiz_score >= QUIZ.size() - 1:
		Sfx.play(self, "freed", -6.0)
		msg = "Bagus sekali! Tinggal sedikit lagi. Terima kasih sudah menjadi bagian dari tim SAR!"
	else:
		msg = "Tidak apa-apa, belajar itu proses. Baca ulang materinya, lalu coba lagi di misi berikutnya, ya!"
	quiz_fb.text = msg
	quiz_fb.add_theme_color_override("font_color", Color("fff3d0"))
	quiz_fb.position = Vector2(60, 250)
	quiz_fb.size = Vector2(840, 120)
	quiz_fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiz_fb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quiz_fb.add_theme_font_size_override("font_size", 24)
	_fit(quiz_fb, 24)
	quiz_next.text = "Selesai"
	quiz_next.position = Vector2(420, 440)
	quiz_next.visible = true
	hint.text = "[Spasi / Enter] ke pilih misi"

func _quiz_input(k: int) -> void:
	if k == KEY_ESCAPE:
		_leave()
		return
	if k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_E:
		_quiz_advance()
		return
	var idx := -1
	if k >= KEY_1 and k <= KEY_4:
		idx = k - KEY_1
	elif k >= KEY_KP_1 and k <= KEY_KP_4:
		idx = k - KEY_KP_1
	if idx >= 0:
		_quiz_pick(idx)
