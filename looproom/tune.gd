extends RefCounted
## A tune, kept as plain data so it can be saved, copied and undone whole.
##
##   name      what the shelf calls it
##   bpm       beats a minute
##   swing     how late every second step comes, as a part of a step
##   rows      one {voice, note, volume, mute} for each row, volume 0 to 4
##   patterns  four grids, A to D: a line of text for each row, a digit for
##             each step. 0 is off, 1 soft, 2 plain and 3 loud
##   chain     the song: which pattern plays when, as numbers 0 to 3
##   dials     what the game's own dials are set to, by rule name

const PATTERNS := 4
const LETTERS := ["A", "B", "C", "D"]
const CHAIN_MOST := 16
const SWINGS := [0.0, 0.18, 0.33]
const FIRST := ["Amber", "Quiet", "Velvet", "Paper", "Silver", "Sleepy", "Rainy", "Lantern", "Copper", "Winter", "Tiny", "Midnight"]
const SECOND := ["street", "clock", "garden", "train", "kettle", "harbour", "stairs", "window", "parade", "river", "attic", "comet"]


static func empty_line(steps: int) -> String:
	return "0".repeat(steps)


static func empty_pattern(rows: int, steps: int) -> Array:
	var out: Array = []
	for i in rows:
		out.append(empty_line(steps))
	return out


## A grid from the rules' way of writing one: x is on, s soft, X loud.
static func read_pattern(lines: Array, rows: int, steps: int) -> Array:
	var out: Array = []
	for row in rows:
		var line := str(lines[row]) if row < lines.size() else ""
		var made := ""
		for step in steps:
			var mark := line[step] if step < line.length() else "."
			made += {"x": "2", "s": "1", "X": "3"}.get(mark, "0")
		out.append(made)
	return out


static func fresh(rows: Array, steps: int, bpm: float, first: Array, dials: Dictionary, named: String) -> Dictionary:
	var bands: Array = []
	for row: Dictionary in rows:
		bands.append({"voice": str(row.get("voice", "bell")), "note": int(row.get("note", 60)), "volume": 3, "mute": false})
	var patterns: Array = [read_pattern(first, rows.size(), steps)]
	while patterns.size() < PATTERNS:
		patterns.append(empty_pattern(rows.size(), steps))
	return {"name": named, "bpm": clampf(bpm, 40.0, 220.0), "swing": 0, "rows": bands, "patterns": patterns, "chain": [0], "dials": dials.duplicate()}


static func a_name(taken: Array) -> String:
	for i in 40:
		var made: String = "%s %s" % [FIRST[randi() % FIRST.size()], SECOND[randi() % SECOND.size()]]
		if not made in taken:
			return made
	return "Another tune"


static func level(tune: Dictionary, pattern: int, row: int, step: int) -> int:
	return int((tune.patterns[pattern][row] as String)[step])


static func put(tune: Dictionary, pattern: int, row: int, step: int, to: int) -> void:
	var line: String = tune.patterns[pattern][row]
	line[step] = str(to)
	tune.patterns[pattern][row] = line


static func notes_in(tune: Dictionary, pattern: int, rows: Array = []) -> int:
	var count := 0
	for row in (tune.patterns[pattern] as Array).size():
		if rows.is_empty() or row in rows:
			var line: String = tune.patterns[pattern][row]
			count += line.length() - line.count("0")
	return count


## What can be used of a tune from a save. Anything missing, or not what it
## should be, comes from `base`. Null when there is no tune there at all.
static func clean(from: Variant, base: Dictionary, voices: Array, dials: Array) -> Variant:
	if not from is Dictionary or not from.get("patterns") is Array:
		return null
	var out: Dictionary = base.duplicate(true)
	if from.get("name") is String and from.name.strip_edges() != "":
		out.name = str(from.name).left(40)
	out.bpm = clampf(_number(from.get("bpm"), base.bpm), 40.0, 220.0)
	out.swing = clampi(int(_number(from.get("swing"), 0)), 0, SWINGS.size() - 1)
	var rows: Variant = from.get("rows")
	for i in out.rows.size():
		if rows is Array and i < rows.size() and rows[i] is Dictionary:
			var row: Dictionary = rows[i]
			if row.get("voice") is String and row.voice in voices:
				out.rows[i].voice = row.voice
			out.rows[i].note = clampi(int(_number(row.get("note"), out.rows[i].note)), 24, 108)
			out.rows[i].volume = clampi(int(_number(row.get("volume"), 3)), 0, 4)
			out.rows[i].mute = row.get("mute") is bool and row.mute
	for p in PATTERNS:
		var lines: Variant = from.patterns[p] if p < from.patterns.size() else null
		for i in out.patterns[p].size():
			var steps: int = (out.patterns[p][i] as String).length()
			var line: String = lines[i] if lines is Array and i < lines.size() and lines[i] is String else ""
			var made := ""
			for step in steps:
				made += line[step] if step < line.length() and line[step] in "0123" else "0"
			out.patterns[p][i] = made
	var chain: Array = []
	if from.get("chain") is Array:
		for one in from.chain:
			if (one is int or one is float) and is_finite(one) and int(one) >= 0 and int(one) < PATTERNS and chain.size() < CHAIN_MOST:
				chain.append(int(one))
	out.chain = chain if not chain.is_empty() else [0]
	if from.get("dials") is Dictionary:
		for dial: Dictionary in dials:
			if from.dials.has(dial.key):
				out.dials[dial.key] = clampf(_number(from.dials[dial.key], out.dials.get(dial.key, dial.low)), dial.low, dial.high)
	return out


static func _number(value: Variant, other: float) -> float:
	return float(value) if (value is int or value is float) and is_finite(value) else other
