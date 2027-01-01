extends "res://layers/crown-round/party_game.gd"
## One gem in the grid is different. Find it, and the next grid is harder.

var _long := 20.0
var _left := 20.0
var _found := 0
var _odd := 0
var _common := 0
var _other := 1
var _side := 3
var _stuck := 0.0


func _init() -> void:
	title = "Odd Gem Out"
	how = "One gem is a different shape. Tap it to get the next grid. A wrong tap costs you a second"
	skill = "Sharp eyes"


func begin() -> void:
	_long = 32.0 if relaxed else 20.0
	_left = _long
	_deal()


func shown(score: float) -> String:
	return "%d found" % int(score)


func _deal() -> void:
	_side = clampi(2 + (_found + level) / 2, 3, 6)
	_odd = luck.randi() % (_side * _side)
	_common = luck.randi() % 6
	_other = (_common + 1 + luck.randi() % 5) % 6


func _process(delta: float) -> void:
	_stuck = maxf(0.0, _stuck - delta)
	if not _ended:
		_left -= delta
		if _left <= 0.0:
			finish(float(_found))
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var which := picked(event)
	if which < 0 or _ended or _stuck > 0.0:
		return
	if which == _odd:
		_found += 1
		_deal()
	else:
		_stuck = 1.0


func _draw() -> void:
	start_drawing()
	var here := room()
	pen.words("Wrong one! Wait" if _stuck > 0.0 else "Found: %d" % _found, Rect2(0, 0, here.x, 30), 20)
	_targets = grid(Rect2(14, 34, here.x - 28, here.y - 70), _side, _side, 6.0, 92.0)
	for i in _targets.size():
		pen.box(_targets[i], Pen.CARD, 9.0, Pen.CARD_EDGE, 1.0)
		# All one colour, so only the shape gives it away.
		var which := _other if i == _odd else _common
		_plain(_targets[i].get_center(), _targets[i].size.x * 0.33, which)
	if _stuck > 0.0:
		pen.box(Rect2(14, 34, here.x - 28, here.y - 70), Color(0.1, 0.05, 0.2, 0.55), 12.0)
	elif not _ended:
		draw_cursor()
	draw_clock(_left, _long)


func _plain(at: Vector2, r: float, which: int) -> void:
	match which:
		0: pen.ring(at, r, 4, tint)
		1: pen.disc(at, r * 0.9, tint)
		2: pen.star(at, r * 1.1, tint)
		3: pen.ring(at, r, 4, tint, 1.0, PI / 4.0)
		4: pen.ring(at, r, 3, tint)
		5: pen.ring(at, r, 6, tint)
