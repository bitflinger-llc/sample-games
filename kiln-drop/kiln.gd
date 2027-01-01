extends RefCounted
## The rules of the kiln, with nothing to draw: the grid, the falling piece,
## what is next and held, and what clears. The game, its puzzles and the tests
## all play through this, so a puzzle solved here is solved on screen.
##
## A cell is -1 when empty. Otherwise it is a colour index, plus 100 when the
## cell is marked, 200 when it is a brick, 300 when it is slag (or stone):
##   marked  clears like any other, and a goal can ask for it
##   brick   must be fired twice: the first full row leaves it
##           standing as a marked cell, so a goal counts it until it is gone
##   slag    matches nothing, and breaks when something beside it clears

const EMPTY := -1
const MARKED := 1
const BRICK := 2
const SLAG := 3
## Where a turned piece may shift to when it doesn't fit: a step or two aside,
## or one up off the floor.
const NUDGES := [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -1)]
const SIDES := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var cols := 10
var rows := 16
var grid: Array = []          # rows of cells
var shapes: Array = []        # the rule "shapes", as Vector2i cells
var colours := 1
var per_cell := false
var groups := false           # clear touching colours instead of full rows
var need := 4
var clears := true            # false while a pot is being filled
var can_hold := false

var piece := {}               # {s: shape, t: colours, wet: bool}
var shape: Array = []         # where its cells are now, around `at`
var at := Vector2i.ZERO
var held := {}
var hold_used := false
var queue: Array = []         # pieces to come
var endless := true           # fill the queue from a shuffled bag
var wet_every := 0            # in endless play, every so manyth piece is wet
var over := false
var out_of_clay := false      # a puzzle's last piece is down

var score := 0
var pieces := 0
var rows_cleared := 0
var cells_cleared := 0
var clear_count := 0          # how many drops cleared something
var best_chain := 0
var drops: Array = []         # for each clearing drop, how big: rows, or steps

var _rng := RandomNumberGenerator.new()
var _bag: Array = []
var _colour_bag: Array = []


func setup(columns: int, height: int, rules: Dictionary) -> void:
	cols = columns
	rows = height
	shapes = []
	for cells in rules.shapes:
		var made := []
		for cell in cells:
			made.append(Vector2i(int(cell[0]), int(cell[1])))
		shapes.append(made)
	colours = maxi(1, int(rules.colours))
	per_cell = bool(rules.per_cell)
	groups = str(rules.mode) == "groups"
	need = maxi(2, int(rules.need))
	grid = []
	for y in rows:
		grid.append(_empty_row())


func seed_with(value: int) -> void:
	_rng.seed = value


func _empty_row() -> Array:
	var row := []
	row.resize(cols)
	row.fill(EMPTY)
	return row


# --- Pieces -----------------------------------------------------------------

## Starts play: the first piece comes in.
func begin() -> void:
	over = false
	_top_up()
	_next()


func _top_up() -> void:
	while endless and queue.size() < 5:
		queue.append(_draw_piece())


## One of every shape before any comes again, in a shuffled order.
func _draw_piece() -> Dictionary:
	if _bag.is_empty():
		for i in shapes.size():
			_bag.append(i)
			if shapes.size() < 4:
				_bag.append(i)
		_shuffle(_bag)
	var pick: int = _bag.pop_back()
	var tints := []
	for i in shapes[pick].size():
		tints.append(_draw_colour() if per_cell else pick % colours)
	var number := pieces + queue.size() + 1
	return {"s": pick, "t": tints, "wet": wet_every > 0 and number % wet_every == 0}


func _draw_colour() -> int:
	if _colour_bag.is_empty():
		for i in colours * 3:
			_colour_bag.append(i % colours)
		_shuffle(_colour_bag)
	return _colour_bag.pop_back()


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[j]
		list[j] = kept


func _next() -> void:
	hold_used = false
	if queue.is_empty():
		if held.is_empty():
			piece = {}
			shape = []
			out_of_clay = true
			return
		piece = held
		held = {}
	else:
		piece = queue.pop_front()
	_top_up()
	_enter()


func _enter() -> void:
	shape = shapes[piece.s].duplicate()
	at = Vector2i(cols / 2 - 1, 0)
	if not fits(shape, at):
		over = true


func playing() -> bool:
	return not over and not piece.is_empty()


func fits(cells: Array, where: Vector2i) -> bool:
	for cell in cells:
		var x: int = where.x + cell.x
		var y: int = where.y + cell.y
		if x < 0 or x >= cols or y >= rows:
			return false
		if y >= 0 and grid[y][x] != EMPTY:
			return false
	return true


func move(dx: int) -> bool:
	if not playing() or not fits(shape, at + Vector2i(dx, 0)):
		return false
	at.x += dx
	return true


func turn(way := 1) -> bool:
	if not playing():
		return false
	var turned := []
	for cell in shape:
		turned.append(Vector2i(-cell.y, cell.x) if way > 0 else Vector2i(cell.y, -cell.x))
	# A shape that looks the same turned, such as a square, stays where it is.
	var before := _corner(shape)
	var after := _corner(turned)
	var same := true
	for cell in turned:
		if not shape.has(cell - after + before):
			same = false
	if same:
		for i in turned.size():
			turned[i] += before - after
	for nudge in NUDGES:
		if fits(turned, at + nudge):
			shape = turned
			at += nudge
			return true
	return false


func _corner(cells: Array) -> Vector2i:
	var corner: Vector2i = cells[0]
	for cell in cells:
		corner = Vector2i(mini(corner.x, cell.x), mini(corner.y, cell.y))
	return corner


## Puts the piece aside, or swaps it for the one that is. Once per drop.
func hold() -> bool:
	if not may_hold():
		return false
	var kept := piece
	if held.is_empty():
		piece = queue.pop_front()
		_top_up()
	else:
		piece = held
	held = kept
	hold_used = true
	_enter()
	return true


func may_hold() -> bool:
	return can_hold and playing() and not hold_used and not (queue.is_empty() and held.is_empty())


func resting() -> bool:
	return playing() and not fits(shape, at + Vector2i(0, 1))


## One row down. False when it can't.
func fall() -> bool:
	if not playing() or resting():
		return false
	at.y += 1
	return true


## Where the piece would land, dropped now.
func landing() -> Vector2i:
	var where := at
	while fits(shape, where + Vector2i(0, 1)):
		where.y += 1
	return where


## Where each cell would end up, dropped now: a wet piece slumps.
func ghost() -> Array:
	if not playing():
		return []
	var out := []
	var where := landing()
	var taken := {}
	for i in _bottom_first(where):
		var cell: Vector2i = where + shape[i]
		if _loose():
			while cell.y + 1 < rows and not taken.has(cell + Vector2i(0, 1)) and (cell.y + 1 < 0 or grid[cell.y + 1][cell.x] == EMPTY):
				cell.y += 1
		taken[cell] = true
		out.append([cell, piece.t[i]])
	return out


func _loose() -> bool:
	return groups or piece.get("wet", false)


func _bottom_first(_where: Vector2i) -> Array:
	var order := range(shape.size())
	order.sort_custom(func(a: int, b: int) -> bool: return shape[a].y > shape[b].y)
	return order


## Drops the piece, clears what it completes and brings in the next. Returns
## what happened, for the screen to show:
##   {cells: how many landed, landed: [[cell, colour], ...],
##    steps: [{gone: [[cell, value], ...], fired: [cell, ...], fell: {cell: rows}, grid}, ...],
##    rows, count, chain}
func drop() -> Dictionary:
	if not playing():
		return {}
	var landed := ghost()
	for spot in landed:
		var cell: Vector2i = spot[0]
		if cell.y < 0:
			over = true           # clay above the rim: there is no room for it
		else:
			grid[cell.y][cell.x] = spot[1]
	pieces += 1
	var result := {"cells": landed.size(), "landed": landed, "steps": [], "rows": 0, "count": 0, "chain": 0}
	if clears:
		if groups:
			_clear_groups(result)
		else:
			_clear_rows(result)
	result.chain = result.steps.size() if groups else mini(1, result.steps.size())
	if result.count > 0 or result.rows > 0:
		clear_count += 1
		rows_cleared += result.rows
		cells_cleared += result.count
		best_chain = maxi(best_chain, result.chain)
		score += result.count * result.count * maxi(1, result.chain)
	drops.append([result.rows, result.chain])
	if not over:
		_next()
	return result


func _copy() -> Array:
	return grid.duplicate(true)


func _clear_rows(result: Dictionary) -> void:
	var step := {"gone": [], "fired": [], "fell": {}}
	var kept := []
	var full := 0
	for y in range(rows - 1, -1, -1):
		var row: Array = grid[y]
		if row.has(EMPTY):
			kept.push_front(row)
			_note_fall(step, row, y, rows - kept.size())
			continue
		full += 1
		var brick := false
		var left := []
		for x in cols:
			if row[x] >= BRICK * 100 and row[x] < SLAG * 100:
				brick = true
				left.append(row[x] + (MARKED - BRICK) * 100)
				step.fired.append(Vector2i(x, y))
			else:
				left.append(EMPTY)
				step.gone.append([Vector2i(x, y), row[x]])
				result.count += 1
		if brick:
			kept.push_front(left)
			_note_fall(step, left, y, rows - kept.size())
	if full == 0:
		return
	while kept.size() < rows:
		kept.push_front(_empty_row())
	grid = kept
	step.grid = _copy()
	result.rows = full
	result.steps.append(step)


func _note_fall(step: Dictionary, row: Array, from: int, to: int) -> void:
	if from != to:
		for x in cols:
			if row[x] != EMPTY:
				step.fell[Vector2i(x, to)] = to - from


## Clears every group of touching same-colour cells that is big enough, lets
## what is left fall, and repeats until nothing more clears.
func _clear_groups(result: Dictionary) -> void:
	_settle()
	while true:
		var doomed := matching(need)
		if doomed.is_empty():
			return
		var step := {"gone": [], "fired": [], "fell": {}}
		result.count += doomed.size()
		var broken := {}
		for cell in doomed:
			step.gone.append([cell, grid[cell.y][cell.x]])
			grid[cell.y][cell.x] = EMPTY
		for cell in doomed:
			for side in SIDES:
				var near: Vector2i = cell + side
				if _inside(near) and grid[near.y][near.x] >= SLAG * 100:
					broken[near] = grid[near.y][near.x]
		for cell in broken:
			step.gone.append([cell, broken[cell]])
			grid[cell.y][cell.x] = EMPTY
		step.fell = _settle()
		step.grid = _copy()
		result.steps.append(step)


func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < cols and cell.y >= 0 and cell.y < rows


## Every cell in a group of `least` or more touching cells of one colour.
func matching(least: int) -> Array:
	var seen := {}
	var out := []
	for y in rows:
		for x in cols:
			var value: int = grid[y][x]
			if value == EMPTY or value >= SLAG * 100 or seen.has(Vector2i(x, y)):
				continue
			var group := [Vector2i(x, y)]
			seen[group[0]] = true
			var head := 0
			while head < group.size():
				for side in SIDES:
					var next: Vector2i = group[head] + side
					if not _inside(next) or seen.has(next):
						continue
					var other: int = grid[next.y][next.x]
					if other != EMPTY and other < SLAG * 100 and other % 100 == value % 100:
						seen[next] = true
						group.append(next)
				head += 1
			if group.size() >= least:
				out.append_array(group)
	return out


## Every cell falls as far as it can, column by column. Says how far each fell.
func _settle() -> Dictionary:
	var fell := {}
	for x in cols:
		var to := rows - 1
		for y in range(rows - 1, -1, -1):
			var value: int = grid[y][x]
			if value == EMPTY:
				continue
			if to != y:
				grid[y][x] = EMPTY
				grid[to][x] = value
				fell[Vector2i(x, to)] = to - y
			to -= 1
	return fell


# --- Reading and keeping ----------------------------------------------------

## How many cells of a kind are on the grid; -1 counts every cell.
func count_kind(kind: int) -> int:
	var found := 0
	for row in grid:
		for value in row:
			if value != EMPTY and (kind < 0 or value / 100 == kind):
				found += 1
	return found


func keep() -> Dictionary:
	return {
		"grid": _copy(), "piece": piece.duplicate(true), "held": held.duplicate(true),
		"hold_used": hold_used, "queue": queue.duplicate(true),
		"over": over, "out": out_of_clay, "score": score, "pieces": pieces, "rows": rows_cleared,
		"cells": cells_cleared, "clears": clear_count, "chain": best_chain, "drops": drops.duplicate(true),
		"rng": _rng.state, "seed": _rng.seed, "bag": _bag.duplicate(), "colour_bag": _colour_bag.duplicate(),
	}


## Puts back what `keep` gave. False, and nothing changed, when it isn't
## something this kiln could have given.
func restore(from: Variant) -> bool:
	if not from is Dictionary or not _sound(from):
		return false
	grid = from.grid.duplicate(true)
	piece = from.piece.duplicate(true)
	held = from.held.duplicate(true)
	queue = from.queue.duplicate(true)
	hold_used = from.hold_used
	over = from.over
	out_of_clay = from.out
	score = from.score
	pieces = from.pieces
	rows_cleared = from.rows
	cells_cleared = from.cells
	clear_count = from.clears
	best_chain = from.chain
	drops = from.drops.duplicate(true)
	_rng.seed = from.seed
	_rng.state = from.rng
	_bag = from.bag.duplicate()
	_colour_bag = from.colour_bag.duplicate()
	shape = []
	if not piece.is_empty():
		# The piece starts again from the top.
		var was_over := over
		_enter()
		over = over or was_over
	return true


func _sound(from: Dictionary) -> bool:
	for key in ["score", "pieces", "rows", "cells", "clears", "chain", "rng", "seed"]:
		if not from.get(key) is int:
			return false
	for key in ["score", "pieces", "rows", "cells", "clears", "chain"]:
		if from[key] < 0:
			return false
	for key in ["hold_used", "over", "out"]:
		if not from.get(key) is bool:
			return false
	for key in ["queue", "bag", "colour_bag", "drops", "grid"]:
		if not from.get(key) is Array:
			return false
	if from.grid.size() != rows or from.queue.size() > 200:
		return false
	for row in from.grid:
		if not row is Array or row.size() != cols:
			return false
		for value in row:
			if not value is int or value < EMPTY or value >= (SLAG + 1) * 100 or (value >= 0 and value % 100 >= colours):
				return false
	for pick in from.bag:
		if not pick is int or pick < 0 or pick >= shapes.size():
			return false
	for tint in from.colour_bag:
		if not tint is int or tint < 0 or tint >= colours:
			return false
	for sizes in from.drops:
		if not sizes is Array or sizes.size() != 2 or not sizes[0] is int or not sizes[1] is int:
			return false
	for made in [from.get("piece"), from.get("held")] + from.queue:
		if not made is Dictionary or not (made.is_empty() or _sound_piece(made)):
			return false
	for made in from.queue:
		if made.is_empty():
			return false
	# A piece is missing only when the last one is down.
	return not from.piece.is_empty() or from.out


func _sound_piece(made: Dictionary) -> bool:
	if not made.get("s") is int or made.s < 0 or made.s >= shapes.size() or not made.get("wet") is bool:
		return false
	if not made.get("t") is Array or made.t.size() != shapes[made.s].size():
		return false
	for tint in made.t:
		if not tint is int or tint < 0 or tint >= colours:
			return false
	return true
