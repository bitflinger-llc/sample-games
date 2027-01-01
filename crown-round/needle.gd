extends "res://layers/crown-round/party_game.gd"
## Stop the needle as close to the mark as you can, three times. Every seat in
## a round gets the same speeds and the same distance to travel.

const TRIES := 3

var _angle := 0.0
var _mark := 0.0
var _speed := 4.0
var _marks: Array[float] = []
var _speeds: Array[float] = []
var _hits: Array[float] = []
var _rest := 0.0


func _init() -> void:
	title = "Needlepoint"
	how = "Tap to stop the needle on the gold mark. You get three goes, and your average counts"
	skill = "Timing"


func begin() -> void:
	for i in TRIES:
		_marks.append(fair.randf_range(2.6, TAU + 1.2))
		_speeds.append((fair.randf_range(2.9, 3.7) + 0.45 * level + i * 0.3) * (0.65 if relaxed else 1.0))
	_next()


func _next() -> void:
	# Only where it starts is this player's own, so nobody can learn the spot.
	_angle = luck.randf_range(0.0, TAU)
	_mark = _angle + _marks[_hits.size()]
	_speed = _speeds[_hits.size()]


func shown(score: float) -> String:
	return "%d%% close" % roundi(score)


func _process(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_next()
	elif not _ended:
		_angle = fmod(_angle + _speed * delta, TAU)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tapped(event) and _rest <= 0.0 and not _ended:
		_hits.append(100.0 - absf(angle_difference(_angle, _mark)) / PI * 100.0)
		if _hits.size() == TRIES:
			var sum := 0.0
			for hit in _hits:
				sum += hit
			finish(sum / TRIES)
		else:
			_rest = 0.9


func _draw() -> void:
	start_drawing()
	var here := room()
	var r := minf(here.x, here.y - 40.0) * 0.4
	var mid := Vector2(here.x / 2.0, here.y / 2.0 - 16.0)
	pen.disc(mid, r + 14.0, Color("20163d"), Pen.CARD_EDGE, 3.0)
	for i in 24:
		var way := Vector2.from_angle(TAU * i / 24.0)
		draw_line(mid + way * (r - 4.0), mid + way * (r + 6.0), Color(1, 1, 1, 0.3), 1.5)
	pen.star(mid + Vector2.from_angle(_mark) * r, 15.0)
	var way := Vector2.from_angle(_angle)
	draw_line(mid, mid + way * (r - 6.0), tint, 6.0, true)
	pen.shape(mid + way * (r + 4.0), [way.orthogonal() * 9.0 - way * 18.0, way * 0.1, -way.orthogonal() * 9.0 - way * 18.0], tint)
	pen.disc(mid, 11.0, tint, Pen.PEARL)
	for i in TRIES:
		var spot := Rect2(here.x / 2.0 + (i - 1) * 74.0 - 34.0, here.y - 34.0, 68, 28)
		pen.box(spot, Pen.CARD, 8.0, Pen.GOLD if i == _hits.size() else Pen.CARD_EDGE)
		pen.words("%d%%" % roundi(_hits[i]) if i < _hits.size() else str(i + 1), spot, 15)
