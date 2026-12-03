extends "res://layers/paper-run/hero.gd"
## The hero as a folded paper plane that tips with its climb.


func _init() -> void:
	size = Vector2(34, 26)


func _draw() -> void:
	if _blink > 0.0 and int(_blink * 12.0) % 2 == 0:
		return
	draw_set_transform(Vector2(0, -13), clampf(velocity.y / 900.0, -0.5, 0.9))
	draw_colored_polygon(PackedVector2Array([Vector2(30, 2), Vector2(-24, -16), Vector2(-12, 2)]), Color("fff6dc"))
	draw_colored_polygon(PackedVector2Array([Vector2(30, 2), Vector2(-24, 14), Vector2(-12, 2)]), Color("e2d3a8"))
	draw_colored_polygon(PackedVector2Array([Vector2(30, 2), Vector2(-14, 2), Vector2(-16, 12)]), Color("f27c5a"))
