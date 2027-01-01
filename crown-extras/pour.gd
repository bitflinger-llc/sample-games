extends "res://layers/crown-round/party_game.gd"
## Hold to pour, and let go at the line. Three glasses, each faster to fill.

const GLASSES := 3

var _lines: Array[float] = []
var _full: Array[float] = []
var _level := 0.0
var _pouring := false
var _poured := false
var _rest := 0.0


func _init() -> void:
	title = "Pour"
	how = "Hold to pour, and let go when the glass is full to the line. You get one pour for each of three glasses"
	skill = "Steady hands"


func begin() -> void:
	for i in GLASSES:
		_lines.append(fair.randf_range(0.45, 0.88))


func shown(score: float) -> String:
	return "%d%% right" % roundi(score)


func _speed() -> float:
	return (0.26 + 0.05 * level + 0.1 * _full.size()) * (0.65 if relaxed else 1.0)


func _process(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_level = 0.0
			_poured = false
	elif _pouring:
		# It comes slowly, then faster, so a count alone won't do.
		_level = minf(1.0, _level + _speed() * (0.5 + _level) * delta)
		if _level >= 1.0:
			_stop()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _ended or _rest > 0.0 or _poured:
		return
	if tapped(event):
		_pouring = true
	elif released(event) and _pouring:
		_stop()


func _stop() -> void:
	_pouring = false
	_poured = true
	_full.append(_level)
	_rest = 0.9
	if _full.size() == GLASSES:
		var sum := 0.0
		for i in GLASSES:
			sum += maxf(0.0, 100.0 - absf(_full[i] - _lines[i]) * 260.0)
		finish(sum / GLASSES)


func _draw() -> void:
	start_drawing()
	var here := room()
	var w := minf(110.0, (here.x - 60.0) / GLASSES)
	var tall := minf(here.y - 110.0, 260.0)
	var top := (here.y - tall) / 2.0 + 16.0
	var now := _full.size() - (1 if _poured else 0)
	pen.words("Pouring..." if _pouring else ("Hold to pour" if not _poured else "%d%% right" % roundi(maxf(0.0, 100.0 - absf(_full[-1] - _lines[_full.size() - 1]) * 260.0))), Rect2(0, 0, here.x, 34), 22)
	for i in GLASSES:
		var glass := Rect2(here.x / 2.0 + (i - GLASSES / 2.0) * (w + 10.0) + 5.0, top, w, tall)
		pen.box(glass, Color(1, 1, 1, 0.07), 12.0, tint if i == now else Pen.CARD_EDGE, 3.0)
		var fill := _full[i] if i < _full.size() else (_level if i == now else 0.0)
		var inner := glass.grow(-6.0)
		if fill > 0.02:
			pen.box(Rect2(inner.position.x, inner.end.y - inner.size.y * fill, inner.size.x, inner.size.y * fill), Pen.RUBY, 6.0)
		if i <= now or _ended:
			var y := inner.end.y - inner.size.y * _lines[i]
			draw_line(Vector2(glass.position.x - 5, y), Vector2(glass.end.x + 5, y), Pen.GOLD, 3.0)
		if i == now and _pouring:
			draw_line(Vector2(glass.get_center().x, top - 24.0), Vector2(glass.get_center().x, inner.end.y - inner.size.y * fill), Pen.RUBY, 7.0)
