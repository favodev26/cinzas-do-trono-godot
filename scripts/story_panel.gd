extends CanvasLayer

const GOLD := Color("#f0c481")
const TEAL := Color("#83e5d5")
var _committed := false

func present(title: String, story: String, options: Dictionary, chosen: Callable) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	get_tree().paused = true

	var veil := ColorRect.new()
	veil.color = Color("#071018ae")
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	veil.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var frame := preload("res://scripts/mission/reliquary_style.gd").frame(28, 23)
	panel.add_theme_stylebox_override("panel", frame)

	var stack := VBoxContainer.new()
	panel.add_child(stack)
	stack.custom_minimum_size.x = minf(480.0, maxf(200.0, get_viewport().get_visible_rect().size.x - 88.0))
	stack.add_theme_constant_override("separation", 12)
	_text(stack, title, 27, GOLD)
	_text(stack, story, 17, Color("#d8e5e6"))
	var actions := VBoxContainer.new()
	stack.add_child(actions)
	actions.add_theme_constant_override("separation", 7)

	var buttons: Array[Button] = []
	for key in options:
		var button := Button.new()
		button.text = str(options[key])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 43
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_color_override("font_color", Color("#e7eeee"))
		button.add_theme_stylebox_override("normal", _surface(Color("#20343c"), Color("#486169"), 1, 14, 8))
		button.add_theme_stylebox_override("hover", _surface(Color("#29484c"), TEAL, 1, 14, 8))
		button.add_theme_stylebox_override("pressed", _surface(Color("#345553"), GOLD, 2, 14, 8))
		var focus := _surface(Color.TRANSPARENT, TEAL, 2, 14, 8)
		focus.draw_center = false
		button.add_theme_stylebox_override("focus", focus)
		button.pressed.connect(_choose.bind(key, chosen))
		actions.add_child(button)
		buttons.append(button)

	for i in buttons.size():
		var button := buttons[i]
		var previous := button.get_path_to(buttons[posmod(i - 1, buttons.size())])
		var following := button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_neighbor_top = previous
		button.focus_previous = previous
		button.focus_neighbor_bottom = following
		button.focus_next = following
		button.focus_neighbor_left = previous
		button.focus_neighbor_right = following
	if not buttons.is_empty():
		buttons.front().grab_focus()
	_text(stack, "↑ ↓   Selecionar       Enter   Confirmar", 13, Color("#a6bebd"))

func _choose(key: Variant, chosen: Callable) -> void:
	if _committed:
		return
	_committed = true
	hide()
	get_tree().paused = false
	queue_free()
	chosen.call(key)

func _text(parent: Control, caption: String, size_px: int, ink: Color) -> void:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)

func _surface(fill: Color, edge: Color, stroke: int, x_margin: int, y_margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(stroke)
	style.set_corner_radius_all(3)
	style.content_margin_left = x_margin
	style.content_margin_right = x_margin
	style.content_margin_top = y_margin
	style.content_margin_bottom = y_margin
	return style
