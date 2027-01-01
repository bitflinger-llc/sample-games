extends RefCounted
## One rack being played: which words count, what they do for the goal, and
## what a hint gives. No pictures and no clock, so tests can play it too.

const NUMBERS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]

var rack := {}                    # the spec from racks.gd
var letters := ""                 # upper case
var targets: Array = []           # everyday words, lower case: goals are made of these
var shortest := 3
var found: Array = []             # everyday words found, in order
var extra: Array = []             # bonus words found, in order
var chain: Array = []             # the links of a chain, or the rungs of a ladder
var shown := {}                   # word -> how many of its letters hints gave away
var hints := 0                    # hints used in this attempt
var score := 0
var reached := false              # the goal has been met; it stays met
var stars := 0                    # bit 1 and bit 2

var _is_target := {}
var _is_bonus := {}


func setup(spec: Dictionary, everyday: Array, bonus: Array, fewest := 3) -> void:
	rack = spec
	letters = str(spec.letters).to_upper()
	shortest = fewest
	targets = everyday.filter(func(word: String) -> bool: return word.length() >= fewest)
	for word: String in targets:
		_is_target[word] = true
	for word: String in bonus:
		if word.length() >= fewest and not _is_target.has(word):
			_is_bonus[word] = true
	restart()


func restart() -> void:
	found.clear()
	extra.clear()
	chain.clear()
	shown.clear()
	hints = 0
	score = 0
	reached = false
	stars = 0
	if ladder().size() > 0:
		chain.append(ladder().from)


func is_target(word: String) -> bool:
	return _is_target.has(word)


func is_bonus(word: String) -> bool:
	return _is_bonus.has(word)


func goal() -> Array:
	return rack.get("goal", [])


func star_tasks() -> Array:
	return rack.get("stars", [])


## The chain task when this rack is a chain, or {}.
func chaining() -> Dictionary:
	for task: Dictionary in goal():
		if task.k == "chain":
			return task
	return {}


func ladder() -> Dictionary:
	for task: Dictionary in goal():
		if task.k == "ladder":
			return task
	return {}


func linking() -> bool:
	return not chaining().is_empty() or not ladder().is_empty()


# ------------------------------------------------------------ trying a word

## Tries `word` (any case). Gives back {kind, text, points}. The kinds:
## found, link, bonus are good; short, again, unknown, unfit are not.
func try_word(typed: String) -> Dictionary:
	var word := typed.to_lower()
	var big := typed.to_upper()
	if word.length() < shortest:
		return _no("short", "%s is too short: use %d letters or more" % [big, shortest])
	if linking() and word in chain:
		return _no("again", "%s is already in your %s" % [big, "ladder" if chaining().is_empty() else "chain"])
	if _is_bonus.has(word):
		if word in extra:
			return _no("again", "You already found %s" % big)
		extra.append(word)
		var gain := _score_word(word)
		return {"kind": "bonus", "points": gain, "text": "%s: bonus word, %d points" % [big, gain]}
	if not _is_target.has(word):
		return _no("unknown", "%s isn't in this game's list" % big)
	var kind := "found"
	if linking():
		var loose: bool = not ladder().is_empty() and word.length() != str(ladder().from).length()
		if not loose:
			var why := misfit(word)
			if why != "":
				return _no("unfit", why)
			chain.append(word)
			kind = "link"
			shown.clear()
	if word in found:
		if kind == "found":
			return _no("again", "You already found %s" % big)
		_judge()
		return {"kind": kind, "points": 0, "text": "%s is back in" % big}
	found.append(word)
	shown.erase(word)
	var points := _score_word(word)
	_judge()
	return {"kind": kind, "points": points, "text": "%s: %d points" % [big, points]}


func _no(kind: String, text: String) -> Dictionary:
	return {"kind": kind, "points": 0, "text": text}


func _score_word(word: String) -> int:
	score += word.length() * word.length()
	return word.length() * word.length()


## Why `word` can't be the next link or rung, or "".
func misfit(word: String) -> String:
	var big := word.to_upper()
	if not ladder().is_empty():
		var last: String = chain[-1]
		if last == ladder().to:
			return "The ladder is done. Undo a rung to try another way"
		var changed := 0
		for i in word.length():
			if word[i] != last[i]:
				changed += 1
		return "" if changed == 1 else "%s changes %d letters of %s. Change just one" % [big, changed, last.to_upper()]
	var task := chaining()
	if word.length() < int(task.get("min", 0)):
		return "Links here have %d letters or more" % int(task.min)
	if chain.is_empty():
		return ""
	var before: String = chain[-1]
	var end := before.right(int(task.over))
	if not word.begins_with(end):
		return "%s must start with %s, the end of %s" % [big, end.to_upper(), before.to_upper()]
	if task.get("climb", false) and word.length() < before.length():
		return "%s is shorter than %s. Links can't shrink" % [big, before.to_upper()]
	return ""


## Takes the last link away. Free, as often as wanted.
func undo() -> bool:
	if chain.size() <= (0 if ladder().is_empty() else 1):
		return false
	chain.pop_back()
	shown.clear()
	return true


## Latches the goal and the stars, so undoing a link never takes them away.
func _judge() -> void:
	var tasks := goal()
	if not reached and not tasks.is_empty() and tasks.all(func(task: Dictionary) -> bool: return met(task)):
		reached = true
	for i in star_tasks().size():
		var task: Dictionary = star_tasks()[i]
		if stars & (1 << i):
			continue
		if task.k == "nohint":
			if reached and hints == 0:
				stars |= 1 << i
		elif met(task):
			stars |= 1 << i


# ------------------------------------------------------------------- tasks

## Whether one word counts for a task that counts words.
func fits(task: Dictionary, word: String) -> bool:
	match str(task.k):
		"any": return true
		"len", "every": return word.length() == int(task.l)
		"min": return word.length() >= int(task.l)
		"seven": return word.length() == 7
		"start": return word.begins_with(task.s)
		"end": return word.ends_with(task.s)
		"has": return word.contains(task.s)
		"same": return word[0] == word[-1]
		"clue": return word in task.w
		"double":
			for i in word.length() - 1:
				if word[i] == word[i + 1]:
					return true
	return false


## How far a task has come: [have, need].
func progress(task: Dictionary, words: Array = found) -> Array:
	match str(task.k):
		"clue":
			return [mini(1, _count(task, words)), 1]
		"every":
			return [_count(task, words), _count(task, targets)]
		"sets":
			return [mini(full_sets(words, int(task.size)).size(), int(task.n)), int(task.n)]
		"acrostic":
			var starts := {}
			for word: String in words:
				starts[word[0].to_upper()] = true
			return [starts.size(), distinct_letters().size()]
		"chain":
			var closed: bool = chain.size() > 1 and str(chain[-1])[-1] == str(chain[0])[0]
			var most := int(task.n) if closed or not task.get("loop", false) else int(task.n) - 1
			return [mini(chain.size(), most), int(task.n)]
		"links":
			return [mini(chain.size(), int(task.n)), int(task.n)]
		"linked":
			return [mini(chain.filter(func(word: String) -> bool: return word.length() >= int(task.l)).size(), int(task.n)), int(task.n)]
		"ladder":
			return [1 if chain[-1] == task.to else 0, 1]
		"steps":
			return [1 if chain[-1] == ladder().to and chain.size() - 1 <= int(task.n) else 0, 1]
		"nohint":
			return [1 if hints == 0 else 0, 1]
	return [mini(_count(task, words), int(task.n)), int(task.n)]


func met(task: Dictionary) -> bool:
	var now := progress(task)
	return now[0] >= now[1]


func _count(task: Dictionary, words: Array) -> int:
	var count := 0
	for word: String in words:
		if fits(task, word):
			count += 1
	return count


func distinct_letters() -> Array:
	var out := []
	for letter in letters:
		if not letter in out:
			out.append(letter)
	return out


## The sorted letters of a word: the same for words that share them.
static func key_of(word: String) -> String:
	var parts := Array(word.split(""))
	parts.sort()
	return "".join(parts)


## key -> the words among `words` with those letters.
static func grouped(words: Array) -> Dictionary:
	var out := {}
	for word: String in words:
		var key := key_of(word)
		if not out.has(key):
			out[key] = []
		out[key].append(word)
	return out


static func full_sets(words: Array, size: int) -> Array:
	return grouped(words).values().filter(func(group: Array) -> bool: return group.size() >= size)


static func number(n: int) -> String:
	return NUMBERS[n] if n < NUMBERS.size() else str(n)


## A task in words.
func describe(task: Dictionary) -> String:
	var n := int(task.get("n", 1))
	match str(task.k):
		"any": return "Find %d words" % n
		"len": return "%d %s-letter words" % [n, number(int(task.l))]
		"every": return "Every %s-letter word" % number(int(task.l))
		"min": return "%d words of %d letters or more" % [n, int(task.l)]
		"seven":
			var all := _count(task, targets)
			if n < all:
				return "%s seven-letter %s" % ["A" if n == 1 else str(n), "word" if n == 1 else "words"]
			return ["", "The seven-letter word", "Both seven-letter words"][n] if n < 3 else "All %s seven-letter words" % number(n)
		"start": return "%d words that start with %s" % [n, str(task.s).to_upper()]
		"end": return "%d words that end in %s" % [n, str(task.s).to_upper()]
		"has": return ("%d words with %s in them" if str(task.s).length() == 1 else "%d words with %s side by side") % [n, _article(task.s)]
		"double": return "%d words with a double letter" % n
		"same": return "%d %s with the same first and last letter" % [n, "word" if n == 1 else "words"]
		"clue": return str(task.c)
		"sets":
			if int(task.size) == 2:
				return "%d pairs that share the same letters" % n
			return "%s of %s words with the same letters" % ["A set" if n == 1 else "%d sets" % n, number(int(task.size))]
		"acrostic":
			# In ABC order: the tiles' own order would spell the long word.
			var left := distinct_letters().filter(func(letter: String) -> bool: return not found.any(func(word: String) -> bool: return word.begins_with(letter.to_lower())))
			left.sort()
			return "A word starting with each letter%s" % ("" if left.is_empty() else " (left: %s)" % "".join(left))
		"chain":
			return "A chain of %d%s" % [n, " that ends on its first letter" if task.get("loop", false) else ""]
		"links": return "A chain of %d" % n
		"linked":
			return "%s of %d letters or more in the chain" % ["A word" if n == 1 else "%d words" % n, int(task.l)]
		"ladder": return "Turn %s into %s" % [str(task.from).to_upper(), str(task.to).to_upper()]
		"steps": return "Get there in %d steps or fewer" % n
		"nohint": return "Reach the goal with no hints"
	return ""


func _article(s: String) -> String:
	return s.to_upper() if s.length() > 1 else ("an " if s in "aefhilmnorsx" else "a ") + s.to_upper()


## The rule every word of this rack must keep, or "".
func rule_text() -> String:
	if not ladder().is_empty():
		return "Change one letter at a time. Every rung is a word."
	var task := chaining()
	if task.is_empty():
		return ""
	var text := "Start with the last %s of the word before." % ("letter" if int(task.over) == 1 else "TWO letters")
	if task.has("min"):
		text += " %d letters or more." % int(task.min)
	if task.get("climb", false):
		text += " Links can't get shorter."
	return text


# ------------------------------------------------------------------- hints

## What a hint may be asked for: each is {task, word}. In a word hunt every
## blank can be picked; elsewhere the player picks a task and the loom the word.
func choices() -> Array:
	var out := []
	if linking():
		var next := next_link()
		if next != "":
			out.append({"task": goal()[0], "word": next})
		return out
	var open := []
	for task: Dictionary in goal():
		if not met(task):
			open.append(task)
	if open.is_empty():
		for i in star_tasks().size():
			if not stars & (1 << i) and star_tasks()[i].k != "nohint":
				open.append(star_tasks()[i])
	if rack.get("kind", "") == "hunt":
		for word: String in targets:
			if not word in found:
				out.append({"task": {}, "word": word})
		return out
	for task: Dictionary in open:
		var word := _word_for(task)
		if word != "":
			out.append({"task": task, "word": word})
	return out


## A word not found yet that would help `task`: one already hinted at first,
## and otherwise a short one.
func _word_for(task: Dictionary) -> String:
	var fit := []
	if task.k == "sets":
		var have := grouped(found)
		var most := -1
		for group: Array in full_sets(targets, int(task.size)):
			var got: int = have.get(key_of(group[0]), []).size()
			if got < int(task.size) and got > most:
				most = got
				fit = group.filter(func(word: String) -> bool: return not word in found)
	else:
		var starts := {}
		for word: String in found:
			starts[word[0]] = true
		for word: String in targets:
			if word in found:
				continue
			if fits(task, word) or (task.k == "acrostic" and not starts.has(word[0])):
				fit.append(word)
	for word: String in fit:
		if shown.has(word) and not bare(word):
			return word
	return "" if fit.is_empty() else fit[0]


## Whether hints have given every letter of `word` away.
func bare(word: String) -> bool:
	return int(shown.get(word, 0)) >= word.length()


## The word with the letters hints gave away, and "_" for the rest.
func masked(word: String) -> String:
	var count := int(shown.get(word, 0))
	if not ladder().is_empty() and word.length() == str(chain[-1]).length() and count == 1:
		# A ladder's first hint says which letter to change.
		var out := ""
		for i in word.length():
			out += word[i] if word[i] == str(chain[-1])[i] else "_"
		return out.to_upper()
	return word.left(count).to_upper() + "_".repeat(maxi(0, word.length() - count))


## Gives away one more letter of `word`.
func give_hint(word: String) -> void:
	hints += 1
	var count := int(shown.get(word, 0)) + 1
	if not ladder().is_empty() and count == 2:
		count = word.length()
	shown[word] = mini(count, word.length())


## The next word on a way to the goal from here, or "" when there is none and
## a link has to be undone.
func next_link() -> String:
	if not ladder().is_empty():
		var way := climb_from(chain[-1])
		return way[1] if way.size() > 1 else ""
	var task := chaining()
	var need := int(task.n)
	if reached:
		for star: Dictionary in star_tasks():
			if star.k == "links":
				need = int(star.n)
		need = maxi(need, chain.size() + 1)
	var whole := extend_chain(chain, need, not reached)
	if whole.size() <= chain.size():
		return ""
	for word: String in shown:
		if whole[chain.size()] != word and not extend_chain(chain + [word], need, not reached).is_empty():
			return word
	return whole[chain.size()]


## The shortest way up the ladder from `start`, both ends included.
func climb_from(start: String) -> Array:
	var goal_word: String = ladder().to
	var from := {start: ""}
	var queue := [start]
	while not queue.is_empty():
		var word: String = queue.pop_front()
		if word == goal_word:
			var way := [word]
			while from[way[0]] != "":
				way.push_front(from[way[0]])
			return way
		for next: String in targets:
			if not from.has(next) and not next in chain and one_apart(word, next):
				from[next] = word
				queue.append(next)
	return []


static func one_apart(a: String, b: String) -> bool:
	if a.length() != b.length():
		return false
	var changed := 0
	for i in a.length():
		if a[i] != b[i]:
			changed += 1
	return changed == 1


## `start` grown to `need` links under the rack's rules, or [].
func extend_chain(start: Array, need: int, must_loop := true) -> Array:
	var task := chaining()
	var over := int(task.over)
	var by := {}
	for word: String in targets:
		if word.length() >= int(task.get("min", 0)):
			var head := word.left(over)
			if not by.has(head):
				by[head] = []
			by[head].append(word)
	var budget := [6000]
	return _extend(start.duplicate(), need, task, by, budget, must_loop and task.get("loop", false))


func _extend(links: Array, need: int, task: Dictionary, by: Dictionary, budget: Array, loop: bool) -> Array:
	if links.size() >= need and (not loop or str(links[-1])[-1] == str(links[0])[0]):
		return links
	budget[0] -= 1
	if budget[0] < 0 or links.size() > need + 3:
		return []
	var over := int(task.over)
	var next: Array = targets.filter(func(word: String) -> bool: return word.length() >= int(task.get("min", 0))) if links.is_empty() \
			else by.get(str(links[-1]).right(over), []).duplicate()
	# Words that leave the most ways on come first; when links may only grow,
	# the shortest do.
	next.sort_custom(func(a: String, b: String) -> bool:
		if task.get("climb", false) and a.length() != b.length():
			return a.length() < b.length()
		return by.get(a.right(over), []).size() > by.get(b.right(over), []).size())
	for word: String in next:
		if word in links or (task.get("climb", false) and not links.is_empty() and word.length() < str(links[-1]).length()):
			continue
		var whole := _extend(links + [word], need, task, by, budget, loop)
		if not whole.is_empty():
			return whole
	return []


# ----------------------------------------------------------- keeping it

func pack_state() -> Dictionary:
	return {"found": found.duplicate(), "extra": extra.duplicate(), "chain": chain.duplicate(),
		"shown": shown.duplicate(), "hints": hints, "reached": reached, "stars": stars}


## Puts a saved attempt back. Whatever doesn't belong to this rack is dropped,
## and the score is worked out again.
func unpack_state(state: Variant) -> void:
	restart()
	if not state is Dictionary:
		return
	for word: String in _strings(state.get("found")):
		if _is_target.has(word) and not word in found:
			found.append(word)
	for word: String in _strings(state.get("extra")):
		if _is_bonus.has(word) and not word in extra:
			extra.append(word)
	for word: String in found + extra:
		_score_word(word)
	if linking():
		var links := _strings(state.get("chain"))
		for i in links.size():
			if i == 0 and not ladder().is_empty():
				continue
			if not links[i] in found or links[i] in chain or misfit(links[i]) != "":
				break
			chain.append(links[i])
	var given: Variant = state.get("shown")
	if given is Dictionary:
		for word: Variant in given:
			var count: Variant = given[word]
			if word is String and _is_target.has(word) and not word in found and is_whole(count, 1, 7):
				shown[word] = mini(int(count), word.length())
	if is_whole(state.get("hints"), 0, 9999):
		hints = int(state.hints)
	hints = maxi(hints, shown.size())
	# Links that were undone may have met the goal or a star, and hints used
	# after the goal don't undo the no-hints star, so those are kept as said.
	var before: int = int(state.stars) if is_whole(state.get("stars"), 0, 3) else 0
	var was: bool = state.get("reached") is bool and state.reached and not found.is_empty()
	if linking():
		reached = was
	_judge()
	for i in star_tasks().size():
		var bit := 1 << i
		if before & bit and (reached if star_tasks()[i].k == "nohint" else linking() and not found.is_empty()):
			stars |= bit


static func _strings(list: Variant) -> Array:
	return list.filter(func(item: Variant) -> bool: return item is String) if list is Array else []


## A whole number, stored as an int or a float, between two others.
static func is_whole(value: Variant, low: int, high: int) -> bool:
	if value is int:
		return value >= low and value <= high
	return value is float and is_finite(value) and value == floorf(value) and value >= low and value <= high
