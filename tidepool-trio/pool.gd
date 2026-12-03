extends Control
## The pool. Swipe a shell toward a neighbour to swap; a swap that lines up
## nothing swaps back. Keys: arrows move a cursor, WASD swaps from it.

const FALL := 0.16      # seconds each step of clearing and falling is shown

var points := 0
var moves_left := 0
var _across := 7
var _down := 7
var _cells: Array[int] = []        # kind of shell, or -1 for empty
var _going: Array[int] = []        # cells about to clear, drawn shrinking
var _wait := 0.0
var _chain := 0
var _from := Vector2i(-1, -1)
var _cursor := Vector2i.ZERO
var _over := false
var _over_at := 0
var _note := ""
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_begin()


func _kinds() -> int:
	return (Variations.rule("shells") as Array).size()


func _begin() -> void:
	var grid: Array = Variations.rule("pool.size")
	_across = int(grid[0])
	_down = int(grid[1])
	var seed_rule := int(Variations.rule("seed", 0))
	if seed_rule == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_rule
	_cells.resize(_across * _down)
	# Fill without any line of three already made.
	for i in _cells.size():
		var x := i % _across
		var kind := _rng.randi() % _kinds()
		while (x >= 2 and _cells[i - 1] == kind and _cells[i - 2] == kind) or (i >= _across * 2 and _cells[i - _across] == kind and _cells[i - _across * 2] == kind):
			kind = (kind + 1) % _kinds()
		_cells[i] = kind
	points = 0
	moves_left = int(Variations.rule("moves", 20))
	_going.clear()
	_wait = 0.0
	_over = false
	_note = "Reach %d in %d moves" % [int(Variations.rule("goal", 1500)), moves_left]
	queue_redraw()


func _cell() -> float:
	return minf(size.x * 0.9 / _across, size.y * 0.8 / _down)


func _origin() -> Vector2:
	return Vector2((size.x - _cell() * _across) / 2.0, size.y * 0.15)


func _square(point: Vector2) -> Vector2i:
	var at := Vector2i(((point - _origin()) / _cell()).floor())
	return at if at.x >= 0 and at.y >= 0 and at.x < _across and at.y < _down else Vector2i(-1, -1)


## Every cell that is part of a line of three or more.
func _lines() -> Array[int]:
	var found := {}
	for y in _down:
		for x in _across:
			var kind := _cells[y * _across + x]
			if kind < 0:
				continue
			for way in [Vector2i.RIGHT, Vector2i.DOWN]:
				var run := 1
				while x + way.x * run < _across and y + way.y * run < _down and _cells[(y + way.y * run) * _across + x + way.x * run] == kind:
					run += 1
				if run >= 3:
					for step in run:
						found[(y + way.y * step) * _across + x + way.x * step] = true
	var cells: Array[int] = []
	cells.assign(found.keys())
	return cells


## True when some swap of two neighbours would line up three.
func _any_swap() -> bool:
	for i in _cells.size():
		for other in [i + 1 if i % _across < _across - 1 else -1, i + _across if i + _across < _cells.size() else -1]:
			if other < 0:
				continue
			var keep := _cells[i]
			_cells[i] = _cells[other]
			_cells[other] = keep
			var lines := not _lines().is_empty()
			_cells[other] = _cells[i]
			_cells[i] = keep
			if lines:
				return true
	return false


func _swap(a: Vector2i, b: Vector2i) -> void:
	if _wait > 0.0 or _over or b.x < 0 or b.y < 0 or b.x >= _across or b.y >= _down:
		return
	var one := a.y * _across + a.x
	var two := b.y * _across + b.x
	var keep := _cells[one]
	_cells[one] = _cells[two]
	_cells[two] = keep
	_going = _lines()
	if _going.is_empty():
		_cells[two] = _cells[one]
		_cells[one] = keep
		_note = "That swap lines up nothing"
	else:
		moves_left -= 1
		_chain = 1
		_wait = FALL
		_note = ""
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _over:
		var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_from = _square(event.position)
		else:
			_from = Vector2i(-1, -1)
	elif event is InputEventScreenDrag and _from.x >= 0:
		var pull: Vector2 = event.position - (_origin() + (Vector2(_from) + Vector2(0.5, 0.5)) * _cell())
		if pull.length() > _cell() * 0.5:
			var way := Vector2i(signi(int(pull.x)), 0) if absf(pull.x) > absf(pull.y) else Vector2i(0, signi(int(pull.y)))
			_swap(_from, _from + way)
			_from = Vector2i(-1, -1)
	elif event is InputEventKey and event.pressed:
		var arrows := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
		var letters := {KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN}
		if arrows.has(event.keycode):
			_cursor = (_cursor + arrows[event.keycode]).clamp(Vector2i.ZERO, Vector2i(_across - 1, _down - 1))
			queue_redraw()
		elif letters.has(event.keycode):
			_swap(_cursor, _cursor + letters[event.keycode])


## One step at a time, so the eye can follow: clear, fall and refill, look
## for new lines, and so on until the pool is still.
func _process(delta: float) -> void:
	if _wait <= 0.0:
		return
	_wait -= delta
	queue_redraw()
	if _wait > 0.0:
		return
	if not _going.is_empty():
		# Before the points are added, games built on this one may change them:
		# `match.found` carries the points, and whatever it says after the
		# event is what counts.
		var shells: Array = Variations.rule("shells")
		var kinds := {}
		for cell in _going:
			var colour := str(shells[_cells[cell] % shells.size()])
			kinds[colour] = int(kinds.get(colour, 0)) + 1
		var found := {"count": _going.size(), "chain": _chain, "kinds": kinds, "points": _going.size() * 10 * _chain, "note": ""}
		Variations.emit_event("match.found", found)
		var gained := maxi(0, int(found.points))
		points += gained
		Variations.emit_event("shells.cleared", {"count": _going.size(), "chain": _chain, "points": gained})
		if str(found.note) != "":
			_note = str(found.note)
		elif _chain > 1:
			_note = "Chain of %d" % _chain
		for cell in _going:
			_cells[cell] = -1
		_going.clear()
		for x in _across:
			var write := _down - 1
			for y in range(_down - 1, -1, -1):
				if _cells[y * _across + x] >= 0:
					var kind := _cells[y * _across + x]
					_cells[y * _across + x] = -1
					_cells[write * _across + x] = kind
					write -= 1
			for y in range(write, -1, -1):
				_cells[y * _across + x] = _rng.randi() % _kinds()
		_wait = FALL
		return
	_going = _lines()
	if not _going.is_empty():
		_chain += 1
		_wait = FALL
	elif moves_left > 0 and not _any_swap():
		_note = "No swaps left. The tide turns the pool over"
		var keep_points := points
		var keep_moves := moves_left
		_begin()
		points = keep_points
		moves_left = keep_moves
		_note = "No swaps were left, so the tide brought a new pool"
	elif moves_left <= 0:
		_over = true
		_over_at = Time.get_ticks_msec()
		var reached := points >= int(Variations.rule("goal", 1500))
		_note = ("%d points. Goal reached. Touch to play again" if reached else "%d points. Short of the goal. Touch to try again") % points
		Variations.emit_event("game.ended", {"points": points, "reached": reached})


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var cell := _cell()
	var origin := _origin()
	var shells: Array = Variations.rule("shells")
	draw_rect(Rect2(origin, Vector2(cell * _across, cell * _down)).grow(cell * 0.1), _tint.pool)
	for i in _cells.size():
		if _cells[i] < 0:
			continue
		var middle := origin + (Vector2(i % _across, i / _across) + Vector2(0.5, 0.5)) * cell
		var reach := cell * 0.4 * (clampf(_wait / FALL, 0.0, 1.0) if i in _going else 1.0)
		var colour := Color(str(shells[_cells[i] % shells.size()]))
		# Each kind has its own outline as well as its own colour.
		var sides := 3 + _cells[i] % 7
		if _cells[i] % 7 == 4:
			draw_circle(middle, reach, colour)
		elif _cells[i] % 7 == 5:
			# A sixth kind is a ring, a seventh a star.
			draw_circle(middle, reach, colour)
			draw_circle(middle, reach * 0.45, _tint.pool)
		elif _cells[i] % 7 == 6:
			var points_of := PackedVector2Array()
			for corner in 10:
				points_of.append(middle + Vector2.from_angle(TAU * corner / 10.0 - PI / 2.0) * reach * (1.15 if corner % 2 == 0 else 0.5))
			draw_colored_polygon(points_of, colour)
		else:
			var corners := PackedVector2Array()
			for corner in sides:
				corners.append(middle + Vector2.from_angle(TAU * corner / sides - PI / 2.0) * reach * 1.1)
			draw_colored_polygon(corners, colour)
	var mark := Rect2(origin + Vector2(_cursor) * cell, Vector2(cell, cell))
	draw_rect(mark, Color(ink, 0.35), false, 2.0)
	var top := "Points %d of %d     Moves %d" % [points, int(Variations.rule("goal", 1500)), moves_left]
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.07), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.115), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink.darkened(0.15))
