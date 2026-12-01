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
		"foot": "Jangan menyebarkan kabar yang belum jelas. Gunakan informasi resmi dari BMKG dan BNPB.",
	},
	{
		"title": "SIAPKAN DIRI SEBELUM BENCANA",
		"sub": "Tas siaga bencana dan nomor darurat",
		"bag": ["Air minum & makanan tahan lama", "Senter, baterai & peluit", "Obat pribadi & P3K", "Salinan dokumen penting", "Radio / power bank", "Pakaian & selimut"],
		"numbers": [["115", "Basarnas (SAR)"], ["112", "Darurat nasional"], ["117", "BNPB"], ["119", "Ambulans"]],
		"foot": "Tentukan jalur dan titik kumpul keluarga, lalu berlatih simulasi gempa secara berkala.",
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

func _label(parent: Node, text: String, pos: Vector2, sz: Vector2, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	parent.add_child(l)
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
	else:
		_prep(pg)
	_footer(pg["foot"])
	for k in range(dots.size()):
		(dots[k] as ColorRect).color = Color("f5a623") if k == page else Color("475569")
	var last := page == PAGES.size() - 1
	hint.text = "[A / D] Ganti halaman    [E / Spasi] %s    [Enter] Pilih Misi    [R] Main Tahap 2 lagi" % ("Selesai" if last else "Lanjut")
	holder.modulate.a = 0.0
	var tw := holder.create_tween()
	tw.tween_property(holder, "modulate:a", 1.0, 0.25)

func _footer(text: String) -> void:
	var p := _panel(holder, Vector2(40, 424), Vector2(880, 52), Color("f5a623"), Color(0.25, 0.17, 0.05, 0.92))
	p.name = "Catatan"
	_label(p, text, Vector2(16, 6), Vector2(848, 42), 16, Color("fff3d0"), HORIZONTAL_ALIGNMENT_CENTER)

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
		_label(p, c["head"], Vector2(0, 128), Vector2(280, 34), 26, col, HORIZONTAL_ALIGNMENT_CENTER)
		_label(p, c["body"], Vector2(16, 166), Vector2(248, 130), 16, Color("e5e9f2"), HORIZONTAL_ALIGNMENT_CENTER)

func _list(items: Array) -> void:
	for i in range(items.size()):
		var it: Array = items[i]
		var y := 106.0 + i * 63.0
		var p := _panel(holder, Vector2(40, y), Vector2(880, 57), Color("3b82f6"))
		p.name = "Langkah%d" % (i + 1)
		var badge := _panel(p, Vector2(10, 9), Vector2(40, 39), Color("86efac"), Color("14532d"))
		_label(badge, str(i + 1), Vector2(0, 2), Vector2(40, 34), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_label(p, it[0], Vector2(64, 2), Vector2(800, 26), 20, Color("ffd166"))
		_label(p, it[1], Vector2(64, 28), Vector2(800, 26), 15, Color("d7dde8"))

func _prep(pg: Dictionary) -> void:
	var bag: Array = pg["bag"]
	var left := _panel(holder, Vector2(40, 106), Vector2(520, 304), Color("7dd3fc"))
	left.name = "TasSiaga"
	_label(left, "Isi Tas Siaga Bencana", Vector2(0, 8), Vector2(520, 32), 24, Color("7dd3fc"), HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(bag.size()):
		var col := i % 2
		var row := i / 2
		var x := 18.0 + col * 250.0
		var y := 52.0 + row * 82.0
		var chip := _panel(left, Vector2(x, y), Vector2(236, 70), Color("334155"), Color("1e293b"))
		_label(chip, "+", Vector2(8, 14), Vector2(28, 40), 30, Color("86efac"))
		_label(chip, bag[i], Vector2(40, 10), Vector2(190, 52), 16, Color("e5e9f2"))
	var right := _panel(holder, Vector2(580, 106), Vector2(340, 304), Color("f87171"))
	right.name = "NomorDarurat"
	_label(right, "Nomor Darurat", Vector2(0, 8), Vector2(340, 32), 24, Color("f87171"), HORIZONTAL_ALIGNMENT_CENTER)
	var nums: Array = pg["numbers"]
	for i in range(nums.size()):
		var y := 52.0 + i * 61.0
		var row := _panel(right, Vector2(16, y), Vector2(308, 54), Color("475569"), Color("1e293b"))
		_label(row, nums[i][0], Vector2(10, 4), Vector2(90, 46), 34, Color("ffd166"))
		_label(row, nums[i][1], Vector2(104, 12), Vector2(196, 32), 18, Color("e5e9f2"))

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if k == KEY_E or k == KEY_SPACE or k == KEY_D or k == KEY_RIGHT:
		if page >= PAGES.size() - 1:
			if k == KEY_E or k == KEY_SPACE:
				_leave()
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
