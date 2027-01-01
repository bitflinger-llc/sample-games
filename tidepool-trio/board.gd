extends RefCounted
## The pool's rules, with nothing drawn: shells on a grid, swaps, lines that
## clear, falls and refills, and the things some pools have in them (sand
## under shells, barnacles on them, rocks, holes and pearls that sink). The
## screen plays a step at a time so the eye can follow; tests and the hint
## play the same steps straight through.
##
## A pool's map is rows of letters:
##   .  a shell          #  no square at all (the pool's shape)
##   s  a shell on sand  b  a shell with a barnacle on it
##   r  a rock           o  a pearl (sinks; gathered at the bottom)
##   S  sand under a barnacled shell

const EMPTY := -1
const PEARL_ITEM := 100        # a pearl that sinks: never matches
const WHIRL := 99              # clears every shell of the kind it's swapped with
const WAVE_ROW := 1            # a shell that clears its row when it goes
const WAVE_COLUMN := 2         # ... or its column

var across := 7
var down := 7
var kinds := 5
var kind: Array[int] = []      # the shell in each square, EMPTY, WHIRL or PEARL_ITEM
var wave: Array[int] = []      # 0, WAVE_ROW or WAVE_COLUMN
var hole: Array[bool] = []
var sand: Array[int] = []
var barnacle: Array[int] = []
var rock: Array[int] = []
var rng := RandomNumberGenerator.new()
## Pearls still to come down with the tide, and how many may be in the pool
## at once.
var pearls_to_come := 0
var pearls_at_once := 0
## Called with each match before its points count; gives back the match.
var on_match: Callable

# What the last steps did, for the screen and the goals.
var points := 0
var chain := 0
var gathered := {}             # kind -> shells cleared
var pearls_got := 0
var sand_left := 0
var barnacles_left := 0
var rocks_left := 0
var waves_made := 0
var whirls_made := 0
var best_chain := 0
var last_cleared: Array[int] = []
var last_falls := {}           # square -> squares fallen (for the screen)
var last_note := ""
var _made_at := -1             # where a player's swap happened, for a new wave


func setup(level: Dictionary, shell_kinds: int, seed_value: int) -> void:
	kinds = clampi(int(level.get("kinds", shell_kinds)), 3, shell_kinds)
	var map: Array = level.get("map", [])
	if map.is_empty():
		var size: Array = level.get("size", [7, 7])
		for y in int(size[1]):
			map.append(".".repeat(int(size[0])))
	down = map.size()
	across = 0
	for row in map:
		across = maxi(across, str(row).length())
	var n := across * down
	kind.resize(n)
	wave.resize(n)
	hole.resize(n)
	sand.resize(n)
	barnacle.resize(n)
	rock.resize(n)
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	for y in down:
		var row := str(map[y])
		for x in across:
			var i := y * across + x
			var c := row[x] if x < row.length() else "#"
			hole[i] = c == "#"
			sand[i] = 1 if c in ["s", "S"] else 0
			barnacle[i] = 1 if c in ["b", "S"] else 0
			rock[i] = 1 if c == "r" else 0
			wave[i] = 0
			kind[i] = PEARL_ITEM if c == "o" else EMPTY
	pearls_to_come = int(level.get("pearls", 0))
	pearls_at_once = int(level.get("pearls_at_once", 1))
	for i in n:
		if kind[i] == PEARL_ITEM:
			pearls_to_come -= 1
	pearls_to_come = maxi(0, pearls_to_come)
	_fill_fresh()
	points = 0
	chain = 0
	gathered = {}
	pearls_got = 0
	waves_made = 0
	whirls_made = 0
	best_chain = 0
	count_left()


## Fills every empty shell square with no line already made and at least one
## swap that makes one.
func _fill_fresh() -> void:
	for tries in 50:
		for i in kind.size():
			if kind[i] != PEARL_ITEM and not hole[i] and rock[i] == 0:
				kind[i] = EMPTY
				wave[i] = 0
		for i in kind.size():
			if kind[i] == EMPTY and not hole[i] and rock[i] == 0:
				kind[i] = _calm_kind(i)
		if lines().is_empty() and any_swap():
			return


## A kind that doesn't finish a line with the two before it, left or up.
func _calm_kind(i: int) -> int:
	var x := i % across
	var k := rng.randi() % kinds
	for t in kinds:
		var left := x >= 2 and _same(i - 1, k) and _same(i - 2, k)
		var up := i >= across * 2 and _same(i - across, k) and _same(i - across * 2, k)
		if not left and not up:
			return k
		k = (k + 1) % kinds
	return k


func _same(i: int, k: int) -> bool:
	return i >= 0 and i < kind.size() and kind[i] == k


func count_left() -> void:
	sand_left = 0
	barnacles_left = 0
	rocks_left = 0
	for i in kind.size():
		sand_left += sand[i]
		barnacles_left += barnacle[i]
		rocks_left += rock[i]


func at(x: int, y: int) -> int:
	return y * across + x


func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < across and p.y < down and not hole[at(p.x, p.y)]


## A square a player can pick up and swap.
func movable(p: Vector2i) -> bool:
	if not inside(p):
		return false
	var i := at(p.x, p.y)
	return rock[i] == 0 and barnacle[i] == 0 and kind[i] != EMPTY


func is_shell(i: int) -> bool:
	return kind[i] >= 0 and kind[i] < kinds + 10 and kind[i] != WHIRL and kind[i] != PEARL_ITEM and rock[i] == 0


## Every square in a line of three or more of one kind.
func lines() -> Array[int]:
	var found := {}
	for run in runs():
		for i in run.cells:
			found[i] = true
	var out: Array[int] = []
	out.assign(found.keys())
	return out


## Each line of three or more, as the squares in it.
func runs() -> Array:
	var out := []
	for way in [Vector2i.RIGHT, Vector2i.DOWN]:
		for y in down:
			for x in across:
				var i := at(x, y)
				if not is_shell(i):
					continue
				var back: Vector2i = Vector2i(x, y) - way
				if inside(back) and is_shell(at(back.x, back.y)) and kind[at(back.x, back.y)] == kind[i]:
					continue
				var run: Array[int] = [i]
				var p: Vector2i = Vector2i(x, y) + way
				while inside(p) and is_shell(at(p.x, p.y)) and kind[at(p.x, p.y)] == kind[i]:
					run.append(at(p.x, p.y))
					p += way
				if run.size() >= 3:
					out.append({"cells": run, "across": way == Vector2i.RIGHT})
	return out


func _exchange(a: int, b: int) -> void:
	var k := kind[a]
	kind[a] = kind[b]
	kind[b] = k
	var w := wave[a]
	wave[a] = wave[b]
	wave[b] = w


## Would swapping these two do anything?
func swap_works(a: Vector2i, b: Vector2i) -> bool:
	if not movable(a) or not movable(b) or absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return false
	var i := at(a.x, a.y)
	var j := at(b.x, b.y)
	if kind[i] == PEARL_ITEM and kind[j] == PEARL_ITEM:
		return false
	if kind[i] == WHIRL or kind[j] == WHIRL:
		return true
	_exchange(i, j)
	var ok := not lines().is_empty()
	_exchange(i, j)
	return ok


func any_swap() -> bool:
	return not all_swaps().is_empty()


func all_swaps() -> Array:
	var out := []
	for y in down:
		for x in across:
			for way in [Vector2i.RIGHT, Vector2i.DOWN]:
				var a := Vector2i(x, y)
				if swap_works(a, a + way):
					out.append([a, a + way])
	return out


## Makes a swap the player asked for. False if it does nothing (the screen
## then swaps the two back).
func swap(a: Vector2i, b: Vector2i) -> bool:
	if not swap_works(a, b):
		return false
	var i := at(a.x, a.y)
	var j := at(b.x, b.y)
	chain = 0
	last_note = ""
	_exchange(i, j)
	_made_at = j
	if kind[i] == WHIRL or kind[j] == WHIRL:
		var whirl := i if kind[i] == WHIRL else j
		var other := j if whirl == i else i
		var going: Array[int] = [whirl]
		if kind[other] == WHIRL:
			for s in kind.size():
				if is_shell(s) or kind[s] == WHIRL:
					going.append(s)
			last_note = "Two whirls: the whole pool goes"
		else:
			var k := kind[other]
			if kind[other] == PEARL_ITEM:
				k = _commonest()
			for s in kind.size():
				if is_shell(s) and kind[s] == k:
					going.append(s)
			last_note = "A whirl takes every shell like it"
		_pending = going
	else:
		_pending = []
	return true


var _pending: Array[int] = []


func _commonest() -> int:
	var counts := {}
	for s in kind.size():
		if is_shell(s):
			counts[kind[s]] = int(counts.get(kind[s], 0)) + 1
	var best := 0
	for k in counts:
		if int(counts[k]) > int(counts.get(best, 0)):
			best = k
	return best


## One step of the tide: clears what's lined up (or what a whirl took),
## then the shells fall and new ones come in. False when the pool is still.
func step() -> bool:
	last_cleared = []
	last_falls = {}
	var going := {}
	var makes := {}                # square -> what it becomes instead of clearing
	for i in _pending:
		going[i] = true
	_pending = []
	for run in runs():
		var cells: Array[int] = []
		cells.assign(run.cells)
		for i in cells:
			going[i] = true
		if cells.size() >= 4:
			# A long line leaves something behind where it was made: a whirl
			# for five, a wave for four.
			var spot := cells[cells.size() / 2]
			if _made_at in cells:
				spot = _made_at
			var k := kind[spot]
			if cells.size() >= 5:
				makes[spot] = [WHIRL, 0]
			elif not makes.has(spot):
				makes[spot] = [k, WAVE_ROW if run.across else WAVE_COLUMN]
	if going.is_empty():
		if _gather_pearls():
			_fall()
			return true
		_made_at = -1
		return false
	chain += 1
	best_chain = maxi(best_chain, chain)
	# Waves that go take their row or column with them, and any wave they
	# reach goes off too.
	var queue: Array = going.keys()
	while not queue.is_empty():
		var i: int = queue.pop_back()
		if wave[i] == 0 or makes.has(i):
			continue
		var x := i % across
		var y := i / across
		var line: Array[int] = []
		if wave[i] == WAVE_ROW:
			for xx in across:
				line.append(at(xx, y))
		else:
			for yy in down:
				line.append(at(x, yy))
		wave[i] = 0
		for s in line:
			if hole[s]:
				continue
			if rock[s] > 0:
				rock[s] = 0
				continue
			if not going.has(s) and (is_shell(s) or kind[s] == WHIRL):
				going[s] = true
				queue.append(s)
	# What this clear is worth, and who it counts for.
	var counted := {}
	var count := 0
	for i in going:
		if is_shell(i):
			counted[kind[i]] = int(counted.get(kind[i], 0)) + 1
		count += 1
	var found := {"count": count, "chain": chain, "kinds": counted, "points": count * 10 * chain + (30 if count >= 5 else 0), "note": ""}
	if on_match.is_valid():
		found = on_match.call(found)
	points += maxi(0, int(found.points))
	if str(found.note) != "":
		last_note = str(found.note)
	elif chain > 1:
		last_note = "Chain of %d" % chain
	for k in counted:
		gathered[k] = int(gathered.get(k, 0)) + int(counted[k])
	# Sand under a cleared shell washes away; a barnacle in the line breaks
	# with it, and one beside the line just breaks off; a rock beside it
	# cracks open.
	var beside := {}
	for i in going:
		for n in _neighbours(i):
			if not going.has(n):
				beside[n] = true
	for i in going:
		if barnacle[i] > 0:
			barnacle[i] = 0
			if not makes.has(i):
				continue
		sand[i] = 0
		if makes.has(i):
			kind[i] = makes[i][0]
			wave[i] = makes[i][1]
			if makes[i][1] != 0:
				waves_made += 1
			elif makes[i][0] == WHIRL:
				whirls_made += 1
		else:
			kind[i] = EMPTY
			wave[i] = 0
			last_cleared.append(i)
	for n in beside:
		if barnacle[n] > 0:
			barnacle[n] = 0
		elif rock[n] > 0:
			rock[n] = 0
			kind[n] = EMPTY
			last_cleared.append(n)
	_made_at = -1
	_fall()
	count_left()
	return true


func _neighbours(i: int) -> Array[int]:
	var out: Array[int] = []
	var x := i % across
	var y := i / across
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var p: Vector2i = Vector2i(x, y) + d
		if inside(p):
			out.append(at(p.x, p.y))
	return out


## A square things can't fall through or into: a hole, a rock, a barnacle.
func _fixed(i: int) -> bool:
	return hole[i] or rock[i] > 0 or barnacle[i] > 0


## Shells drop into the gaps below them, in each stretch of a column between
## fixed squares, and the top of each stretch fills from the tide.
func _fall() -> void:
	for x in across:
		var y := down - 1
		while y >= 0:
			# One stretch: from y up to the next fixed square.
			while y >= 0 and _fixed(at(x, y)):
				y -= 1
			var bottom := y
			while y >= 0 and not _fixed(at(x, y)):
				y -= 1
			var top := y + 1
			var write := bottom
			for yy in range(bottom, top - 1, -1):
				var i := at(x, yy)
				if kind[i] != EMPTY:
					if yy != write:
						var j := at(x, write)
						kind[j] = kind[i]
						wave[j] = wave[i]
						kind[i] = EMPTY
						wave[i] = 0
						last_falls[j] = write - yy
					write -= 1
			var dropped := write - top + 1
			for yy in range(write, top - 1, -1):
				var j := at(x, yy)
				kind[j] = _incoming()
				wave[j] = 0
				last_falls[j] = dropped


func _incoming() -> int:
	if pearls_to_come > 0 and _pearls_in_pool() < pearls_at_once and rng.randf() < 0.25:
		pearls_to_come -= 1
		return PEARL_ITEM
	return rng.randi() % kinds


func _pearls_in_pool() -> int:
	var n := 0
	for k in kind:
		if k == PEARL_ITEM:
			n += 1
	return n


func pearls_in_pool() -> int:
	return _pearls_in_pool()


## A pearl that has sunk to the bottom of its column is gathered.
func _gather_pearls() -> bool:
	var any := false
	for x in across:
		for y in range(down - 1, -1, -1):
			var i := at(x, y)
			if hole[i]:
				continue
			if kind[i] == PEARL_ITEM and _nothing_below(x, y):
				kind[i] = EMPTY
				pearls_got += 1
				points += 100
				last_note = "A pearl gathered"
				last_cleared.append(i)
				any = true
			break
	return any


## True when every square below this one is outside the pool.
func _nothing_below(x: int, y: int) -> bool:
	for yy in range(y + 1, down):
		if not hole[at(x, yy)]:
			return false
	return true


## No swap left: the shells are stirred (none lost) until one is.
func stir() -> void:
	var spots: Array[int] = []
	var shells: Array[int] = []
	for i in kind.size():
		if movable(Vector2i(i % across, i / across)) and is_shell(i):
			spots.append(i)
			shells.append(kind[i])
	for tries in 200:
		for i in range(shells.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var k := shells[i]
			shells[i] = shells[j]
			shells[j] = k
		for n in spots.size():
			kind[spots[n]] = shells[n]
		if lines().is_empty() and any_swap():
			return
	_fill_fresh()


## Plays every step at once; gives back how many steps there were.
func settle() -> int:
	var steps := 0
	while step():
		steps += 1
		if steps > 200:
			break
	if not any_swap():
		stir()
	return steps


func copy() -> RefCounted:
	var b: RefCounted = get_script().new()
	b.across = across
	b.down = down
	b.kinds = kinds
	b.kind = kind.duplicate()
	b.wave = wave.duplicate()
	b.hole = hole.duplicate()
	b.sand = sand.duplicate()
	b.barnacle = barnacle.duplicate()
	b.rock = rock.duplicate()
	b.rng.seed = rng.seed
	b.rng.state = rng.state
	b.pearls_to_come = pearls_to_come
	b.pearls_at_once = pearls_at_once
	b.on_match = on_match
	b.points = points
	b.gathered = gathered.duplicate()
	b.pearls_got = pearls_got
	b.waves_made = waves_made
	b.whirls_made = whirls_made
	b.best_chain = best_chain
	b.count_left()
	return b
