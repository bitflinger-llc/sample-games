extends RefCounted
## One show from its first question to its score, with no screen: what is
## asked, what an answer is worth, the helpers, and the goals. The screen in
## quiz.gd shows it, and the tests play thousands of these.

const THINGS := ["star", "heart", "moon", "drop", "leaf", "key", "boat"]
const COLOURS := ["red", "blue", "yellow", "white"]
const PLACES := {"middle": 4, "top_left": 0, "top_right": 2, "bottom_left": 6, "bottom_right": 8}
## Seconds on the clock, when the player has turned it on for the tour.
const CLOCKS := {"quiz": 20.0, "truth": 12.0, "gender": 8.0, "picture": 25.0, "order": 45.0, "odd": 20.0, "near": 35.0, "two": 25.0,
	"clues": 45.0, "missing": 20.0, "slip": 35.0, "spelling": 20.0, "chain": 20.0, "memory": 20.0}
const EXTRA_SECONDS := 15.0
const SPARKS := 10

var bank: RefCounted            # questions.gd
var words: RefCounted           # speak.gd
var show: Dictionary
var rng: RandomNumberGenerator
var seen: Dictionary            # ids asked before, kept from game to game
var clocked := false
var seconds := 0.0              # for each question, when `clocked`

var at := -1
var now := {}                   # the question on the screen
var score := 0
var points := 0
var base := 0                   # the points, split into their three parts
var speed := 0
var streak := 0
var best_streak := 0
var got := 0
var used := 0                   # helpers spent
var helpers := {"half": 1, "swap": 1, "time": 1}
var log_: Array = []            # every answer: {id, item, right, marks, given}
var doors: Array = []           # subjects still behind a door
var _drawn: Array = []
var actions: Array = []         # what was done, in order, to play it again after a restart
var _legacy_order := false      # replaying a save from before draws kept their order
var _takes: Array = []          # each draw: [ids, the dice after it]
var _replay: Array = []         # draws to give back while playing it again
var _dealt: Array = []          # ids drawn this round, so none comes twice
var _start := 0                 # the dice when the round began
var _extra := false
var _resuming := false
var _total := 0                 # the sum chain's running total
var _boards: Array = []


func begin(bank_: RefCounted, words_: RefCounted, show_: Dictionary, seen_: Dictionary, rng_: RandomNumberGenerator, extra := false) -> void:
	bank = bank_
	words = words_
	show = show_
	seen = seen_
	# The round has dice of its own, so what else uses the game's dice between
	# its steps can't change it, and it can be played again from where they began.
	rng = RandomNumberGenerator.new()
	if _resuming:
		rng.state = _start
	else:
		rng.seed = rng_.randi()
		_start = rng.state
	_extra = extra
	if extra:
		helpers = {"half": 2, "swap": 2, "time": 2}
	match show.kind:
		"doors":
			doors = bank.open_subjects()
			bank.shuffle(doors, rng)
		"sure":
			score = SPARKS
			_drawn = _some("quiz", show.count)
		"chain":
			_total = rng.randi_range(6, 15)
		"memory":
			pass
		"mix":
			for kind: String in show.mix:
				if kind == "chain" or kind == "memory":
					_drawn.append({"id": "", "kind": kind})
				else:
					_drawn.append_array(_take(bank.among(kind, [2, 3] if kind == "quiz" else [1, 2, 3]), 1))
		"quick":
			_drawn = _take(bank.quick, show.count)
		"second":
			_drawn = show.items
		_:
			_drawn = _some(show.kind, show.count)


## Draws questions, or while playing a round again gives back the ones it
## drew then, with the dice as they were after.
## With `ordered`, a new draw is put in the order it is asked: unseen before
## seen again, and within each the easy ones first. The order is kept with the
## draw, so playing it again asks them the same way.
func _take(from: Array, count: int, leave: Array = [], ordered := false) -> Array:
	var ids: Array
	if not _replay.is_empty():
		var was: Array = _replay.pop_front()
		ids = Array(was[0])
		rng.state = int(was[1])
		if ordered and _legacy_order:
			# Kept before draws were kept in order: they were sorted by level.
			ids.sort_custom(func(a: String, b: String) -> bool: return int(bank.items[a].level) < int(bank.items[b].level))
		# Kept again, so the next save can still play the round back to here.
		_takes.append([ids.duplicate(), rng.state])
	else:
		var unseen := {}
		for id: String in from:
			if not seen.has(id):
				unseen[id] = true
		ids = bank.draw(from, count, seen, rng, leave + _dealt, false).map(func(item: Dictionary) -> String: return item.id)
		if ordered:
			if unseen.is_empty() or ids.all(func(id: String) -> bool: return unseen.has(id)):
				unseen.clear()
			var level := func(id: String) -> int: return int(bank.items[id].level)
			ids.sort_custom(func(a: String, b: String) -> bool:
				if unseen.has(a) != unseen.has(b):
					return unseen.has(a)
				return level.call(a) < level.call(b))
		_takes.append([ids.duplicate(), rng.state])
	_dealt.append_array(ids)
	return ids.map(func(id: String) -> Dictionary: return bank.items[id])


## A show's questions, the easy ones first.
func _some(kind: String, count: int) -> Array:
	return _take(bank.among(kind, show.levels, show.subject), count, [], true)


func count() -> int:
	return show.count


## The most this show can score.
func top() -> int:
	match show.kind:
		"order", "doors":
			return show.count * 2
		"near":
			return show.count * 3
		"clues":
			return show.count * 4
		"sure":
			return SPARKS + show.count * 3
	return show.count


func over() -> bool:
	return at >= show.count


## On to the next question. A door or a wager is chosen first: then `now`
## holds only {"wait": "door"} or {"wait": "sure", ...} until `choose`.
func next() -> void:
	actions.append(["next"])
	at += 1
	if over():
		now = {}
		return
	match show.kind:
		"doors":
			now = {"wait": "door"}
		"sure":
			now = {"wait": "sure", "item": _drawn[at]}
		"chain":
			_ask(_chain(_total, 1 if at > 0 else 2))
		"memory":
			if at % 3 == 0:
				_boards.append(_board(at / 3))
			_ask(_recall(_boards[-1], at % 3))
		_:
			var item: Dictionary = _drawn[at]
			if item.kind == "chain":
				item = _chain(rng.randi_range(6, 15), 3, true)
			elif item.kind == "memory":
				item = _recall(_board(1), 0)
			_ask(item)


## Answers what `next` waits for: a door {"subject", "bold"} or a bet of 1 to 3.
func choose(what: Variant) -> void:
	actions.append(["choose", what])
	if now.get("wait") == "door":
		doors.erase(what.subject)
		var bold: bool = what.bold
		var from: Array = bank.among("quiz", [3] if bold else [1, 2], what.subject)
		var item: Dictionary = _take(from, 1)[0]
		_ask(item)
		now.bold = bold
	elif now.get("wait") == "sure":
		var bet := clampi(int(what), 1, 3)
		_ask(now.item)
		now.bet = bet


func _ask(item: Dictionary) -> void:
	# Seen once it is shown: what was drawn and never shown comes up again.
	if str(item.get("id", "")) != "" and bank.items.has(item.id):
		if not (_resuming and seen.has(item.id)):  # marked when it was first shown
			bank.mark_seen(seen, item.id)
	now = {"item": item, "kind": item.kind, "options": [], "clues": 1}
	if item.kind == "truth" or item.kind == "gender":
		now.options = [{"n": 0, "gone": false, "right": item.truth}, {"n": 1, "gone": false, "right": not item.truth}]
	elif item.has("options"):
		var rights := 2 if item.kind == "two" else 1
		for i in item.options.size():
			now.options.append({"n": i, "text": item.options[i], "right": i < rights, "gone": false})
		if item.kind == "slip":
			# These stay in the order the sentence has them.
			var sorted: Array = []
			for word: String in item.marked:
				sorted.append(now.options.filter(func(o: Dictionary) -> bool: return o.text == word)[0])
			now.options = sorted
		else:
			bank.shuffle(now.options, rng)
			if item.kind == "order" and range(4).all(func(i: int) -> bool: return now.options[i].n == i):
				now.options.reverse()
	if item.kind == "near":
		now.low = item.low
		now.high = item.high
	now.seconds = (seconds if seconds > 0.0 else float(CLOCKS.get(item.kind, 20.0))) if clocked else 0.0
	now.left = now.seconds


# ----------------------------------------------------------------- helpers

## Which helper `half` is for this question, or "" when it has none.
func half_kind() -> String:
	if not now.has("item") or helpers.half < 1 or now.get("halved", false) or show.kind in ["quick", "second"]:
		return ""
	match now.kind:
		"truth", "gender":
			return ""
		"two":
			return "one"
		"order":
			return "first"
		"near":
			return "narrow"
		"memory":
			return "look"
	return "half" if now.options.size() >= 4 else ""


func can_swap() -> bool:
	return now.has("item") and helpers.swap > 0 and now.kind != "memory" and not show.kind in ["quick", "second"]


func can_have_time() -> bool:
	return clocked and now.has("item") and helpers.time > 0 and not show.kind in ["quick", "second"]


func help_half() -> void:
	var kind := half_kind()
	if kind == "":
		return
	actions.append(["half"])
	helpers.half -= 1
	used += 1
	now.halved = true
	match kind:
		"half", "one":
			var wrong: Array = now.options.filter(func(o: Dictionary) -> bool: return not o.right)
			bank.shuffle(wrong, rng)
			for i in 2 if kind == "half" else 1:
				wrong[i].gone = true
		"narrow":
			# Half as wide, with the answer anywhere inside.
			var item: Dictionary = now.item
			var steps: int = (item.high - item.low) / item.step
			var wide := maxi(4, steps / 3)
			var spot: int = (item.answer - item.low) / item.step
			var from := clampi(spot - rng.randi_range(1, wide - 1), 0, steps - wide)
			now.low = item.low + from * item.step
			now.high = now.low + wide * item.step
	# "first" and "look" are shown by the screen.


func help_swap() -> void:
	if not can_swap():
		return
	actions.append(["swap"])
	helpers.swap -= 1
	used += 1
	var bold: Variant = now.get("bold")
	var bet: Variant = now.get("bet")
	var item: Dictionary = now.item
	if item.kind == "chain":
		_total = item.from
		_ask(_chain(item.from, item.ops, show.kind == "mix"))
	else:
		var levels: Array = [item.level] if show.kind in ["doors", "sure"] else show.get("levels", [1, 2, 3])
		var subject: String = item.subject if show.kind in ["doors", "sure"] else show.get("subject", "")
		var from: Array = bank.among(item.kind, levels, subject)
		var leave := _drawn.map(func(one: Dictionary) -> String: return one.id) + [item.id]
		if from.size() < 2 or from.all(func(id: String) -> bool: return leave.has(id)):
			from = bank.among(item.kind, [1, 2, 3])
		var other: Array = _take(from, 1, leave)
		if not other.is_empty():
			item = other[0]
		if at < _drawn.size():
			_drawn[at] = item
		_ask(item)
	if bold != null:
		now.bold = bold
	if bet != null:
		now.bet = bet


func help_time() -> void:
	if can_have_time():
		actions.append(["time"])
		helpers.time -= 1
		used += 1
		now.left += EXTRA_SECONDS
		now.seconds = maxf(now.seconds, now.left)


# ----------------------------------------------------------------- answers

## `given` is the place of the option chosen, two places for "pick two", the
## four places in order for "put in order", the number for "closest number",
## or null when the clock ran out. Says what it was worth.
func answer(given: Variant) -> Dictionary:
	actions.append(["answer", given, now.left])
	var item: Dictionary = now.item
	var kind: String = now.kind
	var marks := 0            # what this kind of question gives
	var right := false
	if given != null:
		match kind:
			"order":
				var placed: Array = given.map(func(i: int) -> int: return now.options[i].n)
				marks = order_marks(placed)
				right = marks == 2
			"two":
				right = given.size() == 2 and given.all(func(i: int) -> bool: return now.options[i].right)
				marks = 1 if right else 0
			"near":
				var off: int = absi(int(given) - int(item.answer))
				marks = 3 if off == 0 else 2 if off <= item.near else 1 if off <= item.far else 0
				right = marks >= 2
			"clues":
				right = now.options[given].right
				marks = 5 - now.clues if right else -1
			_:
				right = now.options[given].right
				marks = 1 if right else 0
	match show.kind:
		"doors":
			marks = (2 if now.bold else 1) if right else (-1 if now.bold else 0)
		"sure":
			marks = now.bet if right else -now.bet
		"mix", "second", "quick":
			marks = 1 if right else 0
	var before := score
	# A wrong guess at a clue always costs its point, or guessing would pay.
	score = maxi(1 if show.kind == "sure" else -99 if show.kind == "clues" else 0, score + marks)
	var quick_part := 0
	var gained := 0
	if right:
		streak += 1
		got += 1
		var share: float = clampf(now.left / now.seconds, 0.0, 1.0) if now.seconds > 0.0 else 0.0
		gained = int((100.0 + 100.0 * share) * mini(streak, 5))
		quick_part = int(100.0 * share)
		base += 100
		speed += quick_part
		points += gained
	else:
		streak = 0
	best_streak = maxi(best_streak, streak)
	now.done = true
	now.given = given
	now.right = right
	now.marks = marks
	now.change = score - before
	now.gained = gained
	now.speed = quick_part
	if kind == "chain":
		_total = item.answer
	log_.append({"id": item.get("id", ""), "item": item, "right": right, "marks": marks, "given": given, "clues": now.clues,
		"bold": now.get("bold", false), "bet": now.get("bet", 0), "options": now.options})
	return now


## 2 for all four in place, 1 when two neighbours are swapped, else 0.
static func order_marks(placed: Array) -> int:
	if placed.size() != 4:
		return 0
	if placed == [0, 1, 2, 3]:
		return 2
	for i in 3:
		var swapped := [0, 1, 2, 3]
		swapped[i] = i + 1
		swapped[i + 1] = i
		if placed == swapped:
			return 1
	return 0


func passed() -> bool:
	return over() and show.has("goal") and score >= show.goal


## Whether an aim, such as ["streak", 6], was met.
func met(aim: Array) -> bool:
	if not over():
		return false
	var n := int(aim[1]) if aim.size() > 1 and (aim[1] is int or aim[1] is float) else 0
	var tally := func(test: Callable) -> int: return log_.filter(test).size()
	match str(aim[0]):
		"nohelp":
			return used == 0
		"all":
			return got == show.count
		"streak":
			return best_streak >= n
		"score":
			return score >= n
		"exact":
			var full := 3 if show.kind == "near" else 2
			return tally.call(func(one: Dictionary) -> bool: return one.marks == full) >= n
		"nomiss":
			return log_.all(func(one: Dictionary) -> bool: return one.marks > 0)
		"early":
			return tally.call(func(one: Dictionary) -> bool: return one.right and one.clues <= 2) >= n
		"bold":
			return tally.call(func(one: Dictionary) -> bool: return one.right and one.bold) >= n
		"brave":
			return tally.call(func(one: Dictionary) -> bool: return one.right and one.bet == 3) >= n
	return false


# --------------------------------------------------------- made on the spot

## The next step, or steps, of the sum chain from `from`. The total itself is
## only said at the start.
func _chain(from: int, ops: int, whole := false) -> Dictionary:
	var said: Array = []
	var sums: Array = []
	var total := from
	if at <= 0 or whole:
		said.append(words.say("chain.start", {"n": words.num(from)}))
		ops -= 1
	var slips: Array = []
	for i in maxi(1, ops):
		var ways := ["add", "take"]
		if total <= 40:
			ways.append("double")
		if total % 2 == 0 and total >= 8:
			ways.append_array(["halve", "halve"])
		if total <= 25:
			ways.append("triple")
		if total < 12:
			ways.erase("take")
		if total > 80:
			ways.erase("add")
		var way: String = ways[rng.randi_range(0, ways.size() - 1)]
		var n := rng.randi_range(3, mini(19, total - 2)) if way == "take" else rng.randi_range(4, 19)
		var next_total := total
		match way:
			"add":
				next_total = total + n
				sums.append("%s + %s = %s" % [words.num(total), words.num(n), words.num(next_total)])
				slips.append_array([total + n + 10, total + n - 10, absi(total - n)])
			"take":
				next_total = total - n
				sums.append("%s − %s = %s" % [words.num(total), words.num(n), words.num(next_total)])
				slips.append_array([total - n + 10, total - n - 10, total + n])
			"double":
				next_total = total * 2
				sums.append("%s × 2 = %s" % [words.num(total), words.num(next_total)])
				slips.append_array([total * 2 + 2, total * 2 - 2, total + 2, total * 2 + 10])
			"triple":
				next_total = total * 3
				sums.append("%s × 3 = %s" % [words.num(total), words.num(next_total)])
				slips.append_array([total * 2, total * 3 + 3, total * 3 - 3, total * 3 + 10])
			"halve":
				next_total = total / 2
				sums.append("%s ÷ 2 = %s" % [words.num(total), words.num(next_total)])
				slips.append_array([total / 2 + 1, total / 2 - 1, total - 2, total / 2 + 5])
		said.append(words.say("chain." + way, {"n": words.num(n)}))
		total = next_total
	var options := [total]
	slips.reverse()
	slips.append_array([total + 1, total + 2, total - 1, total + 5, total + 3])
	var pick := slips.slice(0, 4)
	bank.shuffle(pick, rng)
	for slip: int in pick + slips.slice(4):
		if slip > 0 and not options.has(slip) and options.size() < 4:
			options.append(slip)
	return {"id": "", "kind": "chain", "subject": "numbers", "level": 2, "ask": " ".join(said), "from": from, "ops": 2 if at <= 0 and not whole else ops + (1 if whole else 0),
		"answer": total, "options": options.map(func(n: int) -> String: return words.num(n)), "why": "   ".join(sums)}


## A board of coloured things to remember: 9 places, some of them empty.
func _board(level: int) -> Array:
	var board: Array = []
	board.resize(9)
	var things := THINGS.duplicate()
	bank.shuffle(things, rng)
	# One kind twice or three times, the rest once each.
	var pile: Array = [things[0], things[0]]
	if level > 0:
		pile.append(things[0])
	pile.append_array(things.slice(1, 4 + mini(level, 1)))
	if level > 1:
		pile.append(things[1])
	var places := [0, 1, 2, 3, 5, 6, 7, 8]
	bank.shuffle(places, rng)
	places.push_front(4)
	bank.shuffle(pile, rng)
	for i in pile.size():
		board[places[i]] = {"thing": pile[i], "colour": COLOURS[rng.randi_range(0, 3)]}
	return board


## A question about a board. The first of each board comes with a look at it.
func _recall(board: Array, part: int) -> Dictionary:
	var there := board.filter(func(one: Variant) -> bool: return one != null)
	var tally := {}
	var tints := {}
	for one: Dictionary in there:
		tally[one.thing] = int(tally.get(one.thing, 0)) + 1
		tints[one.colour] = int(tints.get(one.colour, 0)) + 1
	var ask := ""
	var options: Array = []
	var why := ""
	match part:
		0:
			# How many of one kind.
			var thing: String = tally.keys()[rng.randi_range(0, tally.size() - 1)]
			for one: String in tally:
				if tally[one] > 1 and rng.randf() < 0.7:
					thing = one
			var n: int = tally[thing]
			ask = words.say("memory.count", {"things": words.say("count." + thing)})
			options = _numbers(n)
			why = words.many("memory.count_why", n)
		1:
			if rng.randf() < 0.5:
				var place: String = "middle"
				var names := PLACES.keys()
				bank.shuffle(names, rng)
				for one: String in names:
					if board[PLACES[one]] != null:
						place = one
				var here: String = board[PLACES[place]].thing
				ask = words.say("memory.where", {"place": words.say("place." + place)})
				options = [words.say("a." + here)]
				var others := THINGS.filter(func(one: String) -> bool: return one != here)
				bank.shuffle(others, rng)
				for one: String in others.slice(0, 3):
					options.append(words.say("a." + one))
				why = words.say("memory.where_why", {"thing": options[0], "place": words.say("place." + place)})
			else:
				var once := tally.keys().filter(func(one: String) -> bool: return tally[one] == 1)
				var thing: String = once[rng.randi_range(0, once.size() - 1)]
				var colour := ""
				for one: Dictionary in there:
					if one.thing == thing:
						colour = one.colour
				ask = words.say("memory.colour", {"thing": words.say("the." + thing)})
				options = [words.say("colour." + colour)]
				for one: String in COLOURS:
					if one != colour:
						options.append(words.say("colour." + one))
				why = words.say("memory.colour_why", {"thing": words.say("the." + thing), "colour": words.say("tint." + colour)})
				why = why.left(1).to_upper() + why.substr(1)
		_:
			if rng.randf() < 0.5:
				var gone := THINGS.filter(func(one: String) -> bool: return not tally.has(one))
				bank.shuffle(gone, rng)
				ask = words.say("memory.not")
				options = [words.say("a." + gone[0])]
				var had := tally.keys()
				bank.shuffle(had, rng)
				for one: String in had.slice(0, 3):
					options.append(words.say("a." + one))
				why = words.say("memory.not_why")
			else:
				var colour: String = COLOURS[rng.randi_range(0, 3)]
				var n: int = tints.get(colour, 0)
				ask = words.say("memory.tint", {"colour": words.say("tint." + colour)})
				why = why.left(1).to_upper() + why.substr(1)
				options = _numbers(n)
				why = words.many("memory.count_why", n)
	return {"id": "", "kind": "memory", "subject": "", "level": 2, "ask": ask, "options": options, "why": why, "board": board, "look": part == 0}


## `n` and three other numbers close to it.
func _numbers(n: int) -> Array:
	var near := [n - 1, n + 1, n + 2, n - 2, n + 3]
	var out := [n]
	for one: int in near:
		if one >= 0 and out.size() < 4:
			out.append(one)
	return out.map(func(one: int) -> String: return words.num(one))


## One more clue, for a clues question. Each costs a point if it is right.
func more_clue() -> void:
	if now.get("kind") == "clues" and now.clues < 4 and not now.get("done", false):
		actions.append(["clue"])
		now.clues += 1


# ----------------------------------------------------------------- restarts

## Enough to play this round again to where it is: the dice it began with,
## what it drew and what was done. Kept in the save after each answer.
func kept() -> Dictionary:
	var shown := {"id": show.id, "kind": show.kind, "count": show.count}
	if show.kind == "second":
		shown.items = show.items.map(func(item: Dictionary) -> String: return item.id)
	return {"show": shown, "start": _start, "extra": _extra, "clocked": clocked, "seconds": seconds,
		"takes": _takes.duplicate(true), "actions": actions.duplicate(true), "order": 2}


## Plays a kept round again, without the screen, to where it was. Nothing is
## scored twice: the player's records were kept when it was first played, and
## this only builds the round back. False when the save doesn't fit any more
## (questions or the show changed): the round is then dropped.
func again(bank_: RefCounted, words_: RefCounted, show_: Dictionary, seen_: Dictionary, rng_: RandomNumberGenerator, from: Dictionary) -> bool:
	var takes: Variant = from.get("takes")
	var done: Variant = from.get("actions")
	if not takes is Array or not done is Array or not (from.get("start") is int):
		return false
	for take: Variant in takes:
		if not take is Array or take.size() != 2 or not take[0] is Array or not take[1] is int:
			return false
		if not take[0].all(func(id: Variant) -> bool: return id is String and bank_.items.has(id)):
			return false
	clocked = from.get("clocked") == true
	seconds = float(from.get("seconds", 0.0)) if from.get("seconds") is float or from.get("seconds") is int else 0.0
	_start = from.start
	_resuming = true
	_replay = takes.duplicate(true)
	_legacy_order = from.get("order") != 2
	begin(bank_, words_, show_, seen_, rng_, from.get("extra") == true)
	for step: Variant in done:
		if not step is Array or step.is_empty() or over():
			return false
		match str(step[0]):
			"next":
				next()
			"choose":
				if not now.has("wait") or step.size() < 2:
					return false
				choose(step[1])
			"answer":
				if not now.has("item") or now.get("done", false) or step.size() < 3:
					return false
				now.left = float(step[2])
				answer(step[1])
			"half":
				help_half()
			"swap":
				help_swap()
			"time":
				help_time()
			"clue":
				more_clue()
			_:
				return false
	_resuming = false
	_legacy_order = false
	return _replay.is_empty() and at >= 0 and not over()
