extends "res://layers/crown-round/minigame.gd"
## Stop the needle as close to the mark as you can.

var _angle := 0.0
var _mark := 0.0
var _speed := 4.0


func _init() -> void:
	title = "Needlepoint"
	how = "Tap to stop the needle on the mark"
	_mark = randf_range(0.6, TAU - 0.6)
	_speed = randf_range(3.5, 5.0)


func _process(delta: float) -> void:
	if not _ended:
		_angle = fmod(_angle + _speed * delta, TAU)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tapped(event):
		finish(100.0 - absf(angle_difference(_angle, _mark)) / PI * 100.0)


func _draw() -> void:
	var centre := size / 2.0 + Vector2(0, 40)
	draw_arc(centre, 200.0, 0.0, TAU, 64, Color(1, 1, 1, 0.25), 6.0)
	draw_circle(centre + Vector2.from_angle(_mark) * 200.0, 18.0, Color("f6b93b"))
	draw_line(centre, centre + Vector2.from_angle(_angle) * 200.0, tint, 8.0)
	draw_circle(centre, 14.0, tint)
