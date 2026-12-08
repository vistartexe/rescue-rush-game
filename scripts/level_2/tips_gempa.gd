extends Node2D
# Layar edukasi setelah Level 2: apa yang harus dilakukan saat (dan sesudah) gempa bumi.
# E / Spasi / panah kanan = halaman berikutnya, A / panah kiri = sebelumnya, Enter = lewati ke pilih misi.
#
# Seluruh tampilan (latar, kartu, daftar langkah, footer, dan kotak kuis) sudah
# disusun sebagai node di tips_gempa.tscn agar mudah diubah lewat editor.
# Skrip ini hanya mengatur halaman aktif, teks dinamis kuis, dan penyesuaian huruf.

const Sfx = preload("res://scripts/shared/sfx.gd")
const NEXT_SCENE := "res://scenes/shared/level_select.tscn"

# Isi kuis tetap berupa data karena urutan pilihan diacak saat bermain.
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

var page := 0
var quiz_on := false
var quiz_done := false
var quiz_i := 0
var quiz_score := 0
var quiz_answered := false
var quiz_map: Array = []

@onready var holder: Control = $Layar/Halaman
@onready var hint: Label = $Layar/Petunjuk
@onready var pages: Array = [
	$Layar/Halaman/Halaman1,
	$Layar/Halaman/Halaman2,
	$Layar/Halaman/Halaman3,
]
@onready var dots: Array = [
	$Layar/Titik0,
	$Layar/Titik1,
	$Layar/Titik2,
]
@onready var quiz_box: Control = $Layar/Kuis
@onready var quiz_head: Label = $Layar/Kuis/SoalInfo
@onready var quiz_q: Label = $Layar/Kuis/Pertanyaan
@onready var quiz_fb: Label = $Layar/Kuis/UmpanBalik
@onready var quiz_btns: Array = [
	$Layar/Kuis/Pilihan1,
	$Layar/Kuis/Pilihan2,
	$Layar/Kuis/Pilihan3,
	$Layar/Kuis/Pilihan4,
]
@onready var quiz_next: Button = $Layar/Kuis/Lanjut

func _ready() -> void:
	# Hubungkan tombol yang sudah ada di scene ke logika kuis.
	for i in range(quiz_btns.size()):
		(quiz_btns[i] as Button).pressed.connect(_quiz_pick.bind(i))
	quiz_next.pressed.connect(_quiz_advance)
	# Sesuaikan ukuran huruf semua halaman dan kuis sekali di awal.
	for p in pages:
		_fit_labels(p)
	_fit_labels(quiz_box)
	_show(0)
	Sfx.loop(self, "wind_loop", -26.0)

func _fit(l: Label, fs: int, min_fs := 9) -> void:
	# Kecilkan huruf sampai teks (dengan word wrap) muat di dalam kotak label.
	# clip_text dimatikan, jadi cukup sisakan sedikit ruang agar tidak melewati panel.
	var font := l.get_theme_font("font")
	if font == null:
		return
	var w := maxf(8.0, l.size.x - 4.0)
	var h := maxf(8.0, l.size.y - 2.0)
	var fsz := fs
	while fsz > min_fs:
		var need := font.get_multiline_string_size(l.text, l.horizontal_alignment, w, fsz).y
		if need <= h:
			break
		fsz -= 1
	l.add_theme_font_size_override("font_size", fsz)

func _fit_labels(node: Node) -> void:
	for child in node.get_children():
		if child is Label:
			var l := child as Label
			_fit(l, int(l.get_theme_font_size("font_size")))
		_fit_labels(child)

func _show(i: int) -> void:
	page = clampi(i, 0, pages.size() - 1)
	for k in range(pages.size()):
		(pages[k] as Control).visible = k == page
	for k in range(dots.size()):
		(dots[k] as ColorRect).color = Color("f5a623") if k == page else Color("475569")
	var last := page == pages.size() - 1
	hint.text = "[A / D] Ganti halaman    [E / Spasi] %s    [Enter] Pilih Misi    [R] Main Tahap 2 lagi" % ("Mulai kuis" if last else "Lanjut")
	_fit(hint, 16)
	holder.modulate.a = 0.0
	var tw := holder.create_tween()
	tw.tween_property(holder, "modulate:a", 1.0, 0.25)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if quiz_on:
		_quiz_input(k)
		return
	if k == KEY_E or k == KEY_SPACE or k == KEY_D or k == KEY_RIGHT:
		if page >= pages.size() - 1:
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
	quiz_box.visible = true
	_quiz_show()

func _quiz_show() -> void:
	var item: Dictionary = QUIZ[quiz_i]
	quiz_answered = false
	quiz_head.text = "Soal %d dari %d" % [quiz_i + 1, QUIZ.size()]
	quiz_q.text = item["q"]
	_fit(quiz_q, 21)
	quiz_fb.text = ""
	quiz_fb.position = Vector2(60, 428)
	quiz_fb.size = Vector2(690, 64)
	quiz_fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	quiz_fb.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	quiz_next.visible = false
	quiz_next.position = Vector2(780, 436)
	quiz_next.size = Vector2(120, 46)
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
	_fit(hint, 16)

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
	_fit(hint, 16)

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
	quiz_next.size = Vector2(120, 46)
	quiz_next.visible = true
	hint.text = "[Spasi / Enter] ke pilih misi"
	_fit(hint, 16)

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
