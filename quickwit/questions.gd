extends RefCounted
## Reads the `questions` and `tour` rules, checks every row, and hands out
## questions so that none comes back before the rest of its list has been
## asked. A row it can't use is left out; the game goes on with the others.

const Tour := preload("tour.gd")

## What the `questions` rule holds when nobody changes it: one line each.
const CLASSIC := [
	["How many sides has a hexagon?", "Six", "Five", "Seven", "Eight"],
	["Which planet is nearest the Sun?", "Mercury", "Venus", "Mars", "Earth"],
	["What do honeybees make from nectar?", "Honey", "Silk", "Milk", "Amber"],
	["Which of these is a prime number?", "Seventeen", "Fifteen", "Twenty-one", "Twenty-seven"],
	["What is frozen water called?", "Ice", "Steam", "Dew", "Mist"],
	["How many strings has a violin?", "Four", "Five", "Six", "Three"],
	["Which of these animals is the tallest?", "Giraffe", "Elephant", "Ostrich", "Camel"],
	["What colour do you get when you mix blue and yellow paint?", "Green", "Purple", "Orange", "Pink"],
	["How many minutes are in two hours?", "120", "100", "90", "200"],
	["Which is the largest ocean?", "Pacific", "Atlantic", "Indian", "Arctic"],
	["What does a thermometer measure?", "Temperature", "Pressure", "Wind", "Weight"],
	["Which shape has no corners?", "Circle", "Triangle", "Square", "Kite"],
	["How many legs has a spider?", "Eight", "Six", "Ten", "Twelve"],
	["What is half of ninety?", "Forty-five", "Forty", "Fifty", "Thirty-five"],
]
## The lists whose rows are [id, subject, level, asked, right, wrong, wrong, wrong, reason].
const FOUR := ["odd", "missing", "spelling"]
## How each way of playing a show may be played. Anything else is refused.
const KINDS := ["quiz", "truth", "gender", "picture", "order", "odd", "near", "two", "clues", "missing", "slip", "spelling", "chain", "memory", "doors", "sure", "mix"]

var items := {}                 # id -> a question
var lists := {}                 # kind -> ids
## In `seen`: shown again near the end of the list, before it started again.
const AGAIN := 2

var quick: Array = []           # ids the quick quiz draws from
var subjects: Array = []        # in the order the tour gives them
var shows: Array = []           # the tour, or empty when there is none
var refused: Array = []         # what was left out, for the tests


## `asked` is the `questions` rule and `tour` the `tour` rule. The tour is
## only played when it belongs with the questions: see `with_tour`.
func read(asked: Variant, tour: Variant, with_tour: bool) -> void:
	if with_tour and tour is Dictionary:
		_read_tour(tour)
	if asked is Array:
		for row: Variant in asked:
			_read_line(row)
	if quick.is_empty():
		# Nothing in the rule could be asked. Better the classic quiz than none.
		for row: Array in CLASSIC:
			_read_line(row)


## Whether the tour goes with the questions the game now has: nobody replaced
## the questions, or whoever did replaced the tour too.
static func belongs(asked: Variant, tour: Variant, words_complete: bool) -> bool:
	if tour is Dictionary and tour != Tour.ALL:
		return true
	return asked is Array and asked == CLASSIC and tour is Dictionary and words_complete


# ------------------------------------------------------------------ reading

static func text(value: Variant) -> String:
	if value is String or value is StringName:
		return str(value).strip_edges()
	if value is int:
		return str(value)
	if value is float and is_finite(value):
		return str(int(value)) if value == floorf(value) and absf(value) < 1e15 else str(value)
	return ""


static func _whole(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floorf(value) and absf(value) < 1e12)


## The texts from `row[from]` on, `count` of them, or [] when one is missing
## or two are the same.
static func _texts(row: Array, from: int, count: int) -> Array:
	var out := []
	for i in range(from, from + count):
		var one := text(row[i]) if i < row.size() else ""
		if one == "" or out.has(one):
			return []
		out.append(one)
	return out


## One line of the `questions` rule: what is asked, the right answer, wrong
## ones, and if there is a sixth text, the reason.
func _read_line(row: Variant) -> void:
	if not row is Array or row.size() < 3:
		refused.append(row)
		return
	var ask := text(row[0])
	var right := text(row[1])
	var options := [right]
	for i in range(2, mini(row.size(), 5)):
		var wrong := text(row[i])
		if wrong != "" and not options.has(wrong):
			options.append(wrong)
	if ask == "" or right == "" or options.size() < 2:
		refused.append(row)
		return
	for id: String in quick:
		if items[id].ask == ask:
			return  # the tour asks this one already, and knows the reason
	_keep({"id": "q:" + ask.md5_text().left(12), "kind": "quiz", "subject": "", "level": 1, "ask": ask, "options": options,
		"why": text(row[5]) if row.size() > 5 else ""})


func _keep(item: Dictionary) -> void:
	if items.has(item.id):
		refused.append(item.id)
		return
	items[item.id] = item
	if item.subject != "" and not subjects.has(item.subject):
		subjects.append(item.subject)
	if not lists.has(item.kind):
		lists[item.kind] = []
	lists[item.kind].append(item.id)
	if item.kind == "quiz":
		quick.append(item.id)


func _read_tour(tour: Dictionary) -> void:
	var quiz: Variant = tour.get("quiz")
	if quiz is Dictionary:
		for subject: Variant in quiz:
			if quiz[subject] is Array:
				for row: Variant in quiz[subject]:
					var made := {}
					if row is Array and row.size() >= 7:
						made = _four("quiz", [row[0], subject] + row.slice(1))
					_try(made, row)
	for kind: String in ["truth", "gender", "picture", "order", "odd", "near", "two", "clues", "missing", "slip", "spelling"]:
		if tour.get(kind) is Array:
			for row: Variant in tour[kind]:
				_try(_row(kind, row) if row is Array and row.size() >= 5 else {}, row)
	if tour.get("shows") is Array:
		for show: Variant in tour.shows:
			var good := _show(show)
			if good.is_empty() or shows.any(func(had: Dictionary) -> bool: return had.id == good.id):
				refused.append(show)
			else:
				shows.append(good)


func _try(item: Dictionary, row: Variant) -> void:
	if item.is_empty():
		refused.append(row)
	else:
		_keep(item)


func _start(kind: String, row: Array) -> Dictionary:
	var id := text(row[0])
	var subject := text(row[1])
	if id == "" or subject == "" or not _whole(row[2]) or int(row[2]) < 1 or int(row[2]) > 3:
		return {}
	return {"id": id, "kind": kind, "subject": subject, "level": int(row[2]), "why": text(row[-1])}


## [id, subject, level, asked, right, wrong, wrong, wrong, reason]
func _four(kind: String, row: Array) -> Dictionary:
	var item := _start(kind, row)
	var options := _texts(row, 4, 4)
	if item.is_empty() or options.is_empty() or text(row[3]) == "":
		return {}
	item.ask = text(row[3])
	item.options = options
	if row.size() < 9:
		item.why = ""
	return item


func _row(kind: String, row: Array) -> Dictionary:
	if kind in FOUR:
		return _four(kind, row)
	if kind == "picture":
		if row.size() < 9 or not row[3] is Array or row[3].is_empty() or not row[3][0] is String:
			return {}
		var item := _four(kind, row.slice(0, 3) + row.slice(4))
		if not item.is_empty():
			item.pic = row[3]
		return item
	var item := _start(kind, row)
	if item.is_empty():
		return {}
	match kind:
		"truth", "gender":
			item.ask = text(row[3])
			if item.ask == "" or not row[4] is bool:
				return {}
			item.truth = row[4]
		"order":
			item.ask = text(row[3])
			item.options = _texts(row[4], 0, 4) if row[4] is Array else []
			if item.ask == "" or item.options.is_empty():
				return {}
		"two":
			item.ask = text(row[3])
			if item.ask == "" or row.size() < 7 or not row[4] is Array or not row[5] is Array:
				return {}
			item.options = _texts(row[4].slice(0, 2) + row[5].slice(0, 3), 0, 5)
			if item.options.is_empty():
				return {}
		"clues":
			item.clues = _texts(row[3], 0, 4) if row[3] is Array else []
			item.options = _texts(row, 4, 4)
			if item.clues.is_empty() or item.options.is_empty():
				return {}
			item.ask = ""
		"near":
			item.ask = text(row[3])
			if row.size() < 12 or item.ask == "":
				return {}
			for i in range(4, 10):
				if not _whole(row[i]):
					return {}
			item.answer = int(row[4])
			item.low = int(row[5])
			item.high = int(row[6])
			item.step = int(row[7])
			item.near = int(row[8])
			item.far = int(row[9])
			item.unit = text(row[10])
			if item.step < 1 or item.low >= item.high or item.answer < item.low or item.answer > item.high \
					or (item.answer - item.low) % item.step != 0 or item.near < 0 or item.far < item.near:
				return {}
		"slip":
			item.ask = text(row[3])
			var marked := marks(item.ask)
			if row.size() < 7 or marked.size() != 4 or not _whole(row[4]) or int(row[4]) < 0 or int(row[4]) > 3 or text(row[5]) == "":
				return {}
			item.wrong = int(row[4])
			item.fix = text(row[5])
			# The slip is what the player looks for, so it comes first here.
			item.options = [marked[item.wrong]]
			for i in 4:
				if i != item.wrong:
					item.options.append(marked[i])
			item.marked = marked
	return item


## The words between [ and ] in a sentence, in order.
static func marks(sentence: String) -> Array:
	var out := []
	for piece in sentence.split("[").slice(1):
		var end := piece.find("]")
		if end < 1 or out.has(piece.left(end)):
			return []
		out.append(piece.left(end))
	return out


## A show, made safe, or {} when it can't be played.
func _show(show: Variant) -> Dictionary:
	if not show is Dictionary or text(show.get("id")) == "" or not text(show.get("kind")) in KINDS:
		return {}
	var out := {"id": text(show.id), "kind": text(show.kind), "levels": [1, 2, 3], "subject": "", "aims": [], "mix": []}
	if not _whole(show.get("count")) or not _whole(show.get("goal")) or int(show.count) < 1 or int(show.count) > 30 or int(show.goal) < 1:
		return {}
	out.count = int(show.count)
	out.goal = int(show.goal)
	if show.get("levels") is Array:
		var levels: Array = show.levels.filter(func(level: Variant) -> bool: return _whole(level) and int(level) in [1, 2, 3])
		if not levels.is_empty():
			out.levels = levels.map(func(level: Variant) -> int: return int(level))
	if show.get("subject") is String:
		out.subject = show.subject
	if show.get("aims") is Array:
		for aim: Variant in show.aims.slice(0, 2):
			if aim is Array and not aim.is_empty() and aim[0] is String:
				out.aims.append(aim)
	match out.kind:
		"chain", "memory":
			pass
		"doors":
			if open_subjects().size() < out.count + 1:
				return {}
		"mix":
			for kind: Variant in show.get("mix", []) if show.get("mix") is Array else []:
				if kind is String and (kind in ["chain", "memory"] or lists.has(kind)):
					out.mix.append(kind)
			out.count = out.mix.size()
			if out.count < 1 or out.goal > out.count:
				return {}
		_:
			var from: String = "quiz" if out.kind == "sure" else out.kind
			if among(from, out.levels, out.subject).size() < out.count:
				return {}
	return out


## Subjects with enough quiz questions for a safe door and a bold one.
func open_subjects() -> Array:
	return subjects.filter(func(subject: String) -> bool:
		return not among("quiz", [1, 2], subject).is_empty() and not among("quiz", [3], subject).is_empty())


# --------------------------------------------------------------- handing out

## The ids of one kind at these levels, of one subject or of any ("").
func among(kind: String, levels: Array, subject := "") -> Array:
	return lists.get(kind, []).filter(func(id: String) -> bool:
		return items[id].level in levels and (subject == "" or items[id].subject == subject))


## Draws `count` ids from `from`, none of `leave`: every question not yet
## `seen` before any seen one, so nothing comes round again while another is
## still waiting. Only once every question in `from` has been seen does the
## history start again. When too few are unseen, the rest are the ones seen
## longest ago, and they come last. `mark` counts them seen at once; a round
## passes false and counts each when it is shown, so a round left early
## doesn't use up questions nobody saw.
func draw(from: Array, count: int, seen: Dictionary, rng: RandomNumberGenerator, leave: Array = [], mark := true) -> Array:
	var open := from.filter(func(id: String) -> bool: return not leave.has(id))
	if not open.is_empty() and open.all(func(id: String) -> bool: return seen.has(id)):
		# Every one has been seen: start the history again. One shown again
		# only because the list was running out already counts as seen anew.
		for id: String in from:
			if seen.get(id) is int:
				seen[id] = true
			else:
				seen.erase(id)
	var fresh := open.filter(func(id: String) -> bool: return not seen.has(id))
	shuffle(fresh, rng)
	var out: Array = fresh.slice(0, count)
	if out.size() < count:
		var order := seen.keys()
		var again := open.filter(func(id: String) -> bool: return not out.has(id))
		again.sort_custom(func(a: String, b: String) -> bool: return order.find(a) < order.find(b))
		out.append_array(again.slice(0, count - out.size()))
	if mark:
		for id: String in out:
			mark_seen(seen, id)
	return out.map(func(id: String) -> Dictionary: return items[id])


## Counts a question as seen. One seen before and shown again, as the list
## ran out, is marked AGAIN: when the history starts again it stays seen.
static func mark_seen(seen: Dictionary, id: String) -> void:
	seen[id] = AGAIN if seen.has(id) else true


static func shuffle(pile: Array, rng: RandomNumberGenerator) -> void:
	for i in range(pile.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = pile[i]
		pile[i] = pile[j]
		pile[j] = keep
