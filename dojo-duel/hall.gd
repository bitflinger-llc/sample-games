extends Node2D
## Fills the backdrop slot: a training hall with paper screens and a red sun.

var scroll := 0.0


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("3a1f1a"))
	draw_circle(Vector2(size.x / 2.0, 250), 150, Color("d9362b"))
	var panel := size.x / 6.0
	for i in 6:
		if i == 2 or i == 3:
			continue
		var frame := Rect2(i * panel + 14, 90, panel - 28, 420)
		draw_rect(frame, Color("e9dcc0"))
		for row in 4:
			draw_line(Vector2(frame.position.x, frame.position.y + row * 105), Vector2(frame.end.x, frame.position.y + row * 105), Color("5a3524"), 6.0)
		draw_line(Vector2(frame.get_center().x, frame.position.y), Vector2(frame.get_center().x, frame.end.y), Color("5a3524"), 6.0)
		draw_rect(frame, Color("5a3524"), false, 10.0)
	draw_rect(Rect2(0, 0, size.x, 60), Color("24120f"))
	draw_rect(Rect2(0, 540, size.x, 60), Color("24120f"))
