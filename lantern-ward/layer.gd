extends Node
## Lantern Ward: a tower defence root. The road, the lanterns, the gloom and
## the waves are all rules, so a game built on this one can redraw the map, add
## a lantern, or bring wards of its own without touching any code.
##
## This script holds the pages, says which ward is played, and keeps what was
## won. `ward.gd` plays it, `scene.gd` draws it, `panel.gd` holds its buttons.

const Ward := preload("ward.gd")
const Wards := preload("wards.gd")
const Beacon := preload("beacon.gd")
const Scene := preload("scene.gd")
const Panel_ := preload("panel.gd")
const Screens := preload("screens.gd")
const Sounds := preload("sounds.gd")

## What this code's saves are called. A save from a later version is played
## beside, never written over.
const VERSION := 1

var _ward: Ward
var _scene: Scene
var _panel: Panel_
var _screens: Screens
var _sounds: Sounds
var _journeys := []                    # [{name, wards}]
var _which := 0                        # the journey on show
var _kept := {"version": VERSION, "won": {}, "options": {}, "vigil": 0, "now": {}}
var _newer := false
var _playing := false
var _paused := false
var _fast := false
var _saved_up := 0.0
var _calm_point := {}                  # the ward as it stood before this wave
var _keys := false


func _ready() -> void:
	Variations.set_rule("map", [
		"################",
		"S.....###......#",
		"##o##.oo#.o#o#.#",
		"####o.....###o.#",
		"#G..o###o##....#",
		"##o.#o#o##o.oo##",
		"###.........####",
		"################",
	])
	Variations.set_rule("lanterns", Wards.lanterns(Beacon))
	Variations.set_rule("glooms", Wards.glooms())
	Variations.set_rule("waves", [[6, 10, 1.2, 2], [9, 14, 1.3, 2], [6, 26, 1.0, 4, "husk"], [16, 20, 1.8, 2, "wisp"], [2, 200, 0.7, 14, "hulk"], [[8, 40, 1.0, 4, "husk"], [14, 40, 1.6, 3]]])
	Variations.set_rule("journeys", [{"name": "The Old Road", "wards": Wards.wards()}])
	Variations.set_rule("vigil", Wards.vigil())
	Variations.set_rule("title", "Lantern Ward")
	Variations.set_rule("purse.start", 30)
	Variations.set_rule("gate.lives", 10)
	Variations.set_rule("brighten.most", 2)
	Variations.set_rule("colours", {"moor": "211b33", "road": "3a2f6e", "stone": "8478d6", "gloom": "8a62f0", "gate": "f0ecfa", "ink": "f0ecfa", "button": "4a3c96"})
	_load()
	Variations.save_part("ward", func() -> Dictionary: return _kept)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_start())


func _start() -> void:
	var tint := {"light": Color("f6b93b")}
	var colours: Dictionary = {"moor": "211b33", "road": "3a2f6e", "stone": "8478d6", "gloom": "8a62f0", "gate": "f0ecfa", "ink": "f0ecfa", "button": "4a3c96"}
	colours.merge(Variations.rule("colours"), true)
	for key in colours:
		tint[key] = Color(str(colours[key]))
	for journey in Variations.rule("journeys", []):
		if journey is Dictionary and not (journey.get("wards", []) as Array).is_empty():
			_journeys.append(journey)
	var layer := CanvasLayer.new()
	add_child(layer)
	_ward = Ward.new()
	_scene = Scene.new()
	_panel = Panel_.new()
	_screens = Screens.new()
	_scene.ward = _ward
	_panel.ward = _ward
	_panel.scene = _scene
	for part: Control in [_ward, _scene, _panel, _screens]:
		if part != _ward:
			part.tint = tint
		layer.add_child(part)
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sounds = Sounds.new()
	add_child(_sounds)
	_ward.heard.connect(_sounds.hear)
	_ward.cleared.connect(_on_cleared)
	_ward.ended.connect(_on_ended)
	_panel.asked.connect(_on_asked)
	_screens.resized.connect(_lay_out)
	_use_options()
	_which = _journey_of(str(_kept.now.get("id", "")))
	_go_home()
	_lay_out()
	Variations.emit_event("world.ready", {"ward": _ward})


func _lay_out() -> void:
	var p := _screens.point
	var room := _screens.size
	var edge := 12.0 * p
	if _screens.upright:
		var head := Rect2(edge, edge * 1.8, room.x - 2 * edge, 34 * p)
		var tall := 238.0 * p
		var foot := Rect2(edge, room.y - tall - edge, room.x - 2 * edge, tall)
		_panel.lay_out(head, foot, p, true)
		if _playing:
			_scene.lay_out(Rect2(edge * 0.5, head.end.y + 6 * p, room.x - edge, foot.position.y - head.end.y - 14 * p), p)
		else:
			_scene.lay_out(_screens.main, p)
	else:
		var side: Rect2 = _screens.panel
		var head := Rect2(side.position, Vector2(side.size.x, 58 * p))
		_panel.lay_out(head, Rect2(side.position.x, head.end.y + 8 * p, side.size.x, side.end.y - head.end.y - 8 * p), p, false)
		_scene.lay_out(_screens.main, p)


# --- Pages --------------------------------------------------------------------

func _stop() -> void:
	_playing = false
	_paused = false
	_panel.visible = false
	_panel.let_go()
	_screens.visible = true
	_scene.picked = Vector2i(-9, -9)
	_scene.ghost = ""


func _go_home() -> void:
	_stop()
	_scene.visible = false
	_ward.begin(_ward_of(_first_open()))
	_screens.show_page(_home_page)


func _home_page() -> void:
	_screens.say(str(Variations.rule("title", "Lantern Ward")), 25)
	if _journeys.is_empty():
		_screens.row([["Play", _open.bind("quick"), true]])
		_screens.row([["Options", _show_options.bind(_go_home)]])
		return
	var total := 0
	var got := 0
	for ward in _journeys[_which].wards:
		total += 3
		got += _stars(ward.id)
	_screens.say("%s. %d of %d stars." % [_journeys[_which].get("name", "The journey"), got, total], 14, _screens.faint())
	var now: Dictionary = _kept.now
	if not now.is_empty() and not _ward_of(now.id).is_empty():
		_screens.row([["Carry on: %s" % _ward_of(now.id).name, _carry_on, true]])
	else:
		var next := _first_open()
		_screens.row([["Play: %s" % _ward_of(next).name, _open.bind(next), true]])
	var more := [["Quick ward", _open.bind("quick")]]
	if not (Variations.rule("vigil", {}) as Dictionary).is_empty():
		more.append(["The Vigil", _open.bind("vigil")])
	_screens.row(more)
	var last := [["Options", _show_options.bind(_go_home)]]
	if _journeys.size() > 1:
		var other := (_which + 1) % _journeys.size()
		last.push_front([str(_journeys[other].get("name", "More wards")), func() -> void:
			_which = other
			_go_home()])
	_screens.row(last)
	var list := []
	var wards: Array = _journeys[_which].wards
	for i in wards.size():
		var ward: Dictionary = wards[i]
		var open := _is_open(ward.id)
		list.append({"name": "%d. %s" % [i + 1, ward.name], "stars": _stars(ward.id), "off": not open, "press": _open.bind(ward.id),
			"draw": func(on: Control, room: Rect2) -> void: _scene.draw_small(on, ward, room, _stars(ward.id) > 0)})
	_screens.tiles(list)


## Shows a ward before it is played: its road, and what the stars ask for.
func _open(id: String) -> void:
	_stop()
	_ward.begin(_ward_of(id), _option("gentle"))
	_scene.visible = true
	_screens.show_page(_brief_page.bind(id))
	_lay_out()


func _brief_page(id: String) -> void:
	var ward := _ward_of(id)
	_screens.say(ward.name, 22)
	_screens.say(str(ward.get("about", "")), 14)
	if id == "vigil":
		_screens.say("Longest vigil: %d %s." % [_kept.vigil, "wave" if _kept.vigil == 1 else "waves"] if _kept.vigil > 0 else "", 14, _screens.faint())
	else:
		var lines := "One star: hold the gate."
		for goal in _ward.goals():
			lines += "\nOne more: %s." % (str(goal[0]).left(1).to_lower() + str(goal[0]).substr(1))
		if _ward.gentle:
			lines = "Gentle nights are on: more coins, twice the lights, and one star for holding."
		_screens.say(lines, 12.5, _screens.faint())
	_screens.row([["Back", _go_home], ["Begin", _begin.bind(id), true]])


func _begin(id: String) -> void:
	_ward.begin(_ward_of(id), _option("gentle"))
	_kept.now = {}
	_play()
	_keep()


func _carry_on() -> void:
	var now: Dictionary = _kept.now
	var ward := _ward_of(str(now.get("id", "")))
	if ward.is_empty():
		_go_home()
		return
	_ward.begin(ward, now.get("gentle") == true)
	if not _ward.restore(now):
		_ward.begin(ward, _option("gentle"))
	_play()
	_keep()


func _play() -> void:
	_playing = true
	_paused = false
	_scene.visible = true
	_screens.clear()
	_screens.visible = false
	_panel.visible = true
	_panel.note_left = 0.0
	_panel.chosen = _ward.kinds[0] if not _ward.kinds.is_empty() and (_panel.chosen == "" or _panel.chosen not in _ward.kinds) else _panel.chosen
	_pick(Vector2i(-9, -9))
	_calm_point = _ward.snapshot()
	_lay_out()


func _pause() -> void:
	if not _playing:
		return
	_playing = false
	_paused = true
	_panel.let_go()
	_panel.visible = false
	_screens.visible = true
	_scene.visible = true
	_screens.show_page(_pause_page)
	_lay_out()


func _pause_page() -> void:
	_screens.say("Paused", 22)
	_screens.say("%s, wave %d. If you leave now, you can carry on from before this wave, for one star." % [_ward.about.get("name", ""), _ward.wave] if _ward.running else "%s is kept as it stands." % _ward.about.get("name", ""), 13.5, _screens.faint())
	_screens.row([["Carry on", _unpause, true]])
	_screens.row([["Start over", _begin.bind(str(_ward.about.id))], ["Options", _show_options.bind(_back_to_pause)], ["Leave", _leave]])


## Leaving a wave half way is trying it again.
func _leave() -> void:
	if _ward.running:
		_calm_point.helped = true
		_keep()
	_go_home()


func _back_to_pause() -> void:
	_screens.show_page(_pause_page)


func _unpause() -> void:
	_playing = true
	_paused = false
	_screens.clear()
	_screens.visible = false
	_panel.visible = true
	_lay_out()


func _show_options(back: Callable) -> void:
	_screens.show_page(func() -> void:
		_screens.say("Options", 22)
		_screens.row([_switch("quiet", "Sound: off", "Sound: on"), _switch("calm", "Movement: less", "Movement: full")])
		_screens.row([_switch("gentle", "Gentle nights: on", "Gentle nights: off")])
		_screens.say("Gentle nights give more coins and twice the lights, from the next ward you begin.", 12.5, _screens.faint())
		_screens.row([["Done", back, true]]))


func _switch(name_: String, on: String, off: String) -> Array:
	return [on if _option(name_) else off, func() -> void:
		_kept.options[name_] = not _option(name_)
		_use_options()
		_save("Options")
		_screens.refresh()]


func _on_cleared() -> void:
	_calm_point = _ward.snapshot()
	_panel.tell("The road is clear. Build, or send the next wave.")
	_keep()


func _on_ended(held: bool) -> void:
	_playing = false
	_panel.let_go()
	var id := str(_ward.about.id)
	var stars := _ward.stars()
	_kept.now = {}
	if _ward.waves() < 0:
		_kept.vigil = maxi(_kept.vigil, _ward.wave - 1)
	elif held and id != "quick":
		var best := {"stars": maxi(stars, _stars(id)), "lights": maxi(_ward.lives, int((_kept.won.get(id, {}) as Dictionary).get("lights", 0)))}
		_kept.won[id] = best
	_save("%s: %s" % [_ward.about.name, "held" if held else "the gate fell"])
	_sounds.hear("held" if held else "fell")
	Variations.emit_event("ward.ended", {"held": held, "lives": _ward.lives, "ward": id, "stars": stars})
	_panel.visible = false
	_scene.picked = Vector2i(-9, -9)
	_scene.ghost = ""
	_screens.visible = true
	_screens.show_page(_end_page.bind(id, held, stars))
	_lay_out()


func _end_page(id: String, held: bool, stars: int) -> void:
	if _ward.waves() < 0:
		_screens.say("The gate went dark", 22)
		_screens.say("You kept the light for %d %s. Your longest vigil is %d." % [_ward.wave - 1, "wave" if _ward.wave == 2 else "waves", _kept.vigil], 14)
		_screens.row([["Wards", _go_home], ["Again", _begin.bind(id), true]])
		return
	if not held:
		_screens.say("The gate went dark", 22)
		_screens.say("Wave %d of %d got through. Try that wave again with what you had before it, for one star, or start the ward over." % [_ward.wave, _ward.waves()], 14)
		_screens.row([["Try wave %d again" % _ward.wave, _again_from_calm, true]])
		_screens.row([["Wards", _go_home], ["Start over", _begin.bind(id)]])
		return
	_screens.say("The ward held", 22)
	_screens.stars(stars)
	var lines := ""
	if _ward.gentle:
		lines = "One star for a gentle night."
	elif _ward.helped:
		lines = "One star, because a wave was tried again."
	else:
		for goal in _ward.goals():
			lines += "%s: %s\n" % ["Done" if goal[1] else "Not yet", goal[0]]
	_screens.say(lines.strip_edges(), 13)
	var next := _next_of(id)
	if next != "":
		_screens.row([["Wards", _go_home], ["Again", _open.bind(id)]])
		_screens.row([["Next: %s" % _ward_of(next).name, _open.bind(next), true]])
	else:
		if id != "quick":
			_screens.say("That was the last ward on this road. The light is yours.", 13, _screens.faint())
		_screens.row([["Again", _open.bind(id)], ["Wards", _go_home, true]])


func _again_from_calm() -> void:
	var was := _calm_point
	_ward.begin(_ward.about, was.get("gentle") == true)
	_ward.restore(was)
	_ward.helped = true
	_play()
	_keep()


# --- Playing --------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _playing:
		return
	# After a long wait, such as a phone call, the game goes on from where it was.
	_saved_up += minf(delta, 0.1) * (2.0 if _fast else 1.0)
	while _saved_up >= Ward.STEP and _playing:
		_saved_up -= Ward.STEP
		_ward.step()


func _pick(square: Vector2i) -> void:
	_panel.picked = square
	_scene.picked = square
	_scene.ghost = _panel.chosen


func _choose(kind: String) -> void:
	_panel.chosen = kind
	# With a lantern in hand, a lit stone is no longer what is meant.
	if _ward.stones.get(_panel.picked) != null:
		_pick(Vector2i(-9, -9))
	_scene.ghost = kind
	if _ward.cost(kind) > _ward.coins:
		_panel.tell("%s costs %d and you have %d." % [_ward.title(kind), _ward.cost(kind), _ward.coins])
	else:
		_panel.tell("%s. %s" % [_ward.title(kind), _ward.facts_of(kind).get("about", "")])


func _build() -> void:
	var refused := _ward.build(_panel.picked, _panel.chosen)
	if refused != "":
		_panel.tell(refused + ".")
	else:
		_keep_build()


func _brighten(which: int) -> void:
	var refused := _ward.brighten(_panel.picked, which)
	if refused != "":
		_panel.tell(refused + ".")
	else:
		_keep_build()


## Between waves a build is kept at once. During one, the ward as it stood
## before the wave is what is kept.
func _keep_build() -> void:
	if not _ward.running:
		_calm_point = _ward.snapshot()
		_keep()


func _send() -> void:
	if _ward.running:
		_panel.tell("Finish this wave first.")
		return
	_calm_point = _ward.snapshot()
	if _ward.send():
		_panel.note_left = 0.0
		_pick(Vector2i(-9, -9))


func _on_asked(what: String) -> void:
	if not _playing:
		return
	if what.begins_with("kind:"):
		_choose(what.trim_prefix("kind:"))
	elif what.begins_with("branch:"):
		_brighten(int(what.trim_prefix("branch:")))
	else:
		match what:
			"send": _send()
			"build": _build()
			"brighten": _brighten(0)
			"sell": _put_out()
			"pause": _pause()
			"speed":
				_fast = not _fast
				_panel.fast = _fast


func _put_out() -> void:
	if _ward.regret(_panel.picked) > 0:
		_ward.take_back(_panel.picked)
	else:
		_ward.put_out(_panel.picked)
	_keep_build()


func _touch_stone(square: Vector2i) -> void:
	if square == _panel.picked and _ward.stones.get(square) == null and _ward.stones.has(square):
		_build()
	else:
		_panel.note_left = 0.0
		_pick(square)


func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		if (event is InputEventKey or event is InputEventJoypadButton) and event.is_action_pressed("ui_cancel") and not event.is_echo():
			if _paused:
				_unpause()
			elif not _ward.over:
				_go_home()
		return
	if event is InputEventScreenTouch:
		_keys = false
		if not _panel.touch(event) and event.pressed and event.index == 0:
			_touch_stone(_scene.stone_at(event.position))
		return
	if event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey:
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var index: int = event.keycode - KEY_1
			if index < _ward.branches(_panel.picked).size():
				_brighten(index)
			elif index < _ward.kinds.size():
				_choose(_ward.kinds[index])
			return
		match event.keycode:
			KEY_SPACE: _send()
			KEY_F: _on_asked("speed")
			KEY_P, KEY_ESCAPE: _pause()
			KEY_X, KEY_DELETE, KEY_BACKSPACE:
				if _ward.stones.get(_panel.picked) != null:
					_put_out()
			KEY_ENTER, KEY_KP_ENTER: _press_stone()
			KEY_LEFT: _step_to(Vector2.LEFT)
			KEY_RIGHT: _step_to(Vector2.RIGHT)
			KEY_UP: _step_to(Vector2.UP)
			KEY_DOWN: _step_to(Vector2.DOWN)
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_A: _press_stone()
			JOY_BUTTON_B: _pick(Vector2i(-9, -9))
			JOY_BUTTON_X: _send()
			JOY_BUTTON_Y:
				if _ward.stones.get(_panel.picked) != null:
					_put_out()
			JOY_BUTTON_START: _pause()
			JOY_BUTTON_BACK: _on_asked("speed")
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				var by := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
				if _ward.branches(_panel.picked).size() > 1:
					_brighten(0 if by < 0 else 1)
				elif not _ward.kinds.is_empty():
					_choose(_ward.kinds[posmod(_ward.kinds.find(_panel.chosen) + by, _ward.kinds.size())])
			JOY_BUTTON_DPAD_LEFT: _step_to(Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT: _step_to(Vector2.RIGHT)
			JOY_BUTTON_DPAD_UP: _step_to(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN: _step_to(Vector2.DOWN)


func _press_stone() -> void:
	if _ward.stones.get(_panel.picked) != null:
		if _ward.branches(_panel.picked).size() > 1:
			_panel.tell("Choose a branch: 1 or 2.")
		else:
			_brighten(0)
	elif _ward.stones.has(_panel.picked):
		_build()
	else:
		_step_to(Vector2.RIGHT)


## The next stone that way on the screen.
func _step_to(way: Vector2) -> void:
	_panel.note_left = 0.0
	var from: Vector2 = _scene.seen(Vector2(_panel.picked) + Vector2(0.5, 0.5)) if _ward.stones.has(_panel.picked) else Vector2.ZERO
	var best := Vector2i(-9, -9)
	var least := INF
	for square in _ward.stones:
		if square == _panel.picked:
			continue
		var gap := _scene.seen(Vector2(square) + Vector2(0.5, 0.5)) - from
		var ahead := gap.dot(way)
		if not _ward.stones.has(_panel.picked):
			ahead = 1.0
		if ahead <= 0.5:
			continue
		var far := gap.length() + absf(gap.dot(way.orthogonal())) * 1.5
		if far < least:
			least = far
			best = square
	if _ward.stones.has(best):
		_pick(best)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _playing and _ward.running:
			_pause()


# --- Which wards there are --------------------------------------------------------

## A ward by its id, ready to be played. {} when there is none.
func _ward_of(id: String) -> Dictionary:
	if id == "quick" or id == "":
		var kinds := []
		var lanterns: Dictionary = Variations.rule("lanterns", {})
		for kind in lanterns:
			if lanterns[kind].get("quick", true):
				kinds.append(kind)
		return {"id": "quick", "name": "Quick ward", "about": "One road and %d waves. A short night's work." % (Variations.rule("waves", []) as Array).size(), "map": Variations.rule("map", []),
			"waves": Variations.rule("waves", []), "lanterns": kinds, "purse": int(Variations.rule("purse.start", 30)), "lives": int(Variations.rule("gate.lives", 10)), "losses": 0}
	if id == "vigil":
		return Variations.rule("vigil", {})
	for journey in _journeys:
		for ward in journey.wards:
			if ward.id == id:
				return ward
	return {}


func _journey_of(id: String) -> int:
	for i in _journeys.size():
		for ward in _journeys[i].wards:
			if ward.id == id:
				return i
	return 0


func _stars(id: String) -> int:
	return int((_kept.won.get(id, {}) as Dictionary).get("stars", 0))


## A ward opens when one of the two before it has been held, so one hard ward
## never shuts the road.
func _is_open(id: String) -> bool:
	for journey in _journeys:
		var wards: Array = journey.wards
		for i in wards.size():
			if wards[i].id == id:
				return i == 0 or _stars(id) > 0 or _stars(wards[i - 1].id) > 0 or (i > 1 and _stars(wards[i - 2].id) > 0)
	return true


func _first_open() -> String:
	if _journeys.is_empty():
		return "quick"
	for ward in _journeys[_which].wards:
		if _stars(ward.id) == 0 and _is_open(ward.id):
			return ward.id
	return _journeys[_which].wards[-1].id


func _next_of(id: String) -> String:
	for journey in _journeys:
		var wards: Array = journey.wards
		for i in wards.size() - 1:
			if wards[i].id == id:
				return wards[i + 1].id
	return ""


# --- Keeping --------------------------------------------------------------------

func _option(name_: String) -> bool:
	return _kept.options.get(name_, false)


func _use_options() -> void:
	_sounds.quiet = _option("quiet")
	_scene.calm = _option("calm")


## Keeps the ward as it stood before the wave now on the road.
func _keep() -> void:
	_kept.now = _calm_point.duplicate(true)
	_save("%s, wave %d" % [_ward.about.get("name", ""), int(_calm_point.get("wave", 0)) + 1])


func _save(label: String) -> void:
	if not _newer:
		Variations.checkpoint(label)


## Takes what makes sense from the save and leaves the rest.
func _load() -> void:
	var was: Variant = Variations.loaded("ward", {})
	if not was is Dictionary or not was.get("version") is int:
		return
	if was.version > VERSION:
		_newer = true
		return
	if was.get("won") is Dictionary:
		for id in was.won:
			var won: Variant = was.won[id]
			if id is String and won is Dictionary and won.get("stars") is int:
				_kept.won[id] = {"stars": clampi(won.stars, 1, 3), "lights": clampi(won.lights, 0, 99) if won.get("lights") is int else 0}
	if was.get("options") is Dictionary:
		for key in ["quiet", "calm", "gentle"]:
			if was.options.get(key) is bool:
				_kept.options[key] = was.options[key]
	if was.get("vigil") is int:
		_kept.vigil = clampi(was.vigil, 0, 100000)
	if was.get("now") is Dictionary and was.now.get("id") is String:
		_kept.now = was.now
