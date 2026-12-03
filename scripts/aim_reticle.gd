extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = not get_tree().paused

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		hide()
	elif what == NOTIFICATION_UNPAUSED:
		show()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, 2.6, Color("#17202bad"), true, -1, true)
	draw_circle(center, 1.35, Color("#fff1dce0"), true, -1, true)
