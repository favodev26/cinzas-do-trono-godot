extends RefCounted

static var factor := 1.0

static func handle(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or not event.pressed:
		return false
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			factor *= pow(.88, event.factor)
		MOUSE_BUTTON_WHEEL_DOWN:
			factor /= pow(.88, event.factor)
		_:
			return false
	factor = clampf(factor, .66, 1.55)
	return true
