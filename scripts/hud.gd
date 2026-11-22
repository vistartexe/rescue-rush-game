extends CanvasLayer

@onready var status: Label = $Status
@onready var bar: ProgressBar = $HealthBar
@onready var hint: Label = $Hint
@onready var msg: Label = $Message
@onready var flash_rect: ColorRect = $HurtFlash
@onready var end_overlay: ColorRect = $EndOverlay
@onready var end_text: Label = $EndOverlay/EndText
var msg_t := 0.0

func _ready() -> void:
	add_to_group("hud")

func say(text: String, secs: float = 3.0) -> void:
	msg.text = text
	msg_t = secs

func set_hint(text: String) -> void:
	hint.text = text

func set_status(text: String) -> void:
	status.text = text

func set_health(v: float) -> void:
	bar.value = v

func set_flash(a: float) -> void:
	flash_rect.color.a = clampf(a * 1.4, 0.0, 0.4)

func show_end(text: String) -> void:
	end_text.text = text
	end_overlay.visible = true

func _process(delta: float) -> void:
	msg_t -= delta
	if msg_t <= 0.0:
		msg.text = ""
