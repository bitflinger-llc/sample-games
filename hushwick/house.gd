extends Control
## The house at night: one room at a time, you, the wardens and their lamps.
## Everything is measured in squares. A warden sees you when you are inside
## its cone of lamplight with nothing between, unless you stand in shadow and
## it is more than a square and a half away. A tall screen shows the room
## turned on its side, so that it is as big as it can be.

const Room := preload("room.gd")
const Warden := preload("warden.gd")
const Paint := preload("paint.gd")
const Panels := preload("panels.gd")
const Rooms := preload("rooms.gd")
const SAVE_VERSION := 1
const BODY := 0.27
const STARS := ["Out with the page", "Never once seen", "The silver moth"]
const WATCH := ["As written", "Gentle", "Asleep"]

var room: Room
var _story := false                  # a room of the story, not the quick night
var _where := Vector2i.ZERO          # chapter and room in the story
var _thief := Vector2.ZERO
var _facing := Vector2.RIGHT
var _wardens: Array[Dictionary] = []
var _alarm := 0.0
var _seen := false                   # a lamp is on you now
var _spotted := false                # a lamp was on you at any time in this room
var _tries := 1
var _clock := 0.0
var _done := false
var _caught := false                 # waiting for a fresh press to begin again
var _caught_for := 0.0
var _has_ledger := false
var _note := ""
var _note_for := 0.0
var _held := {}                      # keys pressed since the last pause
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _stick := Vector2.ZERO
var _stick_time := 0.0
var _pushing := 0.0
var _slides := {}                    # bookcase square -> [Vector2 it comes from, 0 to 1]
var _came_out := Vector2i(-1, -1)    # the looking glass you stand on, having just come out of it
var _sulk := 0.0                     # glyph stands stay dark this long after a wrong answer
var _ringing := {}
var _undo: Array = []
var _dirty := true
var _stood: Array = []
var _nudge := 0
var _tick := 0.0
var _tall := false
var _ui := 1.0
var _cell := 60.0
var _origin := Vector2.ZERO
var _tint := {}
var _signs := {}                     # letter -> which of the six signs it wears
var _hud: Control
var _back: Control
var _live: Control
var _panels: Panels

# What a save keeps.
var _won := {}                       # room id -> stars, one bit each
var _best := {}                      # room id -> seconds
var _watch := 0
var _resume := {}                    # the room you were in, as you left it
var _newer: Variant = null           # a save from a later Hushwick, kept as it is


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load(Variations.loaded("hushwick"))
	Variations.save_part("hushwick", _keep)
	_back = _sheet(_draw_back)
	_live = _sheet(_draw_live)
	# The HUD is a slot: whatever fills it is laid over the house, and told
	# how things stand every frame through `show_state`.
	_hud = Variations.slot("hud").build.call()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	_panels = Panels.new()
	add_child(_panels)
	resized.connect(_lay_out)
	_night()
	# A game built on Hushwick that draws a house of its own, or empties the
	# story, plays straight away, as it did before there was a story.
	if _has_story():
		_title()
	else:
		_begin_night()


func _sheet(paint: Callable) -> Control:
	var sheet := Control.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.draw.connect(paint)
	add_child(sheet)
	return sheet


func _chapters() -> Array:
	var chapters: Variant = Variations.rule("chapters", [])
	return chapters if chapters is Array else []


func _has_story() -> bool:
	return not _chapters().is_empty() and Variations.rule("map") == Rooms.HOUSE


# --- Rooms ----------------------------------------------------------------

func _night() -> void:
	_story = false
	_enter({"map": Variations.rule("map"), "wardens": Variations.rule("wardens")}, {})


func _begin_night() -> void:
	_night()
	Variations.emit_event("room.entered", {"id": "", "name": "Quick night"})


func _begin_room(where: Vector2i, from := {}) -> void:
	_story = true
	_where = where
	var plan := _plan(where)
	_enter(plan, from)
	_resume = {"id": plan.id}
	_say(str(plan.get("about", "")), 7.0)
	_save()
	Variations.emit_event("room.entered", {"id": plan.id, "name": plan.name})


func _enter(plan: Dictionary, from: Dictionary) -> void:
	room = Room.new(plan)
	_tint.clear()
	var colours: Dictionary = Variations.rule("colours").duplicate()
	if _story:
		colours.merge(_chapters()[_where.x].get("colours", {}), true)
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_signs.clear()
	for id in room.things:
		if room.kind(id) in ["lever", "plate", "crystal", "hourglass", "rune"]:
			_signs[id] = _signs.size()
	_clock = 0.0
	_tries = 1
	_spotted = _watch == 2
	_nudge = 0
	_undo.clear()
	_ringing.clear()
	_sulk = 0.0
	if not from.is_empty() and room.restore(from.get("room")):
		_clock = maxf(0.0, _number(from.get("clock"), 0.0))
		_tries = maxi(1, int(_number(from.get("tries"), 1)))
		_spotted = _spotted or not (from.get("spotted") is bool and not from.spotted)
	_panels.close()
	_stand_at_door()
	_lay_out()


## Back at the door you came in by. What you moved stays moved.
func _stand_at_door() -> void:
	_thief = Vector2(room.start) + Vector2(0.5, 0.5)
	_facing = Vector2.RIGHT
	_alarm = 0.0
	_seen = false
	_done = false
	_caught = false
	_came_out = Vector2i(-1, -1)
	_slides.clear()
	_let_go()
	_wardens.clear()
	var rounds: Array = _plan(_where).get("wardens", []) if _story else Variations.rule("wardens")
	for round in rounds:
		var warden := Warden.make(round)
		if not warden.is_empty():
			_wardens.append(warden)
	_has_ledger = room.has_page
	_note_for = 0.0
	_stood = []
	_dirty = true
	_settle()


func _plan(where: Vector2i) -> Dictionary:
	return _chapters()[where.x].rooms[where.y]


## Every room of the story in order, as [chapter, room].
func _all() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in _chapters().size():
		for r in _chapters()[c].rooms.size():
			out.append(Vector2i(c, r))
	return out


func _find(id: String) -> int:
	var all := _all()
	for i in all.size():
		if _plan(all[i]).id == id:
			return i
	return -1


## Rooms open as you go, and always one further than you have finished, so a
## room that won't come right never ends the story.
func _is_open(i: int) -> bool:
	var ahead := 0
	var all := _all()
	for n in i:
		if not _won.has(_plan(all[n]).id):
			ahead += 1
	return ahead <= 1


func _stars_got(id: String) -> int:
	var bits := int(_won.get(id, 0))
	return (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)


func _goal() -> String:
	if _caught:
		return "Caught. Press a key or touch to go again"
	if _story:
		return "Take the page to the green door" if room.has_page else "Find the lost page"
	return "You have the ledger. Get to the green door" if room.has_page else "Take the ledger and leave by the green door"


func _say(text: String, seconds := 4.0) -> void:
	_note = text
	_note_for = seconds if text != "" else 0.0


# --- Input ----------------------------------------------------------------

## Forgets every key and finger, so only a new press moves you.
func _let_go() -> void:
	_held.clear()
	_stick_touch = -1
	_stick = Vector2.ZERO
	_pushing = 0.0


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready():
		_let_go()
		if not _panels.visible and not _done and not _caught:
			_pause()


func _unhandled_input(event: InputEvent) -> void:
	if _panels.visible:
		return
	if event is InputEventKey:
		if not event.pressed:
			_held.erase(event.physical_keycode)
			return
		if event.echo:
			return
		if _caught:
			_again()
			return
		_held[event.physical_keycode] = true
		match event.physical_keycode:
			KEY_SPACE, KEY_E, KEY_ENTER: _act()
			KEY_ESCAPE, KEY_P: _pause()
			KEY_Z, KEY_U: _take_back()
			KEY_R: _ask_restart()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if _caught:
				_again()
			elif event.position.distance_to(_button_at("menu")) < _button_size() * 1.15:
				_pause()
			elif _story and event.position.distance_to(_button_at("act")) < _button_size() * 1.3:
				_act()
			elif _story and event.position.distance_to(_button_at("undo")) < _button_size() * 1.15:
				_take_back()
			elif _stick_touch == -1:
				_stick_touch = event.index
				_stick_from = event.position
				_stick_at = event.position
				_stick_time = _tick
		elif event.index == _stick_touch:
			# A quick tap that went nowhere is the act button too.
			if _tick - _stick_time < 0.25 and event.position.distance_to(_stick_from) < 18.0 * _ui:
				_act()
			_stick_touch = -1
			_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick_at = event.position
		_stick = ((event.position - _stick_from) / (60.0 * _ui)).limit_length(1.0)
		if _stick.length() < 0.2:
			_stick = Vector2.ZERO


func _again() -> void:
	if _caught_for < 0.45:
		return
	_stand_at_door()
	_say("Back at the door. What you moved stays moved" if _story else "", 4.0)


func _button_size() -> float:
	return (34.0 if not _tall else 40.0) * _ui


func _button_at(which: String) -> Vector2:
	var r := _button_size()
	var gap := 14.0 * _ui
	match which:
		"menu": return Vector2(gap + r, size.y - gap - r)
		"act": return Vector2(size.x - gap - r * 1.2, size.y - gap - r * 1.2)
	return Vector2(size.x - gap - r * 1.2, size.y - gap * 2.0 - r * 3.5) if not _tall else Vector2(size.x - gap * 2.0 - r * 3.5, size.y - gap - r)


## The way you want to go, in the room's own squares.
func _want() -> Vector2:
	var keys := Vector2(
		float(_held.has(KEY_D) or _held.has(KEY_RIGHT)) - float(_held.has(KEY_A) or _held.has(KEY_LEFT)),
		float(_held.has(KEY_S) or _held.has(KEY_DOWN)) - float(_held.has(KEY_W) or _held.has(KEY_UP)))
	var way := (keys + _stick).limit_length(1.0)
	return Vector2(way.y, way.x) if _tall else way


# --- What you can do ------------------------------------------------------

func _square() -> Vector2i:
	return Vector2i(_thief.floor())


func _ahead() -> Vector2i:
	if absf(_facing.x) > absf(_facing.y):
		return Vector2i(int(signf(_facing.x)), 0)
	return Vector2i(0, int(signf(_facing.y)))


func _act() -> void:
	if _done or _caught:
		return
	var id := room.usable(_square(), _ahead())
	if id == "":
		return
	var thing: Dictionary = room.things[id]
	match room.kind(id):
		"book":
			_open_book(thing)
			return
		"chime":
			_ring(id)
			return
		"glyph":
			if _sulk > 0.0 or room.answered:
				return
	_remember()
	match room.use(id):
		"on", "off": _say("Clunk. Somewhere, something moved")
		"turned": _say("The mirror swings round")
		"sand": _say("The sand is running")
		"said": _say("The %s glows. %d of %d" % [thing.get("mark", "sign"), room.said.size(), room.glyphs().size()])
		"answered": _say("All the stands sing one low note. That was right")
		"wrong":
			_sulk = 3.0
			_say("The stands go dark, and a warden comes to look", 5.0)
			_alarm = minf(0.95, _alarm + 0.35)
			_call_nearest(_square())
	_dirty = true
	_settle()
	_save()
	Variations.emit_event("thing.used", {"id": id, "kind": room.kind(id)})


func _ring(id: String) -> void:
	if _ringing.get(id, 0.0) > 0.0:
		return
	_ringing[id] = 7.0
	var came := 0
	if _watch != 2:
		for warden in _wardens:
			for step in Room.WAYS:
				if not room.solid(room.squares[id][0] + step) and Warden.call_to(warden, room, room.squares[id][0] + step):
					came += 1
					break
	_say("The chime rings, and the wardens come to look" if came > 0 else "The chime rings. Nobody can get here")
	Variations.emit_event("thing.used", {"id": id, "kind": "chime"})


func _call_nearest(to: Vector2i) -> void:
	if _watch == 2:
		return
	var order := _wardens.duplicate()
	order.sort_custom(func(a, b): return a.at.distance_to(Vector2(to)) < b.at.distance_to(Vector2(to)))
	for warden in order:
		if Warden.call_to(warden, room, to):
			return


func _remember() -> void:
	_undo.append({"room": room.snapshot(), "at": _thief})
	if _undo.size() > 60:
		_undo.pop_front()


## Takes back the last push or pull. Not while a lamp has noticed you.
func _take_back() -> void:
	if not _story or _done or _caught:
		return
	if _undo.is_empty():
		_say("Nothing to take back")
		return
	if _alarm > 0.0:
		_say("Not while the alarm is up")
		return
	var last: Dictionary = _undo[-1]
	for warden in _wardens:
		if Vector2i(warden.at.floor()) in last.room.shelves:
			_say("A warden is standing there. Wait a moment")
			return
	_undo.pop_back()
	last.room.page = room.has_page
	last.room.keepsake = room.has_keepsake
	room.restore(last.room)
	_thief = last.at
	_slides.clear()
	_came_out = _square()
	_dirty = true
	_settle()
	_save()


func _settle() -> void:
	# You first: only you can hold down a plate. The rest hold doors open.
	var stood: Array = [_square()]
	for corner in [Vector2(-BODY, -BODY), Vector2(BODY, -BODY), Vector2(-BODY, BODY), Vector2(BODY, BODY)]:
		var at := Vector2i((_thief + corner).floor())
		if not stood.has(at):
			stood.append(at)
	for warden in _wardens:
		stood.append(Vector2i(warden.at.floor()))
	if not _dirty and stood == _stood:
		return
	_dirty = false
	_stood = stood
	room.settle(stood)


func _fits(point: Vector2) -> bool:
	for corner in [Vector2(-BODY, -BODY), Vector2(BODY, -BODY), Vector2(-BODY, BODY), Vector2(BODY, BODY)]:
		if room.solid(Vector2i((point + corner).floor())):
			return false
	return true


## One small step. Along each axis on its own, so you slide along walls, and
## eased toward the middle of a doorway you have nearly lined up with.
func _step(way: Vector2, far: float) -> void:
	for axis in 2:
		var go := way[axis] * far
		if go == 0.0:
			continue
		var to := _thief
		to[axis] += go
		if _fits(to):
			_thief = to
			continue
		var other := 1 - axis
		if absf(way[other]) > 0.35:
			continue
		var next := _square()
		next[axis] += int(signf(go))
		if room.solid(next):
			continue
		var off := floorf(_thief[other]) + 0.5 - _thief[other]
		var eased := _thief
		eased[other] += clampf(off, -absf(go), absf(go))
		if _fits(eased):
			_thief = eased


## Leaning on a bookcase for a moment pushes it a square along.
func _lean(way: Vector2, delta: float) -> void:
	var push := Vector2i.ZERO
	if absf(way.x) > 0.6 and absf(way.y) < 0.5: push = Vector2i(int(signf(way.x)), 0)
	elif absf(way.y) > 0.6 and absf(way.x) < 0.5: push = Vector2i(0, int(signf(way.y)))
	var case := _square() + push
	if push == Vector2i.ZERO or not room.shelves.has(case):
		_pushing = 0.0
		return
	var gap := (Vector2(case) + Vector2(0.5, 0.5) - _thief).dot(Vector2(push))
	if gap > 0.5 + BODY + 0.09:
		_pushing = 0.0
		return
	_pushing += delta
	if _pushing < 0.16:
		return
	_pushing = 0.0
	for warden in _wardens:
		if warden.at.distance_to(Vector2(case + push) + Vector2(0.5, 0.5)) < 0.95:
			return
	_remember()
	if room.push(case, push):
		_slides[case + push] = [Vector2(case), 0.0]
		_dirty = true
		_settle()
		_save()
		Variations.emit_event("shelf.pushed", {"to": case + push})
	else:
		_undo.pop_back()


# --- The clock ------------------------------------------------------------

func _process(delta: float) -> void:
	_tick += delta
	_live.queue_redraw()
	var near := 99.0
	for warden in _wardens:
		near = minf(near, warden.at.distance_to(_thief))
	_hud.visible = not _panels.visible
	_hud.show_state({
		"note": _note if _note_for > 0.0 and not _caught else _goal(), "goal": _goal(),
		"alarm": clampf(_alarm, 0.0, 1.0), "has_ledger": room.has_page, "tries": _tries, "seconds": _clock,
		"hidden": room.mark(_square()) == "~", "seen": _seen, "asleep": _watch == 2,
		"danger": 0.0 if _watch == 2 else clampf(1.0 - (near - 1.0) / 5.0, 0.0, 1.0), "scale": _ui})
	if _caught:
		_caught_for += delta
	if _panels.visible or _done or _caught:
		return
	var time := minf(delta, 0.25)
	while time > 0.0 and not _done and not _caught:
		var slice := minf(time, 1.0 / 60.0)
		_run(slice)
		time -= slice


func _run(delta: float) -> void:
	_clock += delta
	_note_for = maxf(0.0, _note_for - delta)
	_sulk = maxf(0.0, _sulk - delta)
	for id in _ringing:
		_ringing[id] = maxf(0.0, _ringing[id] - delta)
	for id in room.left:
		if room.left[id] > 0.0:
			room.left[id] = maxf(0.0, room.left[id] - delta)
			_dirty = _dirty or room.left[id] <= 0.0
	for case in _slides.keys():
		_slides[case][1] += delta * 7.0
		if _slides[case][1] >= 1.0:
			_slides.erase(case)
	var way := _want()
	if way != Vector2.ZERO:
		_facing = way.normalized()
		_step(way, float(Variations.rule("thief.speed", 3.4)) * delta)
	_lean(way, delta)
	var here := _square()
	var out := room.through(here)
	if here != _came_out:
		_came_out = Vector2i(-1, -1)
	if out.x >= 0 and here != _came_out:
		_came_out = out
		_thief = Vector2(out) + Vector2(0.5, 0.5)
		_say("Through the looking glass")
	_look(delta)
	_settle()
	if _caught:
		return
	_gather()


func _look(delta: float) -> void:
	_seen = false
	if _watch == 2:
		_alarm = 0.0
		return
	var gentle := _watch == 1
	var pace := float(Variations.rule("warden.speed", 1.6)) * (0.7 if gentle else 1.0)
	var reach := float(Variations.rule("lamp.reach", 4.2))
	var spread := float(Variations.rule("lamp.spread", 64.0))
	var near := 0.0
	var touched := false
	for warden in _wardens:
		Warden.walk(warden, room, pace, delta)
		warden.sees = Warden.sees(warden, room, _thief, reach, spread)
		var gap: float = warden.at.distance_to(_thief)
		if warden.sees:
			_seen = true
			near = maxf(near, 1.0 - gap / reach)
		if gap < 0.55:
			touched = true
	if room.lit(_square()):
		_seen = true
	if _seen or touched:
		_spotted = true
		_alarm += delta / float(Variations.rule("alarm.seconds", 0.9)) * (0.75 + 0.75 * near) * (0.55 if gentle else 1.0)
		if touched:
			_alarm = 1.0
		Variations.emit_event("thief.seen", {"alarm": _alarm})
		if _alarm >= 1.0:
			_alarm = 1.0
			_tries += 1
			_caught = true
			_caught_for = 0.0
			_let_go()
			_save()
			Variations.emit_event("thief.caught", {"tries": _tries})
	else:
		_alarm = maxf(0.0, _alarm - delta * 0.4)


func _gather() -> void:
	for at in [room.page, room.keepsake, _square()]:
		if at.x >= 0 and _thief.distance_to(Vector2(at) + Vector2(0.5, 0.5)) < 0.62:
			match room.pick(at):
				"page":
					_has_ledger = true
					_say("You have the page. Get to the green door" if _story else "You have the ledger. Get to the green door")
					Variations.emit_event("ledger.taken", {})
					_save()
				"keepsake":
					_say("The silver moth settles on your hood")
					Variations.emit_event("keepsake.taken", {})
					_save()
				"rune":
					_dirty = true
					_say("The sign glows in your hand")
					_save()
	if _thief.distance_to(Vector2(room.exit) + Vector2(0.5, 0.5)) < 0.6:
		if room.has_page:
			_leave()
		else:
			_say("Not without the %s" % ("page" if _story else "ledger"), 2.0)


func _leave() -> void:
	_done = true
	_let_go()
	Variations.emit_event("thief.escaped", {"seconds": _clock, "tries": _tries})
	if _story:
		_finish_room()
	else:
		_note = "Out, in %d seconds and %d %s" % [int(_clock), _tries, "try" if _tries == 1 else "tries"]
		_note_for = 9.0
		var rows := [[{"text": "Play again", "do": _begin_night, "pick": true}]]
		if _has_story():
			rows.append([{"text": "Back to the title", "do": _title}])
		_panels.open("Out of the house", _note + ".", rows)


func _finish_room() -> void:
	var plan := _plan(_where)
	var bits := 1 | (0 if _spotted else 2) | (4 if room.has_keepsake else 0)
	var first := not _won.has(plan.id)
	_won[plan.id] = int(_won.get(plan.id, 0)) | bits
	var best := float(_best.get(plan.id, 0.0))
	if best <= 0.0 or _clock < best:
		_best[plan.id] = snappedf(_clock, 0.1)
	_resume = {}
	Variations.emit_event("room.left", {"id": plan.id, "stars": _stars_got(plan.id), "seconds": _clock})
	var all := _all()
	var i := all.find(_where)
	var over := all.all(func(at): return _won.has(_plan(at).id))
	var rows: Array = []
	if i + 1 < all.size():
		_resume = {"id": _plan(all[i + 1]).id}
		rows.append([{"text": "On to %s" % _plan(all[i + 1]).name, "do": _go.bind(i + 1), "pick": true}])
	rows.append([{"text": "This room again", "do": _begin_room.bind(_where)}, {"text": "Rooms", "do": _rooms}, {"text": "Lullabies", "do": _lullabies.bind(0)}])
	_save()
	var got := bits
	var text := "“%s”\n\n%d seconds, %d %s" % [plan.get("line", ""), int(_clock), _tries, "try" if _tries == 1 else "tries"]
	if over and first:
		text = "“%s”\n\nThat was the last page. One by one the wardens set down their lamps, and all of Hushwick falls asleep." % plan.get("line", "")
	_panels.open(str(plan.name), text, rows, Callable(), func(on: Control):
		var ui := _ui
		for n in 3:
			var at := Vector2(on.size.x * (0.5 + (n - 1) * 0.3), 30.0 * ui)
			Paint.star(on, at, 24.0 * ui, bool(got >> n & 1))
			on.draw_multiline_string(ThemeDB.fallback_font, at + Vector2(-on.size.x * 0.145, 48.0 * ui), STARS[n], HORIZONTAL_ALIGNMENT_CENTER, on.size.x * 0.29, int(18 * ui), 2, Panels.PEARL))


func _go(i: int) -> void:
	var where: Vector2i = _all()[i]
	var chapter: Dictionary = _chapters()[where.x]
	if where.y == 0 and not _won.has(_plan(where).id):
		_panels.open(str(chapter.name), str(chapter.get("about", "")), [[{"text": "Go in", "do": _begin_room.bind(where), "pick": true}]])
	else:
		_begin_room(where)


# --- Panels ---------------------------------------------------------------

func _title() -> void:
	_let_go()
	var all := _all()
	var next := _find(str(_resume.get("id", "")))
	if next < 0:
		next = 0
		while next < all.size() - 1 and _won.has(_plan(all[next]).id):
			next += 1
	var fresh := _won.is_empty() and not _resume.has("room")
	var got := 0
	for id in _won:
		got += _stars_got(id)
	var rows := [
		[{"text": "Begin the story" if fresh else "Carry on: %s" % _plan(all[next]).name, "do": _carry_on.bind(next), "pick": true}],
		[{"text": "Rooms", "do": _rooms}, {"text": "Lullabies", "do": _lullabies.bind(0)}],
		[{"text": "Quick night", "do": _begin_night}, {"text": "Wardens: %s" % WATCH[_watch], "do": _change_watch.bind(_title)}],
		"%d of %d stars" % [got, all.size() * 3] if not fresh else "Drag anywhere to creep, tap to use things. Or WASD and Space"]
	_panels.open("Hushwick", "The old house on the hill has stolen every lullaby in town, and nobody can sleep. Creep in, find the lost pages, and bring them home.", rows, Callable(), func(on: Control):
		var s := 84.0 * _ui
		var y := 50.0 * _ui
		var x := on.size.x / 2.0
		Paint.warden(on, Vector2(x - s * 1.5, y), s, Vector2.RIGHT, _tint.warden, "", 0.0)
		Paint.page(on, Vector2(x, y), s, 0.0, _tint.ledger)
		Paint.thief(on, Vector2(x + s * 1.5, y), s, Vector2.LEFT, _tint.thief, false, 0.0))


func _carry_on(i: int) -> void:
	var from := _resume
	if from.has("room") and str(from.get("id")) == str(_plan(_all()[i]).id):
		_begin_room(_all()[i], from)
	else:
		_go(i)


func _change_watch(back: Callable) -> void:
	_watch = (_watch + 1) % WATCH.size()
	_spotted = _spotted or _watch == 2
	_save()
	back.call()


func _rooms() -> void:
	var rows: Array = []
	var i := 0
	for chapter in _chapters():
		rows.append(str(chapter.name))
		var line: Array = []
		for plan in chapter.rooms:
			var bits := int(_won.get(plan.id, 0))
			var stars := ""
			for n in 3:
				stars += "★" if bits >> n & 1 else "☆"
			line.append({"text": "%d %s" % [line.size() + 1, stars], "do": _go.bind(i), "off": not _is_open(i)})
			i += 1
		rows.append(line)
	rows.append([{"text": "Back", "do": _title, "pick": true}])
	_panels.open("Rooms", "", rows, _title)


## The song so far, two chapters' lines at a time so that they can be read.
func _lullabies(verse := 0) -> void:
	var chapters := _chapters()
	var verses := ceili(chapters.size() / 2.0)
	var lines: Array[String] = []
	for chapter in chapters.slice(verse * 2, verse * 2 + 2):
		for plan in chapter.rooms:
			lines.append(str(plan.get("line", "")) if _won.has(plan.id) else ". . .")
	_panels.open("The Hushwick lullaby", "\n".join(lines), [
		"Verse %d of %d" % [verse + 1, verses],
		[{"text": "Before", "do": _lullabies.bind(verse - 1), "off": verse == 0}, {"text": "Next", "do": _lullabies.bind(verse + 1), "off": verse + 1 >= verses, "pick": true}],
		[{"text": "Back", "do": _title}]], _title)


func _pause() -> void:
	if _done or _caught:
		return
	_let_go()
	_save(true)
	var rows: Array = [[{"text": "Carry on", "do": _unpause, "pick": true}]]
	var body := "Take the ledger and leave by the green door. Keep out of the lamplight."
	if _story:
		body = str(_plan(_where).get("about", ""))
		var hints: Array = _plan(_where).get("nudges", [])
		for n in mini(_nudge, hints.size()):
			body += "\n\n" + str(hints[n])
		rows.append([{"text": "A nudge (%d left)" % (hints.size() - _nudge), "do": _give_nudge, "off": _nudge >= hints.size()}, {"text": "Start this room over", "do": _begin_room.bind(_where)}])
		rows.append([{"text": "Rooms", "do": _rooms}, {"text": "Wardens: %s" % WATCH[_watch], "do": _change_watch.bind(_pause)}])
	else:
		rows.append([{"text": "Start over", "do": _begin_night}, {"text": "Wardens: %s" % WATCH[_watch], "do": _change_watch.bind(_pause)}])
	if _has_story():
		rows.append([{"text": "Back to the title", "do": _title}])
	_panels.open(str(_plan(_where).name) if _story else "Quick night", body, rows, _unpause)


func _give_nudge() -> void:
	_nudge += 1
	_pause()


func _unpause() -> void:
	_let_go()
	_panels.close()


func _ask_restart() -> void:
	if _done:
		return
	_let_go()
	_panels.open("Start over?", "Everything in this room goes back where it was.", [[{"text": "Start over", "do": _begin_room.bind(_where) if _story else _begin_night}, {"text": "Carry on", "do": _unpause, "pick": true}]], _unpause)


func _open_book(thing: Dictionary) -> void:
	_let_go()
	_panels.open(str(thing.get("title", "A book")), str(thing.get("text", "")), [[{"text": "Close the book", "do": _unpause, "pick": true}]], _unpause)


# --- Saving ---------------------------------------------------------------

func _save(_leaving := false) -> void:
	if _story and not _done:
		_resume = {"id": _plan(_where).id, "room": room.snapshot(), "clock": _clock, "tries": _tries, "spotted": _spotted}
	if Variations.save_slot() > 0 and _newer == null:
		Variations.checkpoint("%s, %d of %d pages" % [_plan(_where).name if _story else "Hushwick", _won.size(), _all().size()])


func _keep() -> Variant:
	if _newer != null:
		return _newer
	return {"version": SAVE_VERSION, "won": _won, "best": _best, "watch": _watch, "resume": _resume}


func _number(value: Variant, fallback: float) -> float:
	return clampf(float(value), -1e9, 1e9) if (value is int or value is float) and is_finite(float(value)) else fallback


## Reads a save, keeping what makes sense and dropping the rest. A save from
## a later Hushwick gives back the stars it can, and is never written over.
func _load(from: Variant) -> void:
	if not from is Dictionary:
		return
	if _number(from.get("version"), 0) > SAVE_VERSION:
		_newer = from
	if from.get("won") is Dictionary:
		for id in from.won:
			var bits := int(_number(from.won[id], 0)) & 7
			if id is String and _find(id) >= 0 and bits & 1:
				_won[id] = bits
	if from.get("best") is Dictionary:
		for id in from.best:
			if _won.has(id) and _number(from.best[id], 0) > 0.0:
				_best[id] = _number(from.best[id], 0)
	_watch = clampi(int(_number(from.get("watch"), 0)), 0, 2)
	var resume: Variant = from.get("resume")
	if resume is Dictionary and resume.get("id") is String and _find(resume.id) >= 0 and _is_open(_find(resume.id)):
		_resume = {"id": resume.id}
		if resume.get("room") is Dictionary and int(_number(from.get("version"), 0)) == SAVE_VERSION:
			_resume = resume.duplicate(true)


# --- Pictures -------------------------------------------------------------

func _lay_out() -> void:
	if room == null or size.x < 1.0:
		return
	_tall = size.y > size.x * 1.05
	_ui = clampf(size.y / 1050.0, 1.0, 2.6) if _tall else clampf(size.y / 720.0, 1.0, 1.6)
	var wide := room.height if _tall else room.width
	var high := room.width if _tall else room.height
	var top := (138.0 if _tall else 74.0) * _ui
	var under := 110.0 * _ui if _tall else 6.0
	_cell = minf(size.x / wide, (size.y - top - under) / high)
	_origin = Vector2((size.x - _cell * wide) / 2.0, top + maxf(0.0, size.y - top - under - _cell * high) / 2.0)
	_panels.ui = _ui
	_back.queue_redraw()


## From squares to the screen.
func _to(at: Vector2) -> Vector2:
	return _origin + (Vector2(at.y, at.x) if _tall else at) * _cell


func _way(way: Vector2) -> Vector2:
	return Vector2(way.y, way.x) if _tall else way


func _box(at: Vector2i) -> Rect2:
	return Rect2(_origin + (Vector2(at.y, at.x) if _tall else Vector2(at)) * _cell, Vector2(_cell, _cell))


func _draw_back() -> void:
	var on := _back
	var s := _cell
	on.draw_rect(Rect2(Vector2.ZERO, size), _tint.wall.darkened(0.35))
	var down := Vector2i(1, 0) if _tall else Vector2i(0, 1)
	var paper := Color.from_hsv(_tint.wall.h, _tint.wall.s * 0.9, minf(1.0, _tint.wall.v * 1.75))
	for y in room.height:
		for x in room.width:
			var at := Vector2i(x, y)
			var box := _box(at)
			var grain := (x * 7 + y * 13) % 5
			if room.mark(at) == "#":
				on.draw_rect(box.grow(0.6), _tint.wall)
				if room.mark(at + down) != "#" and not room.kind(room.mark(at + down)) == "door":
					# The face of a wall: paper with a stripe, and a skirting board.
					var face := Rect2(box.position + Vector2(0, s * 0.42), Vector2(s, s * 0.58))
					on.draw_rect(face, paper)
					for i in 3:
						on.draw_rect(Rect2(face.position + Vector2(s * (0.12 + 0.33 * i), 0), Vector2(s * 0.08, face.size.y)), paper.lightened(0.1))
					on.draw_rect(Rect2(box.position + Vector2(0, s * 0.42), Vector2(s, s * 0.07)), Color("d8b46a", 0.75))
					on.draw_rect(Rect2(box.position + Vector2(0, s * 0.9), Vector2(s, s * 0.1)), Color("120d1f", 0.6))
					if grain == 2:
						_picture(on, face.position + Vector2(s * 0.5, s * 0.26), s, x + y)
				continue
			var floor_tint: Color = _tint.floor.lightened(0.03 * grain)
			on.draw_rect(box.grow(0.6), floor_tint)
			for i in 3:
				on.draw_line(box.position + Vector2(0, s * (i + 1) / 3.0), box.position + Vector2(s, s * (i + 1) / 3.0), _tint.floor.darkened(0.25), maxf(1.0, s * 0.02))
			on.draw_line(box.position + Vector2(s * (0.2 + 0.15 * grain), s * (grain % 3) / 3.0), box.position + Vector2(s * (0.2 + 0.15 * grain), s * (grain % 3 + 1) / 3.0), _tint.floor.darkened(0.25), maxf(1.0, s * 0.02))
			if room.mark(at) == "~":
				# Deep shadow: dark, with a dotted hem so it can be told by shape.
				on.draw_rect(box, _tint.shadow.darkened(0.45))
				for i in 4:
					for p in [Vector2(0.125 + 0.25 * i, 0.06), Vector2(0.125 + 0.25 * i, 0.94), Vector2(0.06, 0.125 + 0.25 * i), Vector2(0.94, 0.125 + 0.25 * i)]:
						on.draw_circle(box.position + p * s, s * 0.026, Color(_tint.ink, 0.45))
	var mat := _box(room.start)
	on.draw_rect(mat.grow(-s * 0.14), Color("7a4a3a"))
	on.draw_rect(mat.grow(-s * 0.2), Color("d8b46a", 0.8), false, maxf(1.0, s * 0.04))


func _picture(on: Control, at: Vector2, s: float, which: int) -> void:
	var frame := Rect2(at - Vector2(s * 0.17, s * 0.15), Vector2(s * 0.34, s * 0.3))
	on.draw_rect(frame, Color("d8b46a"))
	on.draw_rect(frame.grow(-s * 0.04), Color("1d2a4a"))
	Paint.glyph(on, ["moon", "star", "leaf", "fish"][which % 4], at, s * 0.09, Color("f3e6c4"))


func _draw_live() -> void:
	var on := _live
	var s := _cell
	for id in room.things:
		for at in room.squares.get(id, []):
			_draw_low(on, id, at)
	_draw_exit(on)
	if room.page.x >= 0 and not room.has_page:
		Paint.page(on, _to(Vector2(room.page) + Vector2(0.5, 0.5)), s, _tick, _tint.ledger)
	if room.keepsake.x >= 0 and not room.has_keepsake:
		Paint.moth(on, _to(Vector2(room.keepsake) + Vector2(0.5, 0.5)), s, _tick)
	for id in room.things:
		for at in room.squares.get(id, []):
			_draw_tall(on, id, at)
	for at in room.shelves:
		var from := Vector2(at)
		if _slides.has(at):
			from = (_slides[at][0] as Vector2).lerp(from, _slides[at][1])
		Paint.bookcase(on, _to(from + Vector2(0.5, 0.5)), s)
	for beam in room.beams:
		var glow := 0.55 + 0.12 * sin(_tick * 3.0)
		on.draw_line(_to(beam[0]), _to(beam[1]), Color("9fd8ff", glow * 0.45), s * 0.2)
		on.draw_line(_to(beam[0]), _to(beam[1]), Color("eaf8ff", glow + 0.25), s * 0.06)
	if _watch != 2:
		for warden in _wardens:
			_draw_lamp(on, warden)
	for warden in _wardens:
		var mood := "z" if _watch == 2 else ("!" if warden.get("sees", false) else ("?" if warden.called else ""))
		Paint.warden(on, _to(warden.at), s, _way(warden.facing), _tint.warden, mood, _tick if _watch != 2 else 0.0)
	var hidden := room.mark(_square()) == "~"
	Paint.thief(on, _to(_thief), s, _way(_facing), _tint.thief, hidden, _tick if _want() != Vector2.ZERO else 0.0)
	if hidden:
		Paint.closed_eye(on, _to(_thief) + Vector2(0, -s * 0.62), s)
	if _alarm > 0.0:
		# The edge of the screen closes in as the alarm climbs.
		var edge := Color(Color("e3386b"), 0.25 + 0.5 * _alarm)
		on.draw_rect(Rect2(Vector2.ZERO, size), edge, false, (6.0 + 22.0 * _alarm) * _ui)
	if not _panels.visible:
		_draw_controls(on)


func _draw_low(on: Control, id: String, at: Vector2i) -> void:
	var middle := _to(Vector2(at) + Vector2(0.5, 0.5))
	match room.kind(id):
		"plate": Paint.plate(on, middle, _cell, room.on.get(id, false), _signs.get(id, 0))
		"glass":
			var pair := [id, str(room.things[id].get("to", ""))]
			pair.sort()
			var firsts: Array = room.things.keys().filter(func(k): return room.kind(k) == "glass" and str(k) < str(room.things[k].get("to", "")))
			firsts.sort()
			Paint.looking_glass(on, middle, _cell, maxi(0, firsts.find(pair[0])), _tick)
		"rune":
			if not room.on.get(id, false):
				Paint.rune(on, middle, _cell, _signs.get(id, 0), _tick)
		"glow":
			var out: bool = room.on.get(id, false)
			var box := _box(at)
			if not out:
				on.draw_rect(box, Color(_tint.lamp, 0.4 + 0.08 * sin(_tick * 4.0)))
				for i in 4:
					on.draw_line(box.position + Vector2(_cell * i / 4.0, 0), box.position + Vector2(_cell * (i + 1) / 4.0, _cell), Color(_tint.lamp, 0.7), maxf(1.0, _cell * 0.03))
			_needs(on, middle, room.things[id].get("when", []), 0.1)


func _draw_tall(on: Control, id: String, at: Vector2i) -> void:
	var middle := _to(Vector2(at) + Vector2(0.5, 0.5))
	var s := _cell
	match room.kind(id):
		"door":
			var open: bool = room.on.get(id, false)
			var box := _box(at)
			if open:
				on.draw_rect(box, Color(INK_LINE, 0.18))
				on.draw_rect(Rect2(box.position, Vector2(s * 0.12, s)), Color("94633a"))
				on.draw_rect(Rect2(box.position + Vector2(s * 0.88, 0), Vector2(s * 0.12, s)), Color("94633a"))
			else:
				on.draw_rect(box, Color("6b4427"))
				for i in 3:
					on.draw_rect(Rect2(box.position + Vector2(s * (0.06 + 0.31 * i), s * 0.05), Vector2(s * 0.26, s * 0.9)), Color("94633a"))
				on.draw_rect(box, Paint.INK, false, maxf(2.0, s * 0.05))
			_needs(on, middle, room.things[id].get("when", []), 0.13)
		"lever": Paint.lever(on, middle, s, room.on.get(id, false), _signs.get(id, 0))
		"mirror":
			var back := room.turned.has(id)
			var half := Vector2(0.27, 0.27) if back else Vector2(0.27, -0.27)
			Paint.mirror(on, _to(Vector2(at) + Vector2(0.5, 0.5) - half), _to(Vector2(at) + Vector2(0.5, 0.5) + half), middle, s)
		"prism":
			var lean := str(room.things[id].get("lean", "/")) == "\\"
			var half := Vector2(0.24, 0.24) if lean else Vector2(0.24, -0.24)
			Paint.prism(on, _to(Vector2(at) + Vector2(0.5, 0.5) - half), _to(Vector2(at) + Vector2(0.5, 0.5) + half), middle, s)
		"lantern": Paint.lantern(on, middle, s)
		"crystal": Paint.crystal(on, middle, s, room.on.get(id, false), _signs.get(id, 0))
		"glyph": Paint.stand(on, str(room.things[id].get("mark", "star")), middle, s, room.answered or room.said.has(id))
		"book": Paint.book(on, middle, s)
		"chime": Paint.chime(on, middle, s, _ringing.get(id, 0.0) / 3.0)
		"hourglass": Paint.hourglass(on, middle, s, room.left.get(id, 0.0) / maxf(0.1, float(room.things[id].get("seconds", 10.0))), _signs.get(id, 0))


const INK_LINE := Color("120d1f")


## The signs a door or a light waits for, filled once they are so.
func _needs(on: Control, middle: Vector2, needs: Array, r: float) -> void:
	for i in needs.size():
		var text := str(needs[i])
		var id := text.trim_prefix("!")
		var at := middle + Vector2((i - (needs.size() - 1) / 2.0) * _cell * r * 3.2, 0)
		if id == "*":
			on.draw_circle(at, _cell * r * 1.7, Color(Paint.INK, 0.85))
			Paint.glyph(on, "star", at, _cell * r * 1.4, Color("fff3c4") if room.answered else Color("6d5bb0"))
		else:
			Paint.badge(on, _signs.get(id, 0), at, _cell * r, room.is_on(id), text.begins_with("!"))


func _draw_exit(on: Control) -> void:
	var s := _cell
	var box := _box(room.exit)
	var at := box.get_center()
	var green: Color = _tint.exit if room.has_page or not _story else _tint.exit.darkened(0.35)
	on.draw_circle(box.position + Vector2(s * 0.5, s * 0.42), s * 0.36, green)
	on.draw_rect(Rect2(box.position + Vector2(s * 0.14, s * 0.42), Vector2(s * 0.72, s * 0.52)), green)
	on.draw_rect(Rect2(box.position + Vector2(s * 0.14, s * 0.86), Vector2(s * 0.72, s * 0.08)), Paint.INK)
	on.draw_circle(box.position + Vector2(s * 0.7, s * 0.6), s * 0.05, Color("f6b93b"))
	if room.has_page:
		var hop := sin(_tick * 5.0) * s * 0.06
		Paint.shape(on, PackedVector2Array([at + Vector2(-s * 0.2, -s * 0.72 + hop), at + Vector2(s * 0.2, -s * 0.72 + hop), at + Vector2(0, -s * 0.46 + hop)]), Paint.PEARL, Paint.INK, maxf(1.0, s * 0.03))


## A cone of lamplight, cut short where something stands in it, with a clear
## rim so that you can see where it ends.
func _draw_lamp(on: Control, warden: Dictionary) -> void:
	var reach := float(Variations.rule("lamp.reach", 4.2))
	var spread := deg_to_rad(float(Variations.rule("lamp.spread", 64.0)))
	var sees: bool = warden.get("sees", false)
	var light: Color = _tint.lamp if not sees else Color("ff5a6e")
	var rim := PackedVector2Array()
	for ray in 21:
		var way: Vector2 = warden.facing.rotated(spread * (ray / 20.0 - 0.5))
		var far := 0.0
		while far < reach and not room.dark(Vector2i((warden.at + way * (far + 0.1)).floor())):
			far += 0.1
		rim.append(_to(warden.at + way * minf(far, reach)))
	var from := _to(warden.at)
	var glow := Color(light, 0.34 + 0.2 * _alarm)
	var faint := Color(light, 0.2 + 0.2 * _alarm)
	# One triangle at a time: a cone pressed flat against a wall is not a
	# shape the polygon drawer accepts.
	for ray in rim.size() - 1:
		on.draw_primitive(PackedVector2Array([from, rim[ray], rim[ray + 1]]), PackedColorArray([glow, faint, faint]), PackedVector2Array())
	var edge := PackedVector2Array([from])
	edge.append_array(rim)
	edge.append(from)
	on.draw_polyline(edge, Color(light, 0.95 if sees else 0.6), maxf(1.5, _cell * (0.07 if sees else 0.035)), true)


func _draw_controls(on: Control) -> void:
	var font := ThemeDB.fallback_font
	if _stick_touch != -1 and _stick_from.distance_to(_stick_at) > 8.0:
		on.draw_arc(_stick_from, 60.0 * _ui, 0, TAU, 40, Color(Paint.PEARL, 0.3), 3.0 * _ui, true)
		on.draw_circle(_stick_from + _stick * 60.0 * _ui, 22.0 * _ui, Color(Paint.PEARL, 0.35))
	var r := _button_size()
	var menu := _button_at("menu")
	on.draw_circle(menu, r, Color(Paint.INK, 0.75))
	on.draw_arc(menu, r, 0, TAU, 36, Color(Paint.PEARL, 0.6), 2.0 * _ui, true)
	for side: float in [-1.0, 1.0]:
		on.draw_rect(Rect2(menu + Vector2(side * r * 0.26 - r * 0.1, -r * 0.38), Vector2(r * 0.2, r * 0.76)), Paint.PEARL)
	if _caught:
		var wide := minf(size.x * 0.9, 620.0 * _ui)
		var card := Rect2((size - Vector2(wide, 120.0 * _ui)) / 2.0, Vector2(wide, 120.0 * _ui))
		on.draw_rect(card, Color(Paint.INK, 0.92))
		on.draw_rect(card, Color("ff5a6e"), false, 3.0 * _ui)
		on.draw_string(font, card.position + Vector2(0, 52.0 * _ui), "Caught!", HORIZONTAL_ALIGNMENT_CENTER, wide, int(36 * _ui), Paint.PEARL)
		on.draw_string(font, card.position + Vector2(0, 92.0 * _ui), "Press a key or touch to go again", HORIZONTAL_ALIGNMENT_CENTER, wide, int(20 * _ui), Paint.PEARL)
		return
	if not _story:
		return
	var id := room.usable(_square(), _ahead()) if not _done else ""
	var act := _button_at("act")
	on.draw_circle(act, r * 1.2, Color("6d5bb0", 0.95) if id != "" else Color(Paint.INK, 0.55))
	on.draw_arc(act, r * 1.2, 0, TAU, 40, Color(Paint.PEARL, 0.9 if id != "" else 0.3), 2.5 * _ui, true)
	on.draw_string(font, act + Vector2(-r * 1.2, 8.0 * _ui), "Use", HORIZONTAL_ALIGNMENT_CENTER, r * 2.4, int(24 * _ui), Color(Paint.PEARL, 1.0 if id != "" else 0.35))
	var undo := _button_at("undo")
	var can := Color(Paint.PEARL, 0.9 if not _undo.is_empty() else 0.3)
	on.draw_circle(undo, r, Color(Paint.INK, 0.75))
	on.draw_arc(undo, r, 0, TAU, 36, can, 2.0 * _ui, true)
	on.draw_arc(undo + Vector2(0, r * 0.08), r * 0.42, -PI * 0.75, PI * 0.6, 20, can, 4.0 * _ui, true)
	var tip := undo + Vector2(0, r * 0.08) + Vector2.from_angle(-PI * 0.75) * r * 0.42
	on.draw_colored_polygon(PackedVector2Array([tip + Vector2(-r * 0.24, r * 0.02), tip + Vector2(r * 0.14, -r * 0.24), tip + Vector2(r * 0.14, r * 0.2)]), can)
	if id == "":
		return
	# What the act button would do, over the thing it would do it to.
	var words := _verb(id)
	var high := int(20 * _ui)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x + 20.0 * _ui
	var over := _square()
	for way in [_ahead()] + Room.WAYS:
		if room.mark(_square() + way) == id:
			over = _square() + way
			break
	var at := _to(Vector2(over) + Vector2(0.5, 0.5)) + Vector2(-wide / 2.0, -_cell * 0.62 - 30.0 * _ui)
	if _to(Vector2(over)).y > _to(Vector2(_square())).y + 1.0 or at.y < _origin.y - _cell * 0.2:
		at.y = _to(Vector2(over)).y + _cell * 1.1      # never over your own head
	at.x = clampf(at.x, 4.0, size.x - wide - 4.0)
	at.y = maxf(at.y, 70.0 * _ui)
	on.draw_rect(Rect2(at, Vector2(wide, 30.0 * _ui)), Color(Paint.INK, 0.94))
	on.draw_rect(Rect2(at, Vector2(wide, 30.0 * _ui)), Color("d8b46a"), false, 2.0 * _ui)
	on.draw_string(font, at + Vector2(10.0 * _ui, 22.0 * _ui), words, HORIZONTAL_ALIGNMENT_LEFT, -1, high, Paint.PEARL)


func _verb(id: String) -> String:
	match room.kind(id):
		"lever": return "Pull the lever"
		"mirror": return "Turn the mirror"
		"hourglass": return "Tip the hourglass"
		"chime": return "Ring the chime"
		"book": return "Read"
		"glyph":
			if room.answered: return "It hums"
			if _sulk > 0.0: return "It is sulking"
			return "Touch the %s" % room.things[id].get("mark", "sign")
	return "Use"
