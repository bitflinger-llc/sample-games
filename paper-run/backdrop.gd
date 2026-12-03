extends Node2D
## What is behind the course: a moon and two rows of hills that slide at
## different speeds, under the sky Jewel draws behind every game. The layer
## sets `scroll` to the camera's x. A child that wants its own sky sets `sky`.

var scroll := 0.0
var sky := Color.TRANSPARENT
var sun := Jewel.CITRINE
var far := Color("3a2a8c")
var near := Color("23408f")


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	if sky.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), sky)
	draw_circle(Vector2(size.x * 0.72, size.y * 0.3), 90, sun)
	_hills(size, far, 0.15, size.y * 0.62, 70.0, 0.006)
	_hills(size, near, 0.35, size.y * 0.74, 50.0, 0.011)


func _hills(size: Vector2, colour: Color, drift: float, base: float, tall: float, pitch: float) -> void:
	var points := PackedVector2Array([Vector2(0, size.y)])
	var x := 0.0
	while x <= size.x + 40.0:
		var at := (x + scroll * drift) * pitch
		points.append(Vector2(x, base - tall * (sin(at) * 0.6 + sin(at * 2.3 + 1.0) * 0.4)))
		x += 40.0
	points.append(Vector2(size.x + 40.0, size.y))
	draw_colored_polygon(points, colour)
