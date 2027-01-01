extends Control
## Placeholder screen. Replace it when development starts.

func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	for line in [["app.name", 56], ["app.tagline", 26], ["app.planned", 22]]:
		var l := BTUI.label(BT.t(line[0]), line[1], Color.WHITE, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
