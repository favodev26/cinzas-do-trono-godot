extends Control

var divisions := 8

func _draw() -> void:
	for index in range(1, divisions):
		var x := size.x * index / divisions
		draw_line(Vector2(x + 2, 0), Vector2(x - 2, size.y), Color("#08141ed9"), 2, true)
