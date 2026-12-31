extends RefCounted
## The rack as numbers: who has a counter where, and the order they fell in.
## 0 is empty, 1 is you, 2 is the bot (or the second player), 3 is a stone:
## a square filled before the game that belongs to nobody.

const WAYS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]

var across := 7
var down := 6
var line := 4
var cells: Array[int] = []
var moves: Array[int] = []           # the columns played, in order
var first := 1                       # the side that started
var turn := 1                        # the side to play
var winner := 0                      # 0 while nobody has won
var won_by: Array = []               # the winning squares


## `stones` is how many stones stand at the foot of each column.
func start(size: Array, need: int, stones: Array = [], starts := 1) -> void:
	across = clampi(int(size[0]) if size.size() > 0 else 7, 3, 12)
	down = clampi(int(size[1]) if size.size() > 1 else 6, 3, 12)
	line = clampi(need, 3, maxi(across, down))
	cells.resize(across * down)
	cells.fill(0)
	for column in mini(stones.size(), across):
		for up in clampi(int(stones[column]), 0, down - 1):
			cells[(down - 1 - up) * across + column] = 3
	moves.clear()
	first = 2 if starts == 2 else 1
	turn = first
	winner = 0
	won_by = []


func at(column: int, row: int) -> int:
	return cells[row * across + column]


## The row a counter would land on in a column, or -1 when it is full.
func landing(column: int) -> int:
	if column < 0 or column >= across:
		return -1
	for row in range(down - 1, -1, -1):
		if cells[row * across + column] == 0:
			return row
	return -1


func open() -> Array:
	return range(across).filter(func(column: int) -> bool: return cells[column] == 0)


func full() -> bool:
	return not cells.has(0)


func over() -> bool:
	return winner != 0 or full()


## The next counter falls. Answers with its row, or -1 when it can't.
func drop(column: int) -> int:
	var row := landing(column)
	if row < 0 or winner != 0:
		return -1
	cells[row * across + column] = turn
	moves.append(column)
	won_by = squares(column, row, turn)
	if won_by.is_empty():
		turn = 3 - turn
	else:
		winner = turn
	return row


## Takes the last counter back out.
func lift() -> void:
	if moves.is_empty():
		return
	var column: int = moves.pop_back()
	for row in down:
		if at(column, row) != 0:
			turn = at(column, row)
			cells[row * across + column] = 0
			break
	winner = 0
	won_by = []


## The squares of a line through a square for one side, or nothing. `ways`
## keeps it to some directions: 0 across, 1 up, 2 and 3 aslant.
func squares(column: int, row: int, side: int, ways: Array = [0, 1, 2, 3]) -> Array:
	for i in ways:
		var way: Vector2i = WAYS[i]
		var found: Array = [Vector2i(column, row)]
		for turned in [1, -1]:
			var here: Vector2i = Vector2i(column, row) + way * turned
			while here.x >= 0 and here.y >= 0 and here.x < across and here.y < down and at(here.x, here.y) == side:
				found.append(here)
				here += way * turned
		if found.size() >= line:
			found.sort()
			return found
	return []


## Would this side win by playing this column now?
func would_win(column: int, side: int, ways: Array = [0, 1, 2, 3]) -> bool:
	var row := landing(column)
	return row >= 0 and not squares(column, row, side, ways).is_empty()


## Would playing this column let the other side win right on top of it?
func gives(column: int, side: int) -> bool:
	var row := landing(column)
	if row <= 0:
		return false
	cells[row * across + column] = side
	var gift := would_win(column, 3 - side)
	cells[row * across + column] = 0
	return gift


## A copy as it stood after the first `count` counters.
func copy(count := -1) -> RefCounted:
	var other: RefCounted = get_script().new()
	other.across = across
	other.down = down
	other.line = line
	other.first = first
	other.turn = first
	other.cells.assign(cells.map(func(cell: int) -> int: return 3 if cell == 3 else 0))
	for i in (moves.size() if count < 0 else mini(count, moves.size())):
		other.drop(moves[i])
	return other
