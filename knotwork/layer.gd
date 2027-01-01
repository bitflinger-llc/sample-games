extends Node
## Knotwork: a puzzle root played entirely by dragging. Six chapters of
## pictures to untangle, each chapter with a rule of its own, and tangles made
## from a seed: knots are scattered, joined by threads that do not cross, and
## then shuffled onto a ring. Untangling one is finding that first layout
## again, or another that works.

const Board := preload("board.gd")
const Screens := preload("screens.gd")
const Tangle := preload("tangle.gd")
const Content := preload("content.gd")
const Sounds := preload("sounds.gd")

## What this code's saves are called. A save from a later version is played
## beside, never written over.
const VERSION := 2
## Pictures to finish in a chapter before the next one opens.
const OPENS := 4
const DAY := 86400
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

var _board: Board
var _screens: Screens
var _sounds: Sounds
var _chapters := []
var _kept := {"version": VERSION, "done": {}, "options": {}, "quick": {"level": 0, "solved": 0}, "days": {}, "now": {}}
var _newer := false
## What is being played: {mode, id, ...}. Modes are "chapter", "quick" and "day".
var _now := {}
var _note := ""


func _ready() -> void:
	Variations.set_rule("tangles", [6, 8, 10, 13])
	Variations.set_rule("threads.per_knot", 1.7)
	Variations.set_rule("seed", 7)
	Variations.set_rule("daily", false)
	Variations.set_rule("title", "Knotwork")
	Variations.set_rule("chapters", Content.chapters())
	Variations.set_rule("colours", {"back": "17141f", "knot": "f0ecfa", "held": "f6b93b", "thread": "2ee6c5", "crossed": "ff5c8a", "cloth": "2a2440", "gold": "f2c14e", "blue": "6fb7ff"})
	_load()
	Variations.save_part("knotwork", func() -> Dictionary: return _kept)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_start())


func _start() -> void:
	var tint := {"cloth": Color("2a2440"), "gold": Color("f2c14e"), "blue": Color("6fb7ff")}
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		tint[key] = Color(str(colours[key]))
	_chapters = Variations.rule("chapters", [])
	var layer := CanvasLayer.new()
	add_child(layer)
	_board = Board.new()
	_board.tint = tint
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_board)
	_screens = Screens.new()
	_screens.tint = tint
	_screens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_screens)
	_sounds = Sounds.new()
	add_child(_sounds)
	_board.moved.connect(_on_moved)
	_board.solved.connect(_on_solved)
	_board.shown.connect(func() -> void: _screens.show_page(_result_page))
	_board.refused.connect(_on_refused)
	_use_options()
	if not _resume():
		_go_home()
	Variations.emit_event("world.ready", {"board": _board})


# --- Pages ------------------------------------------------------------------

func _go_home() -> void:
	# So a game that sets the seed from the date can set it again.
	Variations.emit_event("seed.asked", {})
	_leave()
	_screens.show_page(_home_page)


func _leave() -> void:
	_board.let_go()
	_board.active = false
	_board.tangle = null
	_board.refresh()
	_screens.focusable = true


func _home_page() -> void:
	var on := _screens
	on.say(str(Variations.rule("title")), 27)
	if _newer:
		on.say("This save is from a newer version of the game. You can play, but nothing will be kept.", 13)
	var made := 0
	var won := 0
	for chapter in _chapters:
		for tangle in chapter.tangles:
			made += 1
			won += _stars(tangle.id)
	var today := _today()
	var today_done := _daily() and _next_in_day(today) < 0
	var ways := []
	if _daily():
		on.say("%s: %s" % [_day_name(today), _day_words(today)], 14.5, on.faint())
		ways.append(["Today's result", _screens.show_page.bind(_days_page)] if today_done else ["Today's tangles", _open_day.bind(today), true])
	if made > 0:
		on.say("%d of %d pictures, %d of %d stars" % [_kept.done.size(), made, won, made * 3], 14.5, on.faint())
		var next := _next_tangle("")
		if next != "":
			ways.append(["Continue" if not _kept.done.is_empty() else "Start", _open.bind(next), not _daily() or today_done])
	if not ways.is_empty():
		on.row(ways)
	on.row([["Days", _screens.show_page.bind(_days_page)] if _daily() else ["Quick tangle", _open_quick], ["Options", _screens.show_page.bind(_options_page)]])
	var list := []
	for i in _chapters.size():
		var chapter: Dictionary = _chapters[i]
		var open := _is_open(i)
		var done := _done_in(i)
		var show: String = chapter.tangles[0].id
		for tangle in chapter.tangles:
			if _kept.done.has(tangle.id):
				show = tangle.id
		var tile := {"name": str(chapter.name), "off": not open, "about": "%d of %d" % [done, chapter.tangles.size()],
			"draw": _draw_tile.bind(show), "press": _screens.show_page.bind(_chapter_page.bind(i))}
		if not open:
			tile.about = "Opens after %d more" % (mini(OPENS, _chapters[i - 1].tangles.size()) - _done_in(i - 1))
			tile.more = "in %s" % _chapters[i - 1].name
		list.append(tile)
	on.tiles(list)


func _chapter_page(index: int) -> void:
	var on := _screens
	var chapter: Dictionary = _chapters[index]
	on.say(str(chapter.name), 23)
	on.say(str(chapter.get("rule", "")), 15.5)
	on.say(str(chapter.get("tip", "")), 13.5, on.faint())
	on.row([["Back", _go_home]])
	var list := []
	for tangle in chapter.tangles:
		var done: bool = _kept.done.has(tangle.id)
		var tile := {"name": str(tangle.name) if done else "?", "draw": _draw_tile.bind(tangle.id), "press": _open.bind(tangle.id)}
		tile.stars = _stars(tangle.id)
		list.append(tile)
	on.tiles(list)


## A picture that was finished, or its tangle, faintly.
func _draw_tile(on: Control, room: Rect2, id: String) -> void:
	var tangle := Tangle.read(_find(id))
	var done: bool = _kept.done.has(id)
	var wide := minf(room.size.x, room.size.y * 1.35)
	var frame := Rect2(room.position + Vector2((room.size.x - wide) / 2, 0), Vector2(wide, room.size.y))
	var at := PackedVector2Array()
	for knot in tangle.answer if done else tangle.start:
		at.append(frame.position + knot / Tangle.CLOTH * frame.size)
	if done:
		Board.draw_patches(on, tangle, at, 1.0, _screens.point * 0.6)
	for i in tangle.threads.size():
		var colour: Color = _screens.tint.blue if tangle.tones[i] == 1 else _screens.tint.thread
		on.draw_line(at[tangle.threads[i].x], at[tangle.threads[i].y], Color(colour, 0.9 if done else 0.3), (1.6 if done else 1.0) * _screens.point, true)
	for spot in at:
		on.draw_circle(spot, 2.6 * _screens.point, Color(_screens.tint.knot, 1.0 if done else 0.55), true, -1.0, true)


func _options_page() -> void:
	var on := _screens
	on.say("Options", 23)
	var list := []
	for option in [["calm", "Less motion"], ["bold", "Bolder crossings"], ["quiet", "Silent"], ["easy", "Hide moves"]]:
		var key: String = option[0]
		list.append(["%s: %s" % [option[1], "yes" if _option(key) else "no"], func() -> void:
			_kept.options[key] = not _option(key)
			_use_options()
			_save()
			_screens.show_page(_options_page)])
	on.row(list, 1 if not on.upright else 2)
	on.row([["Back", _go_home, true]])

func _option(key: String) -> bool:
	return _kept.options.get(key, false) == true


func _use_options() -> void:
	_board.calm = _option("calm")
	_board.bold = _option("bold")
	_sounds.quiet = _option("quiet")
	_board.queue_redraw()


# --- Playing ----------------------------------------------------------------

func _play(tangle: Tangle, about: Dictionary) -> void:
	_now = about
	_note = about.get("tip", "")
	_board.begin(tangle)
	_screens.focusable = false
	var held := get_viewport().gui_get_focus_owner()
	if held:
		held.release_focus()
	_screens.show_page(_play_page)
	_keep_now()


func _open(id: String) -> void:
	var from := _find(id)
	if from.is_empty():
		return _go_home()
	var chapter := _chapter_of(id)
	_play(Tangle.read(from), {"mode": "chapter", "id": id, "tip": str(_chapters[chapter].get("rule", "")), "where": "%s, %d" % [_chapters[chapter].name, _chapters[chapter].tangles.find(from) + 1]})


func _open_quick() -> void:
	var level := int(_kept.quick.level)
	var seed_rule := int(Variations.rule("seed", 7))
	# The same seed always gives the same tangles. 0 means a new one every time.
	var number := seed_rule * 1000 + level if seed_rule != 0 else randi() % 1000000000 + 1
	_play_made(number, level, {"mode": "quick", "id": "quick", "level": level, "number": number, "tip": "Drag the knots until no two threads cross.", "where": "Quick tangle %d" % (level + 1)})


func _play_made(number: int, level: int, about: Dictionary) -> void:
	var tangle := Tangle.from_seed(_size_at(level), float(Variations.rule("threads.per_knot", 1.7)), number)
	tangle.title = about.where
	_play(tangle, about)


func _size_at(level: int) -> int:
	var sizes: Array = Variations.rule("tangles", [6])
	return int(sizes[level % sizes.size()]) if not sizes.is_empty() else 6


func _play_page() -> void:
	var on := _screens
	_board.place(on.main, on.point)
	if _board.tangle.title == _now.where:
		on.say(_now.where, 18)
	else:
		on.say(_now.where, 14, on.faint())
	var left: int = _board.faults.left
	var words := "%d crossing%s left" % [left, "" if left == 1 else "s"]
	if _board.tangle.allowed > 0:
		words = "%d crossing%s, leave %d" % [_board.faults.cross.size(), "" if _board.faults.cross.size() == 1 else "s", _board.tangle.allowed]
	on.say(words, 20, on.tint.held)
	if not _option("easy"):
		var goal := _board.tangle.goal()
		on.say("%d move%s%s" % [_board.moves, "" if _board.moves == 1 else "s", ", three stars within %d" % goal if goal > 0 and not _now.get("hinted", false) else ""], 14, on.faint())
	# Always room for two lines, so the buttons stay where they are.
	on.say(_note, 14).custom_minimum_size.y = 40 * on.point
	on.row([["Undo", _undo, false, not _board.history.is_empty()], ["Start over", _start_over, false, not _board.history.is_empty()],
		["Hint", _hint], ["Menu", _back]], 4 if on.upright else 2)


func _undo() -> void:
	_board.undo()
	_note = ""
	_screens.refresh()
	_keep_now()


func _start_over() -> void:
	_board.tangle.restart()
	_board.begin(_board.tangle)
	_now.erase("hinted")
	_note = _now.get("tip", "")
	_screens.refresh()
	_keep_now()


func _hint() -> void:
	if not _board.active:
		return
	_board.let_go()
	var counts: bool = (_board.tangle.best > 0 and not _option("easy")) or (_now.mode == "day" and _next_in_day(_now.day) == _now.level)
	if counts and not _now.get("hinted", false) and not _now.get("asked", false):
		_now.asked = true
		_note = "With a hint you can earn two stars at most this time. Press Hint again for one."
		if _now.mode == "day":
			_note = "Your result will say you had a hint. Press Hint again for one."
		return _screens.refresh()
	var hint := _board.tangle.hint()
	if hint.is_empty():
		return
	_now.hinted = true
	_board.hinted = hint
	_board.queue_redraw()
	if hint.gain > 0:
		_note = "Move this knot to the ring: %d fewer to go." % hint.gain
	else:
		_note = "Move this knot to the ring. It belongs there, and helps later."
	_screens.refresh()
	_keep_now()


func _back() -> void:
	_board.let_go()
	match _now.get("mode", ""):
		"chapter":
			var chapter := _chapter_of(_now.id)
			_leave()
			_screens.show_page(_chapter_page.bind(chapter))
		"day":
			Variations.emit_event("seed.asked", {})
			_leave()
			_screens.show_page(_days_page)
		_:
			_go_home()


func _on_moved() -> void:
	_note = ""
	if not _board.faults.stone.is_empty() and _board.faults.left <= 6:
		_note = "White rings show threads that lie on a stone."
	elif not _board.faults.touch.is_empty() and _board.faults.left <= 6:
		_note = "White rings show threads that run through a knot."
	_sounds.pluck(_board.faults.left)
	_screens.refresh()
	_keep_now()


func _on_refused(why: String) -> void:
	_note = {"nail": "That knot is nailed down.", "knot": "Too close to another knot, so it went back.", "stone": "A knot can't sit on a stone, so it went back."}.get(why, "It can't go there, so it went back.")
	_sounds.thud()
	_screens.refresh()


func _on_solved() -> void:
	var tangle := _board.tangle
	var count := 1
	if tangle.best > 0:
		count = 3 if _board.moves <= tangle.goal() else (2 if _board.moves <= tangle.goal() * 2 else 1)
		if _now.get("hinted", false):
			count = mini(count, 2)
	_now.stars = count
	_now.moves = _board.moves
	_now.undone = _board.undone
	match _now.mode:
		"chapter":
			var was: Dictionary = _kept.done.get(_now.id, {})
			_now.first = was.is_empty()
			_kept.done[_now.id] = {"stars": maxi(count, was.get("stars", 0)), "moves": mini(_board.moves, was.get("moves", 9999))}
		"quick":
			_kept.quick = {"level": int(_kept.quick.level) + 1, "solved": int(_kept.quick.solved) + 1}
		"day":
			_mark_day()
	_kept.now = {}
	_save()
	_sounds.chord()
	Variations.emit_event("tangle.solved", {"tangle": _now.get("level", 0), "moves": _board.moves, "id": _now.id, "stars": count})
	_note = "Untangled!"
	_screens.focusable = true
	_screens.show_page(_settling_page)
	_board.reveal()


## While the picture comes together: words only, nothing to press.
func _settling_page() -> void:
	_board.place(_screens.main, _screens.point)
	_screens.say("Untangled!", 24, _screens.tint.held)


func _result_page() -> void:
	var on := _screens
	_board.place(on.main, on.point)
	on.say(_board.tangle.title if _now.mode == "chapter" else "Untangled!", 24, on.tint.held)
	if not _option("easy"):
		if _now.mode == "chapter":
			on.stars(_now.stars)
		var words := "%d move%s" % [_now.moves, "" if _now.moves == 1 else "s"]
		if _now.mode == "chapter":
			words += ". Your fewest: %d." % _kept.done[_now.id].moves
			if _now.stars < 3:
				words += " Three stars: %d%s." % [_board.tangle.goal(), ", no hint" if _now.get("hinted", false) else ""]
		on.say(words, 14.5, on.faint())
	match _now.mode:
		"chapter":
			var next := _next_tangle(_now.id)
			if _kept.done.size() == _count() and _now.get("first", false):
				on.say("That is every picture. The whole box is untangled!", 15)
			var buttons := [["Next", _open.bind(next), true]] if next != "" else []
			buttons += [["Again", _open.bind(_now.id)], ["Menu", _back]]
			on.row(buttons)
		"quick":
			on.row([["Next", _open_quick, true], ["Menu", _back]])
		"day":
			var next := _next_in_day(_now.day)
			if next >= 0:
				on.row([["Next tangle", _open_in_day.bind(_now.day, next), true], ["Menu", _back]])
			else:
				on.say("That is all of %s. %s" % ["today's tangles" if _now.day == _today() else _day_name(_now.day), _until_next()], 14.5)
				on.row([["See the result", _back, true]])


func _unhandled_input(event: InputEvent) -> void:
	if _screens == null or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		if _board.tangle:
			if _screens.focusable and _now.get("moves") == null:
				return
			_back()
		else:
			_go_home()
		get_viewport().set_input_as_handled()
	elif _board.active:
		var key: int = event.keycode if event is InputEventKey else 0
		var button: int = event.button_index if event is InputEventJoypadButton else -1
		if key == KEY_U or key == KEY_Z or button == JOY_BUTTON_X:
			_undo()
		elif key == KEY_H or button == JOY_BUTTON_Y:
			_hint()
		elif key == KEY_R:
			_start_over()


# --- Chapters ---------------------------------------------------------------

func _find(id: String) -> Dictionary:
	for chapter in _chapters:
		for tangle in chapter.tangles:
			if tangle.id == id:
				return tangle
	return {}


func _chapter_of(id: String) -> int:
	for i in _chapters.size():
		if _chapters[i].tangles.any(func(tangle: Dictionary) -> bool: return tangle.id == id):
			return i
	return 0


func _count() -> int:
	var count := 0
	for chapter in _chapters:
		count += chapter.tangles.size()
	return count


func _done_in(index: int) -> int:
	return _chapters[index].tangles.filter(func(tangle: Dictionary) -> bool: return _kept.done.has(tangle.id)).size()


func _is_open(index: int) -> bool:
	return index == 0 or _done_in(index) > 0 or _done_in(index - 1) >= mini(OPENS, _chapters[index - 1].tangles.size())


func _stars(id: String) -> int:
	return _kept.done.get(id, {}).get("stars", 0)


## The next picture not finished yet, after `id` and then from the start, in
## the chapters that are open. "" when there is none.
func _next_tangle(id: String) -> String:
	var after := []
	var before := []
	var passed := id == ""
	for i in _chapters.size():
		for tangle in _chapters[i].tangles:
			if tangle.id == id:
				passed = true
			elif _is_open(i) and not _kept.done.has(tangle.id):
				(after if passed else before).append(tangle.id)
	after += before
	return after[0] if not after.is_empty() else ""


# --- Days -------------------------------------------------------------------
# With the `daily` rule on, the seed is a date such as 20261231. That day has
# one tangle for each size in `tangles`, and what the player did is kept.

func _daily() -> bool:
	return Variations.rule("daily", false) == true


func _today() -> int:
	return int(Variations.rule("seed", 0))


func _unix(day: int) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": day / 10000, "month": day / 100 % 100, "day": day % 100, "hour": 12, "minute": 0, "second": 0}))


func _day_before(day: int, back := 1) -> int:
	var date := Time.get_date_dict_from_unix_time(_unix(day) - back * DAY)
	return date.year * 10000 + date.month * 100 + date.day


func _day_name(day: int) -> String:
	return "%d %s %d" % [day % 100, MONTHS[clampi(day / 100 % 100 - 1, 0, 11)], day / 10000]


func _until_next() -> String:
	var left := DAY - int(Time.get_unix_time_from_system()) % DAY
	return "New ones in %d h %d min, at midnight UTC." % [left / 3600, left / 60 % 60]


func _a_day() -> int:
	return maxi(1, Variations.rule("tangles", [9]).size())


func _tries(day: int) -> Dictionary:
	return _kept.days.get(str(day), {})


func _next_in_day(day: int) -> int:
	for i in _a_day():
		if not _tries(day).has(str(i)):
			return i
	return -1


func _day_words(day: int) -> String:
	var parts := []
	for i in _a_day():
		var tried: Dictionary = _tries(day).get(str(i), {})
		parts.append("%d" % tried.first if not tried.is_empty() else "-")
	if _tries(day).is_empty():
		return "not played yet"
	return "%s moves" % " + ".join(parts)


## Days in a row with every tangle done on the day itself, up to today, or up
## to yesterday while today is still to play.
func _streak() -> int:
	var day := _today()
	if not _whole_day(day):
		day = _day_before(day)
	var count := 0
	while _whole_day(day):
		count += 1
		day = _day_before(day)
	return count


func _whole_day(day: int) -> bool:
	for i in _a_day():
		if _tries(day).get(str(i), {}).get("on_day", false) != true:
			return false
	return true


func _open_day(day: int) -> void:
	_open_in_day(day, maxi(0, _next_in_day(day)))


func _open_in_day(day: int, index: int) -> void:
	_play_made(day * 1000 + index, index, {"mode": "day", "id": "%d-%d" % [day, index + 1], "level": index, "number": day * 1000 + index,
		"day": day, "live": day == _today(), "tip": "Everyone has this tangle today." if day == _today() else "An earlier day, for practice.",
		"where": "%s, %d of %d" % [_day_name(day), index + 1, _a_day()]})


## The first try is the one that counts and can be compared; the best is kept
## beside it.
func _mark_day() -> void:
	Variations.emit_event("seed.asked", {})
	var tries: Dictionary = _tries(_now.day).duplicate()
	var key := str(_now.level)
	var was: Dictionary = tries.get(key, {})
	if was.is_empty():
		# Begun today and finished just past midnight still counts for the day.
		var on_day: bool = _now.live and (_now.day == _today() or _now.day == _day_before(_today()))
		was = {"first": _board.moves, "undone": _board.undone, "hinted": _now.get("hinted", false), "best": _board.moves, "on_day": on_day}
	else:
		was = was.duplicate()
		was.best = mini(was.best, _board.moves)
	tries[key] = was
	_kept.days[str(_now.day)] = tries
	# A year and a bit is plenty to look back on.
	var days: Array = _kept.days.keys()
	days.sort()
	while days.size() > 400:
		_kept.days.erase(days.pop_front())


func _days_page() -> void:
	var on := _screens
	var today := _today()
	on.say(str(Variations.rule("title")), 23)
	var streak := _streak()
	on.say("%d day%s in a row" % [streak, "" if streak == 1 else "s"] if streak > 0 else "Finish today's tangles to begin a row of days.", 15, on.tint.held)
	if _next_in_day(today) < 0:
		var undone := 0
		var hinted := false
		for tried in _tries(today).values():
			undone += int(tried.undone)
			hinted = hinted or tried.hinted
		on.say("Your first tries, to compare with a friend:", 13.5, on.faint())
		on.copyable("%s, %s: %s, %d undone%s." % [Variations.rule("title"), _day_name(today), _day_words(today), undone, ", with a hint" if hinted else ""])
		on.say(_until_next(), 13, on.faint())
	else:
		on.say("%d tangles a day, the same for everyone. The day changes at midnight UTC." % _a_day(), 14, on.faint())
	on.row([["Back", _go_home]])
	var list := []
	for back in 6:
		var day := _day_before(today, back)
		list.append({"name": "Today" if back == 0 else _day_name(day).trim_suffix(" %d" % (day / 10000)), "about": _day_words(day),
			"draw": _draw_day.bind(day), "press": _open_day.bind(day)})
	on.tiles(list)


## A day's tile: a loop of thread for each tangle, tied when it is done.
func _draw_day(on: Control, room: Rect2, day: int) -> void:
	var count := _a_day()
	for i in count:
		var tried: Dictionary = _tries(day).get(str(i), {})
		var at := room.get_center() + Vector2((i - (count - 1) / 2.0) * minf(room.size.x / count, 54 * _screens.point), 0)
		var wide := minf(minf(room.size.x / count, room.size.y) * 0.4, 20 * _screens.point)
		var full := not tried.is_empty()
		on.draw_circle(at, wide, Color(_screens.tint.held if full and tried.on_day else _screens.tint.thread, 1.0 if full else 0.35), full, -1.0 if full else 2.5 * _screens.point, true)
		if full:
			on.draw_polyline(PackedVector2Array([at + Vector2(-0.45, 0) * wide, at + Vector2(-0.1, 0.38) * wide, at + Vector2(0.5, -0.38) * wide]), _screens.tint.back, 3.5 * _screens.point, true)


# --- Saving -----------------------------------------------------------------

func _save() -> void:
	if _newer or Variations.save_slot() == 0:
		return
	var label := "%d of %d pictures" % [_kept.done.size(), _count()]
	if _daily():
		label = "%s: %s" % [_day_name(_today()), _day_words(_today())]
	Variations.checkpoint(label)


## Keeps the tangle being played, so that closing the game loses nothing.
func _keep_now() -> void:
	var about := _now.duplicate()
	about.erase("asked")
	about.merge({"knots": Array(_board.tangle.knots), "moves_made": _board.moves, "undone": _board.undone, "history": _board.history.slice(-80)}, true)
	_kept.now = about
	_save()


func _resume() -> bool:
	var was: Dictionary = _kept.now
	if was.is_empty():
		return false
	match was.get("mode"):
		"chapter":
			if _find(str(was.get("id", ""))).is_empty():
				return false
			_open(str(was.id))
		"quick", "day":
			if not was.get("number") is int or not was.get("level") is int or not was.get("where") is String or was.level < 0:
				return false
			if was.mode == "day" and (not _daily() or not was.get("day") is int or was.get("live") == null or not _is_day(was.day)):
				return false
			was = was.duplicate()
			_play_made(was.number, was.level, {"mode": was.mode, "id": str(was.get("id", "")), "level": was.level, "number": was.number,
				"day": was.get("day", 0), "live": was.get("live") == true, "tip": "Welcome back.", "where": was.where})
		_:
			return false
	# The knots go back where they were only if every one of them fits.
	var tangle := _board.tangle
	var places: Variant = was.get("knots")
	if places is Array and places.size() == tangle.knots.size() and places.all(func(at: Variant) -> bool: return at is Vector2 and at.is_finite()):
		tangle.knots.assign(places)
		var fair := true
		for i in places.size():
			fair = fair and (tangle.why_not(i, places[i]) == "") and (not tangle.nails.has(i) or places[i] == tangle.start[i])
			if tangle.twins.has(i):
				fair = fair and places[tangle.twins[i]].is_equal_approx(Vector2(Tangle.CLOTH - places[i].x, places[i].y))
		var moves: Variant = was.get("moves_made")
		if fair and moves is int and moves >= 0 and tangle.faults().left > 0:
			_board.moves = moves
			_board.undone = maxi(0, was.undone) if was.get("undone") is int else 0
			for step in was.get("history", []) if was.get("history") is Array else []:
				if step is Array and step.size() == 2 and step[0] is int and step[0] >= 0 and step[0] < places.size() and not tangle.nails.has(step[0]) and step[1] is Vector2 and step[1].is_finite():
					_board.history.append(step)
			if was.get("hinted") == true:
				_now.hinted = true
		else:
			tangle.restart()
	_board.refresh()
	_screens.refresh()
	_keep_now()
	return true


func _is_day(day: int) -> bool:
	return day >= 20200101 and day <= 29991231 and day / 100 % 100 in range(1, 13) and day % 100 in range(1, 32) and _day_before(_day_before(day), -1) == day


## Reads the save, and leaves out anything in it that makes no sense.
func _load() -> void:
	var was: Variant = Variations.loaded("knotwork", {})
	if not was is Dictionary or was.is_empty():
		return
	if not was.get("version") is int:
		return
	if was.version > VERSION:
		_newer = true
		return
	if was.get("done") is Dictionary:
		for id in was.done:
			var done: Variant = was.done[id]
			if id is String and done is Dictionary and done.get("stars") is int and done.get("moves") is int:
				_kept.done[id] = {"stars": clampi(done.stars, 1, 3), "moves": maxi(1, done.moves)}
	if was.get("options") is Dictionary:
		for key in ["calm", "bold", "quiet", "easy"]:
			if was.options.get(key) is bool:
				_kept.options[key] = was.options[key]
	if was.get("quick") is Dictionary:
		for key in ["level", "solved"]:
			if was.quick.get(key) is int:
				_kept.quick[key] = clampi(was.quick[key], 0, 1000000)
	if was.get("days") is Dictionary:
		for day in was.days:
			if not day is String or not day.is_valid_int() or not _is_day(int(day)) or not was.days[day] is Dictionary:
				continue
			var tries := {}
			for key in was.days[day]:
				var tried: Variant = was.days[day][key]
				if key is String and key.is_valid_int() and tried is Dictionary and tried.get("first") is int and tried.get("best") is int:
					tries[key] = {"first": maxi(1, tried.first), "best": maxi(1, tried.best), "undone": maxi(0, tried.undone) if tried.get("undone") is int else 0,
						"hinted": tried.get("hinted") == true, "on_day": tried.get("on_day") == true}
			if not tries.is_empty():
				_kept.days[day] = tries
	if was.get("now") is Dictionary:
		_kept.now = was.now
