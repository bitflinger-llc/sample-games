extends RefCounted
## Looks ahead. The rack is kept as whole numbers with one bit for each
## square, a column at a time from the bottom left, and a spare bit on top of
## each column so that lines never run from one column into the next.

const WON := 900                     # a score past this is a forced win

var fits := false                    # a rack over 63 bits is too large for this
var looked := 0                      # positions seen, for measuring
var _step := 7                       # bits from one column to the next
var _line := 4
var _board := 0                      # every square
var _feet := 0                       # the lowest square of each column
var _columns: Array[int] = []        # the middle column first
var _strips := {}                    # column -> its squares
var _ways: Array[int] = []
var _me := 0
var _them := 0
var _all := 0


## Reads a grid, from the place of the side to play.
func read(grid: RefCounted, side := 0) -> bool:
	_step = grid.down + 1
	_line = grid.line
	fits = _step * grid.across <= 63
	if not fits:
		return false
	_ways = [1, _step, _step + 1, _step - 1]
	_board = 0
	_feet = 0
	_strips.clear()
	_me = 0
	_them = 0
	_all = 0
	if side == 0:
		side = grid.turn
	for column in grid.across:
		var strip: int = ((1 << grid.down) - 1) << (column * _step)
		_strips[column] = strip
		_board |= strip
		_feet |= 1 << (column * _step)
		for row in grid.down:
			var cell: int = grid.at(column, row)
			if cell == 0:
				continue
			var bit: int = 1 << (column * _step + grid.down - 1 - row)
			_all |= bit
			if cell == side:
				_me |= bit
			elif cell != 3:
				_them |= bit
	_columns.assign(range(grid.across))
	var middle: float = (grid.across - 1) / 2.0
	_columns.sort_custom(func(a: int, b: int) -> bool: return absf(a - middle) < absf(b - middle) or (absf(a - middle) == absf(b - middle) and a < b))
	return true


## Every empty or full square that would finish a line for these counters.
func _threats(bits: int) -> int:
	var out := 0
	if _line == 4:
		for way in _ways:
			var up1 := bits >> way
			var up2 := bits >> (way * 2)
			var back1 := bits << way
			var pair := up1 & up2
			out |= pair & (bits >> (way * 3))
			out |= back1 & pair
			var back2 := back1 & (bits << (way * 2))
			out |= back2 & up1
			out |= back2 & (bits << (way * 3))
		return out & _board
	for way in _ways:
		for gap in _line:
			var line := _board
			for place in _line:
				if place > gap:
					line &= bits >> (way * (place - gap))
				elif place < gap:
					line &= bits << (way * (gap - place))
				if line == 0:
					break
			out |= line
	return out & _board


func _count(bits: int) -> int:
	var found := 0
	while bits != 0:
		bits &= bits - 1
		found += 1
	return found


## How good it is for `me` to be on move, `depth` counters deep.
func _value(me: int, them: int, all: int, depth: int, low: int, high: int) -> int:
	looked += 1
	var next := (all + _feet) & _board
	if next == 0:
		return 0
	var mine := _threats(me)
	if mine & next:
		return 1000 + depth
	var theirs := _threats(them)
	var must := theirs & next
	if must & (must - 1):
		return -999 - depth
	if depth <= 0:
		return 10 * (_count(mine & ~all) - _count(theirs & ~all))
	if must == 0:
		must = next
	var best := -9999
	for column in _columns:
		var bit: int = must & _strips[column]
		if bit == 0:
			continue
		var worth := -_value(them, me | bit, all | bit, depth - 1, -high, -low)
		if worth > best:
			best = worth
			low = maxi(low, worth)
			if low >= high:
				break
	return best


## What playing this column is worth, looking `depth` counters past it.
func worth(column: int, depth: int) -> int:
	var bit: int = (_all + _feet) & _board & _strips[column]
	if bit == 0:
		return -9999
	if _threats(_me) & bit:
		return 2000
	return -_value(_them, _me | bit, _all | bit, depth, -9999, 9999)


## Can the side on move win with `count` counters of its own or fewer,
## whatever the other side does?
func can_win(count: int) -> bool:
	return _attack(_me, _them, _all, count)


## The same, after the side on move has played this column.
func still_wins(column: int, count: int) -> bool:
	var bit: int = (_all + _feet) & _board & _strips[column]
	if bit == 0:
		return false
	if _threats(_me) & bit:
		return true
	return count > 1 and _hold(_me | bit, _them, _all | bit, count - 1)


## Once the side on move has played this column, can the other side win with
## `count` counters or fewer?
func then_loses(column: int, count: int) -> bool:
	var bit: int = (_all + _feet) & _board & _strips[column]
	if bit == 0:
		return true
	if _threats(_me) & bit:
		return false
	return _attack(_them, _me | bit, _all | bit, count)


func _attack(me: int, them: int, all: int, count: int) -> bool:
	looked += 1
	var next := (all + _feet) & _board
	if _threats(me) & next:
		return true
	if count <= 1 or next == 0:
		return false
	var must := _threats(them) & next
	if must & (must - 1):
		return false
	if must == 0:
		must = next
	for column in _columns:
		var bit: int = must & _strips[column]
		if bit != 0 and _hold(me | bit, them, all | bit, count - 1):
			return true
	return false


## The other side to play: does everything it can do still lose?
func _hold(me: int, them: int, all: int, count: int) -> bool:
	var next := (all + _feet) & _board
	if next == 0 or _threats(them) & next:
		return false
	var must := _threats(me) & next
	if must & (must - 1):
		return true
	if must == 0:
		must = next
	for column in _columns:
		var bit: int = must & _strips[column]
		if bit != 0 and not _attack(me, them | bit, all | bit, count):
			return false
	return true
