extends "res://layers/crown-round/minigame.gd"
## Tap as many times as you can before the bar runs out.

var _left := 4.0
var _taps := 0
var _going := false


func _init() -> void:
	title = "Flurry"
	how = "Tap as fast as you can for four seconds"


func _process(delta: float) -> void:
	if _going:
		_left -= delta
		if _left <= 0.0:
			finish(float(_taps))
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tapped(event) and not _ended:
		_going = true
		_taps += 1


func _draw() -> void:
	write(str(_taps), size.y / 2.0 + 40.0, 160, tint)
	draw_rect(Rect2(size.x * 0.2, size.y - 120.0, size.x * 0.6 * clampf(_left / 4.0, 0.0, 1.0), 24.0), tint)
