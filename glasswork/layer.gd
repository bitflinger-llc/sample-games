extends Node
## Glasswork: a brick-breaker root. The old wall is rows of text in a rule,
## and so are the boons that fall and the twenty windows, so a game built on
## this one can redraw all of it without any code.
##
## table.gd is the game, board.gd what you see and touch, glass.gd the panes,
## hud.gd the cards, windows.gd the windows. This joins them: which window is
## played, the stars, and the save.

const Board := preload("board.gd")
const Hud := preload("hud.gd")
const Windows := preload("windows.gd")
const Table := preload("table.gd")

const SAVE_VERSION := 1
const WALL := [
	"..3333333333..",
	".222+2222+222.",
	"11111+11+11111",
	"1.1.1.11.1.1.1",
	".1+1.1..1.1+1.",
]
## How it can be played: the bead's speed, the bat's width, and beads added.
const WAYS := {
	"gentle": {"name": "Gentle", "pace": 0.82, "girth": 1.3, "spare": 2, "about": "slower bead, wider bat, two more beads, one star a window"},
	"day": {"name": "Day", "pace": 1.0, "girth": 1.0, "spare": 0, "about": "three stars a window"},
	"night": {"name": "Night", "pace": 1.22, "girth": 0.82, "spare": 0, "about": "faster bead, narrower bat, stars of its own"},
}
const DONE := 1
const NONE_LOST := 2
const FEW_RETURNS := 4

var board: Board
var hud: Hud

var _windows: Array = []
var _place := ""                      # a window's id, "wall", or "" on the title
var _way := "day"
var _stars := {}                      # way -> {window id -> bits}
var _best := {}                       # "way/id" -> fewest returns; "wall" -> points
var _skipped := {}                    # windows passed over: the next is open
var _kept := {}                       # the game half played: {place, way, target, state}
var _target := 0                      # the most returns for the third star, set as this try starts
var _falls := 0                       # tries lost in a row at one window
var _room := 0
var _card := ""                       # which card is open
var _since_kept := 0.0
var _can_save := true


func _ready() -> void:
	Variations.set_rule("panes", WALL.duplicate())
	Variations.set_rule("windows", Windows.all())
	Variations.set_rule("boons", ["wide", "split", "slow"])
	Variations.set_rule("boon.seconds", 10.0)
	Variations.set_rule("boon.looks", {})
	Variations.set_rule("bead.pierces", false)
	Variations.set_rule("bead.speed", 560.0)
	Variations.set_rule("bat.width", 170.0)
	Variations.set_rule("lives", 3)
	Variations.set_rule("guide.after", 7.0)
	Variations.set_rule("colours", {"back": "17141f", "bat": "f0ecfa", "bead": "f6b93b", "bright": "f0ecfa", "ink": "f0ecfa", "panes": ["2ee6c5", "12a87e", "f6b93b"], "glass": {}})
	Variations.save_part("glasswork", _keep)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_begin())


func _begin() -> void:
	_windows = Variations.rule("windows", [])
	_bring_back(Variations.loaded("glasswork"))
	var under := CanvasLayer.new()
	add_child(under)
	board = Board.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	under.add_child(board)
	hud = Hud.new()
	add_child(hud)
	hud.chosen.connect(_chose)
	board.pause_asked.connect(_pause)
	board.safe_moment.connect(_safe)
	board.ended.connect(_ended)
	board.resized.connect(_fit)
	_fit()
	# A game that only redraws the wall opens on the wall, as it always has.
	if _windows.is_empty() or Variations.rule("panes") != WALL and _windows == Windows.all():
		_windows = []
		_play("wall")
		if not _kept.is_empty():
			_carry_on()
	else:
		_title()
	Variations.emit_event("world.ready", {"board": board})


func _fit() -> void:
	hud.fit(board.size, board.button)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if board != null and not board.paused and board.table.served:
			_pause()


# --- Which window -----------------------------------------------------------

func _index(id: String) -> int:
	for i in _windows.size():
		if str(_windows[i].get("id", "")) == id:
			return i
	return -1


func _bits(id: String, way := _way) -> int:
	return int(_stars.get(way, {}).get(id, 0))


func _done(id: String) -> bool:
	return WAYS.keys().any(func(way: String) -> bool: return _bits(id, way) & DONE != 0)


func _open(i: int) -> bool:
	return i <= 0 or _done(_windows[i].id) or _done(_windows[i - 1].id) or _skipped.has(_windows[i - 1].id)


## The first window not yet finished, or the last one.
func _next() -> int:
	for i in _windows.size():
		if not _done(_windows[i].id) and not _skipped.has(_windows[i].id):
			return i
	for i in _windows.size():
		if not _done(_windows[i].id):
			return i
	return _windows.size() - 1


func _night_open() -> bool:
	return not _windows.is_empty() and _windows.all(func(window: Dictionary) -> bool: return _done(window.id))


func _star_row(bits: int) -> String:
	return "".join([DONE, NONE_LOST, FEW_RETURNS].map(func(bit: int) -> String: return "★" if bits & bit else "☆"))


func _tally() -> int:
	var sum := 0
	for way in _stars:
		for id in _stars[way]:
			var bits := int(_stars[way][id])
			sum += (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)
	return sum


func _play(place: String) -> void:
	if place != _place:
		_falls = 0
	_place = place
	_card = ""
	_since_kept = 0.0
	hud.close()
	_target = 0 if place == "wall" else _par(_windows[_index(place)], board.table.shape == Table.TALL)
	_set_table(place)
	_kept = _half_played()
	_save()
	board.resume()
	if place != "wall":
		Variations.emit_event("window.began", {"id": place, "way": _way})


func _set_table(place: String) -> void:
	# The old wall is the old game: no way of playing changes it.
	var way: Dictionary = WAYS[_way if place != "wall" else "day"]
	board.table.pace = way.pace
	board.table.girth = way.girth
	board.table.spare = way.spare
	if place == "wall":
		board.goal = ""
		board.begin({}, "The old wall", "Drag to slide the bat")
		return
	var window: Dictionary = _windows[_index(place)]
	# On the title nothing has started, so there is nothing to beat yet.
	board.goal = "Returns %d" if _way == "gentle" or _place == "" else "Returns %%d of %d" % _target
	board.begin(window, str(window.get("name", place)), str(window.get("say", "")))


## The most returns that earn the third star. A tall board is narrower, so
## the bat covers more of it and a window takes about a fifth fewer. Asked
## once, as a try starts: turning the screen after that, or coming back to it
## another day, doesn't move the target.
func _par(window: Dictionary, tall: bool) -> int:
	return roundi(int(window.get("par", 40)) * (0.8 if tall else 1.0))


## The target a save says its try started with. A save without one, or with
## one this window never sets, gets the wide board's: the easier of the two.
func _target_of(half: Dictionary) -> int:
	if half.place == "wall":
		return 0
	var window: Dictionary = _windows[_index(half.place)]
	var said := Table.whole(half.get("target"), 0)
	return said if said in [_par(window, false), _par(window, true)] else _par(window, false)


func _half_played() -> Dictionary:
	return {"place": _place, "way": _way, "target": _target, "state": board.table.keep()}


func _carry_on() -> void:
	var kept := _kept
	_way = kept.way
	_place = kept.place
	_target = _target_of(kept)
	_card = ""
	hud.close()
	_set_table(_place)
	if not board.table.bring_back(kept.state):
		_play(_place)
		return
	board.refresh()
	board.resume()


# --- What happens in a window -----------------------------------------------

func _safe(lost: bool) -> void:
	if lost or _since_kept > 8.0:
		if board.table.lives > 0:
			_since_kept = 0.0
			_kept = _half_played()
			_save()


func _process(delta: float) -> void:
	_since_kept += delta


func _ended(cleared: bool) -> void:
	var table := board.table
	_kept = {}
	board.paused = true
	if _place == "wall":
		var beaten: bool = table.points > int(_best.get("wall", 0))
		_best.wall = maxi(table.points, int(_best.get("wall", 0)))
		_save()
		_card = "end"
		hud.card("Every pane is gone" if cleared else "Out of beads", "%d points. %s" % [table.points, "Your best yet." if beaten else "Your best is %d." % _best.wall], _wall_buttons(), cleared)
		return
	var window: Dictionary = _windows[_index(_place)]
	if not cleared:
		_falls += 1
		_save()
		_card = "end"
		var buttons := [["Try again", "again"]]
		var words := "%d left of this window." % table.left()
		if _falls >= 3 and not _done(_place) and _index(_place) < _windows.size() - 1:
			buttons.append(["Skip for now", "skip"])
			if _way != "gentle":
				words += " Gentle has a slower bead and more of them: change it from the title."
		buttons.append(["All windows", "rooms"])
		hud.card("Out of beads", words, buttons)
		return
	_falls = 0
	var earned := DONE
	if _way != "gentle":
		earned |= NONE_LOST if table.lost == 0 else 0
		earned |= FEW_RETURNS if table.returns <= _target else 0
	var first := not _done(_place)
	if not _stars.has(_way):
		_stars[_way] = {}
	_stars[_way][_place] = _bits(_place) | earned
	var key := "%s/%s" % [_way, _place]
	_best[key] = mini(table.returns, int(_best.get(key, table.returns)))
	Variations.emit_event("window.ended", {"id": _place, "way": _way, "returns": table.returns, "lost": table.lost})
	_save()
	_card = "end"
	var words := ""
	if _way == "gentle":
		words = "Finished, with %d returns." % table.returns
	else:
		words = "%s Finished   %s No bead lost   %s %d returns, for %d or fewer" % ["★", "★" if earned & NONE_LOST else "☆", "★" if earned & FEW_RETURNS else "☆", table.returns, _target]
	var i := _index(_place)
	var buttons := []
	if i < _windows.size() - 1:
		buttons.append(["Next: %s" % _windows[i + 1].get("name", ""), "next"])
	elif first:
		words += "\nThat was the last window. Night is open now: a faster bead, and stars of its own."
	buttons.append(["Play again", "again"])
	buttons.append(["All windows", "rooms"])
	hud.card(str(window.get("name", _place)), words, buttons, true)


func _wall_buttons() -> Array:
	return [["Play again", "again"]] + ([] if _windows.is_empty() else [["Title", "title"]])


func _pause() -> void:
	if board.paused or board.table.over:
		return
	board.paused = true
	_card = "pause"
	var buttons := [["Carry on", "resume"], ["Start again", "again"]]
	if not _windows.is_empty():
		buttons.append_array([["All windows", "rooms"], ["Title", "title"]])
	var words := "Drag to slide the bat, or use the arrow keys or A and D.\nTap or press space to serve. Escape pauses."
	if not _windows.is_empty():
		words += "\nLeave and you can carry on later, but the bead goes back to the bat and any boon running ends."
	hud.card("Paused", words, buttons)


# --- Cards ------------------------------------------------------------------

func _title() -> void:
	_leave()
	_card = "title"
	var next: Dictionary = _windows[_next()]
	_set_table(str(next.id))
	var buttons := []
	if not _kept.is_empty():
		buttons.append(["Carry on: %s" % ("The old wall" if _kept.place == "wall" else _windows[_index(_kept.place)].get("name", "")), "carry"])
	else:
		buttons.append(["Play: %s" % next.get("name", ""), "play"])
	buttons.append(["All windows", "rooms"])
	buttons.append(["The old wall", "wall"])
	buttons.append(["%s: change" % WAYS[_way].name, "way"])
	var game := str(Variations.layers[-1].name)
	var words := "Break the old glass and let the light in.\n%s: %s." % [WAYS[_way].name, WAYS[_way].about]
	var most := _windows.size() * (6 if _night_open() else 3)
	if _tally() > 0:
		words += "\n%d of %d stars." % [_tally_shown(), most]
	if not _can_save:
		words += "\nThis save is from a newer version of the game, so nothing you do now is kept."
	elif Variations.save_slot() == 0:
		words += "\nNothing is saved here."
	hud.card(game, words, buttons)


## Stars out of three a window, or six once Night is open. A Gentle star
## counts only where Day has none.
func _tally_shown() -> int:
	var sum := 0
	for window in _windows:
		for bits in [_bits(window.id, "day") | _bits(window.id, "gentle"), _bits(window.id, "night")]:
			sum += (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)
	return sum


## Leaves the window being played, keeping it to carry on with.
func _leave() -> void:
	if _place != "" and not board.table.over and board.table.lives > 0:
		_kept = _half_played()
		_save()
	_place = ""
	board.paused = true


func _rooms() -> Array:
	var out := []
	for window in _windows:
		var called := str(window.get("room", "Windows"))
		if out.is_empty() or out[-1].name != called or out[-1].windows.size() >= 4:
			out.append({"name": called, "windows": []})
		out[-1].windows.append(window)
	return out


func _show_room() -> void:
	_leave()
	_card = "rooms"
	var rooms := _rooms()
	_room = clampi(_room, 0, rooms.size() - 1)
	var list := []
	for window in rooms[_room].windows:
		var shown: Dictionary = window.duplicate()
		shown.grid = Table.grid_of(window)
		var id := str(window.id)
		var key := "%s/%s" % [_way, id]
		var line := ("★" if _bits(id) & DONE else "☆") if _way == "gentle" else _star_row(_bits(id))
		if _best.has(key):
			line += "  best %d" % _best[key]
		list.append({"id": "window:" + id, "name": window.get("name", id), "stars": line if _open(_index(id)) else "after the one before", "open": _open(_index(id)), "window": shown})
	hud.room("%s  %d of %d" % [rooms[_room].name, _room + 1, rooms.size()], "%s: %s" % [WAYS[_way].name, WAYS[_way].about], list,
		[["Back a room", "room:-1", _room > 0], ["Next room", "room:1", _room < rooms.size() - 1], ["%s: change" % WAYS[_way].name, "way"], ["Title", "title"]])


func _chose(id: String) -> void:
	match id:
		"pause": _pause()
		"resume": _resume()
		"escape":
			match _card:
				"pause": _resume()
				"rooms": _title()
				"end": _title() if not _windows.is_empty() else _play("wall")
		"again": _play(_place)
		"next": _play(str(_windows[_index(_place) + 1].id))
		"skip":
			_skipped[_place] = true
			_save()
			_play(str(_windows[_index(_place) + 1].id))
		"play": _play(str(_windows[_next()].id))
		"wall": _play("wall")
		"carry": _carry_on()
		"title": _title()
		"rooms":
			var at := _index(_place) if _place != "" and _place != "wall" else _next()
			var rooms := _rooms()
			for i in rooms.size():
				if rooms[i].windows.has(_windows[at]):
					_room = i
			_show_room()
		"way":
			var ways := ["gentle", "day"] + (["night"] if _night_open() else [])
			_way = ways[(ways.find(_way) + 1) % ways.size()]
			_save()
			if _card == "rooms":
				_show_room()
			else:
				_title()
		_:
			if id.begins_with("window:"):
				_play(id.trim_prefix("window:"))
			elif id.begins_with("room:"):
				_room += int(id.trim_prefix("room:"))
				_show_room()


func _resume() -> void:
	_card = ""
	hud.close()
	board.resume()


# --- Saving -----------------------------------------------------------------

func _save() -> void:
	if not _can_save or Variations.save_slot() == 0:
		return
	var where := "The old wall" if _place == "wall" else str(_windows[_index(_place)].get("name", "")) if _index(_place) >= 0 else "Glasswork"
	Variations.checkpoint("%s, %d stars" % [where, _tally_shown()])


func _keep() -> Dictionary:
	return {"version": SAVE_VERSION, "way": _way, "stars": _stars, "best": _best, "skipped": _skipped.keys(), "kept": _kept}


## Takes what makes sense from a save and leaves the rest.
func _bring_back(kept: Variant) -> void:
	if not kept is Dictionary:
		return
	if Table.whole(kept.get("version"), 0) > SAVE_VERSION:
		_can_save = false
		return
	var ids := _windows.map(func(window: Dictionary) -> String: return str(window.id))
	if kept.get("stars") is Dictionary:
		for way in WAYS:
			var got: Variant = kept.stars.get(way)
			if got is Dictionary:
				_stars[way] = {}
				for id in got:
					if id in ids:
						_stars[way][id] = Table.whole(got[id], 0) & 7
	if kept.get("best") is Dictionary:
		for key in kept.best:
			if Table.whole(kept.best[key], 0) > 0:
				_best[str(key)] = Table.whole(kept.best[key], 0)
	if kept.get("skipped") is Array:
		for id in kept.skipped:
			if id in ids:
				_skipped[id] = true
	if kept.get("way") in WAYS and (kept.way != "night" or _night_open()):
		_way = kept.way
	var half: Variant = kept.get("kept")
	if half is Dictionary and half.get("way") in WAYS and half.get("state") is Dictionary and (half.get("place") in ids or str(half.get("place")) == "wall"):
		_kept = half
		_kept.target = _target_of(half)
