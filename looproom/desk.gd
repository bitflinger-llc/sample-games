extends Control
## The desk: the squares, the buttons round them and the pages over them. The
## sound is band.gd's, the squares are grid.gd's, a tune is plain data (see
## tune.gd), and what a project asks for is judged by goals.gd.

const Band := preload("band.gd")
const Grid := preload("grid.gd")
const Kit := preload("kit.gd")
const Tune := preload("tune.gd")
const Goals := preload("goals.gd")

const PART := "looproom"
const VERSION := 1
const SHELF := 8
const UNDO_MOST := 80
const TOUCH := ["", "Soft", "Plain", "Loud"]
const PITCHES := ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

var rows: Array = []
var steps := 16
var tint := {}
var band: Node
var tune: Dictionary
var pen := 2

var _kit := Kit.new()
var _grid: Control
var _voices: Dictionary
var _dials: Array = []
var _dials_first := {}
var _list: Array = []            # the projects
var _shelf: Array = []
var _slot := 0
var _work := {}                  # by project: {tune, round}
var _done := {}
var _project := {}               # the one that is open, or empty
var _was_in := ""                # the project open when the game was last left
var _round := 0                  # which echo goal
var _start: Dictionary           # the tune as the project began
var _volume := 0.8
var _pattern := 0
var _undone: Array = []
var _redo: Array = []
var _before := {}
var _heard := {"turns": 0, "songs": 0}
var _counting := false
var _told := false               # the end of this project has been shown
var _target := false             # what sounds now is the hidden one
var _checks := 0
var _hints := {}
var _turns := 0
var _held := {}                  # {step, link} while paused
var _waiting := Callable()       # what to play once the voices are ready
var _page := ""
var _page_with: Variant = null
var _removed := {}               # the last tune taken off the shelf
var _may_save := true
var _status: Label
var _said := ""
var _say_until := 0.0
var _clock := 0.0
var _buttons := {}
var _face: Control
var _sheet: Control               # the open page


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours", {})
	for key in ["back", "cell", "beat", "ink", "button"]:
		tint[key] = Color(str(colours.get(key, "4a3c96")))
	_kit.ink = tint.ink
	_kit.button = tint.button
	_kit.back = tint.back
	_kit.card = tint.cell
	rows = Variations.rule("rows", [])
	steps = clampi(int(Variations.rule("steps", 16)), 4, 32)
	_voices = Variations.rule("voices", {})
	_dials = Variations.rule("dials", [])
	for dial: Dictionary in _dials:
		_dials_first[dial.key] = float(Variations.rule(dial.key, dial.low))
	_list = Variations.rule("projects", [])
	band = Band.new()
	band.voices = _voices
	band.seconds = clampf(float(Variations.rule("note.seconds", 0.9)), 0.05, 3.0)
	band.loud = clampf(float(Variations.rule("volume", 0.5)), 0.0, 1.0)
	add_child(band)
	band.step_heard.connect(_on_step)
	band.finished.connect(_on_finished)
	Variations.rule_changed.connect(_on_rule)
	_load()
	Variations.save_part(PART, _saved)
	band.set_volume(_volume)
	_open_tune(_shelf[_slot])
	_go("start")
	resized.connect(_build)
	_build.call_deferred()


# --- Saving --------------------------------------------------------------------

func _starter(named: String) -> Dictionary:
	return Tune.fresh(rows, steps, float(Variations.rule("bpm", 104.0)), Variations.rule("pattern", []), _dials_first, named)


func _saved() -> Dictionary:
	return {"version": VERSION, "shelf": _shelf.duplicate(true), "slot": _slot, "work": _work.duplicate(true),
		"done": _done.keys(), "volume": _volume, "project": _project.get("id", "")}


func _load() -> void:
	_shelf.resize(SHELF)
	var from: Variant = Variations.loaded(PART)
	if from is Dictionary:
		var version: Variant = from.get("version")
		if (version is int or version is float) and version > VERSION:
			_may_save = false
			from = null
	if from is Dictionary:
		var kept: Variant = from.get("shelf")
		if kept is Array:
			for i in mini(SHELF, kept.size()):
				_shelf[i] = Tune.clean(kept[i], _starter("Tune %d" % (i + 1)), _voices.keys(), _dials)
		var slot: Variant = from.get("slot")
		if slot is int or slot is float:
			_slot = clampi(int(slot), 0, SHELF - 1)
		var volume: Variant = from.get("volume")
		if (volume is int or volume is float) and is_finite(volume):
			_volume = clampf(volume, 0.0, 1.0)
		var work: Variant = from.get("work")
		for one: Dictionary in _list:
			if from.get("done") is Array and one.id in from.done:
				_done[one.id] = true
			if work is Dictionary and work.get(one.id) is Dictionary:
				var made: Variant = Tune.clean(work[one.id].get("tune"), _project_start(one), _voices.keys(), _dials)
				if made != null:
					var at: Variant = work[one.id].get("round", 0)
					_work[one.id] = {"tune": made, "round": clampi(int(at) if (at is int or at is float) else 0, 0, one.goals.size() - 1)}
		if from.get("project") is String and _work.has(from.project):
			_was_in = from.project
	if _shelf[_slot] == null:
		_slot = 0
		for i in SHELF:
			if _shelf[i] != null:
				_slot = i
				break
	if _shelf[_slot] == null:
		_shelf[_slot] = _starter("First loop")


func _keep() -> void:
	if _project.is_empty():
		_shelf[_slot] = tune
	else:
		_work[_project.id] = {"tune": tune, "round": _round}
	if _may_save:
		Variations.checkpoint(str(_project.get("name", tune.name)))


# --- The tune ------------------------------------------------------------------

func _open_tune(what: Dictionary) -> void:
	_silence()
	tune = what
	_undone.clear()
	_redo.clear()
	_pattern = 0
	_heard = {"turns": 0, "songs": 0}
	_counting = false
	band.solo = -1
	band.as_song = false
	_apply()


## The band and the dials follow whatever tune is open.
func _apply() -> void:
	for dial: Dictionary in _dials:
		var value: float = tune.dials.get(dial.key, _dials_first[dial.key])
		if not is_equal_approx(float(Variations.rule(dial.key, dial.low)), value):
			Variations.set_rule(dial.key, value)
	band.tune = tune if not _target else band.tune
	band.pattern = _pattern
	band.want(tune.rows)


func _on_rule(key: String, _value: Variant) -> void:
	for dial: Dictionary in _dials:
		if dial.key == key:
			band.changed(dial.get("voices", _voices.keys()))


func begin_change() -> void:
	_before = tune.duplicate(true)


func end_change() -> void:
	if _before.is_empty():
		return
	if _before != tune:
		_undone.append(_before)
		if _undone.size() > UNDO_MOST:
			_undone.pop_front()
		_redo.clear()
		_keep()
	_before = {}
	_apply()
	_judge()
	_refresh()


func change(act: Callable) -> void:
	_grid.let_go()
	begin_change()
	act.call()
	end_change()


func _step_back(from: Array, to: Array) -> void:
	# A finger still painting finishes first, so its stroke is one thing to undo.
	_grid.let_go()
	if from.is_empty():
		return
	to.append(tune.duplicate(true))
	tune = from.pop_back()
	_keep()
	_apply()
	_judge()
	_refresh()


func level(row: int, step: int) -> int:
	return Tune.level(tune, _pattern, row, step)


func paint(row: int, step: int, to: int) -> void:
	Tune.put(tune, _pattern, row, step, to)
	_hints.erase(Vector2i(step, row))
	if to > 0 and not band.playing:
		band.taste(tune.rows[row], to)
	Variations.emit_event("cell.toggled", {"row": row, "step": step, "on": to > 0})
	_grid.queue_redraw()


func _echo() -> Dictionary:
	return _project.goals[_round] if _project.get("echo", false) else {}


func may_paint(row: int, aloud := true) -> bool:
	var goal := _echo()
	if goal.is_empty() or row in goal.rows:
		return true
	if aloud:
		var names: Array = goal.rows.map(func(one: int) -> String: return row_name(one))
		say("This round only uses %s." % ", ".join(names))
	return false


func is_hint(row: int, step: int) -> bool:
	return _hints.has(Vector2i(step, row))


func row_name(row: int) -> String:
	var named := str(rows[row].get("name", ""))
	var note := int(tune.rows[row].note)
	if not rows[row].has("note") and tune.rows[row].voice == rows[row].get("voice"):
		return named
	var pitch: String = PITCHES[note % 12]
	if note == int(rows[row].get("note", -1)) and named != pitch:
		return named
	return "%s%d" % [pitch, note / 12 - 1]


# --- Playing -------------------------------------------------------------------

func _silence() -> void:
	_waiting = Callable()
	_target = false
	_held = {}
	if band.playing:
		band.halt()
	if _grid != null:
		_grid.here = -1


func _play() -> void:
	if band.playing and not _target:
		# Pause: carry on from the step being heard.
		_held = {"step": maxi(0, _grid.here), "link": _link_heard}
		band.halt()
	else:
		var from := _held
		if _target:
			_silence()
		band.tune = tune
		band.pattern = _pattern
		band.once = false
		_when_ready(func() -> void: band.play(int(from.get("step", 0)), int(from.get("link", 0))))
		_held = {}
	_refresh()


var _link_heard := 0


func _stop() -> void:
	_silence()
	_counting = false
	_refresh()


func _when_ready(act: Callable) -> void:
	if band.ready_for(tune.rows):
		act.call()
	else:
		_waiting = act
		say("Tuning the instruments...")


func _hear() -> void:
	var goal := _echo()
	if goal.is_empty():
		return
	_silence()
	_target = true
	var hidden := tune.duplicate(true)
	for i in hidden.rows.size():
		hidden.rows[i].mute = false
		hidden.rows[i].volume = 3
	var lines: Array = []
	for row in rows.size():
		var at: int = goal.rows.find(row)
		lines.append(str(goal.lines[at]) if at >= 0 else "")
	hidden.patterns[0] = Tune.read_pattern(lines, rows.size(), steps)
	band.tune = hidden
	band.pattern = 0
	band.as_song = false
	band.once = true
	band.solo = -1
	_when_ready(func() -> void: band.play())
	_refresh()


func _on_step(place: Dictionary) -> void:
	_link_heard = place.link
	if place.first and not _target:
		Variations.emit_event("loop.turned", {"turns": _turns, "notes": Tune.notes_in(tune, place.pattern)})
		_turns += 1
		_counting = _rest_done()
	_grid.here = place.step if _target or place.pattern == _pattern else -1
	if _grid.shown < steps and _grid.here >= 0 and _target:
		_grid.first = _grid.here / _grid.shown * _grid.shown
	if place.last and not _target and _counting:
		_heard.turns += 1
		_heard.songs += int(band.as_song)
		_judge()
		_refresh()
	if band.as_song and _page == "":
		_light_patterns(place.pattern)
	_grid.queue_redraw()


func _on_finished() -> void:
	_target = false
	_grid.here = -1
	band.tune = tune
	band.once = false
	_refresh()


# --- Projects ------------------------------------------------------------------

func _project_start(one: Dictionary) -> Dictionary:
	var first: Array = Variations.rule("pattern", []) if one.get("start", false) else one.get("pattern", [])
	return Tune.fresh(rows, steps, float(one.get("bpm", 104.0)), first, _dials_first, str(one.name))


func _open_project(one: Dictionary, again := false) -> void:
	_grid.let_go()
	_project = one
	_start = _project_start(one)
	if again or not _work.has(one.id) or (one.get("echo", false) and _done.has(one.id) and _work[one.id].round == one.goals.size() - 1):
		_work[one.id] = {"tune": _start.duplicate(true), "round": 0}
	_round = _work[one.id].round
	_hints.clear()
	_checks = 0
	_open_tune(_work[one.id].tune)
	_told = false
	_keep()
	_go("goals")


func _leave_project() -> void:
	_grid.let_go()
	_project = {}
	_hints.clear()
	_open_tune(_shelf[_slot])
	_keep()
	_go("")


func _met(goal: Dictionary) -> bool:
	return Goals.met(goal, tune, _start, _heard)


func _rest_done() -> bool:
	if _project.is_empty() or _project.get("echo", false):
		return false
	return _project.goals.all(func(goal: Dictionary) -> bool: return goal.kind in ["heard", "song"] or _met(goal))


func _judge() -> void:
	if _project.is_empty():
		return
	if _project.get("echo", false):
		if _met(_echo()):
			_end_round()
		return
	if not _rest_done():
		_heard = {"turns": 0, "songs": 0}
		_counting = false
	elif not _told and _project.goals.all(_met):
		_told = true
		_finish()


func _end_round() -> void:
	Variations.emit_event("round.done", {"project": _project.id, "round": _round})
	_hints.clear()
	_checks = 0
	if _round == _project.goals.size() - 1:
		_finish()
		return
	_round += 1
	tune.patterns[0] = Tune.empty_pattern(rows.size(), steps)
	_undone.clear()
	_redo.clear()
	_keep()
	say("That's it, note for note. Round %d of %d: tap Hear it." % [_round + 1, _project.goals.size()], 6.0)


func _finish() -> void:
	_done[_project.id] = true
	_keep()
	Variations.emit_event("project.done", {"id": _project.id})
	_go("finish")


func _check() -> void:
	var goal := _echo()
	if goal.is_empty():
		return
	_checks += 1
	var told := Goals.echo(goal, tune, 0)
	var text := "%d of %d found" % [told.right, told.of]
	if told.extra > 0:
		text += ", and %d that %s not there" % [told.extra, "is" if told.extra == 1 else "are"]
	say(text + (". Goals has a hint." if _checks >= 3 else "."), 6.0)


func _hint() -> void:
	var goal := _echo()
	for step in steps:
		for row: int in goal.rows:
			if Goals.asks(goal, row, step) and level(row, step) == 0 and not is_hint(row, step):
				_hints[Vector2i(step, row)] = true
				_grid.first = step / _grid.shown * _grid.shown
				_go("")
				say("Look for the outline.")
				return
	_go("")
	say("Every note is there. Take away the ones that don't belong.")


func _to_shelf() -> bool:
	for i in SHELF:
		if _shelf[i] == null:
			_shelf[i] = tune.duplicate(true)
			_shelf[i].name = Tune.a_name(_names())
			_slot = i
			return true
	say("The shelf is full. Take a tune off it first.")
	return false


func _names() -> Array:
	return _shelf.filter(func(one: Variant) -> bool: return one != null).map(func(one: Dictionary) -> String: return one.name)


# --- The screen ----------------------------------------------------------------

func say(text: String, long := 4.0) -> void:
	_said = text
	_say_until = _clock + long
	_refresh_line()


func _build() -> void:
	if size.x < 2 or size.y < 2:
		return
	if _grid != null:
		_grid.let_go()
	var first: int = _grid.first if _grid != null else 0
	var here: int = _grid.here if _grid != null else -1
	if _face != null:
		_face.hide()
		_face.queue_free()
	_kit.fit(size, Vector2(get_window().size))
	var unit: float = _kit.unit
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.theme = _kit.theme
	add_child(_face)
	var back := ColorRect.new()
	back.color = tint.back
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.add_child(back)

	var edge := 6 * unit
	var tall := size.y > size.x
	var column := clampf(size.x * 0.24, 4 * 47 * unit, 4 * 62 * unit)
	var board := Rect2(edge, edge + 26 * unit, size.x - edge * 2, 0)
	var deck: Rect2
	var lines := _deck_lines(false).size()
	if tall:
		var most := clampf((size.y - board.position.y - edge * 2) - lines * 48 * unit, 200 * unit, (18 + 62 * rows.size()) * unit)
		board.size.y = most
		deck = Rect2(edge, board.end.y + edge, board.size.x, lines * 48 * unit)
	else:
		board.size = Vector2(size.x - edge * 3 - column, size.y - board.position.y - edge)
		deck = Rect2(board.end.x + edge, edge, column, size.y - edge * 2)
	_status = _kit.words("", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.position = Vector2(edge, 4 * unit)
	_status.size = Vector2(board.size.x, 24 * unit)
	_face.add_child(_status)
	_grid = Grid.new()
	_grid.desk = self
	_grid.kit = _kit
	_grid.side = 54 * unit
	_grid.ruler = 20 * unit
	_grid.position = board.position
	_grid.size = board.size
	# As many steps as leave each square wide enough for a finger.
	_grid.shown = steps
	while _grid.shown > 4 and (board.size.x - _grid.side) / _grid.shown < 37 * unit:
		_grid.shown = ceili(_grid.shown / 2.0 / 4.0) * 4 if _grid.shown > 8 else 4
	_grid.first = clampi(first / _grid.shown * _grid.shown, 0, maxi(0, steps - 1))
	_grid.here = here
	_face.add_child(_grid)

	_buttons.clear()
	var specs := _deck_lines(_grid.shown < steps)
	var high := minf(52 * unit, (deck.size.y - (specs.size() - 1) * 4 * unit) / specs.size())
	for i in specs.size():
		var x := deck.position.x
		var whole := 0
		for spec: Array in specs[i]:
			whole += spec[1]
		var each: float = (deck.size.x - (specs[i].size() - 1) * 4 * unit) / whole
		for spec: Array in specs[i]:
			var made: Button = _kit.press("", _tapped.bind(spec[0]))
			made.focus_mode = Control.FOCUS_NONE
			made.clip_text = true
			made.add_theme_font_size_override("font_size", roundi((14 if each >= 58 * unit else 12) * unit))
			made.custom_minimum_size = Vector2.ZERO
			made.position = Vector2(x, deck.position.y + i * (high + 4 * unit))
			made.size = Vector2(each * spec[1], high)
			x += made.size.x + 4 * unit
			_face.add_child(made)
			_buttons[spec[0]] = made
	_show_page()
	_refresh()


func _deck_lines(paged: bool) -> Array:
	var out: Array = [
		[["play", 2], ["stop", 1], ["song", 1]],
		[["p0", 1], ["p1", 1], ["p2", 1], ["p3", 1]],
		[["slower", 1], ["tempo", 1], ["faster", 1], ["swing", 1]],
		[["pen", 2], ["undo", 1], ["redo", 1]],
		[["steps", 2], ["clear", 2]] if paged else [["clear", 4]],
		[["projects", 2], ["tunes", 2]],
		[["chain", 2], ["more", 2]] if _dials.is_empty() else [["chain", 1], ["dials", 1], ["more", 2]],
	]
	if not _project.is_empty():
		out.append([["goals", 2], ["hear", 1], ["check", 1]] if _project.get("echo", false) else [["goals", 4]])
	return out


func _refresh() -> void:
	if _buttons.is_empty():
		return
	var echo: bool = _project.get("echo", false)
	var words := {
		"play": "Pause" if band.playing and not _target else "Play", "stop": "Stop", "song": "Song" if band.as_song else "Loop",
		"slower": "–", "tempo": "%d" % roundi(tune.bpm), "faster": "+", "swing": "Swing" if int(tune.swing) == 0 else "Swing %d" % int(tune.swing),
		"pen": "Touch: %s" % TOUCH[pen], "undo": "Undo", "redo": "Redo",
		"steps": "Steps %d–%d" % [_grid.first + 1, mini(steps, _grid.first + _grid.shown)], "clear": "Clear" if echo else "Clear %s" % Tune.LETTERS[_pattern],
		"projects": "Projects", "tunes": "Shelf", "chain": "Build" if not _dials.is_empty() else "Build song", "dials": "Dials", "more": "More",
		"goals": "Goals", "hear": "Hear it", "check": "Check",
	}
	for i in 4:
		words["p%d" % i] = Tune.LETTERS[i]
	for key: String in _buttons:
		_buttons[key].text = words[key]
	_buttons.undo.disabled = _undone.is_empty()
	_buttons.redo.disabled = _redo.is_empty()
	_buttons.tempo.disabled = true
	_buttons.tempo.add_theme_color_override("font_disabled_color", tint.ink)
	_buttons.stop.disabled = not band.playing and _held.is_empty()
	for key in ["song", "chain", "p1", "p2", "p3"]:
		_buttons[key].disabled = echo
	_light("song", band.as_song)
	_light("swing", int(tune.swing) > 0)
	_light_patterns(-1)
	_refresh_line()
	_grid.queue_redraw()


func _light(key: String, on: bool) -> void:
	if not _buttons.has(key):
		return
	var plate: StyleBoxFlat = _kit.plate(tint.button.lightened(0.3) if on else tint.button)
	if on:
		plate.border_color = tint.ink
		plate.set_border_width_all(maxi(1, roundi(2 * _kit.unit)))
	_buttons[key].add_theme_stylebox_override("normal", plate)


func _light_patterns(sounding: int) -> void:
	for i in 4:
		_light("p%d" % i, i == _pattern)
		if _buttons.has("p%d" % i):
			_buttons["p%d" % i].text = Tune.LETTERS[i] + (" ♪" if i == sounding else "")


func _refresh_line() -> void:
	if _status == null:
		return
	if _clock < _say_until:
		_status.text = _said
	elif _project.is_empty():
		_status.text = tune.name + ("" if _may_save else "  (not saved: made by a newer version)")
	elif _project.get("echo", false):
		_status.text = "%d of %d: %s" % [_round + 1, _project.goals.size(), _echo().say]
	else:
		var left: Array = _project.goals.filter(func(goal: Dictionary) -> bool: return not _met(goal))
		_status.text = "%s: done" % _project.name if left.is_empty() else "%d to go: %s" % [left.size(), left[0].say]


func _process(delta: float) -> void:
	var was := _clock < _say_until
	_clock += delta
	if was and _clock >= _say_until:
		_refresh_line()
	if _waiting.is_valid() and band.ready_for(tune.rows):
		var act := _waiting
		_waiting = Callable()
		_say_until = 0.0
		act.call()
		_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and band != null and band.playing:
		if _target:
			_silence()
		else:
			_play()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and _grid != null:
		_grid.let_go()


func _tapped(key: String) -> void:
	match key:
		"play": _play()
		"stop": _stop()
		"song":
			var on: bool = not band.as_song
			_stop()
			band.as_song = on
			say("Plays the whole song: %s" % _chain_words() if on else "Plays pattern %s round and round" % Tune.LETTERS[_pattern])
		"p0", "p1", "p2", "p3":
			_grid.let_go()
			_pattern = int(key[1])
			band.pattern = _pattern
		"slower": change(func() -> void: tune.bpm = maxf(40.0, tune.bpm - 4.0))
		"faster": change(func() -> void: tune.bpm = minf(220.0, tune.bpm + 4.0))
		"swing": change(func() -> void: tune.swing = (int(tune.swing) + 1) % Tune.SWINGS.size())
		"pen": pen = {2: 3, 3: 1, 1: 2}[pen]
		"undo": _step_back(_undone, _redo)
		"redo": _step_back(_redo, _undone)
		"steps":
			_grid.let_go()
			_grid.first = _grid.first + _grid.shown if _grid.first + _grid.shown < steps else 0
		"clear":
			change(func() -> void: tune.patterns[_pattern] = Tune.empty_pattern(rows.size(), steps))
			say("Cleared. Undo brings it back.")
		"hear": _hear()
		"check": _check()
		_: _go(key)
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if _page != "":
		if event.keycode == KEY_ESCAPE and not event.echo:
			_go("")
			get_viewport().set_input_as_handled()
		return
	var way: Vector2i = {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}.get(event.keycode, Vector2i.ZERO)
	if way != Vector2i.ZERO:
		if _grid.cursor.x < 0:
			_grid.cursor = Vector2i(_grid.first, 0)
		else:
			_grid.cursor = Vector2i(posmod(_grid.cursor.x + way.x, steps), posmod(_grid.cursor.y + way.y, rows.size()))
		_grid.first = _grid.cursor.x / _grid.shown * _grid.shown
		_refresh()
		get_viewport().set_input_as_handled()
		return
	if event.echo:
		return
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			var at: Vector2i = _grid.cursor
			if at.x >= 0 and may_paint(at.y):
				change(func() -> void: paint(at.y, at.x, 0 if level(at.y, at.x) == pen else pen))
		KEY_R:
			if _grid.cursor.y >= 0:
				open_row(_grid.cursor.y)
		KEY_SPACE: _tapped("play")
		KEY_S: _tapped("stop")
		KEY_L:
			if not _buttons.song.disabled: _tapped("song")
		KEY_1, KEY_2, KEY_3, KEY_4:
			if not _buttons["p%d" % (event.keycode - KEY_1)].disabled: _tapped("p%d" % (event.keycode - KEY_1))
		KEY_MINUS, KEY_KP_SUBTRACT: _tapped("slower")
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: _tapped("faster")
		KEY_P: _tapped("pen")
		KEY_C: _tapped("clear")
		KEY_Z: _tapped("redo" if event.shift_pressed else "undo")
		KEY_Y: _tapped("redo")
		KEY_H: _tapped("hear")
		KEY_K: _tapped("check")
		KEY_G: _go("goals" if not _project.is_empty() else "projects")
		KEY_ESCAPE, KEY_M: _go("more")
		_: return
	get_viewport().set_input_as_handled()


# --- Pages ---------------------------------------------------------------------

func open_row(row: int) -> void:
	_go("row", row)


func _go(page: String, with: Variant = null) -> void:
	var was := _page
	_page = page
	_page_with = with
	if _grid != null:
		_grid.let_go()
	# The buttons change with the project, so coming back builds them again.
	if _face != null:
		if page == "" and was != "":
			_build()
		else:
			_show_page()


func _show_page() -> void:
	if _face == null:
		return
	# Not freed at once: the button that led here may be one of its own.
	if is_instance_valid(_sheet):
		_sheet.hide()
		_sheet.queue_free()
	_sheet = null
	match _page:
		"start": _page_start()
		"projects": _page_projects()
		"goals": _page_goals()
		"finish": _page_finish()
		"tunes": _page_tunes()
		"chain": _page_chain()
		"dials": _page_dials()
		"more": _page_more()
		"help": _page_help()
		"row": _page_row(int(_page_with))


func _paper(title: String) -> VBoxContainer:
	var list: VBoxContainer = _kit.page(_face, title, _go.bind(""))
	_sheet = _face.get_child(-1)
	return list


func _chain_words() -> String:
	return " ".join(tune.chain.map(func(one: int) -> String: return Tune.LETTERS[one]))


func _page_start() -> void:
	var list := _paper(str(Variations.rule("title", "Looproom")))
	list.add_child(_kit.words(str(Variations.rule("title.line", "")), 16))
	list.add_child(_kit.press("Carry on with %s" % _shelf[_slot].name if Variations.has_save() and _may_save else "Make a tune", _leave_project, 220))
	for one: Dictionary in _list:
		if one.id == _was_in:
			list.add_child(_kit.press("Carry on with the project %s" % one.name, _open_project.bind(one), 220))
	list.add_child(_kit.press("Projects: %d of %d done" % [_done.size(), _list.size()], _go.bind("projects"), 220))
	list.add_child(_kit.press("How it works", _go.bind("help"), 220))
	list.add_child(_kit.words("Nothing sounds until you press Play. There is no score and no wrong tune.", 13, true))
	if not _may_save:
		list.add_child(_kit.words("This slot was saved by a newer version of the game. You can play, but nothing will be kept, so that save stays safe.", 14))


func _page_projects() -> void:
	var list := _paper("Projects")
	list.add_child(_kit.words("Each is a few minutes, in any order. A project has a tune of its own, so your shelf is left alone.", 14, true))
	if not _project.is_empty():
		list.add_child(_kit.press("Leave %s, back to my own tune" % _project.name, _leave_project, 220))
	for one: Dictionary in _list:
		var text: String = one.name + ("   (done)" if _done.has(one.id) else "   (begun)" if _work.has(one.id) else "")
		list.add_child(_kit.press(text, _open_project.bind(one), 220))
		list.add_child(_kit.words(one.about, 13, true))


func _page_goals() -> void:
	if _project.is_empty():
		_page_projects()
		return
	var list := _paper(_project.name)
	list.add_child(_kit.words(_project.about, 16))
	for i in _project.goals.size():
		var goal: Dictionary = _project.goals[i]
		var state := "Done" if _project.get("echo", false) and i < _round or not _project.get("echo", false) and _met(goal) else "Now" if _project.get("echo", false) and i == _round else "To do"
		list.add_child(_kit.words("%s:  %s" % [state, goal.say], 15, state == "Done"))
	list.add_child(_kit.press("Begin" if _undone.is_empty() else "Carry on", _go.bind(""), 220))
	var more: Array = []
	if _project.get("echo", false):
		more.append(_kit.press("Show me one note", _hint, 150))
	more.append(_kit.press("Start it again", _open_project.bind(_project, true), 120))
	more.append(_kit.press("Leave it", _leave_project, 90))
	list.add_child(_kit.line(more))


func _page_finish() -> void:
	var list := _paper(_project.name)
	list.add_child(_kit.words("Done. %d of %d projects." % [_done.size(), _list.size()], 18))
	var next := {}
	for one: Dictionary in _list:
		if next.is_empty() and not _done.has(one.id):
			next = one
	if not next.is_empty():
		list.add_child(_kit.press("Next: %s" % next.name, _open_project.bind(next), 220))
	else:
		list.add_child(_kit.words("That was the last one. Everything here is yours to play with now.", 15))
	list.add_child(_kit.press("Keep playing with this", _go.bind(""), 220))
	if not _project.get("echo", false):
		list.add_child(_kit.press("Put this tune on my shelf", func() -> void:
			if _to_shelf():
				var named: String = _shelf[_slot].name
				_leave_project()
				say("On your shelf as %s." % named), 220))
	list.add_child(_kit.press("All projects", _go.bind("projects"), 220))


func _page_tunes() -> void:
	var list := _paper("Shelf")
	list.add_child(_kit.words("Your tunes save themselves. Room for %d." % SHELF, 14, true))
	if not _project.is_empty():
		list.add_child(_kit.press("Put this project's tune on the shelf", func() -> void:
			if _to_shelf():
				_leave_project(), 220))
	if not _removed.is_empty():
		list.add_child(_kit.press("Put %s back" % _removed.name, func() -> void:
			var free := _shelf.find(null)
			if free >= 0:
				_shelf[free] = _removed
				_removed = {}
				_keep()
			_go("tunes"), 220))
	for i in SHELF:
		if _shelf[i] == null:
			continue
		var one: Dictionary = _shelf[i]
		var open: bool = _project.is_empty() and i == _slot
		list.add_child(_kit.words("%s%s" % [one.name, "   (open)" if open else ""], 16))
		var acts: Array = []
		if not open:
			acts.append(_kit.press("Open", func() -> void:
				_slot = i
				_leave_project(), 70))
		acts.append(_kit.press("New name", func() -> void:
			one.name = Tune.a_name(_names())
			_keep()
			_go("tunes"), 90))
		acts.append(_kit.press("Copy", func() -> void:
			var free := _shelf.find(null)
			if free < 0:
				_go("")
				say("The shelf is full. Take a tune off it first.")
				return
			_shelf[free] = one.duplicate(true)
			_shelf[free].name = Tune.a_name(_names())
			_keep()
			_go("tunes"), 70))
		if not open:
			acts.append(_kit.press("Take off", func() -> void:
				_removed = one
				_shelf[i] = null
				if i == _slot:
					_slot = 0
					while _slot < SHELF - 1 and _shelf[_slot] == null:
						_slot += 1
					if _shelf[_slot] == null:
						_slot = 0
						_shelf[0] = _starter("First loop")
				_keep()
				_go("tunes"), 80))
		list.add_child(_kit.line(acts))
	if _shelf.has(null):
		list.add_child(_kit.press("New empty tune", func() -> void:
			var free := _shelf.find(null)
			var made := _starter(Tune.a_name(_names()))
			made.patterns[0] = Tune.empty_pattern(rows.size(), steps)
			_shelf[free] = made
			_slot = free
			_leave_project(), 220))


func _page_chain() -> void:
	var list := _paper("Build a song")
	list.add_child(_kit.words("A song plays patterns one after another, up to %d. Switch Loop to Song to hear it." % Tune.CHAIN_MOST, 14, true))
	list.add_child(_kit.words(_chain_words(), 26))
	var adds: Array = []
	for i in 4:
		var add: Button = _kit.press("Add %s" % Tune.LETTERS[i], func() -> void:
			change(func() -> void: tune.chain.append(i))
			_show_unless_done("chain"), 70)
		add.disabled = tune.chain.size() >= Tune.CHAIN_MOST
		adds.append(add)
	list.add_child(_kit.line(adds))
	var less: Button = _kit.press("Take off the last", func() -> void:
		change(func() -> void: tune.chain.pop_back())
		_show_unless_done("chain"), 130)
	less.disabled = tune.chain.size() < 2
	var fresh: Button = _kit.press("Start over with %s" % Tune.LETTERS[_pattern], func() -> void:
		change(func() -> void: tune.chain = [_pattern])
		_show_unless_done("chain"), 150)
	list.add_child(_kit.line([less, fresh]))
	list.add_child(_kit.press("Play the song", func() -> void:
		_go("")
		_stop()
		band.as_song = true
		_play(), 220))


## A change can finish a project, and then its last page is what to show.
func _show_unless_done(page: String) -> void:
	if _page != "finish":
		_go(page, _page_with)


func _page_dials() -> void:
	var list := _paper("Dials")
	for dial: Dictionary in _dials:
		var value: float = tune.dials.get(dial.key, _dials_first[dial.key])
		list.add_child(_kit.words("%s: %s" % [dial.name, str(snappedf(value, 0.001))], 18))
		list.add_child(_kit.words(str(dial.get("about", "")), 13, true))
		var turn := func(by: int) -> void:
			var values: Array = dial.stops
			var at := 0
			for i in values.size():
				if absf(values[i] - value) < absf(values[at] - value):
					at = i
			change(func() -> void: tune.dials[dial.key] = float(values[clampi(at + by, 0, values.size() - 1)]))
			_show_unless_done("dials")
		list.add_child(_kit.line([_kit.press("Less", turn.bind(-1), 90), _kit.press("More", turn.bind(1), 90)]))
	var named: Array = []
	for i in rows.size():
		if tune.rows[i].voice in _dials[0].get("voices", []) and named.size() < 3:
			named.append(_kit.press("Hear %s" % row_name(i), func() -> void: _taste(i), 90))
	list.add_child(_kit.line(named))


func _taste(row: int) -> void:
	band.taste(tune.rows[row])


func _page_row(row: int) -> void:
	var list := _paper("%s: %s" % [row_name(row), tune.rows[row].voice])
	var again := func(act: Callable) -> void:
		change(act)
		_show_unless_done("row")
		if not band.playing and _page == "row":
			_taste(row)
	list.add_child(_kit.press("Hear it", func() -> void: _taste(row), 220))
	list.add_child(_kit.words("Instrument", 14, true))
	var kinds: Array = []
	for voice: String in _voices:
		var one: Button = _kit.press(voice.capitalize(), again.bind(func() -> void: tune.rows[row].voice = voice), 70)
		one.disabled = voice == tune.rows[row].voice
		kinds.append(one)
	list.add_child(_kit.line(kinds))
	if rows[row].has("note") or tune.rows[row].voice != rows[row].get("voice"):
		list.add_child(_kit.words("Pitch: %s" % row_name(row), 14, true))
		list.add_child(_kit.line([
			_kit.press("Lower", again.bind(func() -> void: tune.rows[row].note = _next_note(int(tune.rows[row].note), -1)), 90),
			_kit.press("Higher", again.bind(func() -> void: tune.rows[row].note = _next_note(int(tune.rows[row].note), 1)), 90)]))
	list.add_child(_kit.words("Volume: %d of 4" % int(tune.rows[row].volume), 14, true))
	list.add_child(_kit.line([
		_kit.press("Quieter", again.bind(func() -> void: tune.rows[row].volume = maxi(0, int(tune.rows[row].volume) - 1)), 90),
		_kit.press("Louder", again.bind(func() -> void: tune.rows[row].volume = mini(4, int(tune.rows[row].volume) + 1)), 90),
		_kit.press("Unmute" if tune.rows[row].mute else "Mute", again.bind(func() -> void: tune.rows[row].mute = not tune.rows[row].mute), 90),
		_kit.press("Everyone" if band.solo == row else "Only this", func() -> void:
			band.solo = -1 if band.solo == row else row
			_go("row", row), 90)]))


## The next note up or down that belongs to the scale.
func _next_note(note: int, way: int) -> int:
	var scale: Array = Variations.rule("scale", [0, 2, 4, 7, 9])
	var at := note + way
	while at >= 36 and at <= 96:
		if at % 12 in scale.map(func(one: Variant) -> int: return int(one)):
			return at
		at += way
	return note


func _page_more() -> void:
	var list := _paper("More")
	list.add_child(_kit.words("Volume: %d of 5" % roundi(_volume * 5), 16))
	var louder := func(by: float) -> void:
		_volume = clampf(snappedf(_volume + by, 0.2), 0.0, 1.0)
		band.set_volume(_volume)
		_keep()
		_go("more")
	list.add_child(_kit.line([_kit.press("Quieter", louder.bind(-0.2), 90), _kit.press("Louder", louder.bind(0.2), 90)]))
	if not _project.get("echo", false):
		list.add_child(_kit.words("Copy pattern %s to" % Tune.LETTERS[_pattern], 14, true))
		var copies: Array = []
		for i in 4:
			if i != _pattern:
				copies.append(_kit.press(Tune.LETTERS[i], func() -> void:
					var from := _pattern
					change(func() -> void: tune.patterns[i] = tune.patterns[from].duplicate())
					if _page != "finish":
						_pattern = i
						band.pattern = i
						_go("")
						say("Now on %s, a copy of %s. Undo takes it back." % [Tune.LETTERS[i], Tune.LETTERS[from]]), 60))
		list.add_child(_kit.line(copies))
	if _project.is_empty():
		list.add_child(_kit.press("Put the first loop back on %s" % Tune.LETTERS[_pattern], func() -> void:
			change(func() -> void: tune.patterns[_pattern] = Tune.read_pattern(Variations.rule("pattern", []), rows.size(), steps))
			_go("")
			say("The first loop is back. Undo returns yours."), 220))
	list.add_child(_kit.press("How it works", _go.bind("help"), 220))


func _page_help() -> void:
	var list := _paper("How it works")
	for text: String in Variations.rule("help", []):
		list.add_child(_kit.words(text, 15))
