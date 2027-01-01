extends RefCounted
## Which racks there are to play: the journey, the day's rack, the quick
## round's, and the ones a child brings in the `puzzles` rule.

const Words := preload("res://layers/letter-loom/words.gd")
const Racks := preload("res://layers/letter-loom/racks.gd")
const Weave := preload("res://layers/letter-loom/weave.gd")

const TILES := 7
const MOST_WORDS := 400

static var _cache := {}


## [everyday words, bonus words] of one of the game's own racks.
static func words_of(letters: String) -> Array:
	if not _cache.has(letters):
		var pair: Array = Words.RACKS[letters]
		_cache[letters] = [Array(str(pair[0]).split(" ", false)), Array(str(pair[1]).split(" ", false))]
	return _cache[letters]


## The three racks the game has always had, as the `puzzles` rule holds them.
static func classic() -> Array:
	return Words.CLASSIC.map(func(letters: String) -> Dictionary: return as_puzzle(letters))


static func as_puzzle(letters: String) -> Dictionary:
	var pair := words_of(letters)
	return {"letters": letters, "words": pair[0].duplicate(), "bonus": pair[1].duplicate()}


static func every_rack() -> Array:
	return (Words.CLASSIC + Words.JOURNEY + Words.DAILY).map(func(letters: String) -> Dictionary: return as_puzzle(letters))


## The puzzles of a rule that can be played, tidied: letters in upper case and
## at most seven, words in lower case, spellable and long enough, no repeats.
## A puzzle with nothing left in it is dropped.
static func tidy(rule: Variant, fewest: int) -> Array:
	var out := []
	if not rule is Array:
		return out
	for puzzle: Variant in rule:
		if not puzzle is Dictionary or not (puzzle.get("letters") is String or puzzle.get("letters") is StringName):
			continue
		var letters := ""
		for letter in str(puzzle.letters).to_upper():
			if letters.length() < TILES and letter.strip_edges() != "":
				letters += letter
		var seen := {}
		var words := _spellable(puzzle.get("words"), letters, fewest, seen)
		var bonus := _spellable(puzzle.get("bonus"), letters, fewest, seen)
		if letters.length() >= 2 and not words.is_empty():
			out.append({"letters": letters, "words": words, "bonus": bonus})
	return out


static func _spellable(list: Variant, letters: String, fewest: int, seen: Dictionary) -> Array:
	var out := []
	if not (list is Array or list is PackedStringArray):
		return out
	for item: Variant in list:
		if not (item is String or item is StringName) or out.size() >= MOST_WORDS:
			continue
		var word := str(item).strip_edges().to_lower()
		if word.length() < maxi(fewest, 1) or seen.has(word) or not can_spell(letters, word):
			continue
		seen[word] = true
		out.append(word)
	out.sort_custom(func(a: String, b: String) -> bool: return a < b if a.length() == b.length() else a.length() < b.length())
	return out


static func can_spell(letters: String, word: String) -> bool:
	var left := letters
	for letter in word.to_upper():
		var at := left.find(letter)
		if at < 0:
			return false
		left = left.erase(at)
	return true


## A plain word hunt for each puzzle: find two in five of its words (at most
## 20). Used when a child brings its own puzzles or a longer shortest word.
static func plain_journey(puzzles: Array) -> Array:
	var out := []
	var ids := {}
	for i in puzzles.size():
		var puzzle: Dictionary = puzzles[i]
		var id := "own-" + str(puzzle.letters).to_lower()
		while ids.has(id):
			id += "-"
		ids[id] = true
		var longest := 0
		for word: String in puzzle.words:
			longest = maxi(longest, word.length())
		out.append({
			"id": id, "letters": puzzle.letters, "chapter": i / 6, "at": i % 6,
			"of": mini(6, puzzles.size() - i / 6 * 6), "kind": "hunt",
			"goal": [{"k": "any", "n": clampi(ceili(puzzle.words.size() * 0.4), 1, 20)}],
			"stars": [{"k": "every", "l": longest}, {"k": "nohint"}],
			"words": puzzle.words, "bonus": puzzle.bonus, "look": i / 6 % 2,
		})
	return out


## The same rack for everyone on the same date. `day` counts days since 1970.
static func daily(day: int) -> Dictionary:
	var letters: String = Words.DAILY[posmod(day * 11 + 5, Words.DAILY.size())]
	var weave := Weave.new()
	var pair := words_of(letters)
	var count: int = pair[0].size()
	var goal := [{"k": "any", "n": clampi(count * 2 / 5, 9, 14)}]
	weave.setup({"letters": letters, "goal": goal}, pair[0], pair[1])
	# One pattern goes with it, picked by the date from those the rack can do.
	var dice := RandomNumberGenerator.new()
	dice.seed = day * 7919 + 17
	var can := []
	for task: Dictionary in _patterns(weave):
		var most: int = weave.progress({"k": task.k, "s": task.get("s", ""), "l": task.get("l", 0), "n": 99}, pair[0])[0]
		if most >= int(task.n) + 1:
			can.append(task)
	goal.append(can[dice.randi_range(0, can.size() - 1)])
	return {"id": "daily", "letters": letters, "chapter": posmod(day, 6), "at": posmod(day, 5), "of": 5, "kind": "daily",
		"goal": goal, "stars": [{"k": "seven", "n": 1}, {"k": "nohint"}]}


static func _patterns(weave: Weave) -> Array:
	var out := [{"k": "double", "n": 3}, {"k": "len", "l": 5, "n": 4}, {"k": "len", "l": 4, "n": 7}]
	for letter: String in weave.distinct_letters():
		out.append({"k": "start", "s": letter.to_lower(), "n": 4})
		out.append({"k": "end", "s": letter.to_lower(), "n": 5})
	return out


static func today() -> int:
	var now := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": now.year, "month": now.month, "day": now.day, "hour": 0, "minute": 0, "second": 0})) / 86400


static func date_words(day: int) -> String:
	var when := Time.get_date_dict_from_unix_time(day * 86400)
	return "%d %s" % [when.day, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(when.month) - 1]]
