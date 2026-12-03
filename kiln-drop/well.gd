extends Control
## The well: the grid, the falling shape, clearing, scoring and the drawing.
## Keys: left and right move, up turns, down steps, space drops. Touch: tap the
## left or right third to move, the middle to turn, swipe down to drop.

const BOARD := Vector2(1280, 720)
const CELL := 40.0

var cols := 10
var rows := 16
var grid: Array = []          # rows of colour indexes, -1 for empty
var shape: Array = []         # [[x, y], ...] around the pivot
var tints: Array = []         # one colour index per cell of the shape
var at := Vector2i.ZERO
var score := 0
var over := false
var _interval := 0.7
var _clock := 0.0
var _press := Vector2.ZERO
var _palette: Array[Color] = []
var _flash := 0.0


func _ready() -> void:
	# Taps are read as plain input, so the control must not swallow them.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size_rule: Array = Variations.rule("well.size")
	cols = int(size_rule[0])
	rows = int(size_rule[1])
	for hex in Variations.rule("colours"):
		_palette.append(Color(str(hex)))
	_reset()


func _reset() -> void:
	grid.clear()
	for y in rows:
		var row := []
		row.resize(cols)
		row.fill(-1)
		grid.append(row)
	score = 0
	over = false
	_interval = float(Variations.rule("fall.interval", 0.7))
	_spawn()


func _spawn() -> void:
	var shapes: Array = Variations.rule("shapes")
	var pick := randi() % shapes.size()
	shape = []
	tints = []
	for cell in shapes[pick]:
		shape.append(Vector2i(int(cell[0]), int(cell[1])))
		tints.append(randi() % _palette.size() if Variations.rule("colour.per_cell", false) else pick % _palette.size())
	at = Vector2i(cols / 2 - 1, 0)
	if not _fits(shape, at):
		over = true
		Variations.emit_event("game.over", {"score": score})


func _fits(cells: Array, where: Vector2i) -> bool:
	for cell in cells:
		var x: int = where.x + cell.x
		var y: int = where.y + cell.y
		if x < 0 or x >= cols or y >= rows:
			return false
		if y >= 0 and grid[y][x] != -1:
			return false
	return true


func move(dx: int) -> void:
	if not over and _fits(shape, at + Vector2i(dx, 0)):
		at.x += dx


func turn() -> void:
	if over:
		return
	var turned := []
	for cell in shape:
		turned.append(Vector2i(-cell.y, cell.x))
	for nudge in [0, -1, 1, -2, 2]:
		if _fits(turned, at + Vector2i(nudge, 0)):
			shape = turned
			at.x += nudge
			return


func step() -> bool:
	if over:
		return false
	if _fits(shape, at + Vector2i(0, 1)):
		at.y += 1
		return true
	_lock()
	return false


func drop() -> void:
	while step():
		pass


func _lock() -> void:
	for i in shape.size():
		var y: int = at.y + shape[i].y
		if y >= 0:
			grid[y][at.x + shape[i].x] = tints[i]
	Variations.emit_event("shape.locked", {"cells": shape.size()})
	var cleared := _clear_groups() if Variations.rule("clear.mode", "rows") == "groups" else _clear_rows()
	if cleared > 0:
		score += cleared * cleared
		_interval = maxf(0.08, _interval * float(Variations.rule("fall.quicken", 0.96)))
		_flash = 0.25
		Variations.emit_event("cells.cleared", {"count": cleared, "score": score})
	_spawn()


func _clear_rows() -> int:
	var kept := []
	for row in grid:
		if row.has(-1):
			kept.append(row)
	var gone := rows - kept.size()
	for i in gone:
		var row := []
		row.resize(cols)
		row.fill(-1)
		kept.push_front(row)
	grid = kept
	return gone * cols


## Clears every group of touching same-colour cells that is big enough, lets
## what is left fall, and repeats until nothing more clears.
func _clear_groups() -> int:
	var need := int(Variations.rule("clear.group", 4))
	var total := 0
	while true:
		_settle()
		var seen := {}
		var doomed := []
		for y in rows:
			for x in cols:
				var start := Vector2i(x, y)
				if grid[y][x] == -1 or seen.has(start):
					continue
				var group := [start]
				seen[start] = true
				var head := 0
				while head < group.size():
					var here: Vector2i = group[head]
					head += 1
					for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var next: Vector2i = here + side
						if next.x < 0 or next.x >= cols or next.y < 0 or next.y >= rows or seen.has(next):
							continue
						if grid[next.y][next.x] == grid[y][x]:
							seen[next] = true
							group.append(next)
				if group.size() >= need:
					doomed.append_array(group)
		if doomed.is_empty():
			return total
		total += doomed.size()
		for cell in doomed:
			grid[cell.y][cell.x] = -1
	return total


## Every cell falls as far as it can, column by column.
func _settle() -> void:
	for x in cols:
		var stack := []
		for y in rows:
			if grid[y][x] != -1:
				stack.append(grid[y][x])
		for y in rows:
			var from := y - (rows - stack.size())
			grid[y][x] = stack[from] if from >= 0 else -1


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	if not over:
		_clock += delta
		if _clock >= _interval:
			_clock = 0.0
			step()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT, KEY_A: move(-1)
			KEY_RIGHT, KEY_D: move(1)
			KEY_UP, KEY_W: turn()
			KEY_DOWN, KEY_S: step()
			KEY_SPACE:
				if over:
					_reset()
				else:
					drop()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_press = event.position
		elif over:
			_reset()
		elif event.position.y - _press.y > 90.0:
			drop()
		elif event.position.x < size.x / 3.0:
			move(-1)
		elif event.position.x > size.x * 2.0 / 3.0:
			move(1)
		else:
			turn()


func _origin() -> Vector2:
	return (size - Vector2(cols, rows) * CELL) / 2.0


func _draw() -> void:
	var origin := _origin()
	var area := Rect2(origin, Vector2(cols, rows) * CELL)
	draw_rect(area, Color("2c2447").lightened(_flash))
	draw_rect(area.grow(4), Color("7b4fe0"), false, 4.0)
	for y in rows:
		for x in cols:
			if grid[y][x] != -1:
				_cell(origin, x, y, _palette[grid[y][x]])
	if not over:
		for i in shape.size():
			var y: int = at.y + shape[i].y
			if y >= 0:
				_cell(origin, at.x + shape[i].x, y, _palette[tints[i]])
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(area.end.x + 30, origin.y + 40), "Score", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("c9bfff"))
	draw_string(font, Vector2(area.end.x + 30, origin.y + 90), str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("f6b93b"))
	if over:
		draw_string(font, Vector2(0, size.y / 2.0), "The kiln is full. Tap to start again", HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color.WHITE)


func _cell(origin: Vector2, x: int, y: int, colour: Color) -> void:
	var box := Rect2(origin + Vector2(x, y) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
	draw_rect(box, colour)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 6)), colour.lightened(0.25))
