extends Control
## The rack. 0 is empty, 1 is you, 2 is the bot.

var _across := 7
var _down := 6
var _cells: Array[int] = []
var _your_turn := true
var _think := 0.0
var _line: Array = []          # the winning cells, to ring
var _over := false
var _over_at := 0
var _note := ""
var _wins := [0, 0]
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rng.randomize()
	_begin()


func _begin() -> void:
	var grid: Array = Variations.rule("rack.size")
	_across = int(grid[0])
	_down = int(grid[1])
	_cells.resize(_across * _down)
	_cells.fill(0)
	_line.clear()
	_your_turn = true
	_over = false
	_note = "Your go"


## The row a counter would land on in a column, or -1 when it is full.
func _landing(column: int) -> int:
	for row in range(_down - 1, -1, -1):
		if _cells[row * _across + column] == 0:
			return row
	return -1


## The cells of a line through a square for one side, or nothing.
func _wins_at(column: int, row: int, side: int) -> Array:
	var need := int(Variations.rule("line.length", 4))
	for way in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
		var found: Array = [Vector2i(column, row)]
		for turn in [1, -1]:
			var at: Vector2i = Vector2i(column, row) + way * turn
			while at.x >= 0 and at.y >= 0 and at.x < _across and at.y < _down and _cells[at.y * _across + at.x] == side:
				found.append(at)
				at += way * turn
		if found.size() >= need:
			return found
	return []


func _drop(column: int, side: int) -> void:
	var row := _landing(column)
	if row < 0 or _over:
		return
	_cells[row * _across + column] = side
	Variations.emit_event("counter.dropped", {"by_you": side == 1, "column": column})
	_line = _wins_at(column, row, side)
	if not _line.is_empty():
		_wins[side - 1] += 1
		_end("You line up %d. Touch to play again" % _line.size() if side == 1 else "The bot lines up %d. Touch to play again" % _line.size(), "you" if side == 1 else "bot")
	elif not _cells.has(0):
		_end("The rack is full. A draw. Touch to play again", "draw")
	else:
		_your_turn = side == 2
		_note = "Your go" if _your_turn else "The bot is thinking"
		_think = 0.5


func _end(words: String, result: String) -> void:
	_over = true
	_over_at = Time.get_ticks_msec()
	_note = words
	Variations.emit_event("game.ended", {"result": result})


## Would this side win by playing this column now?
func _would_win(column: int, side: int) -> bool:
	var row := _landing(column)
	if row < 0:
		return false
	_cells[row * _across + column] = side
	var wins := not _wins_at(column, row, side).is_empty()
	_cells[row * _across + column] = 0
	return wins


## The bot's column. A game built on this one can fill the `bot` slot with
## a brain of its own: a function that is handed the board and answers with
## a column. Empty, the slot leaves the bot below.
func _choose() -> int:
	var brain := Variations.slot("bot")
	if brain.is_empty():
		return _bot_move()
	var open := []
	for column in _across:
		if _landing(column) >= 0:
			open.append(column)
	var board := {
		"open": open,
		"across": _across,
		"down": _down,
		"cells": _cells.duplicate(),
		"would_win": _would_win,
	}
	var column := int((brain.build.call() as Callable).call(board))
	# A column that is full or off the rack is never played.
	return column if column in open else _bot_move()


func _bot_move() -> int:
	var open := []
	for column in _across:
		if _landing(column) >= 0:
			open.append(column)
	if _rng.randf() < float(Variations.rule("bot.care", 0.9)):
		for side in [2, 1]:
			for column in open:
				if _would_win(column, side):
					return column
		# Do not play under a square that would hand you the win.
		var safe := open.filter(func(column: int) -> bool:
			var row := _landing(column)
			_cells[row * _across + column] = 2
			var gift := _would_win(column, 1)
			_cells[row * _across + column] = 0
			return not gift)
		if not safe.is_empty():
			open = safe
	# Nearer the middle is better, with a little chance in it.
	open.sort_custom(func(a: int, b: int) -> bool:
		return absf(a - (_across - 1) / 2.0) < absf(b - (_across - 1) / 2.0))
	return open[mini(open.size() - 1, _rng.randi_range(0, 1))]


func _cell() -> float:
	return minf(size.x * 0.8 / _across, size.y * 0.76 / _down)


func _origin() -> Vector2:
	return Vector2((size.x - _cell() * _across) / 2.0, size.y * 0.17)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if not _your_turn:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode < KEY_1 + _across:
		_drop(event.keycode - KEY_1, 1)
	elif event is InputEventScreenTouch and event.pressed:
		var column := int(floor((event.position.x - _origin().x) / _cell()))
		if column >= 0 and column < _across:
			_drop(column, 1)


func _process(delta: float) -> void:
	if not _your_turn and not _over:
		_think -= delta
		if _think <= 0.0:
			_drop(_choose(), 2)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var cell := _cell()
	var origin := _origin()
	draw_rect(Rect2(origin, Vector2(_across, _down) * cell).grow(cell * 0.12), _tint.rack)
	for i in _cells.size():
		var middle := origin + (Vector2(i % _across, i / _across) + Vector2(0.5, 0.5)) * cell
		draw_circle(middle, cell * 0.4, [_tint.hole, _tint.you, _tint.bot][_cells[i]])
	for square in _line:
		draw_arc(origin + (Vector2(square) + Vector2(0.5, 0.5)) * cell, cell * 0.43, 0.0, TAU, 32, ink, 5.0)
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.08), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(0, size.y * 0.08), "You %d   Bot %d" % [_wins[0], _wins[1]], HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.96, 28, ink)
