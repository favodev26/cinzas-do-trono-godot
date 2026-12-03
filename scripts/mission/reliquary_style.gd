extends RefCounted

static func frame(horizontal: float, vertical: float) -> StyleBoxTexture:
	var plate := StyleBoxTexture.new()
	plate.texture = preload("res://assets/hud/foundry_frame.svg")
	for edge in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		plate.set_texture_margin(edge, 7)
		plate.set_content_margin(edge, horizontal if edge in [SIDE_LEFT, SIDE_RIGHT] else vertical)
	return plate
