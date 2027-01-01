extends Node
## Boxborough: a 3D root that is a town simulation, seen from a fixed tilted
## camera with no perspective. A building is an item (how it looks) plus a
## rule `build.<id>` (what it costs and gives), so a child adds a new kind of
## building by registering one of each. The board's size is sealed.
##
## town.gd is the sums, board.gd the view, hud.gd the buttons, chapters.gd the
## tasks. This joins them: what a tap means, the clock, and the save.

const Buildings := preload("buildings.gd")
const Town := preload("town.gd")
const Board := preload("board.gd")
const Hud := preload("hud.gd")
const Chapters := preload("chapters.gd")

const SAVE_VERSION := 1
const NOWHERE := Vector2i(-1, -1)

var town := Town.new()
var board: Board
var hud: Hud
var _tool := "home"
var _tick := 0.0
var _finger := -1                    # the finger that will build, if it stays put
var _fingers := {}                   # every finger down: index -> where
var _slid := false                   # that finger is moving the board instead
var _began_at := Vector2.ZERO
var _pointed := NOWHERE

# How far the player has come. `_place` is the chapter being played, or "free".
var _place := ""
var _step := 0
var _granted: Array = []             # requests met in this town
var _stars := {}                     # chapter id -> {done, wishes, gold}
var _towns := {}                     # place -> a kept town, for places left
var _reached := 0                    # the furthest chapter opened
var _can_save := true
var _asked := ""                     # a card's button that needs a second tap
var _since_save := 0.0


func _ready() -> void:
	Variations.set_rule("board.tiles", 10)
	Variations.set_rule("town.coins", 60.0)
	Variations.set_rule("town.wage", 0.2)
	Variations.set_rule("town.tax", 0.05)
	Variations.set_rule("town.food_price", 0.15)
	Variations.set_rule("town.care", 0.15)
	Variations.set_rule("town.care_after", 14)
	Variations.set_rule("town.rise", 0.3)
	Variations.set_rule("town.rise_after", 4)
	Variations.set_rule("town.refund", 0.5)
	Variations.set_rule("town.felling", 4)
	Variations.set_rule("town.help", 60.0)
	Variations.set_rule("chapters", Chapters.all())
	var calm := {"joy": 0.5}
	Variations.set_rule("build.home", {"label": "Home", "cost": 10, "homes": 4, "beside": {"park": calm, "trees": calm, "fountain": calm, "lantern": calm, "workshop": {"joy": -1.0}},
		"grows": {"to": "rowhouse", "cost": 16, "beside": ["park", "fountain"], "chapter": 3}})
	Variations.set_rule("build.farm", {"label": "Farm", "cost": 12, "food": 6, "beside": {"farm": {"food": 1}, "storehouse": {"food": 2}, "workshop": {"food": -2}},
		"grows": {"to": "glasshouse", "cost": 22, "beside": ["storehouse"], "chapter": 3}})
	Variations.set_rule("build.shop", {"label": "Shop", "cost": 20, "jobs": 4, "beside": {"home": {"coins": 0.25}, "rowhouse": {"coins": 0.5}, "market": {"coins": 0.5}},
		"grows": {"to": "emporium", "cost": 30, "beside": ["market"], "chapter": 4}})
	Variations.set_rule("build.park", {"label": "Park", "cost": 8, "joy": 1})
	Variations.set_rule("build.storehouse", {"label": "Storehouse", "cost": 16, "jobs": 1, "chapter": 2})
	Variations.set_rule("build.workshop", {"label": "Workshop", "cost": 26, "jobs": 10, "chapter": 2})
	Variations.set_rule("build.market", {"label": "Market", "cost": 24, "jobs": 3, "sells": 8, "beside": {"storehouse": {"sells": 8}}, "chapter": 2})
	Variations.set_rule("build.fountain", {"label": "Fountain", "cost": 24, "joy": 2, "chapter": 3})
	Variations.set_rule("build.bandstand", {"label": "Bandstand", "cost": 28, "joy": 2, "jobs": 2, "beside": {"park": {"joy": 1}}, "chapter": 4})
	Variations.set_rule("build.fishery", {"label": "Fishery", "cost": 20, "food": 8, "jobs": 2, "needs": "water", "beside": {"market": {"coins": 1.0}}, "chapter": 5})
	Variations.set_rule("build.lantern", {"label": "Lantern", "cost": 14, "joy": 1, "chapter": 6})
	# These three are only ever grown, so they have no button.
	Variations.set_rule("build.rowhouse", {"label": "Row house", "cost": 26, "homes": 8, "grown": true, "beside": {"park": calm, "trees": calm, "fountain": calm, "lantern": {"joy": 1.0}, "water": calm, "workshop": {"joy": -2.0}}})
	Variations.set_rule("build.glasshouse", {"label": "Glasshouse", "cost": 34, "food": 12, "grown": true, "beside": {"storehouse": {"food": 2}}})
	Variations.set_rule("build.emporium", {"label": "Emporium", "cost": 50, "jobs": 9, "grown": true, "beside": {"home": {"coins": 0.5}, "rowhouse": {"coins": 1.0}, "market": {"coins": 1.0}}})
	Variations.set_rule("town.seed", [["home", 3, 3], ["home", 4, 3], ["home", 3, 4], ["farm", 6, 3], ["farm", 6, 4], ["shop", 4, 6], ["park", 5, 5]])
	for item in ["home", "farm", "shop", "park", "storehouse", "workshop", "market", "fountain", "bandstand", "fishery", "lantern", "rowhouse", "glasshouse", "emporium"]:
		Variations.register_item(item, Callable(Buildings, item))
	Variations.save_part("boxborough", _keep)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_begin())


func _begin() -> void:
	board = Board.new()
	add_child(board)
	hud = Hud.new()
	add_child(hud)
	hud.picked.connect(_pick)
	hud.undo_pressed.connect(_undo)
	hud.menu_pressed.connect(_menu)
	hud.wishes_pressed.connect(_wishes)
	hud.closer_pressed.connect(_closer)
	hud.chosen.connect(_chose)
	get_viewport().size_changed.connect(_fit)
	var first: String = str(_chapters()[0].get("id", "")) if not _chapters().is_empty() else "free"
	_bring_back(first)
	Variations.emit_event("world.ready", {"world": board})


# --- Places: the chapters, and the free town --------------------------------

func _chapters() -> Array:
	return Variations.rule("chapters", [])


func _index(place: String) -> int:
	for i in _chapters().size():
		if str(_chapters()[i].get("id", "")) == place:
			return i
	return -1


func _chapter(place := _place) -> Dictionary:
	var i := _index(place)
	var found: Dictionary = _chapters()[i].duplicate() if i >= 0 else {"id": "free", "name": "Free town", "about": "No tasks. Build what you like."}
	# What a child changes in the town rules shows wherever a chapter says nothing.
	if not found.has("seed"):
		found.seed = Variations.rule("town.seed", [])
	if not found.has("coins"):
		found.coins = Variations.rule("town.coins", 60.0)
	return found


func _go(place: String, anew := false) -> void:
	if _place != "" and not anew:
		_towns[_place] = _keep_town()
	_place = place
	if anew:
		_towns.erase(place)
	_reached = maxi(_reached, _index(place))
	_step = 0
	_granted = []
	_let_go()
	_pointed = NOWHERE
	town.start(int(Variations.rule("board.tiles", 10)), _chapter())
	var kept: Variant = _towns.get(place)
	if kept is Dictionary:
		town.bring_back(kept)
		_step = Town.whole(kept.get("step"), 0, _steps().size())
		if kept.get("granted") is Array:
			_granted = kept.granted.filter(func(i: Variant) -> bool: return Town._number(i, -1.0) >= 0.0 and float(i) < _requests().size()).map(func(i: Variant) -> int: return int(i))
	else:
		for tile in town.built:
			Variations.emit_event("town.built", {"id": town.built[tile], "tile": tile})
	board.show_town(town, _chapter())
	if _tool != "clear" and not _tools().has(_tool) and not (_tool == "grow" and _can_grow()):
		_tool = "home" if _tools().has("home") else (_tools()[0] if not _tools().is_empty() else "clear")
	_fit()
	hud.choose(_tool)
	_refresh()
	board.crowd()
	hud.say(str(_chapter().get("about", "")), false, 7.0)
	Variations.emit_event("chapter.began", {"id": place, "again": kept is Dictionary})


func _steps() -> Array:
	return _chapter().get("steps", [])


func _requests() -> Array:
	return _chapter().get("requests", [])


## How many chapters' buildings may be used here.
func _open_to() -> int:
	return (_reached if _place == "free" else _index(_place)) + 1


## The buildings with a button: every item with a rule, unless it is only ever
## grown or belongs to a later chapter. A child's buildings are there at once.
func _tools() -> Array:
	return Variations.items().keys().filter(func(id: String) -> bool:
		return town.known(id) and not town.facts(id).get("grown", false) and int(town.facts(id).get("chapter", 1)) <= maxi(1, _open_to()))


## Whether anything here can grow yet.
func _can_grow() -> bool:
	return Variations.items().keys().any(func(id: String) -> bool:
		var grows: Dictionary = town.facts(id).get("grows", {})
		return not grows.is_empty() and int(grows.get("chapter", 1)) <= maxi(1, _open_to()))


func _fit() -> void:
	if board == null or board.town == null:
		return
	var screen := get_viewport().get_visible_rect().size
	hud.set_tools(_tools().map(func(id: String) -> Array: return [id, town.label(id)]))
	hud.can_grow = _can_grow()
	board.frame(screen, hud.fit(screen))
	hud.choose(_tool)
	hud.show_closer(board.close())
	_refresh()
	if hud.card_open():
		_close_card()


# --- What a tap does --------------------------------------------------------

func _pick(id: String) -> void:
	_tool = id
	hud.choose(id)
	hud.hush()
	_point(NOWHERE)
	_refresh()


func _about(id: String) -> String:
	match id:
		"grow": return "Tap a building to make it bigger. A home grows beside a park or fountain."
		"clear": return "Tap a building to clear it. You get half its first price back."
	return "%s: %s%s" % [town.label(id), _amounts(town.facts(id)), _neighbours(id)]


const WORDS := {"homes": "room for %s", "food": "%s food", "jobs": "%s jobs", "joy": "%s cheer", "coins": "%s coins a second", "sells": "sells %s spare food"}

func _amounts(from: Dictionary, signed := false) -> String:
	var out: Array[String] = []
	for key in WORDS:
		if from.has(key) and not is_zero_approx(float(from[key])):
			var amount := str(snappedf(float(from[key]), 0.01)).trim_suffix(".0")
			out.append(WORDS[key] % (("+" + amount) if signed and float(from[key]) > 0.0 else amount))
	return ", ".join(out)


## What a building does for its neighbours, and they for it, in words.
func _neighbours(id: String) -> String:
	var out: Array[String] = []
	if town.facts(id).has("needs"):
		out.append("It must touch %s." % town.facts(id).needs)
	var beside: Dictionary = town.facts(id).get("beside", {})
	for other in beside:
		if _knows(other) and out.size() < 2:
			out.append("Beside %s: %s." % [town.named(other), _amounts(beside[other], true)])
	for other in _tools():
		var gets: Dictionary = town.facts(other).get("beside", {})
		if other != id and gets.has(id) and out.size() < 3:
			out.append("%s beside it: %s." % [town.label(other), _amounts(gets[id], true)])
	return "" if out.is_empty() else ". " + " ".join(out)


func _knows(id: String) -> bool:
	return _tools().has(id) or town.land.values().has(id)


func _unhandled_input(event: InputEvent) -> void:
	if board == null:
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			_key(event)
		return
	if hud.card_open():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event)
		else:
			_fingers.erase(event.index)
			if event.index == _finger:
				_finger = -1
				if not event.canceled and not _slid:
					_tap(_under(event.position))
	elif event is InputEventScreenDrag:
		_drag(event)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom(1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15, event.position)
	elif event is InputEventMagnifyGesture:
		_zoom(event.factor, event.position)
	elif event is InputEventMouseMotion and _finger == -1 and DisplayServer.is_touchscreen_available() == false:
		_point(_under(event.position))


## One finger builds. A second one turns both to moving and zooming the board.
func _press(event: InputEventScreenTouch) -> void:
	# The first finger starts afresh, in case a button took another's lifting.
	if event.index == 0 or _fingers.has(event.index):
		_let_go()
	_fingers[event.index] = event.position
	if _fingers.size() > 1:
		_finger = -1
		_point(NOWHERE)
		return
	_finger = event.index
	_slid = false
	_began_at = event.position
	hud.hush()
	_point(_under(event.position))


## Dragging looks at what a tap would do. Close up, it moves the board.
func _drag(event: InputEventScreenDrag) -> void:
	if not _fingers.has(event.index):
		return
	var was: Vector2 = _fingers[event.index]
	_fingers[event.index] = event.position
	if _fingers.size() == 2:
		var other: Vector2 = _fingers.values()[0] if _fingers.keys()[1] == event.index else _fingers.values()[1]
		board.slide((event.position - was) / 2.0)
		_zoom(event.position.distance_to(other) / maxf(was.distance_to(other), 1.0), (event.position + other) / 2.0)
	elif event.index == _finger:
		if board.close() and not _slid and _began_at.distance_to(event.position) > 16.0 * hud.u:
			_slid = true
			was = _began_at
			_point(NOWHERE)
		if _slid:
			board.slide(event.position - was)
		else:
			_point(_under(event.position))


func _let_go() -> void:
	_fingers.clear()
	_finger = -1
	_slid = false


func _zoom(by: float, at: Vector2) -> void:
	board.zoom(by, at)
	hud.show_closer(board.close())


## The button: twice as close, or back to the whole board.
func _closer() -> void:
	if board.close():
		board.whole()
	else:
		board.zoom(2.0, board.middle())
	hud.show_closer(board.close())
	_point(NOWHERE)


func _under(point: Vector2) -> Vector2i:
	# Close up, the board runs on under the words and buttons.
	if board.close() and hud.covers(point):
		return NOWHERE
	return board.tile_at(point, not _tool in ["clear", "grow"])


func _key(event: InputEventKey) -> void:
	if event.keycode == KEY_ESCAPE:
		if hud.card_open():
			_close_card()
		else:
			_menu()
	elif hud.card_open():
		return
	elif event.keycode == KEY_Z:
		_undo()
	elif event.keycode == KEY_C:
		_pick("clear")
	elif event.keycode == KEY_G and _can_grow():
		_pick("grow")
	elif event.keycode == KEY_X:
		_closer()
	elif event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		board.slide({KEY_LEFT: Vector2(1, 0), KEY_RIGHT: Vector2(-1, 0), KEY_UP: Vector2(0, 1), KEY_DOWN: Vector2(0, -1)}[event.keycode] * 120.0)
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9 and event.keycode - KEY_1 < _tools().size():
		_pick(_tools()[event.keycode - KEY_1])


## Shows what a tap on this tile would do, before it is done.
func _point(tile: Vector2i) -> void:
	_pointed = tile
	if tile == NOWHERE:
		board.point_at(NOWHERE, "", false)
		hud.rest(_hint())
		return
	match _tool:
		"clear":
			var why := town.why_not_clear(tile)
			board.point_at(tile, "", why == "")
			if why != "":
				hud.rest(why)
			elif town.built.has(tile):
				hud.rest("Clear this %s and get %d coins back" % [town.label(town.built[tile]).to_lower(), town.refund(town.built[tile])])
			else:
				hud.rest("Clear these trees for %d coins" % int(Variations.rule("town.felling", 4)))
		"grow":
			var why := _why_not_grow(tile)
			board.point_at(tile, "", why == "")
			if why == "":
				var grows: Dictionary = town.facts(town.built[tile]).grows
				why = "Grow into %s for %d: %s" % [town.named(grows.to), town.grow_price(town.built[tile]), _amounts(town.preview(grows.to, tile), true)]
			hud.rest(why)
		_:
			var why := town.why_not_build(_tool, tile)
			var near: Array = []
			if why == "":
				var beside: Dictionary = town.facts(_tool).get("beside", {})
				for side in Town.SIDES:
					var other := town.what(tile + side)
					if other != "" and (beside.has(other) or town.facts(other).get("beside", {}).has(_tool)):
						near.append(tile + side)
			board.point_at(tile, _tool if why == "" else "", why == "", near)
			hud.rest(why if why != "" else "%s here for %d: %s" % [town.label(_tool), town.price(_tool), _amounts(town.preview(_tool, tile), true)])


func _why_not_grow(tile: Vector2i) -> String:
	if town.built.has(tile) and int(town.facts(town.built[tile]).get("grows", {}).get("chapter", 1)) > maxi(1, _open_to()):
		return "%ss learn to grow in a later chapter" % town.label(town.built[tile])
	return town.why_not_grow(tile)


func _tap(tile: Vector2i) -> void:
	if tile == NOWHERE:
		_point(NOWHERE)
		return
	var why := ""
	match _tool:
		"clear":
			why = town.why_not_clear(tile)
			if why == "":
				var was := town.what(tile)
				var last: bool = was in ["home", "farm"] and town.count(was) == 1
				town.clear(tile)
				hud.say("That was the last %s. Undo brings it back." % was if last else "Cleared", last)
				Variations.emit_event("town.cleared", {"id": was, "tile": tile})
		"grow":
			why = _why_not_grow(tile)
			if why == "":
				town.grow(tile)
				hud.say("It is %s now" % town.named(town.built[tile]))
				Variations.emit_event("town.grown", {"id": town.built[tile], "tile": tile})
		_:
			why = town.why_not_build(_tool, tile)
			if why == "":
				town.build(_tool, tile)
				Variations.emit_event("town.built", {"id": _tool, "tile": tile})
	if why != "":
		hud.say(why, true)
	else:
		board.refresh(tile)
		_save()
	_point(NOWHERE)
	_refresh()


func _undo() -> void:
	var why := town.why_not_undo()
	if why != "":
		hud.say(why, true)
		return
	board.refresh(town.undo())
	hud.say("Undone")
	_point(NOWHERE)
	_refresh()
	_save()


# --- The clock --------------------------------------------------------------

func _process(delta: float) -> void:
	if board == null or hud.card_open():
		return
	_tick += delta
	_since_save += delta
	if _tick < 1.0:
		return
	_tick = 0.0
	town.tick()
	_look()
	_refresh()
	board.crowd()
	if _since_save > 20.0:
		_save()


## Whether a task or a request has been met.
func _look() -> void:
	for i in _requests().size():
		if not _granted.has(i) and town.met(_requests()[i].get("want", [])):
			_granted.append(i)
			var thanks := int(_requests()[i].get("coins", 0))
			town.coins += thanks
			hud.say("%s says thank you: %d coins" % [str(_requests()[i].get("from", "Someone")), thanks], false, 6.0)
			_star("wishes", _granted.size() >= _requests().size())
			_save()
	var gold: Dictionary = _chapter().get("gold", {})
	if not gold.is_empty() and not _stars_of(_place).get("gold", false) and town.met(gold.get("want", [])):
		_star("gold", true)
		hud.say("A golden day: %s" % gold.get("say", ""), false, 6.0)
		_save()
	if _step < _steps().size() and town.met(_steps()[_step].get("want", [])):
		_step += 1
		if _step < _steps().size():
			hud.say("Done. Next: %s" % _steps()[_step].say, false, 6.0)
		else:
			_star("done", true)
			_finished()
		_save()


func _stars_of(place: String) -> Dictionary:
	return _stars.get(place, {})


func _star(kind: String, earned: bool) -> void:
	if earned and _place != "free":
		if not _stars.has(_place):
			_stars[_place] = {}
		_stars[_place][kind] = true


func _star_row(place: String) -> String:
	var got := _stars_of(place)
	return "".join(["done", "wishes", "gold"].map(func(kind: String) -> String: return "★" if got.get(kind, false) else "☆"))


# --- What is on the screen --------------------------------------------------

func _refresh() -> void:
	if hud == null or board == null or board.town == null:
		return
	var sums := town.sums()
	hud.show_numbers("People\u00a0%d\u00a0of\u00a0%d    Food\u00a0for\u00a0%d    Jobs\u00a0%d    Mood\u00a0%d%%    Coins\u00a0%d\u00a0(+%s)" % [
		town.people, sums.homes, sums.food, sums.jobs, int(town.mood() * 100.0), floori(town.coins), String.num(town.income(), 1)], _why(), _why_trouble())
	var prices := {}
	for id in _tools():
		prices[id] = [town.label(id), town.price(id)]
	hud.show_prices(prices, town.coins, town.why_not_undo() == "")
	var steps := _steps()
	if _step < steps.size():
		var step: Dictionary = steps[_step]
		hud.show_task("%s  %d of %d" % [_chapter().name, _step + 1, steps.size()], str(step.get("say", "")), _parts(step.get("want", [])), str(step.get("tip", "")))
	elif _place == "free":
		hud.show_task("", "", [], "")
	else:
		var gold: Dictionary = _chapter().get("gold", {})
		hud.show_task("%s  %s" % [_chapter().name, _star_row(_place)], "Finished. For a gold star: %s" % gold.get("say", "") if not _stars_of(_place).get("gold", false) and not gold.is_empty() else "Finished. The town is yours to enjoy.", _parts(gold.get("want", [])), "Menu has the next chapter." if _index(_place) < _chapters().size() - 1 else "")
	hud.set_wishes("" if _requests().is_empty() else "Wishes %d/%d" % [_granted.size(), _requests().size()])
	if _pointed == NOWHERE:
		hud.rest(_hint())


func _hint() -> String:
	return _about(_tool)


func _why() -> String:
	if town.helped():
		return "The county is helping: 1 coin a second until you can rebuild"
	match town.short_of():
		"homes": return "Nobody new can come: no empty homes"
		"food": return "Nobody new can come: not enough food"
	if town.people > town.room():
		return "People are leaving: too little %s" % ("room" if town.sums().homes < town.sums().food else "food")
	return "New people are on their way"


func _why_trouble() -> bool:
	return town.helped() or town.people >= town.room()


func _parts(goals: Array) -> Array:
	return goals.map(func(goal: Array) -> Array:
		var now := town.reach(goal)
		return [_phrase(goal, now), now[0] >= now[1]])


func _phrase(goal: Array, now: Array) -> String:
	var tally := "%d of %d" % now
	match str(goal[0]):
		"people": return "People: " + tally
		"homes": return "Room for people: " + tally
		"food": return "Food: " + tally
		"jobs": return "Jobs: " + tally
		"mood": return "Mood: %d%% of %d%%" % now
		"coins": return "Coins: " + tally
		"income": return "Coins a second: " + tally
		"spare": return "Food to spare: " + tally
		"working": return "People in work: " + tally
		"built": return "%s: %s" % [town.label(str(goal[1])), tally]
		"beside": return "%s touching %s: %s" % [town.label(str(goal[1])), town.named(str(goal[2])), tally]
		"apart": return "No %s touching %s" % [town.label(str(goal[1])).to_lower(), town.named(str(goal[2]))]
		"most": return "%ss: %d, at most %d" % [town.label(str(goal[1])), town.count(str(goal[1])), int(goal[2])]
		"trees": return "Trees standing: " + tally
		"leafy": return "Homes beside trees: " + tally
		"lit": return "Homes beside a lantern: " + tally
		"around": return "%ss round one %s: %s" % [town.label(str(goal[2])), town.label(str(goal[1])).to_lower(), tally]
		"ringed": return "Homes round one %s: %s" % [town.label(str(goal[1])).to_lower(), tally]
	return tally


# --- Cards ------------------------------------------------------------------

func _menu() -> void:
	_asked = ""
	var buttons := [["Keep playing", "close"], ["Start this town again", "again"]]
	for i in _chapters().size():
		var id := str(_chapters()[i].get("id", ""))
		var locked := i > _next_open()
		buttons.append(["%d. %s  %s" % [i + 1, _chapters()[i].get("name", id), "after chapter %d" % i if locked else _star_row(id)] + ("  (here)" if id == _place else ""), "go:" + id, locked or id == _place])
	buttons.append(["Free town: no tasks" + ("  (here)" if _place == "free" else ""), "go:free", _place == "free"])
	var total := 0
	for id in _stars:
		total += _stars[id].size()
	hud.show_card("Boxborough", [["Stars: %d of %d. Each chapter has one for finishing, one for every wish, and one for gold." % [total, _chapters().size() * 3], 16, Color("c9bfff")],
		[_saving_words(), 16, Color("c9bfff")]], buttons)


func _saving_words() -> String:
	if not _can_save:
		return "This save is from a newer Boxborough, so this visit isn't saved."
	return "Your towns are saved as you play." if Variations.save_slot() > 0 else "This visit isn't being saved."


func _next_open() -> int:
	var open := _reached
	for i in _chapters().size():
		if _stars_of(str(_chapters()[i].get("id", ""))).get("done", false):
			open = maxi(open, i + 1)
	return open


func _wishes() -> void:
	var lines := []
	for i in _requests().size():
		var wish: Dictionary = _requests()[i]
		var done := _granted.has(i)
		lines.append(["%s%s" % ["✓ " if done else "", wish.get("from", "")], 18, Jewel.AQUA if done else Jewel.CITRINE])
		lines.append([str(wish.get("say", "")) + ("" if done else "  (%d coins)" % int(wish.get("coins", 0))), 17, Jewel.PEARL])
		if not done:
			lines.append(["   ".join(_parts(wish.get("want", [])).map(func(part: Array) -> String: return part[0])), 15, Color("c9bfff")])
	var gold: Dictionary = _chapter().get("gold", {})
	if not gold.is_empty():
		lines.append(["Gold star: %s%s" % [gold.get("say", ""), "  ✓" if _stars_of(_place).get("gold", false) else ""], 17, Jewel.CITRINE])
	hud.show_card("Wishes", lines, [["Back to town", "close"]])


func _finished() -> void:
	hud.hush()
	var i := _index(_place)
	var last := i == _chapters().size() - 1
	var buttons := []
	if not last:
		buttons.append(["Next: %s" % _chapters()[i + 1].get("name", ""), "go:" + str(_chapters()[i + 1].get("id", ""))])
	buttons.append(["Stay a while", "close"])
	if last:
		buttons.append(["Free town", "go:free"])
	hud.show_card("%s: done" % _chapter().name, [
		[_star_row(_place), 34, Jewel.CITRINE],
		["%d people live here, at %d%% mood." % [town.people, int(town.mood() * 100.0)], 20, Jewel.PEARL],
		["You are the mayor of all Boxborough. Every town you built is still there, under Menu." if last else "Stay for the other stars, or come back for them later. This town keeps.", 17, Color("c9bfff")]], buttons)
	Variations.emit_event("chapter.ended", {"id": _place, "people": town.people})


func _chose(what: String) -> void:
	if what == "again":
		if _asked != "again":
			_menu()
			_asked = "again"
			hud.show_card("Start this town again?", [["Everything built here goes. Stars you have earned stay.", 18, Jewel.PEARL]], [["Yes, start again", "again"], ["No, keep it", "close"]])
			return
		_close_card()
		_go(_place, true)
		_save()
	elif what.begins_with("go:"):
		_close_card()
		_go(what.trim_prefix("go:"))
		_save()
	else:
		_close_card()


func _close_card() -> void:
	_asked = ""
	_let_go()
	hud.hide_card()


# --- Saving -----------------------------------------------------------------

func _keep_town() -> Dictionary:
	var kept := town.keep()
	kept.step = _step
	kept.granted = _granted.duplicate()
	return kept


func _keep() -> Dictionary:
	var towns := _towns.duplicate()
	if _place != "":
		towns[_place] = _keep_town()
	return {"version": SAVE_VERSION, "place": _place, "reached": _reached, "stars": _stars.duplicate(true), "towns": towns, "tool": _tool}


func _save() -> void:
	_since_save = 0.0
	if _can_save and Variations.save_slot() > 0:
		Variations.checkpoint("%s, %d people" % [_chapter().name, town.people])


func _bring_back(first: String) -> void:
	var kept: Variant = Variations.loaded("boxborough")
	var place := first
	if kept is Dictionary:
		if Town._number(kept.get("version"), 0) > SAVE_VERSION:
			_can_save = false
		else:
			for id in kept.get("stars", {}) if kept.get("stars") is Dictionary else {}:
				if kept.stars[id] is Dictionary:
					_stars[id] = kept.stars[id]
			for id in kept.get("towns", {}) if kept.get("towns") is Dictionary else {}:
				if kept.towns[id] is Dictionary:
					_towns[id] = kept.towns[id]
			_reached = Town.whole(kept.get("reached"), 0, maxi(0, _chapters().size() - 1))
			if str(kept.get("place", "")) == "free" or _index(str(kept.get("place", ""))) >= 0:
				place = str(kept.place)
			if kept.get("tool") is String:
				_tool = kept.tool
	_go(place)
	if not _can_save:
		hud.say(_saving_words(), true, 8.0)
