extends Control
## The rack on screen: the counters behind its front, the marker over the
## column you point at, and what a finger or a key means. It says what was
## asked for and never plays a counter itself.

signal picked(column: int)
signal refused(column: int)

const FALL := 26.0                   # squares a second, a second

var grid: RefCounted
var live := false                    # whether a column can be picked now
var side := 1                        # whose counter the marker shows
var marks: Array = []                # columns to point out, such as a hint
var _tint := {}
var _cell := 90.0
var _from := Vector2.ZERO            # the top left of the squares
var _hover := -1
var _finger := -1
var _falling := {}                   # square -> [height above its place, speed]
var _last := Vector2i(-1, -1)
var _clock := 0.0
var _back: Control
var _front: Control
var _top: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours", {})
	var usual := {"back": "17141f", "rack": "4a3c96", "hole": "17141f", "you": "f6b93b", "bot": "e3386b", "ink": "f0ecfa"}
	for key in usual:
		_tint[key] = Color.from_string(str(colours.get(key, usual[key])), Color(usual[key]))
	for layer in [["_back", _draw_back], ["_front", _draw_front], ["_top", _draw_top]]:
		var sheet := Control.new()
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.draw.connect(layer[1])
		add_child(sheet)
		set(layer[0], sheet)


func tint(key: String) -> Color:
	return _tint[key]


func show_grid(shown: RefCounted) -> void:
	grid = shown
	_falling.clear()
	marks = []
	_last = Vector2i(-1, -1)
	if not grid.moves.is_empty():
		var column: int = grid.moves[-1]
		_last = Vector2i(column, grid.landing(column) + 1)
	_hover = -1
	_finger = -1
	_refresh()


## Fits the rack, its marker above and its numbers below into a space.
func fit(space: Rect2) -> void:
	if grid == null:
		return
	_cell = minf(space.size.x / (grid.across + 0.3), space.size.y / (grid.down + 1.75))
	var wide: float = _cell * grid.across
	_from = Vector2(space.position.x + (space.size.x - wide) / 2.0, space.position.y + (space.size.y - _cell * (grid.down + 1.75)) / 2.0 + _cell * 1.05)
	_refresh()


func _refresh() -> void:
	for sheet in [_back, _front, _top]:
		if sheet != null:
			sheet.queue_redraw()


## Shows the counter that has just been dropped into the grid falling.
func fall(column: int, row: int) -> void:
	_falling[Vector2i(column, row)] = [float(row) + 1.0, 0.0]
	_last = Vector2i(column, row)
	marks = []
	_refresh()


func settled() -> bool:
	return _falling.is_empty()


func on_screen(column: int, row := -1) -> Vector2:
	return _from + (Vector2(column, row) + Vector2(0.5, 0.5)) * _cell


## The column under a point, or -1 anywhere off the rack. The strip the
## marker hangs in counts, and so do the numbers underneath.
func column_at(point: Vector2) -> int:
	if grid == null:
		return -1
	var to := (point - _from) / _cell
	if to.x < 0.0 or to.x >= grid.across or to.y < -1.0 or to.y >= grid.down + 0.7:
		return -1
	return int(to.x)


func _unhandled_input(event: InputEvent) -> void:
	if grid == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger == -1 and live and column_at(event.position) >= 0:
				_finger = event.index
				_point(column_at(event.position))
		elif event.index == _finger:
			_finger = -1
			var column := column_at(event.position)
			if live and column >= 0 and not event.canceled:
				_pick(column)
			if DisplayServer.is_touchscreen_available():
				_point(-1)
	elif event is InputEventScreenDrag:
		if event.index == _finger:
			_point(column_at(event.position))
	elif event is InputEventMouseMotion:
		if _finger == -1 and not DisplayServer.is_touchscreen_available():
			_point(column_at(event.position))
	elif live:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode < KEY_1 + mini(9, grid.across):
			_pick(event.keycode - KEY_1)
		elif event.is_action_pressed("ui_left", true):
			_point(wrapi((_hover if _hover >= 0 else grid.across / 2 + 1) - 1, 0, grid.across))
		elif event.is_action_pressed("ui_right", true):
			_point(wrapi((_hover if _hover >= 0 else (grid.across - 1) / 2 - 1) + 1, 0, grid.across))
		elif _hover >= 0 and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_down")):
			_pick(_hover)


func _point(column: int) -> void:
	if column != _hover:
		_hover = column
		_top.queue_redraw()


func _pick(column: int) -> void:
	if grid.landing(column) < 0:
		refused.emit(column)
	else:
		picked.emit(column)


func _process(delta: float) -> void:
	_clock += delta
	if not _falling.is_empty():
		for square in _falling.keys():
			var fall_: Array = _falling[square]
			fall_[1] += FALL * delta
			fall_[0] -= fall_[1] * delta * 2.0
			if fall_[0] <= 0.0:
				if fall_[1] > 3.0:
					fall_[0] = 0.0
					fall_[1] = -fall_[1] * 0.22
				else:
					_falling.erase(square)
		_back.queue_redraw()
	if grid != null and (not grid.won_by.is_empty() or not marks.is_empty() or (live and _hover >= 0)):
		_top.queue_redraw()


# --- Drawing ----------------------------------------------------------------

## A counter. Each side has its own shape in the middle as well as its
## colour: a ring for you, a cross for the other side.
static func counter(on: CanvasItem, middle: Vector2, size: float, whose: int, colour: Color) -> void:
	on.draw_circle(middle, size, colour.darkened(0.28))
	on.draw_circle(middle - Vector2(0, size * 0.05), size * 0.9, colour)
	var mark := colour.darkened(0.5)
	if whose == 1:
		on.draw_arc(middle - Vector2(0, size * 0.05), size * 0.5, 0.0, TAU, 32, mark, size * 0.17, true)
	else:
		for way in [Vector2(1, 1), Vector2(1, -1)]:
			on.draw_line(middle - Vector2(0, size * 0.05) - way * size * 0.36, middle - Vector2(0, size * 0.05) + way * size * 0.36, mark, size * 0.19, true)
	on.draw_arc(middle - Vector2(0, size * 0.05), size * 0.78, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.45), size * 0.08, true)


func _colour_of(whose: int) -> Color:
	return _tint.you if whose == 1 else _tint.bot


func _draw_back() -> void:
	if grid == null:
		return
	_back.draw_rect(Rect2(Vector2.ZERO, _back.size), _tint.back)
	_back.draw_rect(Rect2(_from, Vector2(grid.across, grid.down) * _cell), _tint.hole)
	for row in grid.down:
		for column in grid.across:
			var cell: int = grid.at(column, row)
			var middle := on_screen(column, row)
			if cell == 3:
				_back.draw_circle(middle, _cell * 0.44, Color("6f6a80"))
				_back.draw_circle(middle - Vector2(_cell, _cell) * 0.05, _cell * 0.34, Color("8a849d"))
			elif cell != 0:
				var up: float = _falling.get(Vector2i(column, row), [0.0])[0]
				counter(_back, middle - Vector2(0, up * _cell), _cell * 0.44, cell, _colour_of(cell))


func _draw_front() -> void:
	if grid == null:
		return
	var rack: Color = _tint.rack
	var wide: float = _cell * grid.across
	var tall: float = _cell * grid.down
	var edge := _cell * 0.13
	# The frame and its feet.
	for piece in [Rect2(-edge, 0, edge, tall + edge), Rect2(wide, 0, edge, tall + edge), Rect2(0, tall, wide, edge)]:
		_front.draw_rect(Rect2(_from + piece.position, piece.size), rack.darkened(0.2))
	for foot in [-edge * 1.6, wide - edge * 1.4]:
		_front.draw_rect(Rect2(_from + Vector2(foot, tall + edge), Vector2(edge * 3.0, edge * 0.9)), rack.darkened(0.35))
	# Each square is a plate with a round hole: four corners cut to an arc.
	var hole := _cell * 0.4
	for corner in 4:
		var turned := corner * PI / 2.0
		var shape := PackedVector2Array([Vector2(1, 0).rotated(turned) * _cell / 2.0, (Vector2(1, 0) + Vector2(0, 1)).rotated(turned) * _cell / 2.0, Vector2(0, 1).rotated(turned) * _cell / 2.0])
		for i in 9:
			shape.append(Vector2.from_angle(turned + PI / 2.0 - i * PI / 16.0) * hole)
		for row in grid.down:
			for column in grid.across:
				var middle := on_screen(column, row)
				var moved := shape.duplicate()
				for i in moved.size():
					moved[i] += middle
				_front.draw_colored_polygon(moved, rack)
	for row in grid.down:
		for column in grid.across:
			var middle := on_screen(column, row)
			_front.draw_arc(middle, hole, 0.0, TAU, 40, rack.darkened(0.35), _cell * 0.045, true)
			_front.draw_arc(middle, hole + _cell * 0.03, PI * 0.15, PI * 0.85, 16, rack.lightened(0.25), _cell * 0.02, true)
	var font := ThemeDB.fallback_font
	var size_ := roundi(_cell * 0.34)
	for column in grid.across:
		var ink: Color = _tint.ink
		if grid.landing(column) < 0:
			ink.a = 0.35
		_front.draw_string(font, Vector2(_from.x + column * _cell, _from.y + tall + edge + _cell * 0.4), str(column + 1), HORIZONTAL_ALIGNMENT_CENTER, _cell, size_, ink)


func _draw_top() -> void:
	if grid == null:
		return
	var ink: Color = _tint.ink
	var beat := 0.5 + 0.5 * sin(_clock * 5.0)
	if _last.x >= 0 and grid.won_by.is_empty() and settled():
		_top.draw_arc(on_screen(_last.x, _last.y), _cell * 0.42, 0.0, TAU, 40, Color(ink, 0.75), _cell * 0.035, true)
	if not grid.won_by.is_empty() and settled():
		var line: Array = grid.won_by
		_top.draw_line(on_screen(line[0].x, line[0].y), on_screen(line[-1].x, line[-1].y), Color(ink, 0.55 + 0.35 * beat), _cell * 0.09, true)
		for square in line:
			_top.draw_arc(on_screen(square.x, square.y), _cell * 0.43, 0.0, TAU, 40, ink, _cell * (0.05 + 0.03 * beat), true)
	for column in marks:
		_top.draw_rect(Rect2(_from + Vector2(column * _cell, 0), Vector2(_cell, _cell * grid.down)), Color(ink, 0.12 + 0.12 * beat))
		_arrow(on_screen(column) + Vector2(0, _cell * 0.1), ink)
	if live and _hover >= 0 and _hover < grid.across:
		var row: int = grid.landing(_hover)
		if row < 0:
			_top.draw_string(ThemeDB.fallback_font, on_screen(_hover) + Vector2(-_cell, _cell * 0.1), "Full", HORIZONTAL_ALIGNMENT_CENTER, _cell * 2.0, roundi(_cell * 0.3), ink)
		else:
			counter(_top, on_screen(_hover) - Vector2(0, _cell * 0.04 * beat), _cell * 0.4, side, _colour_of(side))
			_top.draw_arc(on_screen(_hover, row), _cell * 0.34, 0.0, TAU, 32, Color(_colour_of(side), 0.7), _cell * 0.05, true)


func _arrow(middle: Vector2, colour: Color) -> void:
	_top.draw_colored_polygon(PackedVector2Array([middle + Vector2(-0.22, -0.2) * _cell, middle + Vector2(0.22, -0.2) * _cell, middle + Vector2(0, 0.15) * _cell]), colour)
