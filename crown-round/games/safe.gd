extends "res://layers/crown-round/party_game.gd"
## Work out the three gems that open the box. Every guess says how many are
## right, and how many belong somewhere else.

const TRIES := 6

var _secret: Array[int] = []
var _kinds := 4
var _guess: Array[int] = []
var _rows: Array = []      # [guess, right place, wrong place]
var _best := 0
var _open := false


func _init() -> void:
	title = "Jewel Box"
	how = "Find the three gems that open the box, in order. A green dot is right. A gold dot belongs in another place"
	skill = "Deduction"


func begin() -> void:
	_kinds = 5 if level >= 3 and not relaxed else 4
	var bag: Array[int] = []
	for i in _kinds:
		bag.append(i)
	for i in 3:
		_secret.append(bag.pop_at(luck.randi() % bag.size()))


func shown(score: float) -> String:
	if score >= 10.0:
		return "opened in %d" % (TRIES + 10 - int(score))
	return "%d of 3 right" % int(score)


func _unhandled_input(event: InputEvent) -> void:
	var which := picked(event)
	if which < 0 or _ended or which in _guess:
		return
	_guess.append(which)
	if _guess.size() < 3:
		return
	var placed := 0
	var stray := 0
	for i in 3:
		if _guess[i] == _secret[i]:
			placed += 1
		elif _guess[i] in _secret:
			stray += 1
	_rows.append([_guess.duplicate(), placed, stray])
	_guess.clear()
	_best = maxi(_best, placed)
	if placed == 3:
		_open = true
		finish(float(10 + TRIES - _rows.size()))
	elif _rows.size() == TRIES:
		finish(float(_best))


func _draw() -> void:
	start_drawing()
	var here := room()
	pen.words("It opens!" if _open else ("It was this" if _ended else "No gem comes twice"), Rect2(0, 0, here.x, 26), 17)
	var tall := minf(44.0, (here.y - 108.0) / TRIES)
	var across := 230.0
	var left := (here.x - across) / 2.0
	for row in TRIES:
		var y := 28.0 + row * tall
		pen.box(Rect2(left, y, across, tall - 4.0), Pen.CARD, 8.0, tint if row == _rows.size() and not _ended else Pen.CARD_EDGE)
		var gems: Array = _rows[row][0] if row < _rows.size() else (_guess if row == _rows.size() else [])
		for i in 3:
			var at := Vector2(left + 32 + i * 42, y + tall / 2.0 - 2.0)
			if i < gems.size():
				pen.gem(at, tall * 0.33, gems[i])
			else:
				pen.disc(at, 3.0, Pen.CARD_EDGE)
		if row < _rows.size():
			for i in 3:
				var mark := Pen.EMERALD if i < _rows[row][1] else (Pen.GOLD if i < _rows[row][1] + _rows[row][2] else Pen.CARD_EDGE)
				var at := Vector2(left + 162 + i * 22, y + tall / 2.0 - 2.0)
				pen.disc(at, 7.0, mark)
				if mark == Pen.EMERALD:
					draw_polyline(PackedVector2Array([at + Vector2(-3.5, 0), at + Vector2(-1, 3), at + Vector2(4, -3)]), Pen.DEEP, 2.0)
				elif mark == Pen.GOLD:
					draw_line(at + Vector2(-3.5, 0), at + Vector2(3.5, 0), Pen.DEEP, 2.0)
	_targets.clear()
	var w := minf(64.0, (here.x - 32.0) / _kinds - 8.0)
	for i in _kinds:
		var spot := Rect2(here.x / 2.0 + (i - _kinds / 2.0) * (w + 8.0) + 4.0, here.y - 72.0, w, 62)
		_targets.append(spot)
		pen.box(spot, Pen.CARD, 12.0, Pen.CARD_EDGE)
		if _ended:
			if i < 3:
				pen.gem(spot.get_center(), 20.0, _secret[i])
		else:
			pen.gem(spot.get_center(), 20.0, i, 0.35 if i in _guess else 1.0)
	if not _ended:
		draw_cursor()
