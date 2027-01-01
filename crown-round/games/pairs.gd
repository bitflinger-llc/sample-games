extends "res://layers/crown-round/party_game.gd"
## Look at the cards, then find the pairs. Every miss costs a point.

var _faces: Array[int] = []
var _up := {}
var _done := {}
var _peek := 3.0
var _hide := 0.0
var _long := 45.0
var _left := 45.0
var _misses := 0
var _across := 4


func _init() -> void:
	title = "Pair Up"
	how = "You see all the cards for a moment. Then turn two at a time to find the pairs. A miss costs 1 point, a pair is worth 5"
	skill = "Memory"


func begin() -> void:
	var pairs := 4 if relaxed else (6 if level >= 3 else 5)
	for i in pairs:
		_faces.append_array([i, i])
	for i in range(_faces.size() - 1, 0, -1):
		var j := luck.randi() % (i + 1)
		var held := _faces[i]
		_faces[i] = _faces[j]
		_faces[j] = held
	_across = 4 if pairs != 5 else 5
	_peek = 4.0 if relaxed else 2.6
	_long = 60.0 if relaxed else 40.0
	_left = _long


func shown(score: float) -> String:
	return "%d points" % int(score)


func _points() -> float:
	return float(maxi(0, _done.size() / 2 * 5 - _misses))


func _process(delta: float) -> void:
	if _peek > 0.0:
		_peek -= delta
	elif not _ended:
		_left -= delta
		if _hide > 0.0:
			_hide -= delta
			if _hide <= 0.0:
				_up.clear()
		if _left <= 0.0:
			finish(_points())
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var which := picked(event)
	if which < 0 or _ended or _peek > 0.0 or _done.has(which):
		return
	if _hide > 0.0:
		_hide = 0.0
		_up.clear()
	if _up.has(which):
		return
	_up[which] = true
	if _up.size() < 2:
		return
	var two := _up.keys()
	if _faces[two[0]] == _faces[two[1]]:
		_done[two[0]] = true
		_done[two[1]] = true
		_up.clear()
		if _done.size() == _faces.size():
			finish(_points())
	else:
		_misses += 1
		_hide = 0.8


func _draw() -> void:
	start_drawing()
	var here := room()
	pen.words("Remember them" if _peek > 0.0 else "%d points" % int(_points()), Rect2(0, 0, here.x, 30), 20)
	var area := Rect2(12, 34, here.x - 24, here.y - 72)
	var across := _across
	var down := ceili(float(_faces.size()) / across)
	if area.size.y > area.size.x and across > down:
		var held := across
		across = down
		down = held
	_targets = grid(area, across, down, 8.0, 104.0)
	_targets.resize(_faces.size())
	for i in _faces.size():
		var open: bool = _peek > 0.0 or _up.has(i) or _done.has(i) or _ended
		pen.box(_targets[i], Pen.CARD if open else tint.darkened(0.35), 10.0, Pen.EMERALD if _done.has(i) else (Pen.PEARL if _up.has(i) else Pen.CARD_EDGE))
		if open:
			pen.gem(_targets[i].get_center(), _targets[i].size.x * 0.32, _faces[i], 0.55 if _done.has(i) else 1.0)
		else:
			pen.crown(_targets[i].get_center(), _targets[i].size.x * 0.2, Color(1, 1, 1, 0.3))
	if _peek <= 0.0 and not _ended:
		draw_cursor()
	draw_clock(_left, _long)
