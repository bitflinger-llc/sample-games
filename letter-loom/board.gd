extends Control
## What there is to do and what has been found: the goal, the stars, and every
## word as a chip. Scrolls when it is taller than its place.

const Marks := preload("res://layers/letter-loom/marks.gd")
const Cloth := preload("res://layers/letter-loom/cloth.gd")
const Weave := preload("res://layers/letter-loom/weave.gd")

const POINTS := 15.0
const HIGH := 23.0
const CELL := 13.5

var unit := 1.0
var tint := {}
var weave: Weave
var picking := -1                 # the hint choice the keys are on, or -1
var options: Array = []           # weave.choices() while picking
var timed := false                # the quick round: no goal, no blanks
var items: Array = []             # {rect, kind, ...}, in content space
var content := 0.0
var scrolled := 0.0
var pinned := 0.0                 # the goal and stars above this don't scroll
var _finger := -1
var _from := Vector2.ZERO
var _moved := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Lays the chips out again. `show` is a word to scroll to.
func refresh(show := "") -> void:
	items.clear()
	content = 0.0
	pinned = 0.0
	if weave == null:
		return
	if timed:
		_line("%d of %d everyday words%s" % [weave.found.size(), weave.targets.size(), "" if weave.extra.is_empty() else ", %d bonus" % weave.extra.size()], tint.accent)
		_chips(_sorted(weave.found), "found")
	else:
		var clues := []
		for task: Dictionary in weave.goal():
			if task.k == "clue" and not weave.rack.kind == "master":
				clues.append(task)
			else:
				_task(task, false)
		if weave.rule_text() != "":
			_line(weave.rule_text(), Color("cfc6ee"))
		for i in weave.star_tasks().size():
			_task(weave.star_tasks()[i], true, bool(weave.stars & (1 << i)))
		content += 4.0 * unit
		if size.y - content > 88.0 * unit:
			pinned = content
		for task: Dictionary in clues:
			_clue(task)
		if weave.linking():
			_links()
		elif weave.rack.kind == "hunt":
			_chips(weave.targets, "blank")
		else:
			var clued := {}
			for task: Dictionary in clues:
				for word: String in task.w:
					clued[word] = true
			var rest := weave.found.filter(func(word: String) -> bool: return not clued.has(word))
			rest += weave.shown.keys().filter(func(word: String) -> bool: return not clued.has(word) and not word in weave.found)
			_chips(_by_sets(rest) if weave.goal().any(func(task: Dictionary) -> bool: return task.k == "sets") else _sorted(rest), "found")
	if not weave.extra.is_empty():
		_chips(_sorted(weave.extra), "bonus")
	content += 2.0 * unit
	if show != "":
		for item: Dictionary in items:
			if item.get("word", "") == show:
				_reveal(item.get("row", item.rect))
	elif picking >= 0:
		for item: Dictionary in items:
			if item.get("pick", -1) == picking:
				_reveal(item.get("row", item.rect))
	scroll_by(0.0)


func _reveal(rect: Rect2) -> void:
	if rect.position.y < pinned - 0.5:
		return
	if rect.position.y - scrolled < pinned:
		scrolled = rect.position.y - pinned
	elif rect.end.y - scrolled > size.y:
		scrolled = rect.end.y - size.y


func scroll_by(amount: float) -> void:
	scrolled = clampf(scrolled + amount, 0.0, maxf(0.0, content - size.y))
	queue_redraw()


static func _sorted(words: Array) -> Array:
	var out := words.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool: return a < b if a.length() == b.length() else a.length() < b.length())
	return out


## Words that share their letters stand together, the fullest sets first.
static func _by_sets(words: Array) -> Array:
	var groups := Weave.grouped(_sorted(words)).values()
	groups.sort_custom(func(a: Array, b: Array) -> bool:
		if a.size() != b.size():
			return a.size() > b.size()
		return a[0] < b[0] if a[0].length() == b[0].length() else a[0].length() < b[0].length())
	var out := []
	for group: Array in groups:
		out.append_array(group)
	return out


func _pick_of(task: Dictionary) -> int:
	for i in options.size():
		if options[i].task == task and not task.is_empty():
			return i
	return -1


func _wrapped(words: String, w: float) -> float:
	return get_theme_default_font().get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, int(POINTS * unit)).y


func _line(words: String, colour: Color) -> void:
	var w := size.x - 8.0 * unit
	var h := maxf(HIGH * unit, _wrapped(words, w))
	items.append({"kind": "text", "rect": Rect2(4.0 * unit, content, w, h), "text": words, "colour": colour})
	content += h


func _task(task: Dictionary, star: bool, won := false) -> void:
	var now := weave.progress(task)
	var done: bool = won or (not star and (now[0] >= now[1] or weave.reached))
	var words := weave.describe(task)
	if now[1] > 1:
		words = "%d/%d  %s" % [now[1] if done else now[0], now[1], "words found" if task.k == "any" else words.trim_prefix("%d " % now[1])]
	elif task.k == "clue":
		words += " (%d letters)" % str(task.w[0]).length()
	elif star and task.k == "nohint" and weave.hints > 0 and not won:
		words += " (hint used)"
	var left := 26.0 * unit
	var w := size.x - left - 4.0 * unit
	var h := maxf(HIGH * unit, _wrapped(words, w))
	var sign_name := ("star" if done else "hollow") if star else ("tick" if done else "ring")
	items.append({"kind": "task", "rect": Rect2(left, content, w, h), "text": words, "sign": sign_name, "pick": _pick_of(task),
		"colour": tint.found if done and not star else (tint.accent if star else Jewel.PEARL)})
	content += h


func _clue(task: Dictionary) -> void:
	var word: String = task.w[0]
	for other: String in task.w:
		if other in weave.found or (weave.shown.has(other) and not word in weave.found):
			word = other
	var got := word in weave.found
	var chip := _chip_width(word.length())
	var left := chip + 10.0 * unit
	var w := size.x - left - 4.0 * unit
	var h := maxf((HIGH + 2.0) * unit, _wrapped(task.c, w))
	# The chip sits halfway down its clue's row, and scrolls with the row.
	items.append({"kind": "chip", "rect": Rect2(2.0 * unit, content + (h - (HIGH - 2.0) * unit) / 2.0, chip, (HIGH - 2.0) * unit), "word": word,
		"look": "found" if got else "blank", "pick": -1, "top": content, "row": Rect2(2.0 * unit, content, size.x - 6.0 * unit, h)})
	items.append({"kind": "text", "rect": Rect2(left, content, w, h), "text": task.c, "colour": tint.found if got else Jewel.PEARL, "pick": _pick_of(task)})
	content += h


func _chip_width(count: int) -> float:
	return (count * CELL + 8.0) * unit


func _chips(words: Array, look: String) -> void:
	if words.is_empty():
		return
	var x := 2.0 * unit
	var high := (HIGH - 2.0) * unit
	for word: String in words:
		var w := _chip_width(word.length()) + (10.0 * unit if look == "bonus" else 0.0)
		if x + w > size.x - 2.0 * unit:
			x = 2.0 * unit
			content += high + 3.0 * unit
		var pick := -1
		if look == "blank" and not word in weave.found:
			for i in options.size():
				if options[i].word == word:
					pick = i
		items.append({"kind": "chip", "rect": Rect2(x, content, w, high), "word": word, "pick": pick,
			"look": "found" if word in weave.found else ("blank" if look != "bonus" else "bonus")})
		x += w + 4.0 * unit
	content += high + 5.0 * unit


## A chain or a ladder: chips with arrows between, then what comes next.
func _links() -> void:
	var words := weave.chain.duplicate()
	var next := ""
	for word: String in weave.shown:
		if not word in weave.chain:
			next = word
	if next != "":
		words.append(next)
	var x := 2.0 * unit
	var high := (HIGH - 2.0) * unit
	for i in words.size():
		var w := _chip_width(str(words[i]).length())
		if x + w + (16.0 * unit if i < words.size() - 1 else 0.0) > size.x:
			x = 2.0 * unit
			content += high + 5.0 * unit
		items.append({"kind": "chip", "rect": Rect2(x, content, w, high), "word": words[i], "pick": -1, "look": "blank" if words[i] == next and i == words.size() - 1 else "found"})
		x += w
		if i < words.size() - 1:
			items.append({"kind": "sign", "sign": "arrow", "rect": Rect2(x, content, 16.0 * unit, high), "colour": tint.accent})
			x += 16.0 * unit
	content += (high if not words.is_empty() else 0.0) + 4.0 * unit
	var last: String = weave.chain[-1].to_upper() if not weave.chain.is_empty() else ""
	if not weave.ladder().is_empty():
		var to: String = weave.ladder().to.to_upper()
		_line("%s reached in %d steps" % [to, weave.chain.size() - 1] if last == to else "Now %s, going to %s" % [last, to], tint.accent)
	elif last == "":
		_line("Any word can start the chain", tint.accent)
	else:
		_line("%d linked. Next: starts with %s" % [weave.chain.size(), last.right(int(weave.chaining().over))], tint.accent)
	var loose := weave.found.filter(func(word: String) -> bool: return not word in weave.chain)
	if not weave.ladder().is_empty() and not loose.is_empty():
		_chips(_sorted(loose), "found")


# ----------------------------------------------------------------- fingers

func finger_down(finger: int, point: Vector2) -> void:
	_finger = finger
	_from = point
	_moved = false


func finger_moved(finger: int, point: Vector2, by: Vector2) -> void:
	if finger != _finger:
		return
	if point.distance_to(_from) > 8.0 * unit:
		_moved = true
	if _moved:
		scroll_by(-by.y)


## Gives back the hint choice nearest a tap, or -1.
func finger_up(finger: int, point: Vector2) -> int:
	if finger != _finger:
		return -1
	_finger = -1
	if _moved or picking < 0:
		return -1
	var best := -1
	var least := 60.0 * unit
	for item: Dictionary in items:
		if item.get("pick", -1) < 0:
			continue
		var rect: Rect2 = item.rect
		var at := point + Vector2(0, scrolled if _scrolls(item) else 0.0)
		var away := at.distance_to(at.clamp(rect.position, rect.end))
		if away < least:
			least = away
			best = item.pick
	return best


# ----------------------------------------------------------------- drawing

## What is on the board now: each item with the rect it is drawn in, after
## scrolling. Items below the pinned part move with the scroll, a row at a
## time: a row that has slid up into the pinned part is not drawn at all, so
## nothing that scrolls is ever drawn over the goal or another line.
func shown() -> Array:
	var out := []
	for item: Dictionary in items:
		var rect: Rect2 = item.rect
		if _scrolls(item):
			rect.position.y -= scrolled
			if float(item.get("top", item.rect.position.y)) - scrolled < pinned - 0.5:
				continue
		if rect.end.y < 0.0 or rect.position.y > size.y:
			continue
		out.append({"item": item, "rect": rect})
	return out


## Whether an item moves with the scroll. Rects keep 32-bit positions and
## `pinned` a 64-bit one, so the first row below the pinned part can come out a
## hair above it: compare with room to spare.
func _scrolls(item: Dictionary) -> bool:
	return float(item.get("top", item.rect.position.y)) >= pinned - 0.5


## Where the ink of a shown text item lies: its lines, centred in its rect.
func ink_of(item: Dictionary, rect: Rect2) -> Rect2:
	if not str(item.kind) in ["text", "task"]:
		return rect
	var lines := get_theme_default_font().get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, int(POINTS * unit))
	return Rect2(rect.position.x, rect.position.y + (rect.size.y - lines.y) / 2.0, lines.x, lines.y)


func _draw() -> void:
	var font := get_theme_default_font()
	var pixels := int(POINTS * unit)
	for each: Dictionary in shown():
		var item: Dictionary = each.item
		var rect: Rect2 = each.rect
		var pick: int = item.get("pick", -1)
		if picking >= 0 and pick >= 0:
			var on := pick == picking
			var frame := rect.grow(1.5 * unit)
			if on:
				draw_rect(frame, Color(tint.accent, 0.30))
			draw_rect(frame, tint.accent if on else Color(tint.accent, 0.45), false, (2.5 if on else 1.0) * unit)
		match str(item.kind):
			"text", "task":
				if item.has("sign"):
					Marks.sign_on(self, item.sign, Vector2(13.0 * unit, rect.position.y + HIGH * 0.5 * unit), 8.0 * unit, item.colour)
				var lines := font.get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, pixels)
				draw_multiline_string(font, Vector2(rect.position.x, rect.position.y + (rect.size.y - lines.y) / 2.0 + font.get_ascent(pixels)), item.text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, pixels, -1, item.colour)
			"sign":
				Marks.sign_on(self, item.sign, rect.get_center(), 6.0 * unit, item.colour)
			"chip":
				_draw_chip(font, pixels, rect, item)
	if content > size.y + 1.0:
		var part := (size.y - pinned) / (content - pinned)
		draw_rect(Rect2(size.x - 3.0 * unit, pinned + scrolled * part, 3.0 * unit, (size.y - pinned) * part), Color(tint.accent, 0.7))


func _draw_chip(font: Font, pixels: int, rect: Rect2, item: Dictionary) -> void:
	var word: String = item.word
	var look: String = item.look
	var words := word.to_upper() if look != "blank" else weave.masked(word)
	var thread: Color = Cloth.COLOURS[1 if look == "bonus" else clampi(word.length(), 2, 7)]
	if look != "blank":
		draw_rect(rect, Color(thread.darkened(0.72), 0.95))
		draw_rect(Rect2(rect.position, Vector2(3.0 * unit, rect.size.y)), thread)
	var x := rect.position.x + 5.0 * unit
	var base := rect.position.y + (rect.size.y + font.get_ascent(pixels) - font.get_descent(pixels)) / 2.0
	if look == "bonus":
		draw_string(font, Vector2(x - 1.0 * unit, base), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, thread)
		x += 10.0 * unit
	var cell := CELL * unit
	for i in words.length():
		if words[i] != "_":
			draw_string(font, Vector2(x + (i + 0.5) * cell - font.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x / 2.0, base), words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, Jewel.PEARL if look != "blank" else tint.accent)
		if look == "blank":
			draw_line(Vector2(x + i * cell + 1.5 * unit, rect.end.y - 3.0 * unit), Vector2(x + (i + 1) * cell - 1.5 * unit, rect.end.y - 3.0 * unit), Color("b3a8dc"), 1.6 * unit)
