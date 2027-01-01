extends "ui.gd"
## The quiz on the screen: the title, the shows, each question and what came
## of it. What an answer is worth is worked out in round.gd, what is asked in
## questions.gd, and every word comes out of the `strings` rule by speak.gd.
##
## Keys: arrows, Tab, Enter or Space; 1 to 6 answer; H, S and M are the
## helpers, C the next clue; Esc or P pauses.

const Questions := preload("questions.gd")
const Round := preload("round.gd")
const Speak := preload("speak.gd")
const Progress := preload("progress.gd")
const Sounds := preload("sounds.gd")
const M := 16.0
const COLOURS := {"back": "17141f", "card": "4a3c96", "ink": "f0ecfa", "right": "2ee6c5", "wrong": "e3386b", "clock": "f6b93b"}
## Screens where a clock may run or an answer is awaited.
const PLAYING := ["doors", "sure", "look", "ask", "told"]
const LOOK_SECONDS := 15.0

var points: int:
	get:
		return round_.points if round_ != null else 0
var part := "quickwit"          # the name this game's save goes by
var bank := Questions.new()
var words := Speak.new()
var progress := Progress.new()
var sounds := Sounds.new()
var round_: RefCounted
var screen := "title"
var paused := false
var picks: Array = []           # options chosen so far, for two and in order
var value := 0                  # the number set, for closest number
var chosen := 0                 # the show picked on the list of shows

var _rng := RandomNumberGenerator.new()
var _last := {}                 # the show being played, to play it again
var _new_stars: Array = []
var _was_best := 0
var _look_left := 0.0
var _auto_left := 0.0
var _review := 0
var _review_back := "title"
var _mood := "ask"
var _quill := Rect2()
var _clock_bar := Rect2()
var _clock_said := 0
var _time := 0.0
var _bold_door := false
var _clued := -1.0


func _ready() -> void:
	_rng.randomize()
	var given: Variant = Variations.rule("colours")
	for key: String in COLOURS:
		var code := str(given.get(key, COLOURS[key])) if given is Dictionary else str(COLOURS[key])
		tint[key] = Color(code) if Color.html_is_valid(code) else Color(COLOURS[key])
	tint.ink = ink_on(tint.back, tint.ink)
	words.read(Variations.rule("strings"))
	var asked: Variant = Variations.rule("questions")
	var tour: Variant = Variations.rule("tour")
	bank.read(asked, tour, Questions.belongs(asked, tour, words.complete))
	progress.read(Variations.loaded(part), bank)
	calm = progress.settings.calm
	sounds.on = progress.settings.sound
	add_child(sounds)
	if not progress.newer:
		Variations.save_part(part, progress.write)
	_make_layers()
	chosen = maxi(0, progress.next_show(bank.shows))
	fresh()
	_carry_on()


## A round the app was closed in comes back where it was, paused: on the
## question, or on what was said about the answer just given.
func _carry_on() -> void:
	var kept: Dictionary = progress.playing
	if kept.is_empty() or progress.newer:
		return
	progress.playing = {}
	var about: Dictionary = kept.show
	var show := {}
	match str(about.get("kind", "")):
		"quick":
			show = quick_show()
		"second":
			var ids: Variant = about.get("items")
			if ids is Array and not ids.is_empty() and ids.all(func(id: Variant) -> bool: return id is String and bank.items.has(id)):
				show = {"id": "second", "kind": "second", "count": ids.size(), "items": ids.map(func(id: String) -> Dictionary: return bank.items[id])}
		_:
			for i in bank.shows.size():
				if bank.shows[i].id == about.get("id"):
					show = bank.shows[i]
					chosen = i
	if show.is_empty() or show.count != about.get("count"):
		return
	var again := Round.new()
	if not again.again(bank, words, show, progress.seen, _rng, kept):
		return
	_last = show
	round_ = again
	picks = []
	var now: Dictionary = round_.now
	if now.get("done", false):
		_mood = "glad" if now.right else "oops"
		_auto_left = 2.5 + (now.item.ask + _detail()).length() / 18.0
		go("told")
	elif now.has("wait"):
		glow = Color("7b4fe0") if now.wait == "door" else Pictures.colour_of(now.item.subject)
		go(now.wait + "s" if now.wait == "door" else "sure")
	else:
		_put()
	pause()


func save() -> void:
	if progress.newer:
		return
	progress.playing = round_.kept() if round_ != null and round_.at >= 0 and not round_.over() else {}
	var label := words.say("slot.quick", {"n": words.num(progress.quick.best)})
	if not bank.shows.is_empty():
		var done := bank.shows.filter(func(show: Dictionary) -> bool: return progress.won(show.id)).size()
		label = words.many("slot", done, {"n": done, "of": bank.shows.size(), "stars": progress.all_stars()})
	Variations.checkpoint(label if label != "" else words.old("points", [progress.quick.best]))


func go(where: String) -> void:
	screen = where
	_quill = Rect2()
	_clock_bar = Rect2()
	if where in ["title", "shows", "know", "settings", "second", "review"]:
		_mood = "ask"
		glow = Color("7b4fe0")
	fresh()


func go_back() -> void:
	if screen in PLAYING:
		if paused:
			resume()
		else:
			pause()
	elif screen == "review":
		go(_review_back)
	elif screen != "title":
		sounds.play("tap")
		go("title")


func lost_focus() -> void:
	if screen in PLAYING and not paused:
		pause()
	else:
		_shut = maxf(_shut, 0.2)
		_ready_for_press = false


func pause() -> void:
	paused = true
	fresh()


func resume() -> void:
	paused = false
	fresh()


# ----------------------------------------------------------------- playing

func quick_show() -> Dictionary:
	var asked: Variant = Variations.rule("round.questions", 8)
	var count := clampi(int(asked), 1, 50) if (asked is int or asked is float) and is_finite(asked) else 8
	return {"id": "quick", "kind": "quick", "count": mini(count, bank.quick.size())}


func quick_seconds() -> float:
	var asked: Variant = Variations.rule("answer.seconds", 10.0)
	return clampf(float(asked), 2.0, 60.0) if (asked is int or asked is float) and is_finite(asked) else 10.0


func begin(show: Dictionary) -> void:
	_last = show
	round_ = Round.new()
	round_.clocked = show.kind == "quick" or (progress.settings.clock and show.kind != "second")
	round_.seconds = quick_seconds() if show.kind == "quick" else 0.0
	round_.begin(bank, words, show, progress.seen, _rng, progress.shows.get(show.id, {}).get("fails", 0) >= 2)
	paused = false
	advance()


func begin_second() -> void:
	var ids: Array = progress.missed.slice(0, 10)
	begin({"id": "second", "kind": "second", "count": ids.size(), "items": ids.map(func(id: String) -> Dictionary: return bank.items[id])})


## The next question, or the result.
func advance() -> void:
	round_.next()
	picks = []
	_mood = "ask"
	if round_.over():
		_finish()
		return
	if round_.now.has("wait"):
		glow = Color("7b4fe0") if round_.now.wait == "door" else Pictures.colour_of(round_.now.item.subject)
		go(round_.now.wait + "s" if round_.now.wait == "door" else "sure")
	else:
		_put()
	save()


## Puts the question on the screen.
func _put() -> void:
	var item: Dictionary = round_.now.item
	picks = []
	glow = Pictures.colour_of(item.subject)
	_clock_said = 0
	if item.kind == "near":
		value = _middle()
	Variations.emit_event("question.asked", {"id": str(item.get("id", "")), "kind": str(item.kind), "subject": str(item.subject)})
	if item.kind == "memory" and item.look:
		_look_left = LOOK_SECONDS
		go("look")
	else:
		go("ask")


## Where a number starts: half way, on a step.
func _middle() -> int:
	var now: Dictionary = round_.now
	return now.low + (now.high - now.low) / now.item.step / 2 * now.item.step


func choose(what: Variant) -> void:
	sounds.play("tap")
	round_.choose(what)
	_put()
	save()


func pick(place: int) -> void:
	var now: Dictionary = round_.now
	if place < 0 or place >= now.options.size() or now.options[place].gone:
		return
	match now.kind:
		"order", "two":
			sounds.play("move")
			var most := 4 if now.kind == "order" else 2
			if picks.has(place):
				if now.kind == "order":
					picks = picks.slice(0, picks.find(place))
				else:
					picks.erase(place)
			elif picks.size() < most:
				picks.append(place)
			if picks.size() == most:
				focus = "check"
			rebuild()
		_:
			answer(place)


func check() -> void:
	match round_.now.kind:
		"near":
			answer(value)
		"order", "two":
			if picks.size() == (4 if round_.now.kind == "order" else 2):
				answer(picks.duplicate())


func answer(given: Variant) -> void:
	if screen != "ask" or round_.now.get("done", false):
		return
	var now: Dictionary = round_.answer(given)
	progress.answered(round_.log_[-1])
	# The answer and the round so far are kept now, so closing the app on what
	# is said about it loses neither.
	save()
	_mood = "glad" if now.right else "oops"
	sounds.play("right" if now.right else "time" if given == null else "wrong")
	_auto_left = 2.5 + (now.item.ask + _detail()).length() / 18.0
	go("told")
	if now.right:
		burst(Vector2(L.x * (0.25 if wide else 0.5), L.y * 0.62), [Pictures.CITRINE, Pictures.AQUA, Pictures.RUBY, Color.WHITE], 18 + 4 * mini(round_.streak, 5))
		if round_.clocked:
			pop("+" + words.num(now.gained), Vector2(L.x * (0.75 if wide else 0.5), L.y * 0.4), tint.clock)
	Variations.emit_event("question.answered", {"right": now.right, "streak": round_.streak, "points": round_.points})


func _finish() -> void:
	_new_stars = []
	var show: Dictionary = round_.show
	var passed: bool = round_.passed()
	if show.kind == "quick":
		_was_best = progress.quick.best
		progress.quick.best = maxi(progress.quick.best, round_.points)
		progress.quick.right = maxi(progress.quick.right, round_.got)
		progress.quick.rounds += 1
	elif show.kind != "second":
		_was_best = progress.shows.get(show.id, {}).get("best", 0)
		_new_stars = progress.ended(round_)
	var good: bool = passed or (not show.has("goal") and round_.got * 2 >= show.count)
	_mood = "glad" if good else "oops"
	glow = Color("2ee6c5") if good else Color("7b4fe0")
	sounds.play("passed" if good else "failed")
	save()
	Variations.emit_event("round.ended", {"points": round_.points, "right": round_.got})
	if show.has("goal"):
		Variations.emit_event("show.ended", {"show": show.id, "score": round_.score, "goal": show.goal, "passed": passed, "stars": progress.stars(show.id)})
	go("result")
	if good:
		burst(Vector2(L.x * (0.25 if wide else 0.5), L.y * 0.25), [Pictures.CITRINE, Pictures.AQUA, Pictures.RUBY, Color.WHITE], 44)


func leave() -> void:
	paused = false
	round_ = null
	save()
	go("title")


func help(which: String) -> void:
	match which:
		"half":
			var kind: String = round_.half_kind()
			if kind == "":
				return
			round_.help_half()
			sounds.play("clue")
			if kind == "first":
				for i in 4:
					if round_.now.options[i].n == 0:
						picks = [i]
			elif kind == "narrow":
				value = _middle()
			elif kind == "look":
				_look_left = LOOK_SECONDS
				go("look")
				return
			picks = picks.filter(func(i: int) -> bool: return not round_.now.options[i].gone)
			rebuild()
		"swap":
			if round_.can_swap():
				round_.help_swap()
				sounds.play("clue")
				_put()
		"time":
			if round_.can_have_time():
				round_.help_time()
				sounds.play("clue")
				rebuild()


func more_clues() -> void:
	if round_.now.kind == "clues" and round_.now.clues < 4 and not round_.now.get("done", false):
		if _time - _clued < 0.35:
			return  # the second tap of two shouldn't cost a point
		_clued = _time
		round_.more_clue()
		sounds.play("clue")
		rebuild()


func set_value(to: int) -> void:
	var now: Dictionary = round_.now
	var was := value
	value = clampi(to, now.low, now.high)
	if value != was:
		sounds.play("move")
		rebuild()


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	if paused or round_ == null:
		return
	if screen == "ask" and round_.now.seconds > 0.0:
		round_.now.left -= delta
		var said := int(ceilf(round_.now.left))
		if said <= 3 and said != _clock_said and said > 0:
			sounds.play("tick")
		_clock_said = said
		_live.queue_redraw()
		if round_.now.left <= 0.0:
			round_.now.left = 0.0
			answer(null)
	elif screen == "look" and round_.clocked:
		_look_left -= delta
		_live.queue_redraw()
		if _look_left <= 0.0:
			go("ask")
	elif screen == "told" and progress.settings.auto and _ready_for_press:
		_auto_left -= delta
		if _auto_left <= 0.0:
			advance()


func key_pressed(code: int) -> bool:
	if paused:
		if code == KEY_P:
			resume()
			return true
		return false
	if code == KEY_P and screen in PLAYING:
		pause()
		return true
	var digit := code - KEY_1 if code >= KEY_1 and code <= KEY_9 else code - KEY_KP_1 if code >= KEY_KP_1 and code <= KEY_KP_9 else -1
	if screen == "sure" and digit in [0, 1, 2]:
		choose(digit + 1)
		return true
	if screen != "ask":
		return false
	var now: Dictionary = round_.now
	if digit >= 0 and now.kind != "near":
		pick(digit)
		return true
	if now.kind == "near":
		var way := -1 if code in [KEY_LEFT, KEY_MINUS] else 1 if code in [KEY_RIGHT, KEY_PLUS, KEY_EQUAL] else 0
		if way != 0:
			repeat_key(code, func() -> void: set_value(value + way * now.item.step))
			return true
		if code in [KEY_PAGEUP, KEY_PAGEDOWN]:
			repeat_key(code, func() -> void: set_value(value + (1 if code == KEY_PAGEUP else -1) * _stride()))
			return true
	match code:
		KEY_H:
			help("half")
		KEY_S:
			help("swap")
		KEY_M:
			help("time")
		KEY_C:
			more_clues()
		_:
			return false
	return true


## The larger step of the closest-number buttons.
func _stride() -> int:
	var now: Dictionary = round_.now
	return now.item.step * (5 if (now.high - now.low) / now.item.step <= 60 else 10)


func focus_moved(id: String) -> void:
	sounds.play("move")
	if screen == "shows" and id.begins_with("show"):
		chosen = int(id.substr(4))
		rebuild()


# ------------------------------------------------------------------ screens

func build() -> void:
	_quill = Rect2()
	_clock_bar = Rect2()
	if paused:
		_build_pause()
		return
	match screen:
		"title": _build_title()
		"shows": _build_shows()
		"card": _build_card()
		"doors": _build_doors()
		"sure": _build_sure()
		"look": _build_look()
		"ask", "told": _build_question()
		"result": _build_result()
		"review": _build_review()
		"know": _build_know()
		"second": _build_second()
		"settings": _build_settings()


## A round button in the corner, and the screen's name beside it.
func _head(title: String, act: Callable, sign_ := "back") -> void:
	push("back", Rect2(M, 12, 50, 50), "", act, {"sign": sign_, "round": 25.0})
	if title != "":
		text(title, Rect2(M + 62, 12, L.x - M * 2 - 62, 46), 26, {"bold": true})


## Boxes in rows: `n` of them, `across` a row, in `area`, `gap` apart.
static func _grid(area: Rect2, n: int, across: int, gap: float, tallest := 1000.0) -> Array:
	var down := int(ceilf(float(n) / across))
	var one := Vector2((area.size.x - gap * (across - 1)) / across, minf(tallest, (area.size.y - gap * (down - 1)) / down))
	return range(n).map(func(i: int) -> Rect2: return Rect2(area.position + Vector2((i % across) * (one.x + gap), (i / across) * (one.y + gap)), one))


func _build_title() -> void:
	var name_ := words.say("title")
	if name_ == "":
		name_ = str(Variations.layers[-1].name) if not Variations.layers.is_empty() else ""
		for layer: Dictionary in Variations.layers:
			if layer.slug == part:
				name_ = str(layer.name)
	var has_tour := not bank.shows.is_empty()
	var art_side := Rect2(M, M, L.x * 0.46 - M, L.y - M * 2) if wide else Rect2(M, 24, L.x - M * 2, L.y * 0.40 - 24)
	var side := Rect2(L.x * 0.48, M, L.x * 0.52 - M, L.y - M * 2) if wide else Rect2(M, L.y * 0.40, L.x - M * 2, L.y * 0.60 - M)
	var name_h := 64.0
	text(name_, Rect2(art_side.position, Vector2(art_side.size.x, name_h)), 50, {"bold": true, "align": "centre"})
	var y := art_side.position.y + name_h
	if has_tour:
		text(words.say("title.tour"), Rect2(art_side.position.x, y, art_side.size.x, 28), 20, {"align": "centre", "colour": Color("d9ccff")})
		y += 30
		if progress.all_stars() > 0:
			var most := 0
			for show: Dictionary in bank.shows:
				most += 1 + show.aims.size()
			text(words.say("title.stars", {"n": progress.all_stars(), "of": most}), Rect2(art_side.position.x, y, art_side.size.x, 26), 18, {"align": "centre", "colour": Pictures.CITRINE})
			y += 28
	_quill = Rect2(art_side.position.x, y, art_side.size.x, art_side.end.y - y - 6)
	if progress.newer:
		var note := words.say("title.newer")
		if note != "":
			var h := measure(note, art_side.size.x - 20, 17).y + 14
			var at := Rect2(art_side.position.x, art_side.end.y - h, art_side.size.x, h)
			box(at, Color("5a2036"))
			text(note, at.grow_individual(-10, -4, -10, -4), 17, {"on": Color("5a2036"), "align": "centre"})
			_quill.size.y -= h + 6
	var rows: Array = []
	if has_tour:
		var at := progress.next_show(bank.shows)
		var sub := "" if at < 0 else words.say("title.show", {"n": at + 1, "name": words.say("show." + bank.shows[at].id)})
		var fresh_ := progress.shows.is_empty()
		rows.append([["continue", words.say("title.begin" if fresh_ else "title.continue"), "play", sub, func() -> void: _continue(), true]])
	var best: String = words.say("title.quick_best", {"n": words.num(progress.quick.best)}) if progress.quick.best > 0 else words.say("title.quick_new")
	rows.append([["quick", words.say("title.quick"), "clock" if has_tour else "play", best, func() -> void: _open_quick(), not has_tour]])
	var small: Array = []
	if has_tour:
		small.append(["shows", words.say("title.shows"), "shows", "", func() -> void: go("shows"), false])
	if words.has("title.second"):
		small.append(["second", words.say("title.second") + ("" if progress.missed.is_empty() else "\u00a0(%s)" % words.num(progress.missed.size())), "second", "", func() -> void: go("second"), false])
	elif not progress.missed.is_empty():
		small.append(["second", words.num(progress.missed.size()), "second", "", func() -> void: go("second"), false])
	if has_tour:
		small.append(["know", words.say("title.know"), "know", "", func() -> void: go("know"), false])
	small.append(["settings", words.say("title.settings"), "settings", "", func() -> void: go("settings"), false])
	for i in range(0, small.size(), 2):
		rows.append(small.slice(i, i + 2))
	var gap := 12.0
	var hint_h := 26.0 if wide and words.has("keys.move") else 0.0
	var heights: Array = rows.map(func(row: Array) -> float: return 74.0 if row.size() == 1 and row[0][3] != "" or row[0][0] == "quick" or row[0][0] == "continue" else 60.0)
	var want: float = heights.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + gap * (rows.size() - 1)
	var squeeze := minf(1.0, (side.size.y - hint_h - gap * (rows.size() - 1)) / (want - gap * (rows.size() - 1)))
	y = side.position.y + maxf(0.0, (side.size.y - hint_h - want) * (0.5 if wide else 0.35))
	for r in rows.size():
		var row: Array = rows[r]
		var h: float = heights[r] * squeeze
		var w := (side.size.x - gap * (row.size() - 1)) / row.size()
		for i in row.size():
			var it: Array = row[i]
			var how := {"sign": it[2], "sub": it[3], "first": it[5], "tight": row.size() > 1, "want": 19.0 if row.size() > 1 else 21.0}
			if it[5]:
				how.fill = tint.clock
				how.want = 25.0
			push(it[0], Rect2(side.position.x + i * (w + gap), y, w, h), it[1], it[4], how)
		y += h + gap
	if hint_h > 0.0:
		text(words.say("keys.move"), Rect2(side.position.x, side.end.y - hint_h, side.size.x, hint_h), 17, {"align": "centre", "colour": Color("cfc6ea")})


func _continue() -> void:
	sounds.play("tap")
	var at := progress.next_show(bank.shows)
	if at < 0:
		go("shows")
		return
	chosen = at
	_last = bank.shows[at]
	go("card")


func _open_quick() -> void:
	sounds.play("tap")
	if words.has("card.quick"):
		_last = quick_show()
		go("card")
	else:
		begin(quick_show())


func _goal_text(show: Dictionary) -> String:
	var probe := Round.new()
	probe.show = show
	if show.kind == "sure":
		return words.say("goal.sparks", {"n": show.goal})
	if probe.top() != show.count:
		return words.say("goal.score", {"n": show.goal, "of": probe.top()})
	return words.say("goal.right", {"n": show.goal, "of": show.count})


func _aim_text(aim: Array, show: Dictionary) -> String:
	var key := "aim." + str(aim[0])
	if aim[0] == "exact":
		key += "." + str(show.kind)
	return words.say(key, {"n": aim[1] if aim.size() > 1 else 0})


## The goal and the two aims, each with its star. `bits` says which are won.
func _stars(show: Dictionary, area: Rect2, bits: int, on: Color, fresh_: Array = []) -> void:
	var lines := [words.say("card.goal", {"goal": _goal_text(show)})]
	for aim: Array in show.aims:
		lines.append(_aim_text(aim, show))
	var h := area.size.y / lines.size()
	for i in lines.size():
		var won := bits >> i & 1 == 1
		var at := Rect2(area.position.x + 34, area.position.y + i * h, area.size.x - 34, h)
		var ink := ink_on(on, Pictures.CITRINE)
		var new_ := i < fresh_.size() and bool(fresh_[i])
		art(Rect2(area.position.x, at.position.y, 28, h), func(ci: CanvasItem, spot: Rect2) -> void:
			if new_:
				ci.draw_circle(spot.get_center(), 14 * u, Color(ink, 0.3), true, -1.0, true)
			Pictures.sign_(ci, "star" if won else "star_off", spot.get_center(), 12 * u, ink if won else Color(ink, 0.8)))
		# The word goes where it leaves the goal on its line. The ring is always there.
		var said := words.say("end.new")
		var wide_ := measure(said, 9999, 18, true).x + 4
		if new_ and said != "" and measure(lines[i], 9999, 18).x < at.size.x - wide_ - 8:
			text(said, Rect2(area.end.x - wide_, at.position.y, wide_, h), 18, {"bold": true, "on": on, "colour": Pictures.CITRINE, "align": "right"})
			at.size.x -= wide_ + 6
		text(lines[i], at, 20 if h > 34 else 18, {"on": on})


## What a show is about, before it starts: the whole screen for the next
## show, or for the quick quiz.
func _build_card() -> void:
	var show := _last
	var quick: bool = show.kind == "quick"
	_head(words.say("title.quick") if quick else words.say("card.show", {"n": chosen + 1, "of": bank.shows.size()}), func() -> void: _tap_to("title"))
	var card := Rect2(M, 74, L.x - M * 2, L.y - 74 - M - 72)
	box(card, tint.card)
	var in_ := card.grow(-16)
	var pic := Rect2(in_.position, Vector2(in_.size.x * 0.3, in_.size.y)) if wide else Rect2(in_.position, Vector2(in_.size.x, clampf(card.size.y * 0.42 - 150, 80, 170)))
	art(pic, func(ci: CanvasItem, spot: Rect2) -> void:
		var r := minf(spot.size.x, spot.size.y) * 0.42
		ci.draw_circle(spot.get_center(), r * 1.1, Color(tint.back, 0.55), true, -1.0, true)
		Pictures.sign_(ci, "clock" if quick else show.kind, spot.get_center(), r * 0.62, Pictures.CITRINE))
	var body := Rect2(in_.position.x + in_.size.x * 0.34, in_.position.y, in_.size.x * 0.66, in_.size.y) if wide else Rect2(in_.position.x, pic.end.y + 8, in_.size.x, in_.end.y - pic.end.y - 8)
	var y := body.position.y
	if not quick:
		text(words.say("show." + show.id), Rect2(body.position.x, y, body.size.x, 40), 28, {"bold": true, "on": tint.card, "align": "left" if wide else "centre"})
		y += 44
	var rule := words.say("card.quick", {"n": show.count, "s": words.num(int(quick_seconds()))}) if quick else words.say("show." + show.id + ".rule")
	var foot := 0.0 if quick else 90.0 if card.size.y < 560 else 126.0
	var lines: Array = []
	if not quick:
		var twice: bool = progress.shows.get(show.id, {}).get("fails", 0) >= 2
		# Only the helpers this show offers: true-or-false has nothing to take
		# away, and a memory board can't be swapped.
		if not show.kind in ["truth", "gender"]:
			lines.append(words.say("card.half"))
		if show.kind != "memory":
			lines.append(words.say("card.swap"))
		if progress.settings.clock:
			lines.append(words.say("card.time"))
		lines.append(words.say("card.twice" if twice else "card.once"))
	else:
		lines.append(words.say("title.quick_best", {"n": words.num(progress.quick.best)}) if progress.quick.best > 0 else words.say("title.quick_new"))
	var small := "\n".join(lines.filter(func(line: String) -> bool: return line != ""))
	var room := body.end.y - y - foot - 8
	var small_h := measure(small, body.size.x, 17).y
	var show_small := small_h < room - measure(rule, body.size.x, 17).y - 14
	var rule_h := room - (small_h + 10 if show_small else 0.0)
	rule_h = minf(rule_h, measure(rule, body.size.x, 22).y + 14)
	text(rule, Rect2(body.position.x, y, body.size.x, rule_h), 22, {"on": tint.card, "top": true})
	y += rule_h + 4
	if not quick:
		_stars(show, Rect2(body.position.x, y, body.size.x, foot), progress.shows.get(show.id, {}).get("stars", 0), tint.card)
		y += foot + 8
	if show_small:
		text(small, Rect2(body.position.x, y, body.size.x, body.end.y - y), 17, {"on": tint.card, "top": true, "colour": Color("d9ccff")})
	push("start", Rect2(M, L.y - M - 60, L.x - M * 2, 60), words.say("start"), func() -> void: _start_last(), {"sign": "play", "fill": tint.clock, "first": true, "want": 25.0})


func _start_last() -> void:
	sounds.play("tap")
	begin(_last)


func _tap_to(where: String) -> void:
	sounds.play("tap")
	go(where)


func _build_shows() -> void:
	_head(words.say("title.shows"), func() -> void: _tap_to("title"))
	var n := bank.shows.size()
	chosen = clampi(chosen, 0, n - 1)
	var across := (5 if n <= 15 else 6) if wide else 3
	var side := Rect2(M, 74, L.x * 0.54 - M, L.y - 74 - M) if wide else Rect2(M, 72, L.x - M * 2, L.y - 72 - M - 272)
	var spots := _grid(side, n, across, 9.0, 96.0)
	for i in n:
		var show: Dictionary = bank.shows[i]
		var open_ := progress.is_open(i, bank.shows)
		var at := i
		var rect: Rect2 = spots[i]
		push("show%d" % i, rect, "", func() -> void: _tap_show(at), {"fill": tint.card.lightened(0.2) if i == chosen else tint.card if open_ else Color("2c2742"),
			"edge": Pictures.CITRINE if i == chosen else Color(0, 0, 0, 0), "first": i == chosen, "round": 14.0})
		art(rect, func(ci: CanvasItem, spot: Rect2) -> void:
			var c := spot.position + Vector2(spot.size.x * 0.68, spot.size.y * 0.38)
			var r := minf(spot.size.x * 0.2, spot.size.y * 0.24)
			Pictures.sign_(ci, show.kind if open_ else "lock", c, r, Color.WHITE if open_ else Color("a79fc4"))
			Pictures.say(ci, str(at + 1), spot.position + Vector2(spot.size.x * 0.27, spot.size.y * 0.38), minf(22 * u, spot.size.y * 0.4), Color.WHITE if open_ else Color("bdb5d8"))
			for s in 1 + show.aims.size():
				var won: bool = progress.shows.get(show.id, {}).get("stars", 0) >> s & 1 == 1
				Pictures.sign_(ci, "star" if won else "star_off", spot.position + Vector2(spot.size.x * 0.5 + (s - 1) * 19 * u, spot.size.y * 0.76), 7.5 * u, Pictures.CITRINE if won else Color("a79fc4")))
	var card := Rect2(L.x * 0.54 + 12, 74, L.x * 0.46 - 12 - M, L.y - 74 - M) if wide else Rect2(M, L.y - M - 262, L.x - M * 2, 262)
	box(card, tint.card)
	var in_ := card.grow(-14)
	var show: Dictionary = bank.shows[chosen]
	var open_ := progress.is_open(chosen, bank.shows)
	text(words.say("show." + show.id), Rect2(in_.position, Vector2(in_.size.x, 32)), 23, {"bold": true, "on": tint.card})
	if open_:
		var kept: Dictionary = progress.shows.get(show.id, {})
		_stars(show, Rect2(in_.position.x, in_.position.y + 36, in_.size.x, 78 if not wide else minf(150, in_.size.y - 154)), kept.get("stars", 0), tint.card)
		var y: float = in_.position.y + 36 + (78.0 if not wide else minf(150, in_.size.y - 154)) + 4
		var probe := Round.new()
		probe.show = show
		var best := words.say("card.new") if kept.is_empty() else words.say("card.best", {"n": kept.best, "of": probe.top()})
		text(best, Rect2(in_.position.x, y, in_.size.x, 26), 17, {"on": tint.card, "colour": Color("d9ccff")})
		push("play", Rect2(in_.position.x, in_.end.y - 58, in_.size.x, 58), words.say("start"), func() -> void: _open_chosen(), {"sign": "play", "fill": tint.clock, "want": 23.0})
	else:
		var why := words.say("card.locked", {"name": words.say("show." + bank.shows[chosen - 1].id)})
		if chosen == n - 1 and progress.passed_before(chosen, bank.shows) < Progress.needed(bank.shows):
			why = words.say("card.locked_final", {"n": Progress.needed(bank.shows), "have": progress.passed_before(chosen, bank.shows)})
		art(Rect2(in_.position.x, in_.position.y + 40, 40, 50), func(ci: CanvasItem, spot: Rect2) -> void: Pictures.sign_(ci, "lock", spot.get_center(), 15 * u, Color("d9ccff")))
		text(why, Rect2(in_.position.x + 50, in_.position.y + 40, in_.size.x - 50, 74), 19, {"on": tint.card, "top": true})
		text(words.say("show." + show.id + ".rule"), Rect2(in_.position.x, in_.position.y + 116, in_.size.x, in_.size.y - 116), 18, {"on": tint.card, "top": true, "colour": Color("d9ccff")})


## A tap only picks a show. Enter on the one already picked goes to Play.
func _tap_show(at: int) -> void:
	sounds.play("move")
	if at == chosen and keyed and progress.is_open(at, bank.shows):
		_open_chosen()
		return
	chosen = at
	rebuild()


func _open_chosen() -> void:
	if progress.is_open(chosen, bank.shows):
		_last = bank.shows[chosen]
		_tap_to("card")


# ------------------------------------------------------- while a show is on

## Pause, how far along, the score, and a mark for each answer. Says how far
## down it reaches.
func _play_head() -> float:
	push("pause", Rect2(M, 12, 50, 50), "", pause, {"sign": "pause", "round": 25.0, "key": "P"})
	var show: Dictionary = round_.show
	var left := M + 62.0
	var half := (L.x - left - M) * 0.5
	var first := words.old("question", [round_.at + 1, show.count])
	var second := ""
	if show.kind == "quick":
		second = words.old("points", [round_.points])
	elif show.kind == "sure":
		second = words.say("score.sparks", {"n": round_.score, "goal": show.goal})
	elif show.has("goal"):
		second = words.say("score.goal", {"n": words.num(round_.score), "goal": show.goal})
	var streak := words.old("streak", [mini(round_.streak, 5)]) if round_.streak > 1 else ""
	var room := L.x - left - M
	if wide:
		text(first, Rect2(left, 12, half * 0.62, 50), 20, {"bold": true})
		text(second, Rect2(left + half * 0.64, 12, half * 0.76, 50), 19)
		text(streak, Rect2(L.x - M - half * 0.54, 12, half * 0.54, 32), 19, {"bold": true, "colour": tint.clock, "align": "right"})
	else:
		text(first, Rect2(left, 10, room * (0.62 if streak != "" else 1.0), 27), 19, {"bold": true})
		text(second, Rect2(left, 37, room, 27), 18)
		text(streak, Rect2(left + room * 0.62, 10, room * 0.38, 27), 18, {"bold": true, "colour": tint.clock, "align": "right"})
	var dots := Rect2(L.x - M - half * 0.54, 46, half * 0.54, 12) if wide else Rect2(M, 68, L.x - M * 2, 12)
	var marks: Array = round_.log_.map(func(one: Dictionary) -> bool: return one.right)
	var many: int = show.count
	art(dots, func(ci: CanvasItem, spot: Rect2) -> void:
		var step := minf(spot.size.x / many, 26 * u)
		for i in many:
			var c := spot.position + Vector2(step * (i + 0.5), spot.size.y / 2)
			var r := minf(6 * u, step * 0.42)
			if i < marks.size():
				Pictures.sign_(ci, "tick" if marks[i] else "cross", c, r, tint.right if marks[i] else Color("ff86ab"))
			else:
				ci.draw_circle(c, r * (0.75 if i == marks.size() else 0.45), Color(tint.ink, 1.0 if i == marks.size() else 0.45), true, -1.0, true))
	var y := 66.0 if wide else 86.0
	if round_.clocked and (screen in ["ask", "look"] or screen == "told"):
		_clock_bar = Rect2(M + 28, y + 2, L.x - M * 2 - 28 - 40, 12)
		var clock := Rect2(M, y - 3, 24, 22)
		art(clock, func(ci: CanvasItem, spot: Rect2) -> void: Pictures.sign_(ci, "clock", spot.get_center(), 10 * u, tint.clock))
		y += 24
	return y


func _build_doors() -> void:
	var y := _play_head()
	var half := (L.x - M * 2 - 10) / 2
	# How bold, first: it stays as it was left until the player changes it.
	for bold: bool in [false, true]:
		var on := bold == _bold_door
		push("bold" if bold else "safe", Rect2(M + (half + 10 if bold else 0.0), y, half, 56), words.say("doors.bold" if bold else "doors.safe"), func() -> void: _set_bold(bold),
			{"fill": (Color("ffb457") if bold else tint.right) if on else tint.card.darkened(0.3), "want": 21.0, "mark": "tick" if on else "", "edge": Color.WHITE if on else Color(1, 1, 1, 0.3)})
	y += 66
	text(words.say("doors.pick"), Rect2(M, y, L.x - M * 2, 28), 19, {"bold": true, "align": "centre"})
	y += 32
	var doors: Array = round_.doors
	var spots := _grid(Rect2(M, y, L.x - M * 2, L.y - y - M), doors.size(), 4 if wide else 2, 9.0, 104.0)
	for i in doors.size():
		var subject: String = doors[i]
		var rect: Rect2 = spots[i]
		var colour := Pictures.colour_of(subject)
		var fill: Color = tint.card.darkened(0.12)
		push("door%d" % i, rect, "", func() -> void: choose({"subject": subject, "bold": _bold_door}), {"fill": fill, "edge": Color(colour, 0.8), "first": i == 0})
		art(Rect2(rect.position.x + 8, rect.position.y, 36, rect.size.y - 4), func(ci: CanvasItem, spot: Rect2) -> void:
			Pictures.subject(ci, subject, spot.get_center(), 14 * u, colour, fill))
		text(words.say("subject." + subject), Rect2(rect.position.x + 50, rect.position.y, rect.size.x - 58, rect.size.y - 4), 19, {"bold": true, "on": fill})


func _set_bold(bold: bool) -> void:
	sounds.play("move")
	_bold_door = bold
	rebuild()


func _build_sure() -> void:
	var y := _play_head()
	var item: Dictionary = round_.now.item
	var colour := Pictures.colour_of(item.subject)
	var card := Rect2(M, y, L.x * 0.44 - M, L.y - y - M) if wide else Rect2(M, y, L.x - M * 2, (L.y - y) * 0.42)
	box(card, tint.card)
	var shown := card.grow(-14)
	art(Rect2(shown.position, Vector2(shown.size.x, shown.size.y - 70)), func(ci: CanvasItem, spot: Rect2) -> void:
		var r := minf(spot.size.x, spot.size.y) * 0.4
		ci.draw_circle(spot.get_center(), r * 1.15, Color(tint.back, 0.5), true, -1.0, true)
		Pictures.subject(ci, item.subject, spot.get_center(), r * 0.75, colour, tint.back))
	text(words.say("subject." + item.subject), Rect2(shown.position.x, shown.end.y - 66, shown.size.x, 38), 26, {"bold": true, "on": tint.card, "align": "centre"})
	text(words.say("level", {"n": item.level}), Rect2(shown.position.x, shown.end.y - 28, shown.size.x, 28), 19, {"on": tint.card, "align": "centre"})
	var side := Rect2(card.end.x + 14, y, L.x - card.end.x - 14 - M, L.y - y - M) if wide else Rect2(M, card.end.y + 10, L.x - M * 2, L.y - card.end.y - 10 - M)
	text(words.say("sure.ask"), Rect2(side.position, Vector2(side.size.x, 34)), 24, {"bold": true, "align": "centre"})
	text(words.many("sure.have", round_.score), Rect2(side.position.x, side.position.y + 34, side.size.x, 28), 18, {"align": "centre"})
	var spots := _grid(Rect2(side.position.x, side.position.y + 68, side.size.x, side.size.y - 68), 3, 1, 11.0, 78.0)
	for i in 3:
		push("sure%d" % (i + 1), spots[i], words.say("sure.%d" % (i + 1)), func() -> void: choose(i + 1),
			{"badge": str(i + 1), "sub": words.many("sure.risk", i + 1), "want": 22.0, "fill": [Color("5fb2ff"), tint.clock, Color("ff9d5c")][i], "first": i == 0})


func _build_look() -> void:
	var y := _play_head()
	text(words.say("look.title"), Rect2(M, y, L.x - M * 2, 34), 24, {"bold": true, "align": "centre"})
	y += 38
	var room := Rect2(M, y, L.x - M * 2, L.y - y - M - 72)
	var side := minf(room.size.x, room.size.y)
	var spot := Rect2(room.get_center() - Vector2(side, side) / 2, Vector2(side, side))
	box(spot, Color("241d47"), Color(Pictures.SAPPHIRE, 0.8))
	var board: Array = round_.now.item.board
	art(spot.grow(-8), func(ci: CanvasItem, at: Rect2) -> void:
		var cell := at.size.x / 3.0
		for i in 9:
			var c := at.position + Vector2(i % 3 + 0.5, i / 3 + 0.5) * cell
			ci.draw_rect(Rect2(c - Vector2(cell, cell) * 0.46, Vector2(cell, cell) * 0.92), Color(1, 1, 1, 0.05))
			if board[i] != null:
				Pictures.thing(ci, board[i].thing, c, cell * 0.32, Pictures.TINTS[board[i].colour], Color("241d47")))
	push("ready", Rect2(M, L.y - M - 60, L.x - M * 2, 60), words.say("look.ready"), func() -> void: _tap_to("ask"), {"sign": "tick", "fill": tint.clock, "first": true, "want": 24.0})


## What the round's question says above its answers.
func _prompt(item: Dictionary) -> String:
	return words.say("ask." + item.kind)


func _option_text(kind: String, option: Dictionary) -> String:
	return words.say("opt.%s.%d" % [kind, option.n]) if kind in ["truth", "gender"] else str(option.text)


func _number(n: int, item: Dictionary) -> String:
	if item.unit == "":
		return str(n)
	var unit: String = item.unit
	if str(n) in words.say("one").split(" ") and unit.length() > 2:
		unit = unit.trim_suffix("s")
	return words.num(n) + "\u00a0" + unit


## The line under the verdict: what was right where that isn't plain to see,
## and the reason.
func _detail() -> String:
	var now: Dictionary = round_.now
	var item: Dictionary = now.item
	var said := ""
	match now.kind:
		"two":
			if not now.right:
				said = words.say("told.two", {"a": item.options[0], "b": item.options[1]})
		"near":
			if now.given == null:
				said = words.say("told.answer", {"answer": _number(item.answer, item)})
			elif int(now.given) == item.answer:
				said = words.say("told.exact", {"answer": _number(item.answer, item)})
			else:
				said = words.say("told.near", {"given": _number(now.given, item), "answer": _number(item.answer, item)})
		"slip":
			said = words.say("told.slip", {"wrong": item.options[0], "right": item.fix})
		"clues":
			if not now.right:
				said = words.say("told.answer", {"answer": item.options[0]})
	return (said + "\n" if said != "" and item.why != "" else said) + item.why


func _formula() -> String:
	var now: Dictionary = round_.now
	if not round_.clocked or not now.right:
		return ""
	var numbers := {"speed": now.speed, "streak": mini(round_.streak, 5), "total": words.num(now.gained)}
	if words.has("told.formula"):
		return words.say("told.formula", numbers)
	return "(100 + {speed}) × {streak} = {total}".format(numbers)


func _build_question() -> void:
	var now: Dictionary = round_.now
	var item: Dictionary = now.item
	var kind: String = now.kind
	var told := screen == "told"
	var top := _play_head()
	var gap := 10.0
	var area := Rect2(M, top, L.x - M * 2, L.y - top - M)
	var needs_check := kind in ["order", "two", "near"]
	var helpers := [] if told else _helpers()
	# How tall each piece has to be.
	var column := area.size.x if not wide else area.size.x * 0.5 - 7
	var foot := 0.0
	if told:
		foot = 58.0 + gap
	else:
		if not helpers.is_empty():
			foot += 54.0 + gap
		if needs_check or (kind == "clues" and now.clues < 4):
			foot += 58.0 + gap
	var detail := ""
	var formula := ""
	var said_h := 0.0
	if told:
		detail = _detail()
		formula = _formula()
		said_h = 24.0 + 32.0 + measure(detail, column - 28, 18).y + (measure(formula, column - 28, 17).y + 2 if formula != "" else 0.0)
	if wide:
		var left := Rect2(area.position, Vector2(column, area.size.y))
		var right := Rect2(area.position.x + column + 14, area.position.y, column, area.size.y)
		var foot_h := 58.0
		if told and _card_least(item, column, true) + gap + said_h > area.size.y:
			# Too much for one side: the reason goes under the answers that matter.
			var said := minf(said_h, area.size.y - foot_h - gap * 2 - _answers_tall(column, 42.0, true))
			_card(left, told)
			_answers(Rect2(right.position, Vector2(column, area.size.y - foot_h - said - gap * 2)), told, true)
			_said(Rect2(right.position.x, area.end.y - foot_h - gap - said, column, said), detail, formula)
			_next_button(Rect2(right.position.x, area.end.y - foot_h, column, foot_h))
		elif told:
			var low := _card_least(item, column, told)
			var said := minf(said_h, area.size.y - low - gap)
			_card(Rect2(left.position, Vector2(column, area.size.y - said - gap)), told)
			_said(Rect2(left.position.x, area.end.y - said, column, said), detail, formula)
			_answers(Rect2(right.position, Vector2(column, area.size.y - foot_h - gap)), told, false)
			_next_button(Rect2(right.position.x, area.end.y - foot_h, column, foot_h))
		else:
			var help_h := 54.0 if not helpers.is_empty() else 0.0
			var low := help_h + gap if help_h > 0 else 0.0
			if kind == "two":
				# Five answers need the whole of the other side.
				_act_button(Rect2(left.position.x, area.end.y - low - foot_h, column, foot_h))
				low += foot_h + gap
			_card(Rect2(left.position, Vector2(column, area.size.y - low)), told)
			_help_row(Rect2(left.position.x, area.end.y - help_h, column, help_h), helpers)
			var act: bool = kind in ["order", "near"] or (kind == "clues" and now.clues < 4)
			_answers(Rect2(right.position, Vector2(column, area.size.y - (foot_h + gap if act else 0.0))), told, false)
			if act:
				_act_button(Rect2(right.position.x, area.end.y - foot_h, column, foot_h))
		return
	var least := _card_least(item, column, told)
	var spare := area.size.y - foot - (said_h + gap if told else 0.0) - gap
	var few := told and spare - _answers_tall(column, 50.0, false) < least
	var row := 42.0 if few else 50.0
	var answers_h := _answers_tall(column, row, few)
	var extra := spare - answers_h - least
	if extra > 0.0:
		row = minf(84.0, row + extra * 0.14)
		answers_h = _answers_tall(column, row, few)
	var card_h := minf(maxf(least, spare - answers_h), 420.0 if item.has("pic") or kind == "clues" else maxf(least, 320.0))
	card_h = minf(card_h, spare - answers_h)
	var y := area.position.y
	_card(Rect2(M, y, column, card_h), told)
	y += card_h + gap
	_answers(Rect2(M, y, column, answers_h), told, few)
	y += answers_h + gap
	if told:
		_said(Rect2(M, y, column, minf(said_h, area.end.y - 58 - gap - y)), detail, formula)
		_next_button(Rect2(M, area.end.y - 58, column, 58))
		return
	var bottom := area.end.y
	if needs_check or (kind == "clues" and now.clues < 4):
		_act_button(Rect2(M, bottom - 58, column, 58))
		bottom -= 58 + gap
	if not helpers.is_empty():
		_help_row(Rect2(M, bottom - 54, column, 54), helpers)


func _next_button(rect: Rect2) -> void:
	push("next", rect, words.say("next"), func() -> void: _next_tap(), {"sign": "next", "fill": tint.clock, "first": true, "want": 24.0})


func _next_tap() -> void:
	sounds.play("tap")
	advance()


func _act_button(rect: Rect2) -> void:
	if round_.now.kind == "clues":
		push("clue", rect, words.say("clue.more"), more_clues, {"sign": "second", "sub": words.many("clue.worth", 5 - round_.now.clues), "key": "C", "want": 21.0})
		return
	var ready_: bool = round_.now.kind == "near" or picks.size() == (4 if round_.now.kind == "order" else 2)
	push("check", rect, words.say("check"), check, {"sign": "tick", "fill": tint.clock, "off": not ready_, "want": 24.0, "first": round_.now.kind == "near"})


func _helpers() -> Array:
	var out := []
	var half: String = round_.half_kind()
	if half != "":
		out.append(["half", "help." + half, half, "H"])
	if round_.can_swap():
		out.append(["swap", "help.swap", "swap", "S"])
	if round_.can_have_time():
		out.append(["time", "help.time", "time", "M"])
	return out


func _help_row(rect: Rect2, helpers: Array) -> void:
	var widths := {"half": 1.2, "swap": 1.05, "time": 0.8}
	var all := 0.0
	for one: Array in helpers:
		all += widths[one[0]]
	var x := rect.position.x
	var each := (rect.size.x - 8.0 * (helpers.size() - 1)) / all
	for one: Array in helpers:
		var w: float = each * widths[one[0]]
		var which: String = one[0]
		var left: int = round_.helpers[which]
		push(which, Rect2(x, rect.position.y, w, rect.size.y), words.say(one[1]), func() -> void: help(which),
			{"count": "×%d" % left if left > 1 else "", "tight": helpers.size() > 2, "sign": one[2], "key": one[3], "want": 18.0, "fill": tint.card.darkened(0.3), "edge": Color(1, 1, 1, 0.35)})
		x += w + 8


## The least height the question's own card can do with.
func _card_least(item: Dictionary, column: float, told: bool) -> float:
	var w := column - 32
	var h := 24.0 + 30.0
	match item.kind:
		"clues":
			var shown: int = 4 if told else round_.now.clues
			for i in shown:
				h += measure(item.clues[i], w - 26, 17).y + 5
			return h
		"slip":
			return h + _flow(item.ask, w, 18.0).tall
	h += measure(item.ask, w, 18, true).y
	if item.has("pic"):
		h += 84.0 if told else 100.0
	return h


func _card(rect: Rect2, told: bool) -> void:
	var now: Dictionary = round_.now
	var item: Dictionary = now.item
	var colour := Pictures.colour_of(item.subject)
	box(rect, tint.card, Color(colour, 0.9))
	var in_ := rect.grow_individual(-16, -10, -16, -12)
	# The subject, and a small drawing of it.
	art(Rect2(in_.position.x, in_.position.y, 28, 28), func(ci: CanvasItem, spot: Rect2) -> void:
		Pictures.subject(ci, item.subject, spot.get_center(), 13 * u, colour, tint.card))
	var over := words.say("subject." + item.subject) if item.subject != "" else ""
	var prompt := _prompt(item)
	if prompt != "":
		over = prompt
	if now.has("bold") and now.bold:
		over += " · " + words.say("doors.bold")
	if now.has("bet"):
		over += " · " + words.many("sure.risk", now.bet)
	text(over, Rect2(in_.position.x + 36, in_.position.y, in_.size.x - 36, 28), 18, {"on": tint.card, "colour": colour, "bold": true})
	var body := Rect2(in_.position.x, in_.position.y + 32, in_.size.x, in_.size.y - 32)
	if item.kind == "clues":
		var shown: int = 4 if told else now.clues
		var size_ := 24.0
		var tall := 0.0
		while size_ >= LEAST:
			tall = 0.0
			for i in shown:
				tall += measure(item.clues[i], body.size.x - 26, size_).y + 5
			if tall <= body.size.y + 5:
				break
			size_ -= 1.0
		size_ = maxf(size_, LEAST)
		var y := body.position.y
		for i in shown:
			var h := measure(item.clues[i], body.size.x - 26, size_).y
			text("%d" % (i + 1), Rect2(body.position.x, y, 22, h), size_, {"on": tint.card, "colour": tint.clock, "bold": true, "top": true})
			text(item.clues[i], Rect2(body.position.x + 26, y, body.size.x - 26, h), size_, {"on": tint.card, "top": true})
			y += h + 5
		if body.end.y - y > 90.0:
			var r := minf(48.0, (body.end.y - y) * 0.36)
			art(Rect2(body.position.x, y, body.size.x, body.end.y - y), func(ci: CanvasItem, spot: Rect2) -> void:
				ci.draw_circle(spot.get_center(), r * 1.3 * u, Color(tint.back, 0.45), true, -1.0, true)
				if told:
					Pictures.subject(ci, item.subject, spot.get_center(), r * 0.8 * u, colour, tint.back)
				else:
					Pictures.say(ci, "?", spot.get_center(), r * 1.7 * u, colour))
		return
	if item.kind == "slip":
		var size_ := 24.0
		while size_ > LEAST and _flow(item.ask, body.size.x, size_).tall > body.size.y:
			size_ -= 1.0
		var laid := _flow(item.ask, body.size.x, size_)
		things.append({"do": "text", "text": "", "rect": body, "size": size_, "took": Vector2(0, 0), "bold": false, "on": tint.card, "colour": ink_on(tint.card),
			"align": "left", "top": true, "fits": laid.tall <= body.size.y + 1.0})
		var y := body.position.y + maxf(0.0, (body.size.y - laid.tall) / 2)
		var plain := ink_on(tint.card)
		var hot := ink_on(tint.card, Pictures.CITRINE)
		art(body, func(ci: CanvasItem, _spot: Rect2) -> void:
			for one: Dictionary in laid.pieces:
				var off: Vector2 = Vector2(body.position.x, y) + one.at
				var struck: bool = told and one.mark == item.wrong
				ci.draw_string(font(one.mark >= 0), Vector2(off.x * u, off.y * u + font(false).get_ascent(int(size_ * u))), one.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size_ * u), hot if one.mark >= 0 else plain)
				if one.mark >= 0:
					var low: float = off.y + size_ * (0.75 if struck else 1.24)
					ci.draw_line(Vector2(off.x, low) * u, Vector2(off.x + one.wide, low) * u, Color("ff86ab") if struck else hot, 2.4 * u))
		return
	if item.has("pic"):
		var text_h := minf(measure(item.ask, body.size.x, 20, true).y, body.size.y - (76.0 if told else 88.0))
		var pic_h := body.size.y - text_h - 8
		var pic: Array = item.pic
		art(Rect2(body.position, Vector2(body.size.x, pic_h)), func(ci: CanvasItem, spot: Rect2) -> void: Pictures.picture(ci, pic, spot))
		text(item.ask, Rect2(body.position.x, body.end.y - text_h, body.size.x, text_h), 20, {"on": tint.card, "bold": true, "align": "centre"})
		return
	var big := 44.0 if item.kind in ["gender", "chain"] else 28.0
	# Where there is room, the subject's emblem stands large above the words.
	var took := measure(item.ask, body.size.x, fit(item.ask, body.size, big, true), true).y
	if body.size.y - took > 84.0:
		var stand := Rect2(body.position, Vector2(body.size.x, body.size.y - took - 14))
		var r := minf(54.0, stand.size.y * 0.36)
		art(stand, func(ci: CanvasItem, spot: Rect2) -> void:
			ci.draw_circle(spot.get_center(), r * 1.35 * u, Color(tint.back, 0.45), true, -1.0, true)
			if item.subject != "":
				Pictures.subject(ci, item.subject, spot.get_center(), r * 0.85 * u, colour, tint.back)
			else:
				Pictures.sign_(ci, item.kind, spot.get_center(), r * 0.7 * u, colour))
		body = Rect2(body.position.x, stand.end.y + 6, body.size.x, took + 4)
	text(item.ask, body, big, {"on": tint.card, "bold": true, "align": "centre"})


## Lays out a sentence with [marked] words. {tall, pieces: [{text, at, wide, mark}]}
func _flow(sentence: String, width: float, size_: float) -> Dictionary:
	var pieces: Array = []
	var line := font(false).get_height(int(size_ * u)) / u
	var space := measure("n n", 9999, size_).x - measure("nn", 9999, size_).x
	var at := Vector2.ZERO
	var mark := -1
	var marks := -1
	for word in sentence.split(" "):
		# A word may be part plain and part marked, as in “l’[horloge],”.
		var spans: Array = []
		var held := ""
		for letter in word:
			if letter == "[" or letter == "]":
				if held != "":
					spans.append([held, mark])
				held = ""
				if letter == "[":
					marks += 1
					mark = marks
				else:
					mark = -1
			else:
				held += letter
		if held != "":
			spans.append([held, mark])
		var long := 0.0
		for span: Array in spans:
			span.append(measure(span[0], 9999, size_, span[1] >= 0).x)
			long += span[2]
		if at.x > 0.0 and at.x + long > width:
			at = Vector2(0, at.y + line)
		for span: Array in spans:
			pieces.append({"text": span[0], "at": at, "wide": span[2], "mark": span[1]})
			at.x += span[2]
		at.x += space
	return {"tall": at.y + line, "pieces": pieces}


## The options to show: all of them, or, where room is short once the answer
## is out, only the right one and the one that was picked.
func _shown_options(few: bool) -> Array:
	var now: Dictionary = round_.now
	var all := range(now.options.size())
	if now.kind == "order" and now.get("done", false):
		all.sort_custom(func(a: int, b: int) -> bool: return now.options[a].n < now.options[b].n)
		return all
	if not few:
		return all
	return all.filter(func(i: int) -> bool: return now.options[i].right or now.given is int and now.given == i or now.given is Array and now.given.has(i))


func _across(column: float, shown: int) -> int:
	var now: Dictionary = round_.now
	if now.kind in ["truth", "gender"]:
		return 2
	if now.kind == "order" or (wide and shown < 5):
		return 1
	var room := (column - 10) / 2 - 48 - 42
	for option: Dictionary in now.options:
		if measure(_option_text(now.kind, option), 9999, 18, true).x > room:
			return 1
	return 2


func _answers_tall(column: float, row: float, few: bool) -> float:
	if round_.now.kind == "near":
		return 96.0 if screen == "told" else 178.0
	var n := _shown_options(few).size()
	var across := _across(column, n)
	var down := ceilf(float(n) / across)
	if round_.now.kind in ["truth", "gender"]:
		row *= 1.4
	return down * row + (down - 1) * 9.0


func _answers(rect: Rect2, told: bool, few: bool) -> void:
	var now: Dictionary = round_.now
	if now.kind == "near":
		_slider(rect, told)
		return
	var shown := _shown_options(few)
	var spots := _grid(rect, shown.size(), _across(rect.size.x, shown.size()), 9.0, 92.0)
	for s in shown.size():
		var i: int = shown[s]
		var option: Dictionary = now.options[i]
		var how := {"badge": str(i + 1), "want": 21.0, "align": "left", "first": i == 0 and not told}
		if now.kind in ["truth", "gender"]:
			how.want = 26.0
		if told:
			how.off = true
			var mine: bool = now.given is int and now.given == i or now.given is Array and now.given.has(i)
			if now.kind == "order":
				var in_place: bool = now.given is Array and now.given.size() == 4 and now.given[s] == i
				how.badge = str(s + 1)
				how.fill = tint.right if in_place else tint.card
				how.mark = "tick" if in_place else "cross"
			elif option.right:
				how.fill = tint.right
				how.mark = "tick"
			elif mine:
				how.fill = tint.wrong
				how.mark = "cross"
			else:
				how.wash = 0.5
		elif option.gone:
			how.off = true
			how.wash = 0.75
		elif picks.has(i):
			how.edge = Pictures.CITRINE
			how.fill = tint.card.lightened(0.18)
			if now.kind == "order":
				how.tag = str(picks.find(i) + 1)
			else:
				how.mark = "tick"
		push("answer%d" % i, spots[s], _option_text(now.kind, option), func() -> void: pick(i), how)


func _slider(rect: Rect2, told: bool) -> void:
	var now: Dictionary = round_.now
	var item: Dictionary = now.item
	var low: int = now.low
	var high: int = now.high
	var line := Rect2(rect.position.x + 20, rect.position.y + (64 if not told else 40), rect.size.x - 40, 14)
	var spot := func(n: int) -> float: return line.position.x + line.size.x * clampf(float(n - low) / (high - low), 0.0, 1.0)
	if told:
		var given: Variant = now.given
		art(Rect2(rect.position, Vector2(rect.size.x, 90)), func(ci: CanvasItem, _spot: Rect2) -> void:
			_panel(ci, line, Color(tint.ink, 0.3), 7)
			var goal_x: float = spot.call(item.answer)
			if given != null:
				var x: float = spot.call(given)
				ci.draw_line(Vector2(x, line.get_center().y) * u, Vector2(goal_x, line.get_center().y) * u, Color(Pictures.CITRINE, 0.9), 5 * u)
				ci.draw_circle(Vector2(x, line.get_center().y) * u, 12 * u, Color("ff86ab") if now.marks < 3 else tint.right, true, -1.0, true)
				Pictures.sign_(ci, "cross" if now.marks == 0 else "tick", Vector2(x, line.get_center().y) * u, 6 * u, Color("120f1a"))
			Pictures.sign_(ci, "star", Vector2(goal_x, line.position.y - 14) * u, 13 * u, tint.right)
			ci.draw_line(Vector2(goal_x, line.position.y - 6) * u, Vector2(goal_x, line.end.y + 6) * u, tint.right, 4 * u))
		text(_number(low, item), Rect2(rect.position.x, line.end.y + 10, rect.size.x * 0.45, 26), 17)
		text(_number(high, item), Rect2(rect.position.x + rect.size.x * 0.55, line.end.y + 10, rect.size.x * 0.45, 26), 17, {"align": "right"})
		return
	text(_number(value, item), Rect2(rect.position, Vector2(rect.size.x, 46)), 34, {"bold": true, "align": "centre"})
	var x: float = spot.call(value)
	art(Rect2(rect.position.x, line.position.y - 14, rect.size.x, 42), func(ci: CanvasItem, _spot: Rect2) -> void:
		_panel(ci, line, Color(tint.ink, 0.3), 7)
		_panel(ci, Rect2(line.position, Vector2(maxf(8, x - line.position.x), line.size.y)), tint.clock, 7)
		ci.draw_circle(Vector2(x, line.get_center().y) * u, 17 * u, Color.WHITE, true, -1.0, true)
		ci.draw_circle(Vector2(x, line.get_center().y) * u, 11 * u, tint.clock, true, -1.0, true))
	drag(Rect2(rect.position.x, line.position.y - 16, rect.size.x, 46), func(at: Vector2) -> void:
		var share := clampf((at.x - line.position.x) / line.size.x, 0.0, 1.0)
		set_value(low + int(roundf(share * (high - low) / item.step)) * item.step))
	var steps: Array = [-_stride(), -item.step, item.step, _stride()]
	var spots := _grid(Rect2(rect.position.x, line.end.y + 24, rect.size.x, minf(56, rect.end.y - line.end.y - 24)), 4, 4, 9.0, 56.0)
	for i in 4:
		var by: int = steps[i]
		push("step%d" % i, spots[i], ("+" if by > 0 else "") + words.num(by), func() -> void: set_value(value + by), {"repeat": true, "want": 20.0, "tight": true})


## Right or wrong, in a sign and in words, what it was worth, and why.
func _said(rect: Rect2, detail: String, formula: String) -> void:
	var now: Dictionary = round_.now
	var good: bool = now.right
	var close: bool = not good and now.marks > 0
	var fill: Color = Color("bff7ea") if good else Color("ffe9b8") if close else Color("ffd0de")
	box(rect, fill)
	var sign_: String = "tick" if good or close else "clock" if now.given == null else "cross"
	var ink := Color("0d5a4b") if good else Color("6b4400") if close else Color("8a1238")
	art(Rect2(rect.position.x + 12, rect.position.y + 10, 30, 30), func(ci: CanvasItem, spot: Rect2) -> void:
		ci.draw_circle(spot.get_center(), 15 * u, ink, true, -1.0, true)
		Pictures.sign_(ci, sign_, spot.get_center(), 8.5 * u, Color.WHITE))
	var verdict := words.say("told.right" if good else "told.close" if close else "told.time" if now.given == null else "told.wrong")
	var change := ""
	if round_.show.kind in ["order", "near", "clues", "doors", "sure"] and (now.change != 0 or good or close):
		var signed: String = ("+" if now.change > 0 else "") + words.num(now.change)
		change = words.many("told.sparks" if round_.show.kind == "sure" else "told.points", now.change, {"n": signed})
	var side := 132.0 if change != "" else 0.0
	text(verdict, Rect2(rect.position.x + 52, rect.position.y + 8, rect.size.x - 64 - side, 34), 23, {"bold": true, "on": fill, "colour": ink})
	text(change, Rect2(rect.end.x - 14 - side, rect.position.y + 8, side, 34), 20, {"bold": true, "on": fill, "colour": ink, "align": "right"})
	var y := rect.position.y + 44
	if formula != "":
		var h := measure(formula, rect.size.x - 28, 17).y
		text(formula, Rect2(rect.position.x + 14, y, rect.size.x - 28, h), 17, {"on": fill, "bold": false, "colour": ink})
		y += h + 2
	text(detail, Rect2(rect.position.x + 14, y, rect.size.x - 28, rect.end.y - y - 10), 18, {"on": fill, "colour": Color("1c1430"), "top": true})


# ----------------------------------------------------------------- results

func _build_result() -> void:
	var show: Dictionary = round_.show
	var quick: bool = show.kind == "quick"
	var second: bool = show.kind == "second"
	var passed: bool = round_.passed()
	var last: bool = not quick and not second and not bank.shows.is_empty() and show.id == bank.shows[-1].id
	var left := Rect2(M, M, L.x * 0.5 - M - 6, L.y - M * 2) if wide else Rect2(M, M, L.x - M * 2, L.y - M * 2)
	var y := left.position.y
	var title := ""
	if not quick and not second:
		title = words.say("end.final" if passed and last else "end.passed" if passed else "end.failed")
	elif second:
		title = words.say("end.second")
	elif round_.points > _was_best and _was_best > 0:
		title = words.say("end.newbest")
	var small_quill := 84.0 if wide else clampf(L.y - 610.0, 70.0, 190.0)
	_quill = Rect2(left.position.x, y, left.size.x, small_quill)
	y += small_quill + 2
	if title != "":
		text(title, Rect2(left.position.x, y, left.size.x, 42), 30, {"bold": true, "align": "centre"})
		y += 42
	var score: String
	match show.kind:
		"order", "near", "clues", "doors":
			score = words.say("goal.score", {"n": words.num(round_.score), "of": round_.top()})
		"sure":
			score = words.say("end.sparks", {"n": round_.score})
		_:
			score = words.old("result", [round_.got, show.count])
	text(score, Rect2(left.position.x, y, left.size.x, 38), 27, {"bold": true, "align": "centre", "colour": Pictures.CITRINE})
	y += 40
	var notes: Array = []
	if quick:
		notes.append(words.old("points", [round_.points]))
		var bonus: int = round_.points - round_.base - round_.speed
		if words.has("end.sum"):
			notes.append(words.say("end.sum", {"base": words.num(round_.base), "speed": words.num(round_.speed), "streak": words.num(bonus)}))
			notes.append(words.say("end.streak", {"n": round_.best_streak}))
			notes.append(words.say("end.best", {"n": words.num(progress.quick.best)}))
		else:
			notes.append("%s + %s + %s" % [words.num(round_.base), words.num(round_.speed), words.num(bonus)])
	elif second:
		notes.append(words.say("end.second_none") if progress.missed.is_empty() else words.say("end.second_left", {"n": progress.missed.size()}))
	else:
		if not passed:
			notes.append(words.say("end.need", {"n": show.goal}))
			var fails: int = progress.shows[show.id].fails
			if fails >= 3 and chosen + 1 < bank.shows.size() and progress.is_open(chosen + 1, bank.shows):
				notes.append(words.say("end.open"))
			elif fails >= 2:
				notes.append(words.say("end.twice"))
		if round_.clocked:
			notes.append(words.say("end.points", {"n": words.num(round_.points)}))
	# The buttons.
	var rows: Array = []
	if quick:
		rows.append(["again", words.old("again", [round_.points]), "again", func() -> void: _again()])
	elif second:
		if not progress.missed.is_empty():
			rows.append(["again", words.say("end.second"), "second", func() -> void: _again_second()])
	elif passed and last:
		rows.append(["know", words.say("title.know"), "know", func() -> void: _tap_to("know")])
	elif passed or (progress.shows[show.id].fails >= 3 and chosen + 1 < bank.shows.size() and progress.is_open(chosen + 1, bank.shows)):
		rows.append(["after", words.say("end.next"), "next", func() -> void: _after()])
		rows.append(["again", words.say("end.retry"), "again", func() -> void: _again()])
	else:
		rows.append(["again", words.say("end.retry"), "again", func() -> void: _again()])
	var missed := _missed()
	if not missed.is_empty():
		rows.append(["review", words.say("end.missed") if words.has("end.missed") else words.num(missed.size()), "look", func() -> void: _open_review()])
	rows.append(["home", words.say("home"), "home", func() -> void: _tap_to("title")])
	var gap := 9.0
	var side: Rect2
	if wide:
		var h := minf(62.0, (L.y - M * 2 - gap * (rows.size() - 1)) / rows.size())
		var tall := h * rows.size() + gap * (rows.size() - 1)
		side = Rect2(L.x * 0.5 + 8, (L.y - tall) / 2, L.x * 0.5 - 8 - M, tall)
	else:
		var h := clampf((L.y - y - 210) / rows.size() - gap, 50.0, 60.0)
		var tall := h * rows.size() + gap * (rows.size() - 1)
		side = Rect2(M, L.y - M - tall, L.x - M * 2, tall)
	var spots := _grid(side, rows.size(), 1, gap)
	for i in rows.size():
		var it: Array = rows[i]
		push(it[0], spots[i], it[1], it[3], {"sign": it[2], "first": i == 0, "fill": tint.clock if i == 0 else tint.card, "want": 22.0})
	var limit := left.end.y if wide else side.position.y - 10
	var note := "\n".join(notes.filter(func(one: String) -> bool: return one != ""))
	if show.has("goal"):
		var note_h := measure(note, left.size.x - 8, 17).y if note != "" else 0.0
		var star_h := clampf(limit - y - note_h - 6, 78, 132)
		box(Rect2(left.position.x, y, left.size.x, star_h), tint.card)
		var bits := 0
		if passed:
			bits = 1
			for i in show.aims.size():
				if round_.met(show.aims[i]):
					bits |= 2 << i
		_stars(show, Rect2(left.position.x + 12, y + 4, left.size.x - 24, star_h - 8), bits, tint.card, _new_stars)
		y += star_h + 5
	if note != "":
		text(note, Rect2(left.position.x + 4, y, left.size.x - 8, limit - y), 18, {"align": "centre", "top": true})


func _again() -> void:
	sounds.play("tap")
	begin(_last)


func _again_second() -> void:
	sounds.play("tap")
	begin_second()


## On to the show after this one.
func _after() -> void:
	chosen = mini(chosen + 1, bank.shows.size() - 1)
	if not progress.is_open(chosen, bank.shows) or progress.won(bank.shows[chosen].id):
		var next_ := progress.next_show(bank.shows)
		chosen = next_ if next_ >= 0 else chosen
	_last = bank.shows[chosen]
	_tap_to("card")


func _missed() -> Array:
	return round_.log_.filter(func(one: Dictionary) -> bool: return not one.right) if round_ != null else []


func _open_review() -> void:
	_review = 0
	_review_back = "result"
	_tap_to("review")


func _given_text(entry: Dictionary) -> String:
	var item: Dictionary = entry.item
	if entry.given == null:
		return ""
	if item.kind == "near":
		return _number(entry.given, item)
	if entry.given is Array:
		return ", ".join(entry.given.map(func(i: int) -> String: return entry.options[i].text))
	return _option_text(item.kind, entry.options[entry.given])


func _right_text(item: Dictionary) -> String:
	match item.kind:
		"near":
			return _number(item.answer, item)
		"truth", "gender":
			return _option_text(item.kind, {"n": 0 if item.truth else 1})
		"order":
			return ", ".join(item.options)
		"two":
			return "%s, %s" % [item.options[0], item.options[1]]
		"slip":
			return words.say("told.slip", {"wrong": item.options[0], "right": item.fix})
	return item.options[0]


func _build_review() -> void:
	var all := _missed()
	_review = clampi(_review, 0, maxi(0, all.size() - 1))
	_head(words.say("review.title"), func() -> void: _tap_to(_review_back))
	if all.is_empty():
		return
	var entry: Dictionary = all[_review]
	var item: Dictionary = entry.item
	var colour := Pictures.colour_of(item.subject)
	var foot := L.y - M - 58
	var card := Rect2(M, 74, L.x - M * 2, foot - 74 - 12)
	box(card, tint.card, Color(colour, 0.9))
	var in_ := card.grow(-14)
	var asked: String = item.ask.replace("[", "").replace("]", "")
	if item.kind == "clues":
		asked = "\n".join(item.clues)
	elif item.kind in ["odd", "spelling", "gender"]:
		asked = _prompt(item) + "\n" + asked
	var given := _given_text(entry)
	given = words.say("review.given", {"answer": given}) if given != "" and words.has("review.given") else given if given != "" else words.say("review.none")
	var right := _right_text(item)
	right = words.say("review.right", {"answer": right}) if words.has("review.right") and item.kind != "slip" else right
	var has_pic: bool = item.has("pic") or item.kind == "memory"
	var column := in_
	if has_pic:
		var pic := Rect2(in_.position, Vector2(in_.size.x * 0.36, in_.size.y)) if wide else Rect2(in_.position, Vector2(in_.size.x, in_.size.y * 0.27))
		if item.has("pic"):
			art(pic, func(ci: CanvasItem, spot: Rect2) -> void: Pictures.picture(ci, item.pic, spot))
		else:
			art(pic, func(ci: CanvasItem, spot: Rect2) -> void:
				var cell := minf(spot.size.x, spot.size.y) / 3.0
				for i in 9:
					var c := spot.get_center() + Vector2(i % 3 - 1, i / 3 - 1) * cell
					ci.draw_rect(Rect2(c - Vector2(cell, cell) * 0.47, Vector2(cell, cell) * 0.94), Color(0, 0, 0, 0.25))
					if item.board[i] != null:
						Pictures.thing(ci, item.board[i].thing, c, cell * 0.36, Pictures.TINTS[item.board[i].colour], tint.card))
		column = Rect2(pic.end.x + 14, in_.position.y, in_.size.x - pic.size.x - 14, in_.size.y) if wide else Rect2(in_.position.x, pic.end.y + 8, in_.size.x, in_.end.y - pic.end.y - 8)
	var w := column.size.x
	var parts := [[asked, true, tint.card, ""], [given, false, Color("ffd0de"), "cross"], [right, true, Color("bff7ea"), "tick"], [item.why, false, tint.card, ""]]
	var size_ := 22.0
	var heights: Array = []
	while true:
		heights = parts.map(func(one: Array) -> float:
			return 0.0 if one[0] == "" else measure(one[0], w - (52 if one[3] != "" else 0), size_, one[1]).y + (14.0 if one[3] != "" else 0.0))
		if heights.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + 30 <= column.size.y or size_ <= LEAST:
			break
		size_ -= 1.0
	var y := column.position.y
	for i in 4:
		var one: Array = parts[i]
		if one[0] == "":
			continue
		var rect := Rect2(column.position.x, y, w, heights[i])
		if one[3] != "":
			box(rect, one[2], Color(0, 0, 0, 0), 12.0)
			art(Rect2(rect.position.x + 8, rect.position.y, 26, rect.size.y), func(ci: CanvasItem, spot: Rect2) -> void:
				Pictures.sign_(ci, one[3], spot.get_center(), 10 * u, Color("0d5a4b") if one[3] == "tick" else Color("8a1238")))
			rect = Rect2(rect.position.x + 42, rect.position.y, w - 52, rect.size.y)
		text(one[0], rect, size_, {"bold": one[1], "on": one[2], "top": one[3] == ""})
		y += heights[i] + 10
	var many := all.size()
	var each := (L.x - M * 2 - 20) / 3
	if many > 1:
		push("before", Rect2(M, foot, each, 58), "", func() -> void: _turn_review(-1), {"sign": "back", "off": _review == 0})
		text(words.say("review.at", {"n": _review + 1, "of": many}) if words.has("review.at") else "%d / %d" % [_review + 1, many], Rect2(M + each + 10, foot, each, 58), 20, {"align": "centre", "bold": true})
	if _review < many - 1:
		push("following", Rect2(M + (each + 10) * 2, foot, each, 58), "", func() -> void: _turn_review(1), {"sign": "next", "fill": tint.clock, "first": true})
	else:
		push("done", Rect2(M + (each + 10) * 2, foot, each, 58) if many > 1 else Rect2(M, foot, L.x - M * 2, 58), words.say("done"), func() -> void: _tap_to(_review_back), {"sign": "tick", "fill": tint.clock, "first": true, "want": 21.0})


func _turn_review(by: int) -> void:
	sounds.play("move")
	_review += by
	fresh()


func _build_know() -> void:
	_head(words.say("know.title"), func() -> void: _tap_to("title"))
	var subjects: Array = bank.subjects
	var best := ""
	var top := -1.0
	for subject: String in subjects:
		var pair: Array = progress.know.get(subject, [0, 0])
		if pair[0] >= 4 and float(pair[1]) / pair[0] > top:
			top = float(pair[1]) / pair[0]
			best = subject
	var line := words.say("know.more") if best == "" else words.say("know.best", {"name": words.say("subject." + best)})
	text(line, Rect2(M, 66, L.x - M * 2, 46 if not wide else 30), 18, {"align": "centre"})
	var y := 118.0 if not wide else 100.0
	var spots := _grid(Rect2(M, y, L.x - M * 2, L.y - y - M), subjects.size(), 2 if wide else 1, 8.0, 64.0)
	for i in subjects.size():
		var subject: String = subjects[i]
		var rect: Rect2 = spots[i]
		var colour := Pictures.colour_of(subject)
		var pair: Array = progress.know.get(subject, [0, 0])
		art(Rect2(rect.position.x, rect.position.y, 38, rect.size.y), func(ci: CanvasItem, spot: Rect2) -> void: Pictures.subject(ci, subject, spot.get_center(), 15 * u, colour, tint.back))
		var bar := Rect2(rect.position.x + 46, rect.end.y - 17, rect.size.x - 46, 12)
		var share: float = float(pair[1]) / pair[0] if pair[0] > 0 else 0.0
		var name_h := bar.position.y - rect.position.y - 1
		text(words.say("subject." + subject), Rect2(bar.position.x, rect.position.y, bar.size.x * 0.56, name_h), 18, {"bold": true})
		text(words.say("know.row", {"n": pair[1], "of": pair[0]}) if pair[0] > 0 else words.say("know.none"), Rect2(bar.position.x + bar.size.x * 0.56, rect.position.y, bar.size.x * 0.44, name_h), 17, {"align": "right"})
		art(bar, func(ci: CanvasItem, _spot: Rect2) -> void:
			_panel(ci, bar, Color(tint.ink, 0.22), 6)
			if share > 0.0:
				_panel(ci, Rect2(bar.position, Vector2(maxf(12, bar.size.x * share), bar.size.y)), colour, 6))


func _build_second() -> void:
	_head(words.say("second.title"), func() -> void: _tap_to("title"))
	var n := progress.missed.size()
	var words_ := words.say("second.empty") if n == 0 else words.many("second.some", n)
	_quill = Rect2(M, 80, L.x * 0.4, L.y - 170) if wide else Rect2(M, 90, L.x - M * 2, L.y * 0.34)
	var card := Rect2(L.x * 0.44, 90, L.x * 0.56 - M, L.y - 190) if wide else Rect2(M, L.y * 0.34 + 110, L.x - M * 2, L.y * 0.66 - 110 - M - 80)
	if words_ != "":
		box(card, tint.card)
		text(words_, card.grow(-18), 23, {"on": tint.card, "align": "centre"})
	if n > 0:
		push("start", Rect2(M, L.y - M - 60, L.x - M * 2, 60), words.say("start"), func() -> void: _again_second(), {"sign": "play", "fill": tint.clock, "first": true, "want": 25.0})


func _build_settings() -> void:
	_head(words.say("title.settings"), func() -> void: _tap_to("title"))
	var keys := ["sound", "calm", "clock", "auto"]
	if bank.shows.is_empty():
		keys.erase("clock")
	var spots := _grid(Rect2(M, 78, L.x - M * 2, L.y - 78 - M), keys.size(), 2 if wide else 1, 12.0, 134.0)
	for i in keys.size():
		var key: String = keys[i]
		var on: bool = progress.settings[key]
		var rect: Rect2 = spots[i]
		push(key, rect, "", func() -> void: _flip(key), {"first": i == 0, "align": "left"})
		var about := words.say("set." + key + "_about")
		var name_h := 40.0 if about != "" else rect.size.y - 8
		var y := rect.position.y + (8 if about != "" else 2)
		art(Rect2(rect.position.x + 10, y, 34, name_h), func(ci: CanvasItem, spot: Rect2) -> void: Pictures.sign_(ci, key, spot.get_center(), 13 * u, ink_on(tint.card)))
		text(words.say("set." + key), Rect2(rect.position.x + 54, y, rect.size.x - 54 - 116, name_h), 20, {"bold": true, "on": tint.card})
		var switch := Rect2(rect.end.x - 66, y + name_h / 2 - 14, 52, 28)
		art(switch, func(ci: CanvasItem, _spot: Rect2) -> void:
			_panel(ci, switch, tint.right if on else Color("241d47"), 14, Color.WHITE)
			var c := Vector2(switch.end.x - 14 if on else switch.position.x + 14, switch.get_center().y)
			ci.draw_circle(c * u, 10 * u, Color("120f1a") if on else Color.WHITE, true, -1.0, true)
			Pictures.sign_(ci, "tick" if on else "cross", c * u, 5 * u, Color.WHITE if on else Color("241d47")))
		text(words.say("on" if on else "off"), Rect2(switch.position.x - 48, y, 42, name_h), 18, {"on": tint.card, "align": "right"})
		if about != "":
			text(about, Rect2(rect.position.x + 14, y + name_h, rect.size.x - 28, rect.end.y - y - name_h - 10), 17, {"on": tint.card, "top": true, "colour": Color("d9ccff")})


func _flip(key: String) -> void:
	progress.settings[key] = not progress.settings[key]
	calm = progress.settings.calm
	sounds.on = progress.settings.sound
	sounds.play("tap")
	save()
	rebuild()


func _build_pause() -> void:
	var card := Rect2(L.x / 2 - minf(L.x / 2 - M, 230), maxf(M, L.y / 2 - 200), minf(L.x - M * 2, 460), minf(400, L.y - M * 2))
	box(card, tint.card, Color(1, 1, 1, 0.4))
	var in_ := card.grow(-18)
	var y := in_.position.y
	if words.has("pause.title"):
		text(words.say("pause.title"), Rect2(in_.position.x, y, in_.size.x, 40), 30, {"bold": true, "on": tint.card, "align": "centre"})
		text(words.say("pause.note"), Rect2(in_.position.x, y + 42, in_.size.x, 50), 17, {"on": tint.card, "align": "centre"})
	else:
		art(Rect2(in_.position.x, y, in_.size.x, 80), func(ci: CanvasItem, spot: Rect2) -> void: Pictures.sign_(ci, "pause", spot.get_center(), 26 * u, ink_on(tint.card)))
	y += 100
	var spots := _grid(Rect2(in_.position.x, y, in_.size.x, in_.end.y - y), 3, 1, 12.0, 72.0)
	push("go", spots[0], words.say("pause.go"), func() -> void: resume(), {"sign": "play", "fill": tint.clock, "first": true, "want": 23.0})
	push("restart", spots[1], words.say("pause.restart"), func() -> void: _restart(), {"sign": "again", "fill": tint.card.lightened(0.15), "want": 21.0})
	push("leave", spots[2], words.say("pause.leave"), leave, {"sign": "home", "fill": tint.card.lightened(0.15), "want": 21.0})


func _restart() -> void:
	if _last.get("kind") == "second":
		begin_second() if not progress.missed.is_empty() else leave()
	else:
		begin(_last)


# --------------------------------------------------------------------- live

func _live_moves() -> bool:
	return super() or (_quill.size.y > 40 and not calm)


func _draw_live(ci: CanvasItem) -> void:
	if _quill.size.y > 40:
		var r := minf(_quill.size.x, _quill.size.y) * 0.36
		var c := _quill.get_center() + Vector2(0, r * 0.16)
		if not calm:
			c.y += sin(_time * 2.2) * r * 0.05
		var colours := Pictures.SUBJECTS.keys()
		if screen in ["title", "second"] and _quill.size.x > r * 4.0:
			for i in 6:
				var way := Vector2((-1.0 if i < 3 else 1.0) * minf(_quill.size.x * 0.4, r * (1.75 if i % 3 == 1 else 2.05)), (i % 3 - 1) * r * 0.85 + r * 0.1)
				var bob := 0.0 if calm else sin(_time * 1.6 + i * 1.7) * 4.0
				Pictures.subject(ci, colours[i], (c + way + Vector2(0, bob)) * u, r * 0.26 * u, Pictures.SUBJECTS[colours[i]], tint.back)
		Pictures.quill(ci, c * u, r * u, _mood, 0.0 if calm else _time)
	if _clock_bar.size.x > 0.0 and round_ != null and not paused:
		var all: float = LOOK_SECONDS if screen == "look" else round_.now.get("seconds", 0.0)
		var left: float = _look_left if screen == "look" else round_.now.get("left", 0.0)
		if all > 0.0:
			_panel(ci, _clock_bar, Color(tint.ink, 0.25), 6)
			var share := clampf(left / all, 0.0, 1.0)
			if share > 0.02:
				_panel(ci, Rect2(_clock_bar.position, Vector2(_clock_bar.size.x * share, _clock_bar.size.y)), tint.clock if left > 3.0 else Color("ff86ab"), 6)
			var number := str(int(ceilf(left)))
			write(ci, number, Rect2(_clock_bar.end.x + 4, _clock_bar.position.y - 8, 36, 28), 19, true, tint.ink, "right", 26)
	super(ci)
