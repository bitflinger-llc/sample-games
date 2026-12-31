extends RefCounted
## A bot making up its mind. What kind of player it is comes as a Dictionary,
## so an opponent is only data:
##   sees_win, sees_block   how often, 0 to 1, it notices a win or a block
##   block_first            true: it blocks you before it takes its own win
##   blind                  directions it never looks: 0 across, 1 up, 2 and 3 aslant
##   careful                how often it avoids playing under a square you want
##   ahead                  how many counters it looks ahead, 0 for none
##   wobble                 how much worse than the best a move may be and still be played
##   likes                  "middle", "edges", "stack" (on its own last), "copy" (on yours), "any"
##
## It thinks one column a frame, so a phone never waits for it.

const Think := preload("think.gd")

var column := -1
var _grid: RefCounted
var _style: Dictionary
var _think := Think.new()
var _todo: Array = []
var _scores := {}
var _rng := RandomNumberGenerator.new()


func begin(grid: RefCounted, style: Dictionary, luck := 0) -> void:
	_grid = grid
	_style = style
	_scores.clear()
	_todo.clear()
	column = -1
	if luck != 0:
		_rng.seed = luck
	else:
		_rng.randomize()
	var me: int = grid.turn
	var ways: Array = [0, 1, 2, 3].filter(func(way: int) -> bool: return not way in style.get("blind", []))
	for side in ([3 - me, me] if style.get("block_first", false) else [me, 3 - me]):
		if _rng.randf() >= float(style.get("sees_win" if side == me else "sees_block", 1.0)):
			continue
		for open in grid.open():
			if grid.would_win(open, side, ways):
				column = open
				return
	var ahead := int(style.get("ahead", 0))
	if ahead > 0 and _think.read(grid):
		_todo = grid.open()
		return
	var some: Array = grid.open()
	if _rng.randf() < float(style.get("careful", 0.0)):
		var safe := some.filter(func(open: int) -> bool: return not grid.gives(open, me))
		if not safe.is_empty():
			some = safe
	column = _like(some)


## Thinks a little. True once `column` holds the answer.
func step() -> bool:
	if column >= 0:
		return true
	var next: int = _todo.pop_back()
	_scores[next] = _think.worth(next, int(_style.get("ahead", 1)) - 1)
	if _todo.is_empty():
		var best: int = _scores.values().max()
		var near := 0 if absi(best) > Think.WON else int(_style.get("wobble", 0))
		column = _like(_scores.keys().filter(func(open: int) -> bool: return _scores[open] >= best - near))
	return column >= 0


func _like(some: Array) -> int:
	var middle: float = (_grid.across - 1) / 2.0
	var moves: Array = _grid.moves
	match str(_style.get("likes", "middle")):
		"copy":
			if not moves.is_empty() and moves[-1] in some:
				return moves[-1]
		"stack":
			if moves.size() > 1 and moves[-2] in some and _rng.randf() < 0.75:
				return moves[-2]
		"any":
			return some[_rng.randi_range(0, some.size() - 1)]
		"edges":
			some.sort_custom(func(a: int, b: int) -> bool: return absf(a - middle) > absf(b - middle))
			return some[mini(some.size() - 1, _rng.randi_range(0, 1))]
	# Nearer the middle is better, with a little chance in it.
	some.sort_custom(func(a: int, b: int) -> bool: return absf(a - middle) < absf(b - middle))
	return some[mini(some.size() - 1, _rng.randi_range(0, 1))]
