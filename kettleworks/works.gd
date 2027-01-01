extends "look.gd"
## The works: the title, the season of contracts, the classic race, and what
## is kept between them. Each kind of play is a script of its own (service,
## floor, tasting, race); this one shows screens, takes presses and saves.

const Art := preload("art.gd")
const Backdrop := preload("backdrop.gd")
const Chime := preload("chime.gd")
const Service := preload("service.gd")
const Floor := preload("floor.gd")
const Tasting := preload("tasting.gd")
const Race := preload("race.gd")
const PASS := [0.55, 0.7, 0.84] # shares of a faultless shift that earn each star
const SAVE := 1            # goes up when what is kept changes shape

var screen := "title"
var play_on = null         # what is being played: a shift, a floor, a tasting or the race
var teas := {}
var contracts: Array = []
var relaxed := false
var helper := ""
var menu := false
var season := {}
var race_kept := {}
var race_best := {}
var result := {}
var _under := ""           # what asked a question, to go back to
var _question := {}
var _gate := 0.0
var _touch := -1
var _newer := false        # the slot holds a save from a later version
var _offers: Array = []
var _chime: Node
var _back: Control
var _note := ""
var _note_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	read_tints()
	_back = Backdrop.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	add_child(_back)
	_chime = Chime.new()
	add_child(_chime)
	teas = Variations.rule("season.teas", {})
	contracts = (Variations.rule("season.contracts", []) as Array).filter(func(c: Variant) -> bool: return c is Dictionary and c.get("stages") is Array and not c.stages.is_empty())
	relaxed = bool(Variations.rule("season.relaxed", false))
	_fresh_season()
	_read_save()
	Variations.save_part("kettleworks", _keep)
	Variations.saved.connect(func(_label: String) -> void:
		_note = "Saved"
		_note_left = 1.4)
	measure()
	resized.connect(measure)
	_go("newer" if _newer else "title")


# --- what is kept -----------------------------------------------------------

func _fresh_season() -> void:
	season = {"at": "", "stage": 0, "now": [], "coins": 0, "owned": {}, "stars": {}, "cups": 0, "seconds": 0.0}


func _keep() -> Dictionary:
	return {"version": SAVE, "season": season.duplicate(true), "race": race_kept.duplicate(true), "best": race_best.duplicate(), "relaxed": relaxed, "sound": _chime.on}


func save(label: String) -> void:
	if screen == "race" and play_on != null:
		race_kept = play_on.keep() if not play_on.over else {}
	if not _newer and Variations.save_slot() > 0:
		Variations.checkpoint(label)


static func _number(from: Variant, least: float, most: float, otherwise: float) -> float:
	if not (from is float or from is int) or is_nan(float(from)) or is_inf(float(from)):
		return otherwise
	return clampf(float(from), least, most)


## Reads the save and keeps only what makes sense, so a damaged part costs
## that part and never the game.
func _read_save() -> void:
	var kept: Variant = Variations.loaded("kettleworks", {})
	if not kept is Dictionary:
		return
	if _number(kept.get("version", 1), 0, 1e9, 1) > SAVE:
		_newer = true
		return
	relaxed = kept.relaxed if kept.get("relaxed") is bool else relaxed
	_chime.on = kept.sound if kept.get("sound") is bool else true
	var old: Variant = kept.get("season")
	if old is Dictionary:
		season.coins = int(_number(old.get("coins"), 0, 1e6, 0))
		season.cups = int(_number(old.get("cups"), 0, 1e8, 0))
		season.seconds = _number(old.get("seconds"), 0, 1e8, 0)
		if old.get("owned") is Dictionary:
			for kind in _upgrades():
				var most: int = _upgrades()[kind].cost.size()
				var have := int(_number(old.owned.get(kind), 0, most, 0))
				if have > 0:
					season.owned[kind] = have
		if old.get("stars") is Dictionary:
			for contract in contracts:
				var stars := int(_number(old.stars.get(contract.id), 0, 3, 0))
				if stars > 0:
					season.stars[contract.id] = stars
		var at: Variant = old.get("at")
		if at is String and at != "" and _find(at) >= 0 and _open(_find(at)):
			var now: Array = old.get("now") if old.get("now") is Array else []
			var stage := int(_number(old.get("stage"), 0, contracts[_find(at)].stages.size() - 1, 0))
			if now.size() == stage:
				season.at = at
				season.stage = stage
				season.now = now.map(func(s: Variant) -> int: return int(_number(s, 1, 3, 1)))
	var run: Variant = kept.get("race")
	if run is Dictionary and run.get("owned") is Dictionary and not run.is_empty():
		var tidy := {"cups": _number(run.get("cups"), 0, 1e15, 0), "brewed": _number(run.get("brewed"), 0, 1e15, 0), "taps": int(_number(run.get("taps"), 0, 1e9, 0)), "clock": _number(run.get("clock"), 0, 1e7, 0), "owned": {}}
		for machine in Race.names():
			tidy.owned[machine] = int(_number(run.owned.get(machine), 0, 100000, 0))
		if tidy.brewed < float(Variations.rule("goal", 1000000.0)):
			race_kept = tidy
	var best: Variant = kept.get("best")
	if best is Dictionary and _number(best.get("seconds"), 1, 1e7, 0) > 0:
		race_best = {"seconds": _number(best.seconds, 1, 1e7, 1), "taps": int(_number(best.get("taps"), 0, 1e9, 0))}


# --- what the shifts ask ----------------------------------------------------

func _upgrades() -> Dictionary:
	return Variations.rule("season.upgrades", {})


func gentle(what: String, otherwise: float) -> float:
	return float((Variations.rule("season.ease", {}) as Dictionary).get(what, otherwise))


func level(kind: String) -> int:
	return int(season.owned.get(kind, 0))


func has(kind: String) -> bool:
	return level(kind) > 0


func kettles() -> int:
	return 2 + level("kettle")


func cups() -> int:
	return 2 + level("big")


func play(sound: String) -> void:
	_chime.play(sound)


func current() -> Dictionary:
	var i := _find(season.at)
	return contracts[i] if i >= 0 else {}


func _stage() -> Dictionary:
	return current().stages[season.stage]


func _find(id: String) -> int:
	for i in contracts.size():
		if contracts[i].id == id:
			return i
	return -1


## Contracts open one after another; a finished one can be played again.
func _open(index: int) -> bool:
	return index == 0 or season.stars.has(contracts[index - 1].id) or season.stars.has(contracts[index].id)


func _contract_name() -> String:
	return "%s, part %d of %d" % [current().name, season.stage + 1, current().stages.size()]


# --- going from screen to screen --------------------------------------------

func _go(to: String) -> void:
	screen = to
	menu = false
	_focus = ""
	_touch = -1
	_buttons.clear()
	_gate = 0.35
	if to in ["result", "race_done"]:
		_gate = 0.7
	if play_on != null and play_on.has_method("release"):
		play_on.release()
	if not to in ["play", "race"]:
		play_on = null
	queue_redraw()


func _start_contract(index: int) -> void:
	var id: String = contracts[index].id
	if season.at != id:
		if season.at != "" and season.stage > 0:
			_ask("Leave %s part way? Its stars start again next time. Your coins and machines stay." % current().name, "Start %s" % contracts[index].name, func() -> void: _begin_contract(id))
			return
		_begin_contract(id)
		return
	_go("intro" if season.stage == 0 else "brief")
	_offer_helpers()


func _begin_contract(id: String) -> void:
	season.at = id
	season.stage = 0
	season.now = []
	_offer_helpers()
	_go("intro")


func _offer_helpers() -> void:
	_offers = (Variations.rule("season.helpers", {}) as Dictionary).keys()
	_offers.shuffle()
	_offers = _offers.slice(0, 3)
	if relaxed:
		_offers.erase("ada")
	helper = _offers[0] if not _offers.is_empty() else ""


func _start_stage() -> void:
	var stage := _stage()
	_go("play")
	play_on = {"floor": Floor, "taste": Tasting}.get(stage.kind, Service).new()
	if stage.kind != "serve":
		helper = ""
	play_on.begin(self, stage)
	Variations.emit_event("shift.started", {"contract": season.at, "stage": season.stage})


## A stage has ended: how many stars, and whether it counts.
func stage_over(how: Dictionary) -> void:
	var stage := _stage()
	how.stage = stage.name
	how.kind = stage.kind
	match stage.kind:
		"serve":
			var share: float = how.coins / maxf(1.0, how.could)
			how.share = share
			var need := PASS[0] * gentle("targets", 1.0)
			how.stars = 0 if share < need else (1 if share < PASS[1] * gentle("targets", 1.0) else (2 if share < PASS[2] * gentle("targets", 1.0) else 3))
			how.need = int(ceil(need * how.could))
			season.cups += how.served
		"floor":
			how.stars = 3 if how.share > 0.72 and how.advice == 0 else (2 if how.share > 0.45 and how.advice < 4 else 1)
	result = how
	if how.stars > 0:
		season.coins += int(how.coins)
		season.now.append(how.stars)
		season.stage += 1
	Variations.emit_event("shift.finished", {"contract": season.at, "stage": season.stage - (1 if how.stars > 0 else 0), "stars": how.stars, "coins": int(how.coins)})
	if how.stars > 0 and season.stage >= current().stages.size():
		_finish_contract()
	if how.stars > 0:
		save(_slot_label())
	play("win" if how.stars > 0 else "bad")
	_go("result")


func _finish_contract() -> void:
	var sum := 0
	for stars in season.now:
		sum += stars
	var stars := clampi(int(round(float(sum) / season.now.size())), 1, 3)
	result.contract = current().name
	result.outro = current().get("outro", "")
	result.contract_stars = stars
	result.first = not season.stars.has(season.at)
	season.stars[season.at] = maxi(stars, int(season.stars.get(season.at, 0)))
	Variations.emit_event("contract.finished", {"contract": season.at, "stars": stars})
	season.at = ""
	season.stage = 0
	season.now = []


func _slot_label() -> String:
	if season.at != "":
		return "%s, part %d" % [current().name, season.stage + 1]
	return "%d of %d contracts" % [season.stars.size(), contracts.size()]


func _after_result() -> void:
	if result.get("stars", 0) == 0:
		_offer_helpers()
		_go("brief")
	elif result.has("contract"):
		_go("contract_end")
	else:
		_go("shop")


func _after_shop() -> void:
	if season.at == "":
		_go("map")
		return
	_offer_helpers()
	_go("brief")


func _buy(kind: String) -> void:
	var costs: Array = _upgrades()[kind].cost
	if level(kind) >= costs.size() or season.coins < int(costs[level(kind)]):
		play("meh")
		return
	season.coins -= int(costs[level(kind)])
	season.owned[kind] = level(kind) + 1
	play("buy")
	save(_slot_label())


func _start_race(from: Dictionary) -> void:
	_go("race")
	play_on = Race.new()
	play_on.begin(self, from)
	if from.is_empty():
		race_kept = {}


func race_over(seconds: float, taps: int) -> void:
	result = {"seconds": seconds, "taps": taps, "best": race_best.is_empty() or seconds < race_best.seconds, "was": race_best.get("seconds", 0.0)}
	if result.best:
		race_best = {"seconds": seconds, "taps": taps}
	save("Race won in %s" % _time(seconds))
	race_kept = {}
	Variations.emit_event("goal.reached", {"seconds": seconds, "taps": taps})
	play("win")
	_go("race_done")


func _ask(text: String, yes: String, does: Callable) -> void:
	_under = screen
	_question = {"text": text, "yes": yes, "does": does}
	menu = false
	_gate = 0.35
	_focus = ""
	screen = "ask"


func _unask() -> void:
	screen = _under
	_gate = 0.35
	_focus = ""
	menu = play_on != null


static func _time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _leave() -> void:
	if screen == "race" and play_on != null:
		save("Race: %s cups" % Race.short(play_on.brewed))
		_go("title")
	else:
		_go("map" if screen != "map" else "title")


# --- presses ----------------------------------------------------------------

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if screen in ["play", "race"] and play_on != null and not menu:
			_open_menu()


func _open_menu() -> void:
	if play_on != null and play_on.has_method("release"):
		play_on.release()
	_touch = -1
	menu = true
	_gate = 0.2
	_focus = ""


func _close_menu() -> void:
	menu = false
	_gate = 0.2
	_focus = ""


func _press(b: Dictionary) -> void:
	if b.is_empty():
		return
	if _gate > 0.0:
		# Somebody still tapping when a screen changes hasn't chosen anything.
		_gate = maxf(_gate, 0.35)
		return
	if not b.on:
		play("meh")
		return
	b.does.call()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_keys = false
			var b := button_at((event.position - origin) / unit)
			if b.is_empty() and _gate > 0.0:
				_gate = maxf(_gate, 0.35)
			if not b.is_empty() and _touch < 0 and b.id in ["kettle", "stoke"]:
				_touch = event.index
			_press(b)
		elif event.index == _touch:
			_let_go()
		return
	if event.is_echo():
		return
	var ways := {"ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT, "ui_up": Vector2.UP, "ui_down": Vector2.DOWN}
	for way in ways:
		if event.is_action_pressed(way):
			move_focus(ways[way])
			return
	if event.is_action_pressed("ui_cancel"):
		_back_out()
		return
	if event is InputEventKey:
		if event.pressed:
			for b in _buttons:
				if b.key != 0 and event.keycode == b.key and not (_keys and has_button(_focus) and event.keycode == KEY_SPACE and _focus != b.id):
					_press(b)
					return
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_let_go()
	if event.is_action_pressed("ui_accept"):
		if not _keys or _focus == "" or not has_button(_focus):
			_keys = true
			if not _buttons.is_empty():
				_focus = _first()
			if _gate > 0.0:
				_gate = maxf(_gate, 0.35)
			return
		for b in _buttons:
			if b.id == _focus:
				_press(b)
				return
	elif event.is_action_released("ui_accept"):
		_let_go()


func _let_go() -> void:
	_touch = -1
	if play_on != null and play_on.has_method("release"):
		play_on.release()


func _back_out() -> void:
	if screen == "ask":
		_unask()
	elif menu:
		_close_menu()
	elif screen in ["play", "race"]:
		_open_menu()
	elif screen in ["map", "intro", "brief", "shop"]:
		_leave()


func _process(delta: float) -> void:
	clock += delta
	_gate = maxf(0.0, _gate - delta)
	_note_left -= delta
	if screen in ["play", "race"] and not menu and play_on != null:
		if screen == "play":
			season.seconds += delta
		play_on.tick(delta)
	_lay_out()
	var place := "works"
	if screen in ["play", "brief", "intro", "result", "shop"] and season.at != "":
		place = current().get("place", "works")
	_back.show_place(place, tint, 0.34 if upright else 0.5)
	queue_redraw()


# --- screens ----------------------------------------------------------------

func _lay_out() -> void:
	_buttons.clear()
	if screen == "ask":
		var card := _card_rect(230)
		button("yes", Rect2(card.position + Vector2(14, 116), Vector2(card.size.x - 28, 46)), _question.yes, _question.does, {"main": true})
		button("no", Rect2(card.position + Vector2(14, 170), Vector2(card.size.x - 28, 46)), "Go back", _unask)
		return
	if menu:
		_lay_out_menu()
		return
	if screen in ["play", "race"]:
		if play_on != null:
			play_on.layout()
		button("menu", Rect2(page.x - 52, 4, 46, 44), "", _open_menu, {"draws": false})
		return
	match screen:
		"title": _lay_out_title()
		"map": _lay_out_map()
		"brief": _lay_out_brief()
		"shop": _lay_out_shop()
		"intro":
			button("go", _low_button(), "To work", _go.bind("brief"), {"main": true})
		"result":
			button("go", _low_button(), "Try again" if result.stars == 0 else "Go on", _after_result, {"main": true})
			if result.stars == 0 and not relaxed:
				var low := _low_button()
				button("calm", Rect2(low.position - Vector2(0, 56), low.size), "Try again, with no clocks", func() -> void:
					relaxed = true
					_after_result())
		"contract_end":
			button("go", _low_button(), "Go on", func() -> void: _go("season_end" if result.first and season.stars.size() == contracts.size() else "shop"), {"main": true})
		"season_end":
			button("go", _low_button(), "Back to the contracts", _go.bind("map"), {"main": true})
		"race_done":
			var low := _low_button()
			button("again", Rect2(low.position - Vector2(0, 56), low.size), "Race again", _start_race.bind({}), {"main": true})
			button("go", low, "Back to the works", _go.bind("title"))
		"newer":
			var low := _low_button()
			button("play", Rect2(low.position - Vector2(0, 56), low.size), "Play without saving", _go.bind("title"), {"main": true})
			button("again", low, "Start again in this slot", func() -> void: _ask("This replaces the newer save in this slot. It can't be undone.", "Replace it", func() -> void:
				_newer = false
				save("A new season")
				_go("title")))


func _card_rect(tall: float) -> Rect2:
	var wide := minf(page.x - 24, 430)
	tall = minf(tall, page.y - 16)
	return Rect2((page.x - wide) * 0.5, (page.y - tall) * 0.5, wide, tall)


## The big card most screens put their words on, and the button at its foot.
func _sheet() -> Rect2:
	if upright and screen in ["result", "race_done", "contract_end"]:
		return Rect2(12, maxf(60, page.y * 0.5 - 230), page.x - 24, 460)
	if upright:
		return Rect2(12, 60, page.x - 24, minf(page.y - 76, 700))
	return Rect2(page.x * 0.5 - minf(page.x * 0.5 - 12, 330), 12, minf(page.x - 24, 660), page.y - 24)


func _low_button() -> Rect2:
	var sheet := _sheet()
	return Rect2(sheet.position.x + 16, sheet.end.y - 62, sheet.size.x - 32, 48)


func _lay_out_menu() -> void:
	var on_race := screen == "race"
	var card := _card_rect(356)
	var row := Vector2(card.size.x - 28, 46)
	var y := card.position.y + 58
	var x := card.position.x + 14
	button("resume", Rect2(Vector2(x, y), row), "Carry on", _close_menu, {"main": true})
	if on_race:
		button("restart", Rect2(Vector2(x, y + 54), row), "Start the race again", func() -> void: _ask("Start the race from nothing? This one is lost.", "Start again", _start_race.bind({})))
	else:
		button("restart", Rect2(Vector2(x, y + 54), row), "Start this shift again", func() -> void:
			_offer_helpers()
			_go("brief"))
		button("calm", Rect2(Vector2(x, y + 108), row), "No clocks: on" if relaxed else "No clocks: off", func() -> void: relaxed = not relaxed, {"picked": relaxed, "small": "Guests and trains wait, and the needle stops for you"})
	button("sound", Rect2(Vector2(x, y + 162), row), "Sound: on" if _chime.on else "Sound: off", func() -> void: _chime.on = not _chime.on)
	button("leave", Rect2(Vector2(x, y + 216), row), "Leave the race" if on_race else "Leave the shift", _leave, {"small": "It is kept for next time" if on_race and Variations.save_slot() > 0 and not _newer else ("It is kept until you close the game" if on_race else "You start this shift again when you come back")})


func _lay_out_title() -> void:
	var wide := minf(page.x - 32, 400)
	var x := (page.x - wide) * 0.5 if upright else page.x - wide - 16
	var y := page.y - 292 if upright else page.y * 0.5 - 118
	var started: bool = season.at != "" or not season.stars.is_empty()
	if not contracts.is_empty():
		button("season", Rect2(x, y, wide, 66), "Carry on the season" if started else "Start the season", _go.bind("map"), {"main": true, "small": _slot_label() if started else "%d contracts, from %s to %s" % [contracts.size(), contracts[0].name, contracts[-1].name]})
	var goal_text := "%s cups, against the clock" % Race.exact(float(Variations.rule("goal", 1000000.0)))
	if race_kept.is_empty():
		button("race", Rect2(x, y + 74, wide, 60), "The classic race", _start_race.bind({}), {"small": goal_text if race_best.is_empty() else "Best time %s" % _time(race_best.seconds)})
	else:
		button("race", Rect2(x, y + 74, wide, 60), "Carry on the race", func() -> void: _start_race(race_kept), {"small": "%s cups in %s" % [Race.short(race_kept.brewed), _time(race_kept.clock)]})
	button("calm", Rect2(x, y + 142, wide, 52), "No clocks: on" if relaxed else "No clocks: off", func() -> void: relaxed = not relaxed, {"picked": relaxed, "small": "For the season: guests and trains wait for you"})
	button("sound", Rect2(x, y + 202, wide, 44), "Sound: on" if _chime.on else "Sound: off", func() -> void: _chime.on = not _chime.on)


func _lay_out_map() -> void:
	button("home", Rect2(8, 6, 84, 42), "Back", _go.bind("title"))
	button("tinker", Rect2(page.x - 148, 6, 140, 42), "The tinker's", _go.bind("shop"))
	var across := 1 if upright else (3 if contracts.size() <= 6 else 4)
	var down := maxi(1, int(ceil(float(contracts.size()) / across)))
	var space := Rect2(8, 56, page.x - 16, page.y - 64)
	var cell := Vector2(space.size.x / across, minf(space.size.y / down, 150))
	for i in contracts.size():
		button("contract%d" % i, Rect2(space.position + Vector2(i % across, i / across) * cell, cell).grow(-4), "", _start_contract.bind(i), {"draws": false, "on": _open(i), "main": _open(i) and not season.stars.has(contracts[i].id), "key": KEY_1 + i if i < 9 else 0})


func _lay_out_brief() -> void:
	var sheet := _sheet()
	button("go", _low_button(), "Open up" if _stage().kind == "serve" else "Begin", _start_stage, {"main": true})
	if _stage().kind != "serve":
		return
	var across := 1 if upright else maxi(1, _offers.size())
	var space := Rect2(sheet.position.x + 16, sheet.position.y + sheet.size.y * 0.5, sheet.size.x - 32, 58.0 * _offers.size()) if upright else Rect2(sheet.position.x + 16, sheet.end.y - 152, sheet.size.x - 32, 80)
	var tall := space.size.y / _offers.size() if upright else space.size.y
	for i in _offers.size():
		var id: String = _offers[i]
		var facts: Dictionary = Variations.rule("season.helpers")[id]
		button("helper%d" % i, Rect2(space.position + Vector2((i % across) * space.size.x / across, (i / across) * tall), Vector2(space.size.x / across, tall)).grow(-3), facts.name, func() -> void:
			helper = id
			play("tap"), {"small": facts.about, "picked": helper == id, "key": KEY_1 + i})


func _lay_out_shop() -> void:
	var kinds: Array = _upgrades().keys()
	var across := 2 if upright else 4
	var down := maxi(1, int(ceil(float(kinds.size()) / across)))
	var space := Rect2(8, 60, page.x - 16, page.y - 60 - 66)
	var cell := Vector2(space.size.x / across, minf(space.size.y / down, 150))
	for i in kinds.size():
		var kind: String = kinds[i]
		var costs: Array = _upgrades()[kind].cost
		var can: bool = level(kind) < costs.size() and season.coins >= int(costs[mini(level(kind), costs.size() - 1)])
		button("buy" + kind, Rect2(space.position + Vector2(i % across, i / across) * cell, cell).grow(-3), "", _buy.bind(kind), {"draws": false, "on": can, "key": KEY_1 + i if i < 9 else 0})
	button("go", Rect2(12, page.y - 58, page.x - 24, 50), "Go on", _after_shop, {"main": true})


# --- drawing ----------------------------------------------------------------

func _draw() -> void:
	plain()
	if screen in ["play", "race"] or (screen == "ask" and play_on != null):
		_draw_top()
		play_on.draw()
	match screen:
		"title": _draw_title()
		"map": _draw_map()
		"intro": _draw_intro()
		"brief": _draw_brief()
		"shop": _draw_shop()
		"result": _draw_result()
		"contract_end": _draw_contract_end()
		"season_end": _draw_season_end()
		"race_done": _draw_race_done()
		"newer":
			box(_sheet(), Color(tint.panel, 0.95), tint.brass, 2)
			words(Rect2(_sheet().position + Vector2(20, 30), Vector2(_sheet().size.x - 40, _sheet().size.y - 180)), "This slot was saved by a newer version of the game. It is safe, and nothing here will write over it unless you say so.", 20, tint.ink, 0.5)
	if menu or screen == "ask":
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.08, 0.72))
		plain()
		if menu:
			var card := _card_rect(356)
			box(card, tint.panel, tint.brass, 2, 14)
			words(Rect2(card.position + Vector2(14, 10), Vector2(card.size.x - 28, 40)), "Paused", 22, tint.ink, 0.5)
		else:
			var card := _card_rect(230)
			box(card, tint.panel, tint.brass, 2, 14)
			words(Rect2(card.position + Vector2(16, 10), Vector2(card.size.x - 32, 100)), _question.text, 17, tint.ink, 0.5)
	draw_buttons(_gate <= 0.0 or not screen in ["result", "race_done"])
	if _note_left > 0.0 and not screen in ["play", "race"]:
		words(Rect2(page.x * 0.5 - 40, 30 if screen != "map" else 14, 80, 20), _note, 13, Color(tint.ink, minf(1.0, _note_left * 2)), 0.5)


func _draw_top() -> void:
	var bar := Rect2(6, 4, page.x - 64, 44)
	box(bar, Color(tint.panel, 0.94), Color(tint.ink, 0.2))
	var menu_box := Rect2(page.x - 52, 4, 46, 44)
	box(menu_box, tint.card, Color(tint.ink, 0.35))
	for i in 3:
		draw_rect(Rect2(menu_box.position + Vector2(12, 13 + i * 8), Vector2(22, 3)), tint.ink)
	if focused("menu"):
		box(menu_box.grow(2), Color.TRANSPARENT, tint.ink, 3)
	var inside := bar.grow_individual(-10, -3, -10, -3)
	if play_on is Race:
		words(inside, "The classic race", 17, tint.ink)
		if not race_best.is_empty():
			words(inside, "Best %s" % _time(race_best.seconds), 14, tint.ink, 1.0)
		return
	if not play_on is Service:
		words(inside, "%s: %s" % [current().name, _stage().name], 17, tint.ink)
		if upright:
			box(Rect2(8, 52, page.x - 16, 41), Color(tint.panel, 0.9), Color.TRANSPARENT, 1, 8)
			words(Rect2(14, 53, page.x - 28, 39), _stage().say if not (play_on is Floor and play_on.running) else "Keep the needle in the green.", 14, tint.ink, 0.5)
		return
	var made: float = play_on.coins
	var could: float = maxf(1.0, play_on.could)
	words(Rect2(inside.position, Vector2(inside.size.x * 0.4, inside.size.y)), _stage().name, 15, tint.ink)
	var line := Rect2(inside.position.x + inside.size.x * 0.42, inside.position.y + 24, inside.size.x * 0.4, 9)
	meter(line, made / could, tint.steam)
	var ease_by := gentle("targets", 1.0)
	for i in 3:
		var share: float = PASS[i] * ease_by
		var spot := Vector2(line.position.x + line.size.x * share, line.position.y - 9)
		Art.star(self, spot, 8, tint.steam if made / could >= share else Color(tint.ink, 0.35))
		draw_line(spot + Vector2(0, 8), spot + Vector2(0, 18), Color(tint.ink, 0.6), 1.2)
	Art.coin(self, Vector2(inside.end.x - 42, inside.get_center().y), 8)
	words(Rect2(inside.end.x - 31, inside.position.y, 31, inside.size.y), str(int(made)), 16, tint.ink)
	if upright:
		var left: int = play_on._coming.size() + play_on._guests.size()
		box(Rect2(8, 52, page.x - 16, 22), Color(tint.panel, 0.85), Color.TRANSPARENT, 1, 8)
		words(Rect2(14, 52, page.x * 0.5, 22), "%d %s to come" % [left, "trains" if _stage().mode == "rail" else "guests"], 13, tint.ink)
		if helper != "":
			words(Rect2(page.x * 0.5, 52, page.x * 0.5 - 14, 22), "%s is helping" % Variations.rule("season.helpers")[helper].name, 13, tint.ink, 1.0)


func _draw_title() -> void:
	var space := Rect2(12, 36, page.x - 24, page.y - 292 - 44) if upright else Rect2(16, 16, page.x - 460, page.y - 32)
	var big := minf(space.size.x / 3.4, space.size.y / 3.4)
	var at := space.get_center() + Vector2(-big * 0.15, big * 0.5)
	draw_circle(at, big * 1.55, Color(tint.steam, 0.13))
	Art.flame(self, at + Vector2(0, big * 1.05), big * 1.5)
	Art.kettle(self, at, big, tint.kettle, Color(str(teas.get("black", {"colour": "b5613c"}).colour)), 0.75)
	Art.steam(self, at + Vector2(1.32, -0.6) * big, big * 0.6, 1.4)
	var name_box := Rect2(space.position, Vector2(space.size.x, space.size.y * 0.24))
	box(name_box, Color(tint.panel, 0.9), tint.brass, 2, 12)
	words(name_box.grow(-6), str(Variations.credits()[-1].get("name", "Kettleworks")) if not Variations.credits().is_empty() else "Kettleworks", 38, tint.ink, 0.5)


func _stars(spot: Vector2, count: int, big: float) -> void:
	for i in 3:
		var at := spot + Vector2((i - 1) * big * 2.4, 0)
		Art.star(self, at, big, tint.steam if i < count else Color(tint.ink, 0.22))


func _draw_map() -> void:
	box(Rect2(98, 6, page.x - 252, 42), Color(tint.panel, 0.92))
	Art.coin(self, Vector2(114, 27), 8)
	words(Rect2(126, 6, page.x - 284, 42), str(season.coins), 17, tint.ink)
	for b in _buttons:
		if not str(b.id).begins_with("contract"):
			continue
		var i := int(str(b.id).trim_prefix("contract"))
		var contract: Dictionary = contracts[i]
		var stars := int(season.stars.get(contract.id, 0))
		box(b.rect, Color(tint.panel, 0.95) if b.on else Color(tint.panel, 0.8), tint.brass if b.main else Color(tint.ink, 0.3), 3.0 if b.main else 1.2)
		if focused(b.id):
			box(b.rect.grow(2), Color.TRANSPARENT, tint.ink, 3)
		var ink: Color = tint.ink if b.on else Color(tint.ink, 0.6)
		var dot := Vector2(b.rect.position.x + 24, b.rect.get_center().y)
		draw_circle(dot, 15, tint.brass if b.on else Color(tint.ink, 0.2))
		words(Rect2(dot - Vector2(13, 13), Vector2(26, 26)), str(i + 1), 18, readable(tint.brass) if b.on else ink, 0.5)
		var room := Rect2(b.rect.position + Vector2(48, 6), b.rect.size - Vector2(54, 12))
		var part := room.size.y / 3.0
		words(Rect2(room.position, Vector2(room.size.x, part)), contract.name, 19, ink)
		words(Rect2(room.position + Vector2(0, part), Vector2(room.size.x, part)), contract.get("about", ""), 14, ink)
		var row := room.position + Vector2(0, part * 2)
		if not b.on:
			words(Rect2(row, Vector2(room.size.x, part)), "Opens after %s" % contracts[i - 1].name, 13, ink)
		elif season.at == contract.id:
			words(Rect2(row, Vector2(room.size.x, part)), "Part %d of %d is next" % [season.stage + 1, contract.stages.size()], 14, tint.good)
		elif stars > 0:
			_stars(row + Vector2(28, part * 0.5), stars, 8)
		else:
			words(Rect2(row, Vector2(room.size.x, part)), "Ready for you", 14, tint.good)


func _draw_intro() -> void:
	var sheet := _sheet()
	box(sheet, Color(tint.panel, 0.95), tint.brass, 2, 14)
	words(Rect2(sheet.position + Vector2(16, 14), Vector2(sheet.size.x - 32, 40)), current().name, 28, tint.ink, 0.5)
	var nan_at := sheet.position + Vector2(sheet.size.x * 0.5, sheet.size.y * 0.27) if upright else sheet.position + Vector2(84, sheet.size.y * 0.5)
	Art.guest(self, nan_at, 46 if upright else 42, 36, 1.0)
	var room := Rect2(sheet.position + Vector2(22, sheet.size.y * 0.4), Vector2(sheet.size.x - 44, sheet.size.y * 0.42)) if upright else Rect2(sheet.position + Vector2(170, 64), Vector2(sheet.size.x - 190, sheet.size.y - 140))
	words(room, current().get("intro", ""), 20, tint.ink, 0.0)


func _draw_brief() -> void:
	var sheet := _sheet()
	var stage := _stage()
	box(sheet, Color(tint.panel, 0.95), tint.brass, 2, 14)
	words(Rect2(sheet.position + Vector2(16, 10), Vector2(sheet.size.x - 32, 20)), _contract_name(), 14, tint.ink, 0.5)
	words(Rect2(sheet.position + Vector2(16, 30), Vector2(sheet.size.x - 32, 36)), stage.name, 26, tint.ink, 0.5)
	var serving: bool = stage.kind == "serve"
	var low := (sheet.size.y * 0.5 - 26 if upright else sheet.size.y - 178) if serving else sheet.size.y - 76
	var text_high := low - 70 - (56.0 if serving else 0.0)
	words(Rect2(sheet.position + Vector2(20, 68), Vector2(sheet.size.x - 40, text_high)), stage.say, 19, tint.ink, 0.5)
	if serving:
		var menu_teas: Array = stage.teas
		for i in menu_teas.size():
			var facts: Dictionary = teas[menu_teas[i]]
			var wide := (sheet.size.x - 32) / menu_teas.size()
			var at := sheet.position + Vector2(16 + (i + 0.5) * wide, low - 40)
			Art.leaf(self, menu_teas[i], at, 13, Color(str(facts.colour)))
			words(Rect2(at + Vector2(-wide * 0.5, 15), Vector2(wide, 17)), facts.name, 13, tint.ink, 0.5)
		if not _offers.is_empty():
			words(Rect2(sheet.position + Vector2(16, low), Vector2(sheet.size.x - 32, 22)), "Who helps today?", 15, tint.ink, 0.5)
	elif stage.kind == "floor":
		var mid := sheet.position + Vector2(sheet.size.x * 0.5, sheet.size.y * (0.72 if upright else 0.66))
		var text := "The ship wants "
		var wants := []
		for tea in stage.want:
			wants.append("%d crates of %s" % [int(stage.want[tea]), str(teas[tea].name).to_lower()])
		words(Rect2(sheet.position.x + 20, mid.y, sheet.size.x - 40, 40), text + " and ".join(wants) + " a minute. Take your time: nothing runs until you start it.", 15, tint.ink, 0.5)


func _draw_shop() -> void:
	box(Rect2(8, 6, page.x - 16, 48), Color(tint.panel, 0.95), tint.brass, 2)
	words(Rect2(20, 6, page.x * 0.6, 48), "The tinker's: machines for the season", 17, tint.ink)
	Art.coin(self, Vector2(page.x - 78, 30), 9)
	words(Rect2(page.x - 64, 6, 52, 48), str(season.coins), 20, tint.ink)
	for b in _buttons:
		if not str(b.id).begins_with("buy"):
			continue
		var kind := str(b.id).trim_prefix("buy")
		var facts: Dictionary = _upgrades()[kind]
		var done: bool = level(kind) >= facts.cost.size()
		box(b.rect, tint.card if b.on else Color(tint.panel, 0.95), tint.good if b.on else Color(tint.ink, 0.3), 2.0 if b.on else 1.2)
		if focused(b.id):
			box(b.rect.grow(2), Color.TRANSPARENT, tint.ink, 3)
		var room: Rect2 = b.rect.grow(-7)
		words(Rect2(room.position, Vector2(room.size.x, room.size.y * 0.27)), facts.name, 16.5, tint.ink)
		words(Rect2(room.position + Vector2(0, room.size.y * 0.27), Vector2(room.size.x, room.size.y * 0.45)), facts.about, 13.5, tint.ink)
		var foot := Rect2(room.position + Vector2(0, room.size.y * 0.74), Vector2(room.size.x, room.size.y * 0.26))
		if done:
			words(foot, "Yours", 15, tint.good)
		else:
			Art.coin(self, foot.position + Vector2(8, foot.size.y * 0.5), 7)
			words(foot.grow_individual(-20, 0, 0, 0), "%d%s" % [int(facts.cost[level(kind)]), "" if b.on else ", %d short" % (int(facts.cost[level(kind)]) - season.coins)], 15, tint.ink)
			if level(kind) > 0:
				words(foot, "Have %d" % level(kind), 13, tint.good, 1.0)


func _draw_result() -> void:
	var sheet := _sheet()
	box(sheet, Color(tint.panel, 0.95), tint.good if result.stars > 0 else tint.bad, 2.5, 14)
	words(Rect2(sheet.position + Vector2(16, 12), Vector2(sheet.size.x - 32, 40)), result.stage if result.stars > 0 else "Not quite enough", 26, tint.ink, 0.5)
	_stars(sheet.position + Vector2(sheet.size.x * 0.5, 84), result.stars, 24)
	var lines := []
	match result.kind:
		"serve":
			lines = ["%d of %d cups served" % [result.served, result.asked], "%d of them perfect" % result.perfect, "Nobody left without tea" if result.lost == 0 else "%d left without %s" % [result.lost, "their tea" if result.lost > 1 else "tea"]]
			if result.stars > 0:
				lines.append("%d coins earned" % result.coins)
			else:
				lines.append("You took %d coins and needed %d. Nothing is lost: try the shift again." % [result.coins, result.need])
		"floor":
			lines = ["Your line makes %d crates a minute" % result.made, "In the green %d%% of the time" % int(result.share * 100), "%d coins earned" % result.coins]
			if result.advice > 0:
				lines.append("With a little help from Nan")
		"taste":
			lines = ["Found in %d %s" % [result.tries, "try" if result.tries == 1 else "tries"] if result.won else "The judges showed you in the end", "%d coins earned" % result.coins]
	var room := Rect2(sheet.position + Vector2(20, 122), Vector2(sheet.size.x - 40, sheet.size.y - 122 - (130 if has_button("calm") else 74)))
	var tall := minf(room.size.y / lines.size(), 46)
	for i in lines.size():
		words(Rect2(room.position + Vector2(0, i * tall), Vector2(room.size.x, tall)), lines[i], 18, tint.ink, 0.5)


func _draw_contract_end() -> void:
	var sheet := _sheet()
	box(sheet, Color(tint.panel, 0.95), tint.brass, 2.5, 14)
	words(Rect2(sheet.position + Vector2(16, 14), Vector2(sheet.size.x - 32, 40)), "%s is done" % result.contract, 26, tint.ink, 0.5)
	_stars(sheet.position + Vector2(sheet.size.x * 0.5, 92), result.contract_stars, 28)
	words(Rect2(sheet.position + Vector2(24, 132), Vector2(sheet.size.x - 48, sheet.size.y - 210)), result.outro, 20, tint.ink, 0.5)


func _draw_season_end() -> void:
	var sheet := _sheet()
	box(sheet, Color(tint.panel, 0.95), tint.brass, 3, 14)
	words(Rect2(sheet.position + Vector2(16, 14), Vector2(sheet.size.x - 32, 44)), "The season is yours", 28, tint.ink, 0.5)
	var sum := 0
	for stars in season.stars.values():
		sum += stars
	var side := upright
	var at := sheet.position + (Vector2(sheet.size.x * 0.5, sheet.size.y * 0.27) if side else Vector2(120, sheet.size.y * 0.5))
	Art.kettle(self, at, 52, tint.kettle, Color("b5613c"), 0.8)
	Art.steam(self, at + Vector2(68, -32), 34, 1.4)
	var room := Rect2(sheet.position + Vector2(22, sheet.size.y * 0.42), Vector2(sheet.size.x - 44, sheet.size.y * 0.42)) if side else Rect2(sheet.position + Vector2(230, 66), Vector2(sheet.size.x - 250, sheet.size.y - 140))
	words(room, "%d cups poured, %d of %d stars, %s at the stove.\n\nNan hangs the key on its hook by the door. \"Yours now,\" she says. \"Put the kettle on.\"\n\nEvery contract is still open if you'd like all its stars." % [season.cups, sum, contracts.size() * 3, "%d minutes" % maxi(2, int(season.seconds / 60.0))], 18, tint.ink, 0.5)


func _draw_race_done() -> void:
	var sheet := _sheet()
	box(sheet, Color(tint.panel, 0.95), tint.good, 2.5, 14)
	words(Rect2(sheet.position + Vector2(16, 14), Vector2(sheet.size.x - 32, 40)), "%s cups!" % Race.exact(float(Variations.rule("goal", 1000000.0))), 28, tint.ink, 0.5)
	words(Rect2(sheet.position + Vector2(16, 60), Vector2(sheet.size.x - 32, 70)), _time(result.seconds), 52, tint.steam, 0.5)
	var text := "%d taps\n%s" % [result.taps, "Your best time yet" if result.best else "Your best is %s" % _time(race_best.seconds)]
	words(Rect2(sheet.position + Vector2(16, 134), Vector2(sheet.size.x - 32, sheet.size.y - 134 - 126)), text, 19, tint.ink, 0.5)
