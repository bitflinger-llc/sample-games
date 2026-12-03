extends Control
## One picture at a time. A square is clear, stitched or crossed. The puzzle
## is solved when every row and column reads the same as its clue, so any
## answer the clues allow counts. Keys: arrows move, space stitches, X crosses.

enum {CLEAR, STITCHED, CROSSED}

var _picture := 0
var _across := 5
var _down := 5
var _cells: Array[int] = []
var _row_clues: Array = []
var _column_clues: Array = []
var _crossing := false
var _cursor := Vector2i.ZERO
var _solved := false
var _solved_at := 0
var _clock := 0.0
var _note := ""
var _pictures: Array = []     # the pictures that passed the check
var _problems: Array = []     # what was wrong with the others
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_check_pictures()
	_begin()


## A game built on this one adds pictures as text, and text is easy to get
## wrong. Each picture is checked before it is played. One with a mistake is
## left out, and the game says which and why: on screen, in the check's
## output and as a `picture.refused` event.
func _check_pictures() -> void:
	var all: Array = Variations.rule("pictures")
	for index in all.size():
		var problem := _problem(all[index])
		if problem == "":
			_pictures.append(all[index])
			continue
		var line := "Picture %d left out: %s" % [index + 1, problem]
		_problems.append(line)
		push_warning("Stitchgrid: " + line)
		Variations.emit_event("picture.refused", {"picture": index, "problem": problem})
	if _pictures.is_empty():
		_pictures.append(["#.#", ".#.", "#.#"])


## What is wrong with one picture, or "" when nothing is.
func _problem(picture: Variant) -> String:
	if not picture is Array:
		return "it should be a list of rows, like [\"#.#\", \".#.\"]"
	var rows: Array = picture
	if rows.size() < 2 or rows.size() > 15:
		return "it has %d rows, and a picture needs 2 to 15" % rows.size()
	var wide := str(rows[0]).length()
	if wide < 2 or wide > 15:
		return "row 1 is %d squares wide, and a picture needs 2 to 15" % wide
	var stitched := 0
	for y in rows.size():
		var row := str(rows[y])
		if row.length() != wide:
			return "row %d is %d squares wide, but row 1 is %d" % [y + 1, row.length(), wide]
		for x in row.length():
			if row[x] == "#":
				stitched += 1
			elif row[x] != ".":
				return "row %d has \"%s\" in it. Use # for a stitch and . for a gap" % [y + 1, row[x]]
	if stitched == 0:
		return "it has no stitches in it"
	return ""


## The lengths of the runs of stitched squares along one line.
func _runs(line: Array) -> Array:
	var runs := []
	var run := 0
	for filled in line:
		if filled:
			run += 1
		elif run > 0:
			runs.append(run)
			run = 0
	if run > 0:
		runs.append(run)
	return runs


func _line(index: int, column: bool, from_picture: bool) -> Array:
	var pictures: Array = _pictures
	var rows: Array = pictures[_picture % pictures.size()]
	var line := []
	for step in (_down if column else _across):
		var x := index if column else step
		var y := step if column else index
		line.append(str(rows[y])[x] == "#" if from_picture else _cells[y * _across + x] == STITCHED)
	return line


func _begin() -> void:
	var pictures: Array = _pictures
	var rows: Array = pictures[_picture % pictures.size()]
	_down = rows.size()
	_across = str(rows[0]).length()
	_cells.resize(_across * _down)
	_cells.fill(CLEAR)
	_row_clues.clear()
	_column_clues.clear()
	for y in _down:
		_row_clues.append(_runs(_line(y, false, true)))
	for x in _across:
		_column_clues.append(_runs(_line(x, true, true)))
	_solved = false
	_clock = 0.0
	_cursor = Vector2i.ZERO
	_note = "Picture %d of %d. A clue of 2 1 means a run of two, a gap, then one" % [_picture % pictures.size() + 1, pictures.size()]
	queue_redraw()


func _cell() -> float:
	return minf(size.x * 0.5 / _across, size.y * 0.56 / _down)


func _origin() -> Vector2:
	return Vector2((size.x - _cell() * _across) / 2.0 + size.x * 0.05, size.y * 0.36)


func _mode_rect() -> Rect2:
	return Rect2(size.x * 0.04, size.y * 0.8, size.x * 0.17, size.y * 0.13)


func _mark(square: Vector2i, crossing: bool) -> void:
	var index := square.y * _across + square.x
	var want := CROSSED if crossing else STITCHED
	_cells[index] = CLEAR if _cells[index] == want else want
	Variations.emit_event("square.changed", {"square": square, "state": _cells[index]})
	var right := true
	for y in _down:
		right = right and _runs(_line(y, false, false)) == _row_clues[y]
	for x in _across:
		right = right and _runs(_line(x, true, false)) == _column_clues[x]
	if right:
		_solved = true
		_solved_at = Time.get_ticks_msec()
		var pictures: Array = _pictures
		_note = "Solved in %d seconds. Touch for %s" % [int(_clock), "the next picture" if _picture + 1 < pictures.size() else "the first picture again"]
		Variations.emit_event("picture.solved", {"picture": _picture, "seconds": _clock})
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _solved:
		if pressed and Time.get_ticks_msec() - _solved_at > 1200:
			_picture = (_picture + 1) % _pictures.size()
			_begin()
		return
	if event is InputEventScreenTouch and event.pressed:
		if _mode_rect().has_point(event.position):
			_crossing = not _crossing
			queue_redraw()
			return
		var square := Vector2i(((event.position - _origin()) / _cell()).floor())
		if square.x >= 0 and square.y >= 0 and square.x < _across and square.y < _down:
			_cursor = square
			_mark(square, _crossing)
	elif event is InputEventKey and event.pressed:
		var arrows := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
		if arrows.has(event.keycode):
			_cursor = (_cursor + arrows[event.keycode]).clamp(Vector2i.ZERO, Vector2i(_across - 1, _down - 1))
			queue_redraw()
		elif event.keycode == KEY_SPACE and not event.echo:
			_mark(_cursor, false)
		elif event.keycode == KEY_X and not event.echo:
			_mark(_cursor, true)


func _process(delta: float) -> void:
	if not _solved:
		_clock += delta


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var cell := _cell()
	var origin := _origin()
	var text_size := int(clampf(cell * 0.42, 12.0, 26.0))
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.07), "Stitchgrid", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.115), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink.lightened(0.2))
	for i in _problems.size():
		draw_string(font, Vector2(size.x * 0.04, size.y * 0.155 + i * 22), _problems[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("e3386b"))
	for y in _down:
		var done: bool = _runs(_line(y, false, false)) == _row_clues[y]
		var clue := " ".join(_row_clues[y].map(func(run: int) -> String: return str(run))) if not _row_clues[y].is_empty() else "0"
		draw_string(font, Vector2(origin.x - size.x * 0.3 - cell * 0.25, origin.y + (y + 0.66) * cell), clue, HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.3, text_size, _tint.done if done else ink)
	for x in _across:
		var done: bool = _runs(_line(x, true, false)) == _column_clues[x]
		var clue: Array = _column_clues[x] if not _column_clues[x].is_empty() else [0]
		for i in clue.size():
			var at := Vector2(origin.x + x * cell, origin.y - cell * 0.25 - (clue.size() - 1 - i) * text_size * 1.15)
			draw_string(font, at, str(clue[i]), HORIZONTAL_ALIGNMENT_CENTER, cell, text_size, _tint.done if done else ink)
	for i in _cells.size():
		var rect := Rect2(origin + Vector2(i % _across, i / _across) * cell, Vector2(cell, cell)).grow(-1.5)
		draw_rect(rect, (_tint.done if _solved else _tint.stitch) if _cells[i] == STITCHED else _tint.cloth)
		if _cells[i] == CROSSED:
			var inner := rect.grow(-cell * 0.25)
			draw_line(inner.position, inner.end, _tint.cross, 3.0)
			draw_line(Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.end.y), _tint.cross, 3.0)
	# A heavier line every five squares, to count by.
	for x in range(0, _across + 1, 5):
		draw_line(origin + Vector2(x * cell, 0), origin + Vector2(x * cell, _down * cell), ink, 2.0)
	for y in range(0, _down + 1, 5):
		draw_line(origin + Vector2(0, y * cell), origin + Vector2(_across * cell, y * cell), ink, 2.0)
	if not _solved:
		draw_rect(Rect2(origin + Vector2(_cursor) * cell, Vector2(cell, cell)), _tint.done, false, 3.0)
	var mode := _mode_rect()
	draw_rect(mode, ink)
	draw_string(font, Vector2(mode.position.x, mode.position.y + mode.size.y * 0.42), "Cross" if _crossing else "Stitch", HORIZONTAL_ALIGNMENT_CENTER, mode.size.x, 26, _tint.back)
	draw_string(font, Vector2(mode.position.x, mode.position.y + mode.size.y * 0.78), "tap to switch", HORIZONTAL_ALIGNMENT_CENTER, mode.size.x, 14, _tint.cross)
