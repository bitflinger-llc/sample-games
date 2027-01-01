extends RefCounted
## Whether a project's goal is met by the tune as it stands. A goal is data:
## {say, kind, ...}. What a tune sounds like is the player's own business, so
## nothing here gives marks: a goal only asks for a thing to be tried.
##
##   count   at least `least` (and at most `most`) notes in `pattern`, on `rows`
##   on      a note at each of `steps`, on any of `rows`
##   off     no notes at any of `steps`, on `rows`
##   single  never two of `rows` at once, in `pattern`
##   together  at least `least` steps where two or more of `rows` play at once
##   kinds   at least `least` different rows of `rows` used
##   levels  at least `soft` soft and `loud` loud notes
##   bpm     a speed from `low` to `high`
##   swing   swing is on
##   voices  at least `least` rows play another instrument than they began with
##   notes   at least `least` rows play another pitch than they began with
##   mix     at least `least` rows at another volume than they began with
##   same    `rows` of pattern `pattern` are the same as in pattern `as`
##   other   `rows` of pattern `pattern` are not the same as in pattern `as`
##   chain   the song is at least `least` long, from `kinds` patterns
##   opens   the song's first pattern has fewer notes than its busiest
##   dial    the dial `key` is from `low` to `high`
##   heard   the loop has gone round `turns` times since the rest was done
##   song    the song has been heard from start to end since the rest was done
##   echo    `rows` match `lines`, which the player only hears

const Tune := preload("tune.gd")


static func met(goal: Dictionary, tune: Dictionary, start: Dictionary, heard: Dictionary) -> bool:
	var pattern: int = goal.get("pattern", 0)
	var rows: Array = goal.get("rows", range(tune.rows.size()))
	rows = rows.filter(func(row: int) -> bool: return row < tune.rows.size())
	var steps: int = (tune.patterns[0][0] as String).length()
	match str(goal.kind):
		"count":
			var count := Tune.notes_in(tune, pattern, rows)
			return count >= int(goal.get("least", 0)) and count <= int(goal.get("most", 999))
		"on":
			return (goal.steps as Array).all(func(step: int) -> bool: return step >= steps or _any(tune, pattern, rows, step))
		"off":
			return not (goal.steps as Array).any(func(step: int) -> bool: return step < steps and _any(tune, pattern, rows, step))
		"single":
			for step in steps:
				if rows.filter(func(row: int) -> bool: return Tune.level(tune, pattern, row, step) > 0).size() > 1:
					return false
			return true
		"together":
			return range(steps).filter(func(step: int) -> bool:
				return rows.filter(func(row: int) -> bool: return Tune.level(tune, pattern, row, step) > 0).size() > 1).size() >= int(goal.least)
		"kinds":
			return rows.filter(func(row: int) -> bool: return Tune.notes_in(tune, pattern, [row]) > 0).size() >= int(goal.least)
		"levels":
			var soft := 0
			var loud := 0
			for row: int in rows:
				soft += (tune.patterns[pattern][row] as String).count("1")
				loud += (tune.patterns[pattern][row] as String).count("3")
			return soft >= int(goal.get("soft", 0)) and loud >= int(goal.get("loud", 0))
		"bpm":
			return tune.bpm >= float(goal.get("low", 0)) and tune.bpm <= float(goal.get("high", 999))
		"swing":
			return int(tune.swing) > 0
		"voices", "notes", "mix":
			var what: String = {"voices": "voice", "notes": "note", "mix": "volume"}[goal.kind]
			return rows.filter(func(row: int) -> bool: return tune.rows[row][what] != start.rows[row][what]).size() >= int(goal.least)
		"same", "other":
			var alike := rows.all(func(row: int) -> bool: return tune.patterns[pattern][row] == tune.patterns[int(goal.get("as", 0))][row])
			return alike == (goal.kind == "same")
		"chain":
			var kinds := {}
			for one: int in tune.chain:
				kinds[one] = true
			return tune.chain.size() >= int(goal.least) and kinds.size() >= int(goal.get("kinds", 1))
		"opens":
			var most := 0
			for one: int in tune.chain:
				most = maxi(most, Tune.notes_in(tune, one))
			return Tune.notes_in(tune, int(tune.chain[0])) < most
		"dial":
			var value: float = tune.dials.get(goal.key, 0.0)
			return value >= float(goal.get("low", -INF)) and value <= float(goal.get("high", INF))
		"heard":
			return int(heard.turns) >= int(goal.turns)
		"song":
			return int(heard.songs) >= 1
		"echo":
			var told := echo(goal, tune, 0)
			return told.right == told.of and told.extra == 0
	return false


static func _any(tune: Dictionary, pattern: int, rows: Array, step: int) -> bool:
	return rows.any(func(row: int) -> bool: return Tune.level(tune, pattern, row, step) > 0)


## How near a copy is: {right, of, extra}. How loud a note is doesn't count.
static func echo(goal: Dictionary, tune: Dictionary, pattern: int) -> Dictionary:
	var right := 0
	var of := 0
	var extra := 0
	for row: int in goal.rows:
		for step in (tune.patterns[pattern][row] as String).length():
			var asked := asks(goal, row, step)
			var there := Tune.level(tune, pattern, row, step) > 0
			of += int(asked)
			right += int(asked and there)
			extra += int(there and not asked)
	return {"right": right, "of": of, "extra": extra}


static func asks(goal: Dictionary, row: int, step: int) -> bool:
	var at: int = (goal.rows as Array).find(row)
	return at >= 0 and step < str(goal.lines[at]).length() and str(goal.lines[at])[step] == "x"
