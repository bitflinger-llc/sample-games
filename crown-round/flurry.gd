extends "res://layers/crown-round/party_game.gd"
## Tap as many times as you can before the bar runs out.

const LONG := 4.0

var _left := LONG
var _taps := 0
var _going := false
var _hit := 0.0


func _init() -> void:
	title = "Flurry"
	how = "Tap as fast as you can for four seconds. The clock starts on your first tap"
	skill = "Speed"
	quick = true


func shown(score: float) -> String:
	return "%d taps" % int(score)


func _process(delta: float) -> void:
	_hit = maxf(0.0, _hit - delta * 6.0)
	if _going and not _ended:
		_left -= delta
		if _left <= 0.0:
			finish(float(_taps))
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tapped(event) and not _ended:
		_going = true
		_taps += 1
		_hit = 1.0


func _draw() -> void:
	start_drawing()
	var here := room()
	var mid := Vector2(here.x / 2.0, here.y / 2.0 - 8.0)
	var r := minf(here.x, here.y) * 0.3
	for i in mini(_taps, 40):
		pen.star(mid + Vector2.from_angle(i * 2.4) * (r + 14.0 + i * 1.6), 5.0, Color(Pen.GOLD, 0.7))
	pen.disc(mid, r + _hit * 8.0, tint.darkened(0.15), Pen.PEARL, 3.0)
	pen.words(str(_taps) if _going else "TAP!", Rect2(mid - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), 72, Pen.DEEP)
	draw_clock(_left, LONG)
