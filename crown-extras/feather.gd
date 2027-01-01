extends "res://layers/crown-round/party_game.gd"
## Hold to lift the lantern, let go to let it sink. Keep it in the gold band.

const LONG := 16.0

var _time := 0.0
var _height := 0.5
var _rise := 0.0
var _holding := false
var _inside := 0.0
var _waves: Array[float] = []


func _init() -> void:
	title = "Sky Lantern"
	how = "Hold to make the lantern rise, and let go to let it sink. Keep it inside the gold band as the band drifts"
	skill = "Steady hands"


func begin() -> void:
	for i in 3:
		_waves.append(fair.randf_range(0.0, TAU))


func shown(score: float) -> String:
	return "%d%% inside" % roundi(score)


## Where the middle of the band is, 0 at the bottom and 1 at the top.
func _band() -> float:
	var pace := (0.7 + 0.12 * level) * (0.6 if relaxed else 1.0)
	return 0.5 + 0.3 * (0.6 * sin(_time * pace + _waves[0]) + 0.4 * sin(_time * pace * 1.9 + _waves[1])) * minf(1.0, _time / 2.0)


func _width() -> float:
	return 0.17 if relaxed else 0.145 - 0.012 * level


func _process(delta: float) -> void:
	if not _ended:
		_time += delta
		_rise += ((1.5 if _holding else -1.35) - _rise * 1.8) * delta
		_height = clampf(_height + _rise * delta, 0.0, 1.0)
		if _height in [0.0, 1.0]:
			_rise = 0.0
		if absf(_height - _band()) < _width():
			_inside += delta
		if _time >= LONG:
			finish(minf(100.0, _inside / LONG * 100.0))
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tapped(event):
		_holding = true
	elif released(event):
		_holding = false


func _draw() -> void:
	start_drawing()
	var here := room()
	var sky := Rect2(20, 34, here.x - 40, here.y - 70)
	pen.words("%d%% inside" % roundi(_inside / maxf(0.1, _time) * 100.0) if _time > 0.0 else "Hold to rise", Rect2(0, 0, here.x, 32), 20)
	pen.box(sky, Color("15224a"), 14.0, Pen.CARD_EDGE)
	var span := sky.size.y - 40.0
	var y := sky.end.y - 20.0 - _band() * span
	var good := absf(_height - _band()) < _width()
	pen.box(Rect2(sky.position.x + 6, y - _width() * span, sky.size.x - 12, _width() * span * 2.0), Color(Pen.GOLD, 0.4 if good else 0.2), 10.0, Pen.GOLD)
	for i in 12:
		var spot := Vector2(fposmod(i * 71.0 - _time * 30.0, sky.size.x - 20.0) + 10.0, fposmod(i * 43.0, sky.size.y - 20.0) + 10.0)
		pen.disc(sky.position + spot, 1.8, Color(1, 1, 1, 0.5))
	var at := Vector2(here.x / 2.0, sky.end.y - 20.0 - _height * span)
	if _holding:
		pen.disc(at, 28.0, Color(Pen.GOLD, 0.3))
	pen.shape(at, [Vector2(-15, -17), Vector2(15, -17), Vector2(11, 14), Vector2(-11, 14)], tint)
	pen.box(Rect2(at + Vector2(-7, 12), Vector2(14, 5)), Pen.GOLD, 2.0)
	draw_clock(LONG - _time, LONG)
