extends "res://scripts/shared/victim.gd"
# Korban Level 2. Bisa tertimpa reruntuhan (trapped) sampai penghalangnya disingkirkan.

const Util = preload("res://scripts/shared/util.gd")

@export var trapped := false

# Dialog singkat sebelum korban digendong (diisi otomatis menurut nama jika kosong).
const LINES := {
	"Rani": ["Kak... kakiku lemas sekali. Tolong bawa aku keluar dari sini!", "Aku takut ada gempa susulan. Ayo cepat ke posko, Kak!"],
	"Sinta": ["Syukurlah ada yang datang! Pintu perpustakaan tadi macet dan rak buku roboh.", "Tolong bawa aku turun lewat tangga. Hati-hati ya, Kak!"],
	"Bu Sari": ["Terima kasih sudah mengangkat beton itu... kaki saya masih nyeri.", "Anak-anak sudah aman? Tolong bawa saya ke posko, Nak."],
	"Ayu": ["Aku sembunyi di UKS seperti kata Bu Guru: lindungi kepala...", "Kak SAR, aku mau ketemu mama. Ayo kita keluar!"],
	"Dito": ["Aduh... tadi aku lari keluar kelas, malah tertimpa balok.", "Kakak hebat sudah mengangkatnya. Bawa aku keluar, ya!"],
}

var _pending: Node = null
@export var sheet_row := 1   # baris sprite pada rescue_rush_npc_sheet.png (juga dipakai untuk potret dialog)

func _ready() -> void:
	if portrait_row < 0:
		portrait_row = sheet_row
	if pickup_dialog.is_empty() and LINES.has(victim_name):
		pickup_dialog.assign(LINES[victim_name])
	if sheet_row != 1:
		spr.sprite_frames = Util.make_frames(NPC_SHEET, 40, 40, [["faint", sheet_row, 4, 2, 2.0], ["idle", sheet_row, 0, 2, 2.0]])
	super._ready()

func prompt() -> String:
	if trapped:
		return ""
	return super.prompt()

func interact(p: Node) -> void:
	if trapped or carried or delivered:
		return
	if p.carrying != null:
		p.pick_victim(self)   # menampilkan pesan "antar korban dulu"
		return
	# Dialog singkat dulu, baru digendong.
	if not _dialog_shown and not pickup_dialog.is_empty():
		_dialog_shown = true
		_pending = p
		_start_pickup_dialog()
		return
	p.pick_victim(self)

func _on_dialog_end() -> void:
	if _pending != null and is_instance_valid(_pending) and not carried and not delivered:
		_pending.pick_victim(self)
	_pending = null

func free_up() -> void:
	trapped = false
	var lvl := get_tree().get_first_node_in_group("level")
	if lvl != null and lvl.has_method("on_victim_freed"):
		lvl.on_victim_freed(self)
