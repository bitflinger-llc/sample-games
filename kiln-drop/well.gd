extends Control
## The game on screen: its pages, the well, the buttons and every way to play
## it. The rules live in kiln.gd, the jobs in goals.gd, the look in paint.gd.
##
## Keys: left and right move, up turns (Z the other way), down steps, space
## drops, C holds, Z or U takes back in a puzzle, H hints, Escape pauses.
## Touch: buttons, or on the well drag to move, tap to turn, flick to drop.

const Kiln := preload("res://layers/kiln-drop/kiln.gd")
const Goals := preload("res://layers/kiln-drop/goals.gd")
const Paint := preload("res://layers/kiln-drop/paint.gd")
const Sounds := preload("res://layers/kiln-drop/sounds.gd")

const SAVE_VERSION := 1
const PART := "kiln-drop"
const FASTEST := 0.1
const LOCK_AFTER := 0.45      # a piece at rest can still slide this long
const LOCK_SLIDES := 12       # and this many times
const FIRST_REPEAT := 0.2
const NEXT_REPEAT := 0.05
const CLEAR_TIME := 0.26
const FALL_TIME := 0.2
## A result can't be put away before this, so the keys and swipes still
## coming from play never throw a score away.
const RESULT_WAIT := 0.8

var kiln: Kiln
var jobs: Array = []
var tour: Array = []
var page := "title"           # title map ready play pause won lost help
var mode := ""                # job endless
var current := {}             # the job being played, one of `jobs`
var marks := {}               # id -> 1 done, 2 done with a star
var bests := {"classic": 0, "calm": 0}
var settings := {"sound": true, "calm": false, "still": false}
var history: Array = []       # what the kiln was before each drop, in a puzzle
var helped := false
var new_best := false

## Read by anything that knew the first version of this game.
var score: int:
	get: return kiln.score if kiln else 0
var over: bool:
	get: return kiln != null and kiln.over
var grid: Array:
	get: return kiln.grid if kiln else []

var _look: Dictionary
var _gems := false
var _palette: Array[Color] = []
var _rules := {}
var _size := Vector2i(10, 16)
var _interval := 0.7
var _quicken := 0.985
var _wanted := {}
var _at_start := 0
var _ended := false           # a result is up: nothing to carry on with
var _answer: Array = []
var _hint := {}
var _said := ""
var _shelf := 0               # the kiln shown on the map
var _sure := false
var _newer: Variant = null    # a save from a later version, left alone
var _runs := {}               # mode -> what was being played, to carry on with

var _clock := 0.0
var _rest := 0.0
var _slides := 0
var _page_age := 0.0
var _show := {}               # the clearing being shown: {before, steps, i, t, landed}
var _pop := {"text": "", "t": 0.0}
var _thump := 0.0

var _unit := 1.0
var _area := Rect2()
var _buttons: Array = []
var _focus := -1
var _fingers := {}
var _repeat := {}             # action -> seconds until it repeats
var _dirty := true

var _back: Control
var _board: Control
var _front: Control
var _sounds: Node


func _ready() -> void:
	# Taps are read as plain input, so the control must not swallow them.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size_rule: Array = Variations.rule("well.size")
	_size = Vector2i(int(size_rule[0]), int(size_rule[1]))
	for hex in Variations.rule("colours"):
		_palette.append(Color(str(hex)))
	_rules = {
		"shapes": Variations.rule("shapes"), "colours": _palette.size(),
		"per_cell": Variations.rule("colour.per_cell", false),
		"mode": Variations.rule("clear.mode", "rows"), "need": Variations.rule("clear.group", 4),
	}
	_interval = float(Variations.rule("fall.interval", 0.7))
	_quicken = float(Variations.rule("fall.quicken", 0.985))
	_gems = str(Variations.rule("look", "clay")) == "gems"
	_look = Paint.look(str(Variations.rule("look", "clay")))
	tour = Variations.rule("tour", [])
	jobs = Goals.listed(tour, _rules.shapes.size())
	_sounds = Sounds.new()
	add_child(_sounds)
	_back = _sheet(_draw_back)
	_board = _sheet(_draw_board)
	_front = _sheet(_draw_front)
	_load()
	resized.connect(_arrange)
	_arrange()


func _sheet(paint: Callable) -> Control:
	var sheet := Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.draw.connect(paint)
	add_child(sheet)
	return sheet


# --- Saving -----------------------------------------------------------------

func _load() -> void:
	Variations.save_part(PART, _kept)
	var saved: Variant = Variations.loaded(PART)
	if not saved is Dictionary:
		return
	if saved.get("version") is int and saved.version > SAVE_VERSION:
		_newer = saved
		_said = "This save is from a newer version, so nothing you do now is saved."
	if saved.get("marks") is Dictionary:
		for job in jobs:
			var mark: Variant = saved.marks.get(job.id)
			if mark is int and mark in [1, 2]:
				marks[job.id] = mark
	if saved.get("bests") is Dictionary:
		for pace in bests:
			if saved.bests.get(pace) is int:
				bests[pace] = maxi(0, saved.bests[pace])
	if saved.get("settings") is Dictionary:
		for key in settings:
			if saved.settings.get(key) is bool:
				settings[key] = saved.settings[key]
	_sounds.on = settings.sound
	if saved.get("runs") is Dictionary and _newer == null:
		for kind in ["job", "endless"]:
			if saved.runs.get(kind) is Dictionary:
				_runs[kind] = saved.runs[kind]


func _kept() -> Dictionary:
	if _newer != null:
		return _newer
	if kiln and mode != "" and not _ended:
		_runs[mode] = {"id": current.get("id", ""), "kiln": kiln.keep(), "history": history, "helped": helped}
	return {"version": SAVE_VERSION, "marks": marks, "bests": bests, "settings": settings, "runs": _runs}


func _save() -> void:
	if _newer != null or Variations.save_slot() == 0:
		return
	var label := "%d of %d jobs" % [marks.size(), jobs.size()]
	if mode == "endless":
		label += ", endless %d" % kiln.score
	elif mode == "job":
		label += ", " + str(current.data.get("name", ""))
	Variations.checkpoint(label)


## Puts back what was being played. False when the save doesn't make sense.
func _resume(kind: String) -> bool:
	var run: Dictionary = _runs[kind]
	if kind == "endless":
		_begin_endless()
	else:
		var found: Array = jobs.filter(func(job: Dictionary) -> bool: return job.id == run.get("id"))
		if found.is_empty():
			_runs.erase(kind)
			return false
		_begin(found[0])
	if not kiln.restore(run.get("kiln")) or kiln.over:
		_runs.erase(kind)
		mode = ""
		current = {}
		return false
	if run.get("history") is Array and not _live():
		history = run.history
	helped = run.get("helped") == true
	_go("ready" if _live() else "play")
	return true


# --- Starting and ending ----------------------------------------------------

func _live() -> bool:
	return mode == "endless" or bool(current.get("data", {}).get("live", false))


func _fresh() -> void:
	_ended = false
	history = []
	helped = false
	new_best = false
	_hint = {}
	_show = {}
	_pop.t = 0.0
	_said = ""
	_clock = 0.0
	_rest = 0.0
	_slides = 0
	_let_go()


func _begin_endless() -> void:
	mode = "endless"
	current = {}
	_wanted = {}
	_answer = []
	kiln = Kiln.new()
	kiln.setup(_size.x, _size.y, _rules)
	kiln.can_hold = bool(Variations.rule("hold", true))
	kiln.seed_with(randi())
	kiln.begin()
	_fresh()
	_go("ready")


func _begin(job: Dictionary) -> void:
	mode = "job"
	current = job
	_shelf = job.kiln
	kiln = Goals.kiln_for(job.data, _size, _rules, randi())
	_wanted = Goals.target(job.data)
	_at_start = Goals.left(job.data, kiln)
	_answer = [] if _live() else _play_answer(str(job.data.get("answer", "")))
	_fresh()
	Variations.emit_event("job.started", {"id": job.id})
	_go("ready" if _live() else "play")


func _again() -> void:
	if mode == "endless":
		_begin_endless()
	else:
		_begin(current)


## Plays a puzzle's written answer on a kiln of its own, for hints: what the
## grid was before each drop, which piece dropped, and where it came to rest.
func _play_answer(answer: String) -> Array:
	var out := []
	var twin: Kiln = Goals.kiln_for(current.data, _size, _rules, 1)
	for word in answer.split(" ", false):
		var step := {"grid": twin.grid.duplicate(true), "hold": word.begins_with("C")}
		play_word(twin, word.trim_suffix("_"))
		step.piece = twin.piece.duplicate(true)
		step.held = twin.held.duplicate(true)
		step.cells = twin.ghost()
		twin.drop()
		out.append(step)
	return out


## L R left and right, U turn, D down, C hold.
static func play_word(on: Kiln, word: String) -> void:
	for letter in word:
		match letter:
			"L": on.move(-1)
			"R": on.move(1)
			"U": on.turn()
			"D": on.fall()
			"C": on.hold()


func _ask_hint() -> void:
	if not kiln.playing() or _answer.is_empty():
		return
	helped = true
	var step := history.size()
	if step < _answer.size() and _answer[step].grid == kiln.grid:
		var next: Dictionary = _answer[step]
		if next.piece == kiln.piece and next.held == kiln.held:
			_hint = {"cells": next.cells}
			_said = "The shining cells are one good place."
			return
		if next.hold and kiln.may_hold():
			_said = "Hold this one, and use the other first."
			return
	for back in range(mini(step, _answer.size()) - 1, -1, -1):
		if history[back] is Dictionary and history[back].get("grid") == _answer[back].grid:
			var count := step - back
			_said = "I know a way from %s ago. Undo, then ask again." % ("one drop" if count == 1 else "%d drops" % count)
			return
	_said = "I know a way from the start. Undo, then ask again."


func _undo() -> void:
	if history.is_empty() or _live():
		return
	helped = true
	_show = {}
	if not kiln.restore(history.pop_back()):
		history = []
	_hint = {}
	_said = ""
	_rest = 0.0
	_redraw()
	_save()


# --- Play -------------------------------------------------------------------

func move(dx: int) -> void:
	if _busy():
		return
	if kiln.move(dx):
		_slid()


func turn(way := 1) -> void:
	if _busy():
		return
	if kiln.turn(way):
		_sounds.play("turn")
		_slid()


func _slid() -> void:
	if _slides < LOCK_SLIDES:
		_rest = 0.0
		_slides += 1
	_redraw()


## One row down; in live play a piece already at rest stays put until it locks.
func step() -> bool:
	if _busy() or not kiln.fall():
		return false
	_clock = 0.0
	_rest = 0.0
	_redraw()
	return true


func hold() -> void:
	if not _busy() and kiln.hold():
		_clock = 0.0
		_rest = 0.0
		_slides = 0
		_said = ""
		_redraw()


func _busy() -> bool:
	return page != "play" or not _show.is_empty() or not kiln.playing()


func drop() -> void:
	if _busy():
		return
	if not _live():
		history.append(kiln.keep())
	var before: Array = kiln.grid.duplicate(true)
	var result: Dictionary = kiln.drop()
	for spot in result.landed:
		if spot[0].y >= 0:
			before[spot[0].y][spot[0].x] = spot[1]
	_hint = {}
	_said = ""
	_clock = 0.0
	_rest = 0.0
	_slides = 0
	_thump = 0.12
	_sounds.play("land")
	Variations.emit_event("shape.locked", {"cells": result.cells})
	if result.steps.is_empty():
		_show = {}
	else:
		_show = {"before": before, "steps": result.steps, "i": 0, "t": 0.0}
		_sounds.play("clear")
		if not result.steps[0].fired.is_empty():
			_pop = {"text": "Now fire it again", "t": 1.3}
		elif result.chain > 1:
			_pop = {"text": "Chain of %d" % result.chain, "t": 1.3}
		elif result.rows > 1:
			_pop = {"text": "%d rows at once" % result.rows, "t": 1.1}
		Variations.emit_event("cells.cleared", {"count": result.count, "score": kiln.score, "rows": result.rows, "chain": result.chain})
	_redraw()
	if _show.is_empty():
		_settle_up()
	elif _outcome() == "":
		_save()


## "won", "lost" or "" while there is more to play.
func _outcome() -> String:
	if mode == "job" and Goals.won(current.data, kiln, _wanted) and not kiln.over:
		return "won"
	if kiln.over and _live():
		return "lost"
	return ""


func _settle_up() -> void:
	match _outcome():
		"won":
			var par := int(current.data.get("par", 0))
			var clean: bool = (kiln.pieces <= par or par == 0) if _live() else not helped
			var mark := 2 if clean else 1
			marks[current.id] = maxi(int(marks.get(current.id, 0)), mark)
			_sounds.play("done")
			Variations.emit_event("job.done", {"id": current.id, "star": clean})
			_end_run()
			_go("won")
		"lost":
			_sounds.play("full")
			if mode == "endless":
				var pace := "calm" if settings.calm else "classic"
				new_best = kiln.score > bests[pace]
				bests[pace] = maxi(bests[pace], kiln.score)
			Variations.emit_event("game.over", {"score": kiln.score})
			_end_run()
			_go("lost")
		_:
			if kiln.over:
				_said = "No room above the rim. Undo, or start again."
			elif not kiln.playing():
				_said = "That was the last piece. Undo, or start again."
			_save()
	_redraw()


## Saves with nothing left to carry on, and keeps the kiln for its picture.
func _end_run() -> void:
	_ended = true
	_runs.erase(mode)
	_save()


func pace_now() -> float:
	var base := _interval
	if mode == "job":
		base = float(current.data.get("interval", _interval))
	if settings.calm:
		return base * 1.6
	if mode == "endless":
		base *= pow(_quicken, kiln.clear_count)
	return maxf(FASTEST, base)


func heat() -> int:
	return 1 + kiln.clear_count / 8


func _process(delta: float) -> void:
	_page_age += delta
	if _page_age - delta < RESULT_WAIT and _page_age >= RESULT_WAIT:
		_redraw()
	if _pop.t > 0.0:
		_pop.t -= delta
		_front.queue_redraw()
	if _thump > 0.0:
		_thump -= delta
		_board.queue_redraw()
	if not _show.is_empty():
		_show.t += delta
		_board.queue_redraw()
		if _show.t >= CLEAR_TIME + FALL_TIME:
			_show.t = 0.0
			_show.i += 1
			if _show.i >= _show.steps.size():
				_show = {}
				_settle_up()
			else:
				_sounds.play("clear", 1.0 + 0.19 * _show.i)
			_redraw()
	elif page == "play":
		_repeat_held(delta)
		if _live() and kiln.playing() and page == "play":
			_fall(delta)
	if _dirty:
		_dirty = false
		_arrange()


func _fall(delta: float) -> void:
	if kiln.resting():
		_rest += delta
		if _rest >= LOCK_AFTER:
			drop()
		return
	_clock += delta
	if _clock >= pace_now():
		_clock = 0.0
		kiln.fall()
		_rest = 0.0
		_redraw()


func _redraw() -> void:
	_dirty = true


# --- Input ------------------------------------------------------------------

func _let_go() -> void:
	_repeat = {}
	_fingers = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_let_go()
		if page == "play" and _live() and kiln and not kiln.over:
			_go("pause")


func _repeat_held(delta: float) -> void:
	for action in _repeat.keys():
		_repeat[action] -= delta
		if _repeat[action] <= 0.0:
			_repeat[action] += NEXT_REPEAT
			_steer(action)


func _press(action: String) -> void:
	_steer(action)
	if action in ["left", "right", "down"]:
		_repeat.erase("left" if action == "right" else "right")
		_repeat[action] = FIRST_REPEAT


func _steer(action: String) -> void:
	match action:
		"left": move(-1)
		"right": move(1)
		"down": step()
		"turn": turn()
		"turn back": turn(-1)
		"drop": drop()
		"hold": hold()


const PLAY_KEYS := {
	KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right", KEY_DOWN: "down", KEY_S: "down",
	KEY_UP: "turn", KEY_W: "turn", KEY_X: "turn", KEY_Z: "turn back", KEY_SPACE: "drop", KEY_C: "hold", KEY_SHIFT: "hold",
}


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_key(event)
	elif event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_drag(_fingers[event.index], event.position)


func _key(event: InputEventKey) -> void:
	# A held key repeats by the game's own clock, never by the system's.
	if event.echo:
		return
	var action: String = PLAY_KEYS.get(event.keycode, "")
	if not event.pressed:
		_repeat.erase(action)
		return
	if page == "play":
		match event.keycode:
			KEY_ESCAPE, KEY_P: _tap("pause")
			KEY_U, KEY_BACKSPACE: _tap("undo")
			KEY_H: _tap("hint")
			KEY_R: _tap("reset")
			_:
				if action != "":
					_press(action)
		return
	match event.keycode:
		KEY_ESCAPE, KEY_BACKSPACE: _back_out()
		KEY_LEFT, KEY_UP, KEY_A, KEY_W: _look_at(-1)
		KEY_RIGHT, KEY_DOWN, KEY_D, KEY_S, KEY_TAB: _look_at(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			# Space drops, so it never puts a result away.
			if event.keycode == KEY_SPACE and page in ["won", "lost"]:
				return
			if _focus >= 0 and _focus < _buttons.size():
				_tap(_buttons[_focus].id)


func _look_at(way: int) -> void:
	if _buttons.is_empty():
		return
	for i in _buttons.size():
		_focus = posmod(_focus + way, _buttons.size())
		if not _buttons[_focus].get("off", false):
			break
	_front.queue_redraw()


func _back_out() -> void:
	match page:
		"pause": _tap("resume")
		"ready", "map", "help": _tap("home")
		"won", "lost": _tap("map" if not current.is_empty() else "home")


func _touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		var finger := {"from": event.position, "at": event.position, "button": "", "moved": false, "time": Time.get_ticks_msec()}
		for button in _buttons:
			if button.box.grow(3.0 * _unit).has_point(event.position):
				finger.button = button.id
		if finger.button == "" and page == "play":
			# One finger at a time steers on the well.
			for other in _fingers.values():
				if other.button == "":
					return
		_fingers[event.index] = finger
		if finger.button.begins_with("play "):
			_press(finger.button.trim_prefix("play "))
		_front.queue_redraw()
		return
	if not _fingers.has(event.index):
		return
	var finger: Dictionary = _fingers[event.index]
	_fingers.erase(event.index)
	_front.queue_redraw()
	if event.canceled:
		_repeat.erase(finger.button.trim_prefix("play "))
		return
	if finger.button.begins_with("play "):
		_repeat.erase(finger.button.trim_prefix("play "))
	elif finger.button != "":
		for button in _buttons:
			if button.id == finger.button and button.box.grow(8.0 * _unit).has_point(event.position):
				_tap(button.id)
				return
	elif page == "play":
		var way: Vector2 = event.position - finger.from
		var seconds := maxf(0.016, (Time.get_ticks_msec() - finger.time) / 1000.0)
		if way.y > 44.0 * _unit and way.y > absf(way.x) * 1.5 and seconds < 0.5 and not finger.moved:
			drop()
		elif not finger.moved and way.length() < 12.0 * _unit and _area.grow(20.0 * _unit).has_point(finger.from):
			turn()


func _drag(finger: Dictionary, to: Vector2) -> void:
	if finger.button != "" or page != "play":
		return
	var cell := maxf(1.0, _area.size.x / kiln.cols)
	while absf(to.x - finger.at.x) >= cell * 0.9:
		var way := signf(to.x - finger.at.x)
		if not finger.moved and absf(to.y - finger.from.y) > absf(to.x - finger.from.x):
			return
		finger.moved = true
		finger.at.x += way * cell * 0.9
		move(int(way))


## What each button does.
func _tap(id: String) -> void:
	if page in ["won", "lost"] and _page_age < RESULT_WAIT:
		return
	if id != "restart":
		_sure = false
	match id:
		"continue":
			if not _resume("job"):
				_said = "That game could not be put back. Your finished jobs are safe."
				_go("title")
		"map": _leave("map")
		"home": _leave("title")
		"help": _go("help")
		"endless":
			if not _runs.has("endless") or not _resume("endless"):
				_begin_endless()
		"start":
			_go("play")
			_save()
		"pause": _go("pause")
		"resume": _go("play")
		"restart":
			if _live() and not _sure:
				_sure = true
			else:
				_sure = false
				_again()
		"again": _again()
		"reset":
			if not _live() and not history.is_empty():
				_begin(current)
				_save()
		"undo": _undo()
		"hint": _ask_hint()
		"next":
			var job := next_job()
			if job.is_empty():
				_leave("map")
			else:
				_begin(job)
		"kiln back": _shelf = posmod(_shelf - 1, tour.size())
		"kiln on": _shelf = posmod(_shelf + 1, tour.size())
		"sound":
			settings.sound = not settings.sound
			_sounds.on = settings.sound
			_save()
		"calm":
			settings.calm = not settings.calm
			_save()
		"still":
			settings.still = not settings.still
			_save()
		_:
			if id.begins_with("job "):
				for job in jobs:
					if job.id == id.trim_prefix("job "):
						_begin(job)
						break
	_redraw()


## Leaves what is being played, keeping it to carry on with later.
func _leave(to: String) -> void:
	if kiln and mode != "" and not _ended:
		_kept()
		_save()
	mode = ""
	_ended = false
	_go(to)


func _go(to: String) -> void:
	page = to
	_page_age = 0.0
	_sure = false
	_focus = -1
	_let_go()
	_redraw()


# --- The tour ---------------------------------------------------------------

func jobs_in(k: int) -> Array:
	return jobs.filter(func(job: Dictionary) -> bool: return job.kiln == k)


## A kiln opens when all but three of the jobs in the one before are done, so
## no one job can stop anybody.
func is_open(k: int) -> bool:
	if k <= 0:
		return true
	var before := jobs_in(k - 1)
	var done := before.filter(func(job: Dictionary) -> bool: return marks.has(job.id)).size()
	return is_open(k - 1) and done >= before.size() - 3 or jobs_in(k).any(func(job: Dictionary) -> bool: return marks.has(job.id))


func next_job() -> Dictionary:
	var from := jobs.find(current)
	for i in range(1, jobs.size() + 1):
		var job: Dictionary = jobs[(from + i) % jobs.size()]
		if not marks.has(job.id) and is_open(job.kiln):
			return job
	return {}


# --- Where things go --------------------------------------------------------

func _button(id: String, box: Rect2, label: String, more := {}) -> void:
	var made := {"id": id, "box": box, "label": label}
	made.merge(more)
	_buttons.append(made)


func _arrange() -> void:
	# Everything is measured in points of a phone 390 wide. A window nearer a
	# square gets smaller ones, so the well keeps its room.
	_unit = maxf(0.1, minf(size.x / 390.0, size.y / 700.0) if _tall() else minf(size.y / 390.0, size.x / 640.0))
	_buttons = []
	_area = Rect2()
	match page:
		"play", "ready", "pause", "won", "lost": _arrange_play()
		_: _arrange_menu()
	if _focus < 0 and page != "play":
		for i in _buttons.size():
			if _buttons[i].get("main", false):
				_focus = i
	_back.queue_redraw()
	_board.queue_redraw()
	_front.queue_redraw()


func _tall() -> bool:
	return size.y > size.x


func _arrange_play() -> void:
	var u := _unit
	var w := size.x / u
	var h := size.y / u
	var puzzle := not _live()
	var top := 0.0
	var room: Rect2
	if _tall():
		top = 150.0 if puzzle else 128.0
		room = Rect2(14, top, w - 28, h - top - (138.0 if puzzle else 92.0) - 14)
	else:
		var side := maxf(196.0, w * 0.27)
		room = Rect2(side, 16, w - side * 2.0, h - 32)
	var cell := minf(minf(room.size.x / kiln.cols, room.size.y / kiln.rows), 60.0)
	var well := Vector2(kiln.cols, kiln.rows) * cell
	_area = Rect2((room.position + (room.size - well) / 2.0) * u, well * u)
	if _tall() and room.size.y - well.y > 60.0:
		_area.position.y = (room.position.y + (room.size.y - well.y) * 0.5) * u
	if page != "play":
		_arrange_card()
		return
	_button("pause", Rect2(8 * u, 8 * u, 46 * u, 46 * u), "", {"icon": "pause"})
	var steer := [["play left", "left"], ["play right", "right"], ["play turn", "turn"], ["play down", "down"], ["play drop", "drop"]]
	var extra := [["undo", "Undo"], ["hint", "Hint"], ["reset", "Again"]] if puzzle else []
	if _tall():
		var wide := (w - 20.0 - 4 * 8.0) / 5.0
		for i in steer.size():
			_button(steer[i][0], Rect2((10 + i * (wide + 8)) * u, (h - 82) * u, wide * u, 68 * u), "", {"icon": steer[i][1]})
		wide = (w - 20.0 - 16.0) / 3.0
		for i in extra.size():
			_button(extra[i][0], Rect2((10 + i * (wide + 8)) * u, (h - 130) * u, wide * u, 40 * u), extra[i][1])
	else:
		var edge := 12.0
		var wide := 78.0
		for i in 2:
			_button(steer[i][0], Rect2((edge + i * (wide + 8)) * u, (h - 82) * u, wide * u, 70 * u), "", {"icon": steer[i][1]})
		wide = 54.0
		for i in 3:
			_button(steer[i + 2][0], Rect2((w - edge - (3 - i) * wide - (2 - i) * 7) * u, (h - 82) * u, wide * u, 70 * u), "", {"icon": steer[i + 2][1]})
		for i in extra.size():
			_button(extra[i][0], Rect2((w - edge - (3 - i) * wide - (2 - i) * 7) * u, (h - 130) * u, wide * u, 40 * u), extra[i][1])
	for button in _buttons:
		match button.id:
			"undo", "reset": button.off = history.is_empty()
			"hint": button.off = _answer.is_empty() or not kiln.playing()
	if kiln.can_hold:
		var box := _hold_box()
		_button("play hold", box, "", {"bare": true, "off": not kiln.may_hold()})


func _hold_box() -> Rect2:
	var u := _unit
	if _tall():
		return Rect2(14 * u, (88 if not _live() else 66) * u, 76 * u, 56 * u)
	return Rect2(12 * u, (size.y / u - 158) * u, 76 * u, 62 * u)


func _next_box() -> Rect2:
	var u := _unit
	var w := size.x / u
	if _tall():
		var x := 98.0 if kiln.can_hold else 14.0
		return Rect2(x * u, (88 if not _live() else 66) * u, (w - x - 14) * u, 56 * u)
	var side := maxf(196.0, w * 0.27) - 24.0
	return Rect2((w - 12 - side) * u, 84 * u, side * u, 74 * u if not _live() else 130 * u)


## The panel for ready, pause and results.
func _arrange_card() -> void:
	var choices := []
	match page:
		"ready": choices = [["start", "Start"], ["map" if mode == "job" else "home", "Back"]]
		"pause": choices = [["resume", "Carry on"], ["restart", "Really start again?" if _sure else "Start again"], ["map" if mode == "job" else "home", "Leave (kept for later)"], ["sound", _switch("Sound", "sound")], ["still", _switch("Less motion", "still")]]
		"won": choices = [["next", "Next job" if not next_job().is_empty() else "To the map"], ["again", "Do it again"], ["map", "Map"]]
		"lost": choices = [["again", "Play again" if mode == "endless" else "Try again"], ["map" if not current.is_empty() else "home", "Leave"]]
	var card := _card(choices.size())
	var wait: bool = page in ["won", "lost"] and _page_age < RESULT_WAIT
	for i in choices.size():
		_button(choices[i][0], Rect2(card.position.x + 16 * _unit, card.end.y - ((choices.size() - i) * 48.0 + 8.0) * _unit, card.size.x - 32 * _unit, 42 * _unit), choices[i][1], {"main": i == 0, "off": wait})


func _card(count: int) -> Rect2:
	var u := _unit
	var tall := (124.0 + count * 48.0) * u
	var wide := minf(320.0 * u, size.x - 24.0 * u)
	return Rect2((size - Vector2(wide, tall)) / 2.0, Vector2(wide, tall))


func _switch(label: String, key: String) -> String:
	return "%s: %s" % [label, "on" if settings[key] else "off"]


func _run_name() -> String:
	for job in jobs:
		if job.id == _runs.job.get("id"):
			return str(job.data.get("name", ""))
	return "a job"


func _arrange_menu() -> void:
	var u := _unit
	var w := size.x / u
	var h := size.y / u
	match page:
		"title":
			var list := []
			if _runs.has("job"):
				list.append(["continue", "Carry on: " + _run_name()])
			if not jobs.is_empty():
				list.append(["map", "Workshop: %d of %d jobs" % [marks.size(), jobs.size()]])
			list.append_array([["endless", "Endless" if not _runs.has("endless") else "Endless: carry on"], ["help", "How to play"]])
			var wide := minf(300.0, w - 40.0)
			var left := (w - wide) / 2.0 if _tall() else w * 0.52
			if not _tall():
				wide = minf(300.0, w * 0.48 - 20.0)
			var y := h * 0.5 if _tall() else maxf(100.0, (h - list.size() * 52.0 - 60.0) / 2.0 + 40.0)
			for i in list.size():
				_button(list[i][0], Rect2(left * u, (y + i * 52.0) * u, wide * u, 46 * u), list[i][1], {"main": i == 0})
			var small := [["calm", "Pace: %s" % ("calm" if settings.calm else "classic")], ["sound", _switch("Sound", "sound")]]
			for i in 2:
				_button(small[i][0], Rect2((left + i * (wide + 8) / 2.0) * u, (y + list.size() * 52.0 + 4) * u, (wide - 8) / 2.0 * u, 42 * u), small[i][1], {"small": true})
		"help": _button("home", Rect2((w / 2.0 - 80) * u, (h - 58) * u, 160 * u, 46 * u), "Back", {"main": true})
		"map":
			_button("home", Rect2(8 * u, 8 * u, 74 * u, 44 * u), "Back", {"small": true})
			_button("kiln back", Rect2(10 * u, 62 * u, 48 * u, 48 * u), "", {"icon": "left"})
			_button("kiln on", Rect2((w - 58) * u, 62 * u, 48 * u, 48 * u), "", {"icon": "right"})
			var here := jobs_in(_shelf)
			var across := 1 if _tall() else 2
			var wide := (minf(w, 760.0) - 28.0 - (across - 1) * 10.0) / across
			var left := (w - wide * across - (across - 1) * 10.0) / 2.0
			var from := maxf(176.0 if _tall() else 142.0, 144.0 + _about_extra())
			var lines := ceilf(float(here.size()) / across)
			var high := minf(64.0, (h - from - 12.0) / maxf(1.0, lines) - 7.0)
			var open := is_open(_shelf)
			var fresh := true
			for i in here.size():
				var job: Dictionary = here[i]
				var box := Rect2((left + (i % across) * (wide + 10)) * u, (from + (i / across) * (high + 7)) * u, wide * u, high * u)
				var first: bool = fresh and open and not marks.has(job.id)
				if first:
					fresh = false
				_button("job " + job.id, box, str(job.data.get("name", job.id)), {"job": job, "off": not open, "main": first})


# --- Drawing ----------------------------------------------------------------

func _draw_back() -> void:
	Paint.kiln(_back, size, _area, _look, _unit)
	if _area.size.x > 0.0:
		Paint.grid_lines(_back, _area, kiln.cols, kiln.rows, _look, _unit)


func _box(cell: Vector2i, down := 0.0) -> Rect2:
	var side := _area.size.x / kiln.cols
	return Rect2(_area.position + (Vector2(cell) + Vector2(0, down)) * side, Vector2(side, side))


func _draw_board() -> void:
	if _area.size.x <= 0.0:
		return
	var side := _area.size.x / kiln.cols
	for cell: Vector2i in _wanted:
		_board.draw_rect(_box(cell).grow(-side * 0.02), Color(_look.accent, 0.2))
		for way: Vector2i in Kiln.SIDES:
			if not _wanted.has(cell + way):
				var middle := _box(cell).get_center() + Vector2(way) * side * 0.5
				var along := Vector2(way.y, way.x).abs() * side * 0.5
				_board.draw_line(middle - along, middle + along, _look.accent, side * 0.07)
	var shown: Array = kiln.grid
	var going := {}
	var fell := {}
	var far := 0.0
	if not _show.is_empty():
		var now: Dictionary = _show.steps[_show.i]
		if _show.t < CLEAR_TIME:
			shown = _show.before if _show.i == 0 else _show.steps[_show.i - 1].grid
			far = _show.t / CLEAR_TIME
			for spot in now.gone:
				going[spot[0]] = true
			for cell in now.fired:
				going[cell] = true
		else:
			shown = now.grid
			fell = now.fell
			far = clampf((_show.t - CLEAR_TIME) / FALL_TIME, 0.0, 1.0)
			far = 1.0 - (1.0 - far) * (1.0 - far)
	var jolt := Vector2(0, _thump * 26.0 * _unit) if not settings.still else Vector2.ZERO
	_board.draw_set_transform(jolt)
	for y in kiln.rows:
		for x in kiln.cols:
			var value: int = shown[y][x]
			if value == -1:
				continue
			var cell := Vector2i(x, y)
			var box := _box(cell, -float(fell.get(cell, 0)) * (1.0 - far))
			if going.has(cell):
				# Shrinks and pales. No flashing.
				Paint.cell(_board, box.grow(-side * 0.3 * far), value, _palette, _gems, false, 1.0 - far * 0.75)
				_board.draw_rect(box.grow(-side * 0.04), Color(1, 1, 1, 0.75 * (1.0 - far)), false, side * 0.06)
				continue
			Paint.cell(_board, box, value, _palette, _gems)
			if not _wanted.is_empty() and not _wanted.has(cell):
				_board.draw_rect(box.grow(-side * 0.05), Color("ff4d4d"), false, side * 0.08)
				_board.draw_line(box.position + Vector2.ONE * side * 0.2, box.end - Vector2.ONE * side * 0.2, Color("ff4d4d"), side * 0.08)
	_board.draw_set_transform(Vector2.ZERO)
	if not _show.is_empty() or not kiln.playing() or not page in ["play", "ready", "pause"]:
		return
	for spot in kiln.ghost():
		if spot[0].y >= 0:
			var tint: Color = _palette[spot[1] % _palette.size()].lightened(0.25)
			var box: Rect2 = _box(spot[0]).grow(-side * 0.08)
			Paint.cell(_board, box, spot[1], _palette, _gems, false, 0.28)
			_board.draw_rect(box, Color(tint, 0.85), false, side * 0.05)
	for spot in _hint.get("cells", []):
		if spot[0].y >= 0:
			_board.draw_rect(_box(spot[0]).grow(-side * 0.02), Color(1, 1, 0.75, 0.3))
			Paint.cell(_board, _box(spot[0]).grow(-side * 0.1), spot[1], _palette, _gems, false, 0.75)
			_board.draw_rect(_box(spot[0]).grow(-side * 0.02), Color(1, 1, 0.75), false, side * 0.09)
	for i in kiln.shape.size():
		var cell: Vector2i = kiln.at + kiln.shape[i]
		if cell.y >= 0:
			Paint.cell(_board, _box(cell), kiln.piece.t[i], _palette, _gems, kiln.piece.wet)


## Words, shrunk to fit `wide` when they must.
func _text(at: Vector2, words: String, high: float, colour: Color, wide := -1.0, where := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := ThemeDB.fallback_font
	var points := int(high * _unit)
	if wide > 0.0:
		while points > 6 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
			points -= 1
	_front.draw_string(font, at, words, where, wide, points, colour)


func _lines(at: Vector2, words: String, high: float, colour: Color, wide: float, where := HORIZONTAL_ALIGNMENT_LEFT, most := -1) -> void:
	_front.draw_multiline_string(ThemeDB.fallback_font, at, words, where, wide, int(high * _unit), most, colour)


func _draw_front() -> void:
	match page:
		"title": _draw_title()
		"map": _draw_map()
		"help": _draw_help()
		_: _draw_play()
	for i in _buttons.size():
		_draw_button(_buttons[i], i == _focus and page != "play")


func _draw_button(button: Dictionary, focused: bool) -> void:
	var u := _unit
	var box: Rect2 = button.box
	var off: bool = button.get("off", false)
	var down := false
	for finger in _fingers.values():
		down = down or finger.button == button.id
	if button.get("bare", false):
		if down:
			_front.draw_rect(box, Color(1, 1, 1, 0.15))
		return
	var main: bool = button.get("main", false)
	var fill: Color = _look.accent if main and not off else _look.panel.lightened(0.08)
	var ink: Color = Color("20130d") if main and not off else _look.text
	if off:
		ink.a = 0.4
	if down:
		fill = fill.lightened(0.2)
	Paint.rounded(_front, Rect2(box.position + Vector2(0, 3 * u), box.size), Color(0, 0, 0, 0.35), 10 * u)
	Paint.rounded(_front, box, fill, 10 * u)
	if focused:
		_front.draw_rect(box.grow(3 * u), Color.WHITE, false, 2 * u)
	if button.has("job"):
		_draw_job(button, ink)
	elif button.has("icon"):
		Paint.icon(_front, button.icon, box.get_center(), minf(box.size.x, box.size.y) * 0.27, ink)
	else:
		var high := 14.0 if button.get("small", false) else 17.0
		_text(Vector2(box.position.x + 6 * u, box.get_center().y + high * 0.36 * u), button.label, high, ink, box.size.x - 12 * u, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_job(button: Dictionary, ink: Color) -> void:
	var u := _unit
	var box: Rect2 = button.box
	var mark := int(marks.get(button.job.id, 0))
	var at := Vector2(box.position.x + 24 * u, box.get_center().y)
	if button.off:
		Paint.icon(_front, "lock", at, 9 * u, ink)
	elif mark > 0:
		Paint.icon(_front, "star" if mark == 2 else "tick", at, 11 * u, Color("ffd36b") if mark == 2 else ink)
	else:
		_front.draw_arc(at, 9 * u, 0, TAU, 20, ink, 2 * u)
	var wide := box.size.x - 56 * u
	_text(Vector2(box.position.x + 46 * u, box.get_center().y - 2 * u), button.label, 15, ink, wide)
	_text(Vector2(box.position.x + 46 * u, box.get_center().y + 15 * u), Goals.words(button.job.data, _gems) + (", as the clay falls" if button.job.data.get("live", false) and not _gems else ", as the gems fall" if button.job.data.get("live", false) else ""), 12, Color(ink, ink.a * 0.85), wide)


func _draw_title() -> void:
	var u := _unit
	var tall := _tall()
	var middle := Vector2(size.x / 2.0, size.y * 0.28) if tall else Vector2(size.x * 0.27, size.y * 0.54)
	var side := (34.0 if tall else 32.0) * u
	var well := Rect2(middle - Vector2(3.5, 2.5) * side, Vector2(7, 5) * side)
	Paint.kiln(_front, Vector2.ZERO, well, _look, u)
	var shelf := [".......", "..3....", ".334..1", "2.44611", "2245561"] if not _gems else [".......", "...2...", "1..23..", "13.4322", "4431124"]
	for y in 5:
		for x in 7:
			if shelf[y][x] != ".":
				Paint.cell(_front, Rect2(well.position + Vector2(x, y) * side, Vector2(side, side)), (int(shelf[y][x]) - 1) % _palette.size(), _palette, _gems)
	var name := str(Variations.rule("title", "Kiln Drop"))
	if tall:
		_text(Vector2(10 * u, 74 * u), name, 40, _look.accent, size.x - 20 * u, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(10 * u, 98 * u), str(Variations.rule("title.line", "")), 14, _look.text, size.x - 20 * u, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(Vector2(20 * u, 52 * u), name, 40, _look.accent, size.x * 0.46)
		_text(Vector2(22 * u, 76 * u), str(Variations.rule("title.line", "")), 14, _look.text, size.x * 0.46)
	var foot := _said
	if foot == "" and (bests.classic > 0 or bests.calm > 0):
		foot = "Best in endless: %d classic, %d calm" % [bests.classic, bests.calm]
	_text(Vector2(12 * u, size.y - 14 * u), foot, 13, _look.soft, size.x - 24 * u, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_map() -> void:
	var u := _unit
	if tour.is_empty():
		return
	var stars := marks.values().count(2)
	_text(Vector2(90 * u, 36 * u), "%d of %d done, %d %s" % [marks.size(), jobs.size(), stars, "star" if stars == 1 else "stars"], 15, _look.soft, size.x - 104 * u, HORIZONTAL_ALIGNMENT_RIGHT)
	var here: Dictionary = tour[_shelf]
	_text(Vector2(66 * u, 82 * u), "Kiln %d of %d" % [_shelf + 1, tour.size()], 13, _look.soft, size.x - 132 * u, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(66 * u, 104 * u), str(here.get("name", "")), 21, _look.accent, size.x - 132 * u, HORIZONTAL_ALIGNMENT_CENTER)
	_lines(Vector2(20 * u, 129 * u), _about(), 14, _look.text, size.x - 40 * u, HORIZONTAL_ALIGNMENT_CENTER)


## What the open shelf of the workshop says of itself, or how to light it.
func _about() -> String:
	if is_open(_shelf):
		return str(tour[_shelf].get("about", ""))
	var before := jobs_in(_shelf - 1)
	var done := before.filter(func(job: Dictionary) -> bool: return marks.has(job.id)).size()
	var more := maxi(1, before.size() - 3 - done)
	return "Finish %d more %s in the kiln before to light this one." % [more, "job" if more == 1 else "jobs"]


## How far those words reach below their first line, on this screen.
func _about_extra() -> float:
	var font := ThemeDB.fallback_font
	var points := int(14 * _unit)
	var high := font.get_multiline_string_size(_about(), HORIZONTAL_ALIGNMENT_CENTER, size.x - 40 * _unit, points).y
	return maxf(0.0, high - font.get_height(points)) / _unit


func _draw_help() -> void:
	var u := _unit
	_text(Vector2(20 * u, 44 * u), "How to play", 26, _look.accent, size.x - 40 * u)
	var points: Array = Variations.rule("help", [])
	var wide := size.x - 40 * u
	var two := not _tall()
	if two:
		wide = (size.x - 60 * u) / 2.0
	var at := Vector2(20 * u, 76 * u)
	var font := ThemeDB.fallback_font
	for point in points:
		var high := font.get_multiline_string_size(str(point), HORIZONTAL_ALIGNMENT_LEFT, wide, int(14 * u)).y
		if two and at.y + high > size.y - 66 * u:
			at = Vector2(40 * u + wide, 76 * u)
		_lines(at, str(point), 14, _look.text, wide)
		at.y += high + 9 * u


func _draw_piece(piece: Dictionary, box: Rect2, faint := false) -> void:
	if piece.is_empty():
		return
	var cells: Array = kiln.shapes[piece.s]
	var low := Vector2i(99, 99)
	var high := Vector2i(-99, -99)
	for cell in cells:
		low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
		high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
	var span := Vector2(high - low + Vector2i.ONE)
	var side := minf(minf(box.size.x / span.x, box.size.y / span.y), 20.0 * _unit)
	var from := box.get_center() - span * side / 2.0
	for i in cells.size():
		Paint.cell(_front, Rect2(from + Vector2(cells[i] - low) * side, Vector2(side, side)), piece.t[i], _palette, _gems, piece.wet, 0.4 if faint else 1.0)


func _draw_play() -> void:
	var u := _unit
	var tall := _tall()
	var puzzle := not _live()
	var side := maxf(196.0, size.x / u * 0.27) * u - 26 * u
	var name := "Endless" if current.is_empty() else str(current.data.get("name", ""))
	var goal := "" if current.is_empty() else Goals.words(current.data, _gems)
	var tip := _said if _said != "" else str(current.get("data", {}).get("tip", "")) if history.is_empty() else ""
	var soft: Color = _look.soft
	# What the job asks for, and how far along it is.
	if tall:
		_text(Vector2(64 * u, 27 * u), name, 18, _look.accent, size.x - (150 if not puzzle else 76) * u)
		if goal != "":
			_text(Vector2(64 * u, 47 * u), goal, 14, _look.text, size.x - (150 if not puzzle else 76) * u)
		elif not kiln == null:
			_text(Vector2(64 * u, 47 * u), "Heat %d" % heat() + (", calm" if settings.calm else ""), 14, _look.text)
		if not puzzle:
			_text(Vector2(size.x - 100 * u, 27 * u), str(kiln.score), 20, _look.text, 86 * u, HORIZONTAL_ALIGNMENT_RIGHT)
			_text(Vector2(size.x - 100 * u, 45 * u), "score", 12, soft, 86 * u, HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			_text(Vector2(14 * u, 78 * u), tip, 13, _look.text, size.x - 28 * u, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(Vector2(64 * u, 38 * u), name, 18, _look.accent, side - 50 * u)
		if goal != "":
			_lines(Vector2(14 * u, 78 * u), goal, 15, _look.text, side, HORIZONTAL_ALIGNMENT_LEFT, 2)
			_lines(Vector2(14 * u, 136 * u), tip, 13, soft, side, HORIZONTAL_ALIGNMENT_LEFT, 5)
		else:
			_text(Vector2(14 * u, 78 * u), "Heat %d" % heat() + (", calm" if settings.calm else ""), 15, _look.text, side)
		if not puzzle:
			_text(Vector2(size.x - side - 12 * u, 34 * u), str(kiln.score), 28, _look.text, side)
			_text(Vector2(size.x - side - 12 * u, 52 * u), "score", 13, soft, side)
	if goal != "":
		var far := Goals.progress(current.data, kiln, _wanted, _at_start)
		var bar := Rect2(64 * u, 54 * u, size.x - 78 * u, 6 * u) if tall else Rect2(14 * u, 110 * u, side - 44 * u, 7 * u)
		if tall and not puzzle:
			bar.size.x = size.x - 164 * u
		_front.draw_rect(bar, Color(1, 1, 1, 0.15))
		_front.draw_rect(Rect2(bar.position, Vector2(bar.size.x * far[0] / maxf(1.0, far[1]), bar.size.y)), _look.accent)
		if not tall:
			_text(Vector2(bar.end.x + 6 * u, bar.end.y + 3 * u), "%d/%d" % far, 13, _look.text, 40 * u)
	# Held and next.
	if kiln.can_hold:
		var box := _hold_box()
		Paint.rounded(_front, box, Color(_look.panel, 0.95), 8 * u)
		_text(box.position + Vector2(6, 14) * u, "Hold", 12, soft)
		_draw_piece(kiln.held, Rect2(box.position + Vector2(8, 17) * u, box.size - Vector2(16, 22) * u), kiln.hold_used)
	var next := _next_box()
	Paint.rounded(_front, next, Color(_look.panel, 0.95), 8 * u)
	var coming: Array = kiln.queue if puzzle else kiln.queue.slice(0, 3)
	_text(next.position + Vector2(6, 14) * u, "Next" if not puzzle or not coming.is_empty() else "Last piece" if kiln.playing() else "Nothing left", 12, soft)
	var slots := maxi(3, coming.size())
	for i in coming.size():
		var wide := (next.size.x - 12 * u) / slots
		var slot := Rect2(next.position.x + 6 * u + i * wide + 3 * u, next.position.y + 18 * u, wide - 6 * u, next.size.y - 24 * u)
		_draw_piece(coming[i], slot)
	if _pop.t > 0.0 and page == "play":
		var rise: float = 0.0 if settings.still else (1.3 - _pop.t) * 26.0 * u
		var at := Vector2(_area.position.x - 30 * u, _area.position.y + _area.size.y * 0.3 - rise)
		Paint.rounded(_front, Rect2(_area.get_center().x - 90 * u, at.y - 26 * u, 180 * u, 38 * u), Color(0, 0, 0, 0.65), 10 * u)
		_text(at, _pop.text, 22, _look.accent, _area.size.x + 60 * u, HORIZONTAL_ALIGNMENT_CENTER)
	if page != "play":
		_draw_card(name, goal)


func _draw_card(name: String, goal: String) -> void:
	var u := _unit
	_front.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	var card := _card(_buttons.size())
	Paint.rounded(_front, card.grow(3 * u), _look.brick, 14 * u)
	Paint.rounded(_front, card, _look.wall.lightened(0.04), 12 * u)
	var head := name
	var body := goal
	match page:
		"ready":
			body = goal + ". " + str(current.data.get("tip", "")) if not current.is_empty() else "Clear as long as you can. It gets hotter, and faster, as you go." if not settings.calm else "Clear as long as you can, at a calm and steady pace."
			if kiln.pieces > 0:
				body = "Carry on from where you left off."
		"pause":
			head = "Paused"
			body = name + (": " + goal if goal != "" else "")
		"won":
			head = "Done" if int(marks.get(current.id, 0)) < 2 else "Done, with a star"
			var par := int(current.data.get("par", 0))
			if _live():
				body = "%d pieces used. %s" % [kiln.pieces, "" if par == 0 else "The star is for %d or fewer." % par]
			else:
				body = "Worked out all by yourself." if not helped else "The star is for doing it with no undo and no hint."
			if next_job().is_empty():
				body = "That was the last open job. " + body
		"lost":
			head = "The kiln is full"
			if mode == "endless":
				body = "%d points, %d %s.%s" % [kiln.score, kiln.rows_cleared if not _gems else kiln.cells_cleared, "rows" if not _gems else "gems", " Your best yet!" if new_best else " Best: %d." % bests["calm" if settings.calm else "classic"]]
			else:
				var far := Goals.progress(current.data, kiln, _wanted, _at_start)
				body = "%d of %d. The jobs you finished are safe." % far
	_text(card.position + Vector2(14 * u, 38 * u), head, 23, _look.accent, card.size.x - 28 * u, HORIZONTAL_ALIGNMENT_CENTER)
	_lines(card.position + Vector2(18 * u, 63 * u), body, 14, _look.text, card.size.x - 36 * u, HORIZONTAL_ALIGNMENT_CENTER, 3)
