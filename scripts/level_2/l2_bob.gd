extends Sprite2D
# Membuat barang melayang naik-turun supaya mudah terlihat.

func _ready() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(self, "position:y", -3.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "position:y", 3.0, 0.6).set_trans(Tween.TRANS_SINE)
