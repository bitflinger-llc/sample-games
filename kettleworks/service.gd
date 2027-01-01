extends RefCounted
## A shift at the stove. Choose a tea, heat a kettle, drop the leaves in when
## the needle reaches the band, let it steep, pour it while it is fresh.
## Orders ask at the door, a market crowd buys from the shelf, and trains
## load from a rack to a timetable.

const Art := preload("art.gd")
const Contracts := preload("contracts.gd")

var on: Node               # the works, which draws, sounds and keeps the coins
var plan := {}
var coins := 0.0
var could := 0.0           # what a faultless shift would earn
var served := 0
var asked := 0
var perfect := 0
var lost := 0
var _teas: Array = []
var _pots: Array = []
var _guests: Array = []
var _coming: Array = []
var _stock: Array = []     # cups on the shelf or rack: {tea, good, age}
var _tea := ""             # the tea the next kettle gets
var _mix: Array = []       # leaves chosen for a blend
var _time := 0.0
var _hint := ""
var _hint_left := 0.0
var _pops: Array = []      # words that float up from where something happened
var _ending := 0.0
var _dice := RandomNumberGenerator.new()
var _spots := {}
var _taught := {}


func begin(works: Node, stage: Dictionary) -> void:
	on = works
	plan = stage
	_teas = (stage.teas as Array).filter(func(tea: String) -> bool: return on.teas.has(tea))
	_dice.randomize()
	for i in on.kettles():
		_pots.append({"state": "empty", "heat": 20.0, "tea": "", "left": 0.0, "cups": 0, "good": 1.0, "age": 0.0, "sure": 0.0})
	_book()


# --- who comes --------------------------------------------------------------

func _book() -> void:
	var due := 1.0
	var last := ""
	for i in int(plan.count):
		var lines := {}
		if plan.mode == "market":
			var half: Array = plan.weights[0 if i < int(plan.count) / 2 else 1]
			lines[_weighted(half)] = 1
		elif plan.mode == "rail":
			var kinds := _teas.duplicate()
			for n in _dice.randi_range(int(plan.lines[0]), int(plan.lines[1])):
				var tea: String = kinds.pop_at(_dice.randi() % kinds.size())
				lines[tea] = _dice.randi_range(int(plan.cups[0]), int(plan.cups[1]))
		else:
			# The same tea three times running is dull, and twice is a chance to share a kettle.
			var tea := _pick()
			if tea == last and _dice.randf() < 0.6:
				tea = _pick()
			last = tea
			lines[tea] = _dice.randi_range(int(plan.cups[0]), int(plan.cups[1]))
		var patience: float = float(plan.patience) * on.gentle("patience", 1.0) * (1.5 if on.helper == "ada" else 1.0)
		var guest := {"seed": _dice.randi() % 9000, "lines": lines, "got": {}, "wait": patience, "most": patience, "due": due, "good": 0.0, "says": _clue(lines.keys()[0]) if plan.get("blend", false) else "", "gone": 0.0}
		for tea in lines:
			asked += int(lines[tea])
			could += int(lines[tea]) * _facts(tea).price
		could += _tip()
		_coming.append(guest)
		due += float(plan.every) * on.gentle("gaps", 1.0) * _dice.randf_range(0.8, 1.2)


func _pick() -> String:
	if not plan.get("blend", false):
		return _teas[_dice.randi() % _teas.size()]
	var one: String = _teas[_dice.randi() % _teas.size()]
	var two := one
	while two == one:
		two = _teas[_dice.randi() % _teas.size()]
	return _key([one, two])


func _weighted(weights: Array) -> String:
	var sum := 0
	for i in _teas.size():
		sum += int(weights[i])
	var roll := _dice.randi_range(1, maxi(1, sum))
	for i in _teas.size():
		roll -= int(weights[i])
		if roll <= 0:
			return _teas[i]
	return _teas[0]


## A pot's name: its leaves in order, joined by a plus.
static func _key(leaves: Array) -> String:
	var sorted := leaves.duplicate()
	sorted.sort()
	return "+".join(sorted)


func _clue(tea: String) -> String:
	var parts: Array = Array(tea.split("+")).map(func(leaf: String) -> String:
		var says: Array = on.teas[leaf].says
		return says[mini(int(plan.get("clues", 0)) if _dice.randf() < 0.8 else 0, says.size() - 1)])
	parts.shuffle()
	return " and ".join(parts)


## What a pot of `tea` is like, for one leaf or a blend.
func _facts(tea: String) -> Dictionary:
	var names := []
	var colour := Color.BLACK
	var heat := 9
	var steep := 0.0
	var price := 0.0
	var leaves := tea.split("+")
	for leaf in leaves:
		var facts: Dictionary = on.teas[leaf]
		names.append(str(facts.name))
		colour += Color(str(facts.colour)) / leaves.size()
		heat = mini(heat, int(facts.heat))
		steep = maxf(steep, float(facts.steep))
		price += float(facts.price)
	colour.a = 1.0
	return {"name": " and ".join(names) if names.size() < 2 else "%s and %s" % [names[0], str(names[1]).to_lower()], "colour": colour, "heat": heat, "steep": steep, "price": price * (0.8 if leaves.size() > 1 else 1.0)}


## The band a tea likes: from, to.
func _band(tea: String) -> Vector2:
	var heat: Array = Contracts.HEATS[_facts(tea).heat]
	var more := 4.0 if on.has("spoon") else 0.0
	return Vector2(float(heat[0]) - more, minf(101.0, float(heat[1]) + more * 0.6))


func _tip() -> float:
	return 3.0 if plan.mode != "market" else 1.0


# --- time -------------------------------------------------------------------

func tick(delta: float) -> void:
	_time += delta
	_hint_left -= delta
	for pop in _pops:
		pop.age += delta
	_pops = _pops.filter(func(pop: Dictionary) -> bool: return pop.age < 1.3)
	for i in _pots.size():
		_brew(_pots[i], delta, i)
	if plan.mode == "market":
		for cup in _stock:
			cup.age += delta
	_arrive(delta)
	for guest in _guests:
		if guest.gone > 0.0:
			guest.gone += delta
			continue
		if on.relaxed:
			continue
		guest.wait -= delta
		if guest.wait <= 0.0:
			_leave(guest)
	_guests = _guests.filter(func(guest: Dictionary) -> bool: return guest.gone < 0.7)
	if _coming.is_empty() and _guests.is_empty():
		_ending += delta
		if _ending > 0.8:
			on.stage_over({"coins": int(round(coins)), "could": could, "served": served, "asked": asked, "perfect": perfect, "lost": lost})


func _brew(pot: Dictionary, delta: float, index: int) -> void:
	pot.sure = maxf(0.0, pot.sure - delta)
	match pot.state:
		"heating":
			var speed := 13.0 * (1.33 if on.helper == "pip" else 1.0)
			if on.relaxed:
				# The needle climbs slower, and waits in the band.
				var band := _band(pot.tea)
				pot.heat = minf(pot.heat + speed * 0.75 * delta, (band.x + band.y) * 0.5)
				return
			pot.heat += speed * delta
			if pot.heat > 116.0:
				pot.state = "empty"
				on.play("bad")
				_pop(index, "Boiled dry", on.tint.bad)
				_say("That kettle boiled dry. Catch the needle in the band.")
		"steeping":
			pot.left -= delta
			if pot.left <= 0.0:
				pot.state = "ready"
				pot.age = 0.0
				on.play("ready")
		"ready":
			pot.age += delta
			if on.has("trolley") and _wanted(pot.tea):
				_pour(index)


## How good tea still is: fresh for a while, then stewed.
func _fresh(pot: Dictionary) -> float:
	var keeps: float = 11.0 * (2.0 if on.has("cosy") else 1.0) * on.gentle("fresh", 1.0)
	return clampf(1.0 - maxf(0.0, pot.age - keeps) * 0.06, 0.45, 1.0)


func _arrive(delta: float) -> void:
	if _coming.is_empty():
		return
	for guest in _coming:
		guest.due -= delta
	# Nobody to serve: the next guest hurries along rather than leave you idle.
	if plan.mode == "orders" and _guests.is_empty() and _coming[0].due > 1.2:
		_hurry(_coming[0].due - 1.2)
	while not _coming.is_empty() and _coming[0].due <= 0.0 and _guests.size() < _room():
		var guest: Dictionary = _coming.pop_front()
		_guests.append(guest)
		if plan.mode == "rail":
			on.play("train")
		_serve_from_stock(guest)


func _hurry(by: float) -> void:
	for guest in _coming:
		guest.due -= by


func _room() -> int:
	return {"orders": 3 if plan.get("blend", false) else 4, "market": 5, "rail": 1}[plan.mode]


func _leave(guest: Dictionary) -> void:
	guest.gone = 0.01
	lost += 1
	on.play("bad")
	_pops.append({"at": _spots.get(guest.seed, on.page * 0.3), "text": "Gone", "colour": on.tint.bad, "age": 0.0})


# --- pouring ----------------------------------------------------------------

func _wants(guest: Dictionary, tea: String) -> int:
	return 0 if guest.gone > 0.0 else int(guest.lines.get(tea, 0)) - int(guest.got.get(tea, 0))


func _wanted(tea: String) -> bool:
	if _guests.any(func(guest: Dictionary) -> bool: return _wants(guest, tea) > 0):
		return true
	# With a shelf, a trolley also stocks what somebody is sure to want.
	return plan.mode != "orders" and _space(tea) > 0


func _space(tea: String) -> int:
	match plan.mode:
		"market":
			return _shelf() - _stock.filter(func(cup: Dictionary) -> bool: return cup.tea == tea).size()
		"rail":
			return _shelf() - _stock.size()
	return 0


func _shelf() -> int:
	return (4 + (2 if on.has("shelf") else 0)) if plan.mode == "market" else (8 + (4 if on.has("shelf") else 0))


func _give(guest: Dictionary, tea: String, good: float) -> void:
	guest.got[tea] = int(guest.got.get(tea, 0)) + 1
	if on.helper == "ivy":
		good = maxf(good, 0.65)
	guest.good += good
	served += 1
	if good > 0.92:
		perfect += 1
	coins += _facts(tea).price * (0.3 + 0.7 * good)
	for line in guest.lines:
		if _wants(guest, line) > 0:
			return
	var cups := 0
	for line in guest.lines:
		cups += int(guest.lines[line])
	var tip := 0.0
	if guest.good / cups > 0.8 and guest.wait > guest.most * 0.25:
		tip = _tip() * (2.0 if on.helper == "bram" else 1.0)
		coins += tip
	guest.gone = 0.01
	on.play("coin")
	_pops.append({"at": _spots.get(guest.seed, on.page * 0.3), "text": "Thank you! +%d tip" % tip if tip > 0.0 else "Thank you", "colour": on.tint.good, "age": 0.0})


func _serve_from_stock(guest: Dictionary) -> void:
	for tea in guest.lines:
		while _wants(guest, tea) > 0:
			var best := -1
			for i in _stock.size():
				if _stock[i].tea == tea and (best < 0 or _stock[i].age > _stock[best].age):
					best = i
			if best < 0:
				break
			var cup: Dictionary = _stock.pop_at(best)
			_give(guest, tea, cup.good * _kept(cup))


## A cup on a market shelf cools. Flasks on a rack don't.
func _kept(cup: Dictionary) -> float:
	var keeps: float = 28.0 * (2.0 if on.has("cosy") else 1.0) * on.gentle("fresh", 1.0)
	return clampf(1.0 - maxf(0.0, cup.age - keeps) * 0.03, 0.4, 1.0)


func _pour(index: int) -> void:
	var pot: Dictionary = _pots[index]
	var good: float = pot.good * _fresh(pot)
	var poured := 0
	# Whoever has waited longest is served first.
	for guest in _guests:
		while pot.cups > 0 and _wants(guest, pot.tea) > 0:
			_give(guest, pot.tea, good)
			pot.cups -= 1
			poured += 1
	while pot.cups > 0 and _space(pot.tea) > 0:
		_stock.append({"tea": pot.tea, "good": good, "age": 0.0})
		pot.cups -= 1
		poured += 1
	if poured > 0:
		on.play("pour")
		if pot.cups == 0:
			pot.state = "empty"
		else:
			_say("%d left in the kettle for the next guest who asks." % pot.cups if plan.mode == "orders" else "The shelf is full. The rest stays in the kettle.")
		return
	if pot.sure > 0.0:
		pot.state = "empty"
		_pop(index, "Poured away", on.tint.dim)
		on.play("pour")
		return
	pot.sure = 4.0
	_say("Nobody wants %s just now. Press again to pour it away." % str(_facts(pot.tea).name).to_lower() if plan.mode == "orders" else "No room on the shelf. Press again to pour it away.")


func press_pot(index: int) -> void:
	if index >= _pots.size():
		return
	var pot: Dictionary = _pots[index]
	match pot.state:
		"empty":
			if _tea == "":
				_say("Pick two leaves first." if plan.get("blend", false) else "Choose a tea first.")
				on.play("meh")
				return
			pot.merge({"state": "heating", "tea": _tea, "heat": 45.0 if on.has("samovar") else 20.0, "sure": 0.0}, true)
			on.play("fill")
			if plan.get("blend", false):
				_mix.clear()
				_tea = ""
		"heating":
			var band := _band(pot.tea)
			var off := maxf(band.x - pot.heat, pot.heat - band.y)
			if pot.heat < band.x - 14.0:
				_say("Not yet: the water is still too cool.")
				return
			pot.good = 1.0 if off <= 0.0 else clampf(0.8 - off * 0.05, 0.25, 0.75)
			pot.state = "steeping"
			pot.left = _facts(pot.tea).steep * pow(0.75, on.level("press"))
			pot.cups = on.cups()
			if off <= 0.0:
				on.play("leaf")
				_pop(index, "Perfect", on.tint.good)
			else:
				on.play("meh")
				_pop(index, "A bit weak" if pot.heat < band.x else "A bit scorched", on.tint.bad)
		"steeping":
			_say("Still steeping. The ring shows how long.")
		"ready":
			_pour(index)


func choose(tea: String) -> void:
	on.play("tap")
	if plan.get("blend", false):
		if tea in _mix:
			_mix.erase(tea)
		else:
			_mix.append(tea)
			if _mix.size() > 2:
				_mix.pop_front()
		_tea = _key(_mix) if _mix.size() == 2 else ""
	else:
		_tea = tea


func press_guest(guest: Dictionary) -> void:
	if plan.get("blend", false):
		_say("\"Something %s, please.\"" % guest.says)
		return
	for tea in guest.lines:
		if _wants(guest, tea) > 0:
			choose(tea)
			return


func call_train() -> void:
	if not _coming.is_empty() and _guests.is_empty():
		_hurry(maxf(0.0, _coming[0].due - 0.5))
		coins += 1.0
		on.play("coin")


func _say(text: String) -> void:
	_hint = text
	_hint_left = 3.5


func _pop(index: int, text: String, colour: Color) -> void:
	_pops.append({"at": _pot_rect(index).get_center() - Vector2(0, 20), "text": text, "colour": colour, "age": 0.0})


# --- where things are -------------------------------------------------------

func _areas() -> Dictionary:
	var page: Vector2 = on.page
	var out := {}
	var has_shelf: bool = plan.mode != "orders"
	if on.upright:
		var top := 78.0
		var low := page.y - 34.0
		var jars := clampf(page.y * 0.17, 118.0, 150.0)
		var door := clampf(page.y * 0.23, 140.0, 200.0)
		out.door = Rect2(8, top, page.x - 16, door)
		out.shelf = Rect2(8, top + door + 6, page.x - 16, 58 if has_shelf else 0)
		var stove: float = out.shelf.end.y + 6
		out.jars = Rect2(8, low - jars, page.x - 16, jars)
		out.stove = Rect2(8, stove, page.x - 16, out.jars.position.y - stove - 6)
		out.hint = Rect2(10, low + 2, page.x - 20, 30)
	else:
		var top := 52.0
		var low := page.y - 28.0
		var side := page.x * 0.27
		out.door = Rect2(8, top, side, low - top)
		out.jars = Rect2(page.x - 8 - page.x * 0.23, top, page.x * 0.23, low - top)
		var mid := Rect2(out.door.end.x + 8, top, out.jars.position.x - out.door.end.x - 16, low - top)
		out.shelf = Rect2(mid.position, Vector2(mid.size.x, 56 if has_shelf else 0))
		out.stove = Rect2(mid.position.x, out.shelf.end.y + (6 if has_shelf else 0), mid.size.x, mid.end.y - out.shelf.end.y - (6 if has_shelf else 0))
		out.hint = Rect2(10, low + 2, page.x - 20, 24)
	return out


func _pot_rect(index: int) -> Rect2:
	var stove: Rect2 = _areas().stove
	var count := _pots.size()
	# However many rows make the kettles biggest.
	var across := 1
	var most := 0.0
	for tried in range(1, count + 1):
		var big := minf((stove.size.x / tried - 44) / 2.7, (stove.size.y / ceilf(float(count) / tried) - 36) / 2.15)
		if big > most:
			most = big
			across = tried
	var down := int(ceil(float(count) / across))
	var cell := Vector2(stove.size.x / across, stove.size.y / down)
	var row := index / across
	var in_row := mini(across, count - row * across)
	var shift := (across - in_row) * cell.x * 0.5
	return Rect2(stove.position + Vector2(shift + (index % across) * cell.x, row * cell.y), cell).grow(-3)


func _guest_rect(index: int) -> Rect2:
	var door: Rect2 = _areas().door
	if plan.mode == "rail":
		return Rect2(door.position, Vector2(door.size.x * 0.52, door.size.y)) if on.upright else Rect2(door.position, Vector2(door.size.x, door.size.y * 0.5))
	var room := _room()
	if on.upright:
		var wide := door.size.x / room
		return Rect2(door.position.x + index * wide, door.position.y, wide, door.size.y).grow(-2)
	if plan.mode == "market" or plan.get("blend", false):
		var tall := door.size.y / room
		return Rect2(door.position.x, door.position.y + index * tall, door.size.x, tall).grow(-2)
	var cell := door.size / 2.0
	return Rect2(door.position + Vector2(index % 2, index / 2) * cell, cell).grow(-2)


func layout() -> void:
	var areas := _areas()
	for i in _guests.size():
		var guest: Dictionary = _guests[i]
		if guest.gone == 0.0:
			on.button("guest%d" % i, _guest_rect(i), "", press_guest.bind(guest), {"draws": false})
	if plan.mode == "rail" and _guests.is_empty() and not _coming.is_empty() and _coming[0].due > 2.5:
		var spot := _guest_rect(0)
		on.button("wave", Rect2(spot.position.x + 8, spot.end.y - 52, spot.size.x - 16, 46), "Wave it in now", call_train)
	for i in _pots.size():
		on.button("pot%d" % i, _pot_rect(i), "", press_pot.bind(i), {"draws": false, "key": KEY_1 + i})
	var jars: Rect2 = areas.jars
	var across := 3 if on.upright else 2
	if _teas.size() == 4 or _teas.size() == 2:
		across = 2 if not on.upright else _teas.size()
	if not on.upright and _teas.size() <= 3:
		across = 1
	var down := int(ceil(float(_teas.size()) / across))
	var keys := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y]
	for i in _teas.size():
		var cell := Vector2(jars.size.x / across, jars.size.y / down)
		on.button("tea" + _teas[i], Rect2(jars.position + Vector2(i % across, i / across) * cell, cell).grow(-3), "", choose.bind(_teas[i]), {"draws": false, "key": keys[i] if i < 6 else 0})


# --- drawing ----------------------------------------------------------------

func draw() -> void:
	var areas := _areas()
	_draw_door(areas.door)
	if plan.mode != "orders":
		_draw_shelf(areas.shelf)
	for i in _pots.size():
		_draw_pot(i)
	for tea in _teas:
		_draw_jar(tea)
	var text := _hint if _hint_left > 0.0 else _lesson()
	if text != "":
		on.box(areas.hint, Color(on.tint.back, 0.82), Color.TRANSPARENT, 1, 8)
		on.words(areas.hint.grow_individual(-8, 0, -8, 0), text, 13.5, on.tint.ink, 0.5)
	for pop in _pops:
		var fade := clampf(1.6 - pop.age * 1.3, 0.0, 1.0)
		var at: Vector2 = pop.at - Vector2(0, pop.age * 26.0)
		at.x = clampf(at.x, 74.0, on.page.x - 74.0)
		var rect := Rect2(at - Vector2(70, 11), Vector2(140, 22))
		on.box(rect, Color(on.tint.back, 0.8 * fade), Color.TRANSPARENT, 1, 11)
		on.words(rect, pop.text, 14, Color(pop.colour, fade), 0.5)


## The next thing to do, for the first shift of a season.
func _lesson() -> String:
	if not plan.get("teach", false):
		return ""
	for pot in _pots:
		if pot.state == "ready" and _wanted(pot.tea):
			return "It's ready. Press the kettle to pour."
	for pot in _pots:
		if pot.state == "heating":
			return "Press the kettle when the needle is in the bright band."
	if _guests.is_empty():
		return "Somebody is coming up the lane."
	if _tea == "":
		return "Press a guest to choose their tea."
	for pot in _pots:
		if pot.state == "empty":
			return "Press an empty kettle to heat water for %s tea." % str(_facts(_tea).name).to_lower()
	return ""


func _draw_door(door: Rect2) -> void:
	if plan.mode == "rail":
		_draw_platform(door)
		return
	for i in _guests.size():
		var guest: Dictionary = _guests[i]
		var rect := _guest_rect(i)
		_spots[guest.seed] = rect.get_center()
		var mood: float = clampf(guest.wait / guest.most, 0.0, 1.0)
		if guest.gone > 0.0:
			mood = 1.0 if _wants_nothing(guest) else 0.0
			rect.position.y -= guest.gone * 14.0
		var line: Color = on.tint.good.lerp(on.tint.bad, clampf(1.3 - mood * 1.6, 0.0, 1.0))
		on.box(rect, Color(on.tint.panel, 0.92), Color(line, 0.9), 1.5)
		if on.focused("guest%d" % i):
			on.box(rect.grow(1), Color.TRANSPARENT, on.tint.ink, 3)
		var wide := rect.size.x > rect.size.y * 1.15
		var face := minf(rect.size.y * 0.3, 19.0) if wide else minf(rect.size.x * 0.24, rect.size.y * 0.15)
		var at := Vector2(rect.position.x + face * 1.35, rect.get_center().y - 3) if wide else Vector2(rect.get_center().x, rect.position.y + face * 1.45)
		Art.guest(on, at, face, guest.seed, mood, on.current().get("furry", false))
		var room := Rect2(at.x + face * 1.2, rect.position.y + 3, rect.end.x - at.x - face * 1.2 - 5, rect.size.y - 13) if wide else Rect2(rect.position.x + 4, at.y + face * 1.15, rect.size.x - 8, rect.end.y - at.y - face * 1.15 - 11)
		_draw_order(guest, room)
		if not on.relaxed:
			on.meter(Rect2(rect.position.x + 6, rect.end.y - 9, rect.size.x - 12, 5), mood, line)
	var outside := 0
	for guest in _coming:
		if guest.due <= 0.0:
			outside += 1
	if outside > 0 and on.upright:
		on.words(Rect2(door.position.x, door.end.y - 1, door.size.x, 12), "%d more in the queue" % outside, 11, on.tint.ink, 1.0)


func _wants_nothing(guest: Dictionary) -> bool:
	for tea in guest.lines:
		if int(guest.lines[tea]) > int(guest.got.get(tea, 0)):
			return false
	return true


func _draw_order(guest: Dictionary, room: Rect2) -> void:
	if plan.get("blend", false):
		var tea: String = guest.lines.keys()[0]
		var left: int = int(guest.lines[tea]) - int(guest.got.get(tea, 0))
		on.words(Rect2(room.position, Vector2(room.size.x, room.size.y - 20)), str(guest.says).left(1).to_upper() + str(guest.says).substr(1), 14, on.tint.ink, 0.5)
		on.words(Rect2(room.position + Vector2(0, room.size.y - 19), Vector2(room.size.x, 18)), "%d %s" % [left, "cup" if left == 1 else "cups"], 13, on.tint.steam, 0.5)
		return
	var row: float = room.size.y / guest.lines.size()
	var i := 0
	for tea in guest.lines:
		var rect := Rect2(room.position + Vector2(0, i * row), Vector2(room.size.x, row))
		_draw_line(tea, int(guest.lines[tea]) - int(guest.got.get(tea, 0)), rect, plan.mode == "market")
		i += 1


## A tea and how many cups of it are still wanted.
func _draw_line(tea: String, left: int, rect: Rect2, one := false) -> void:
	var facts := _facts(tea)
	var ink: Color = on.tint.ink if left > 0 else Color(on.tint.ink, 0.45)
	if rect.size.x > rect.size.y * 1.6:
		var big := minf(rect.size.y * 0.34, 12.0)
		Art.leaf(on, tea, Vector2(rect.position.x + big * 1.4, rect.get_center().y), big, facts.colour)
		var text := str(facts.name) if one else ("%d %s" % [left, facts.name] if left > 0 else "%s done" % facts.name)
		on.words(Rect2(rect.position.x + big * 2.8, rect.position.y, rect.size.x - big * 2.8, rect.size.y), text, 15, ink)
		return
	var big := minf(rect.size.x * 0.26, rect.size.y * 0.24)
	Art.leaf(on, tea, rect.position + Vector2(rect.size.x * 0.5, big * 1.15), big, facts.colour)
	var under := rect.position.y + big * 2.2
	on.words(Rect2(rect.position.x, under, rect.size.x, rect.end.y - under), str(facts.name) if one else "%d %s" % [left, facts.name], 15, ink, 0.5, 0.3)


func _draw_platform(door: Rect2) -> void:
	var spot := _guest_rect(0)
	on.box(spot, Color(on.tint.panel, 0.9), Color(on.tint.ink, 0.3))
	if on.focused("guest0"):
		on.box(spot, Color.TRANSPARENT, on.tint.ink, 3)
	if _guests.is_empty():
		var due: float = 0.0 if _coming.is_empty() else maxf(0.0, _coming[0].due)
		on.words(Rect2(spot.position + Vector2(6, 6), Vector2(spot.size.x - 12, spot.size.y - 64)), "The line is quiet" if _coming.is_empty() else "Next train in %d s" % int(ceil(due)), 17, on.tint.ink, 0.5)
	else:
		var guest: Dictionary = _guests[0]
		_spots[guest.seed] = spot.get_center()
		var tall := minf(spot.size.y * 0.42, 66.0)
		var slide: float = guest.gone * guest.gone * 260.0
		if slide < spot.size.x * 0.3:
			Art.train(on, Rect2(spot.position.x + 10 + slide, spot.position.y + 6, spot.size.x - 20 - slide, tall), Color(Art.COATS[guest.seed % Art.COATS.size()]), true)
		_draw_order(guest, Rect2(spot.position.x + 6, spot.position.y + tall + 8, spot.size.x - 12, spot.size.y - tall - 20))
		if not on.relaxed:
			var left: float = guest.wait / guest.most
			on.meter(Rect2(spot.position.x + 6, spot.end.y - 10, spot.size.x - 12, 6), left, on.tint.good.lerp(on.tint.bad, clampf(1.3 - left * 1.6, 0.0, 1.0)))
	# The timetable.
	var board := Rect2(spot.end.x + 6, door.position.y, door.end.x - spot.end.x - 6, door.size.y) if on.upright else Rect2(door.position.x, spot.end.y + 6, door.size.x, door.end.y - spot.end.y - 6)
	on.box(board, Color("14110f"), on.tint.brass, 2)
	on.words(Rect2(board.position + Vector2(6, 3), Vector2(board.size.x - 12, 16)), "Then", 12, Color("ffcf7a"))
	var row := (board.size.y - 22) / 3.0
	for i in mini(3, _coming.size()):
		var y := board.position.y + 19 + i * row
		var due := maxf(0.0, _coming[i].due)
		on.words(Rect2(board.position.x + 7, y, 34, row), "%d s" % int(ceil(due)), 14, Color("ffcf7a"))
		var cell: float = (board.size.x - 46) / 3.0
		var n := 0
		for tea in _coming[i].lines:
			var x := board.position.x + 43 + n * cell
			Art.leaf(on, tea, Vector2(x + 8, y + row * 0.5), 7.5, _facts(tea).colour)
			on.words(Rect2(x + 18, y, cell - 18, row), str(_coming[i].lines[tea]), 15, Color("f6ead2"))
			n += 1


func _draw_shelf(shelf: Rect2) -> void:
	on.box(shelf, Color(on.tint.floor, 0.95), Color(on.tint.brass, 0.7))
	on.draw_rect(Rect2(shelf.position.x + 4, shelf.end.y - 8, shelf.size.x - 8, 4), on.tint.brass.darkened(0.3))
	if plan.mode == "rail":
		var most := _shelf()
		var cell := (shelf.size.x - 12) / most
		for i in most:
			var at := Vector2(shelf.position.x + 6 + (i + 0.5) * cell, shelf.position.y + shelf.size.y * 0.42)
			if i < _stock.size():
				var tea: String = _stock[i].tea
				on.box(Rect2(at - Vector2(minf(cell * 0.4, 13), 17), Vector2(minf(cell * 0.8, 26), 38)), _facts(tea).colour, on.tint.brass, 1.5, 5)
				Art.leaf(on, tea, at + Vector2(0, 2), minf(cell * 0.28, 9), Color("fff6e2"))
			else:
				on.box(Rect2(at - Vector2(minf(cell * 0.4, 13), 17), Vector2(minf(cell * 0.8, 26), 38)), Color.TRANSPARENT, Color(on.tint.ink, 0.22), 1.2, 5)
		return
	var part := (shelf.size.x - 8) / _teas.size()
	for i in _teas.size():
		var tea: String = _teas[i]
		var cups := _stock.filter(func(cup: Dictionary) -> bool: return cup.tea == tea)
		var x := shelf.position.x + 4 + i * part
		if i > 0:
			on.draw_line(Vector2(x, shelf.position.y + 6), Vector2(x, shelf.end.y - 10), Color(on.tint.ink, 0.25), 1)
		Art.leaf(on, tea, Vector2(x + 11, shelf.position.y + 13), 7, _facts(tea).colour)
		on.words(Rect2(x + 21, shelf.position.y + 3, part - 24, 19), "%d of %d" % [cups.size(), _shelf()], 13, on.tint.ink)
		for n in _shelf():
			var at := Vector2(x + (n + 0.5) * part / _shelf(), shelf.position.y + 37)
			var big := minf(part / _shelf() * 0.42, 9.0)
			if n < cups.size():
				var kept := _kept(cups[n])
				Art.cup(on, at, big, Color(_facts(tea).colour).lerp(Color("6b6257"), 1.0 - kept))
				if kept > 0.97:
					Art.steam(on, at - Vector2(0, big * 0.5), big * 0.9, 0.6)


func _draw_pot(index: int) -> void:
	var pot: Dictionary = _pots[index]
	var rect := _pot_rect(index)
	var ready: bool = pot.state == "ready"
	var in_band := false
	if pot.state == "heating":
		var band := _band(pot.tea)
		in_band = pot.heat >= band.x and pot.heat <= band.y
	var wanted: bool = ready and _wanted(pot.tea)
	var line: Color = on.tint.good if wanted or in_band else Color(on.tint.ink, 0.25)
	on.box(rect, Color(on.tint.panel, 0.86), line, 3.0 if wanted or in_band else 1.2)
	if on.focused("pot%d" % index):
		on.box(rect.grow(2), Color.TRANSPARENT, on.tint.ink, 3)
	var gauge := 30.0
	var label := 22.0
	var space := Rect2(rect.position + Vector2(4, 4), Vector2(rect.size.x - gauge - 8, rect.size.y - label - 8))
	var big := minf(space.size.x / 2.7, space.size.y / 2.3)
	var at := Vector2(space.position.x + space.size.x * 0.46, minf(space.end.y - big * 1.02, space.get_center().y + big * 0.25))
	var facts := _facts(pot.tea) if pot.state != "empty" else {"colour": Color.TRANSPARENT}
	if pot.state == "heating":
		Art.flame(on, Vector2(at.x, at.y + big * 1.08), big * 1.4)
	else:
		on.draw_rect(Rect2(at.x - big * 0.8, at.y + big * 0.86, big * 1.6, big * 0.1), on.tint.brass.darkened(0.45))
	var full: float = 0.0
	match pot.state:
		"heating", "steeping": full = 0.85
		"ready": full = 0.25 + 0.6 * float(pot.cups) / on.cups()
	var tea: Color = facts.colour if pot.state in ["steeping", "ready"] else Color("9fc8dd")
	Art.kettle(on, at, big, on.tint.kettle, tea, full, sin(on.clock * 22.0) * 0.02 if in_band else 0.0)
	if pot.state == "heating" and pot.heat > 60.0 or ready:
		Art.steam(on, at + Vector2(1.3, -0.6) * big, big * 0.6, 1.0)
	if pot.state != "empty":
		var leaves: PackedStringArray = pot.tea.split("+")
		for i in leaves.size():
			var spot := Vector2(space.position.x + 12 + i * 21, space.position.y + 12)
			on.draw_circle(spot, 11, Color(on.tint.back, 0.7))
			Art.leaf(on, leaves[i], spot, 7.5, Color(str(on.teas[leaves[i]].colour)))
	# The gauge: how hot, with the band this tea likes.
	var tube := Rect2(rect.end.x - gauge + 4, rect.position.y + 8, 15, rect.size.y - 16)
	on.box(tube, Color(on.tint.back, 0.85), Color(on.tint.ink, 0.3), 1, 7)
	if pot.state == "heating":
		var band := _band(pot.tea)
		var y := func(heat: float) -> float: return tube.end.y - clampf((heat - 20.0) / 85.0, 0.0, 1.0) * tube.size.y
		on.box(Rect2(tube.position.x, y.call(band.y), tube.size.x, y.call(band.x) - y.call(band.y)), on.tint.good, on.tint.ink, 1, 4)
		var needle: float = y.call(pot.heat)
		on.draw_colored_polygon(PackedVector2Array([Vector2(tube.position.x - 9, needle - 6), Vector2(tube.position.x + 4, needle), Vector2(tube.position.x - 9, needle + 6)]), on.tint.ink)
		on.draw_line(Vector2(tube.position.x, needle), Vector2(tube.end.x, needle), on.tint.ink, 2.5)
	elif pot.state == "steeping":
		var share: float = clampf(1.0 - pot.left / maxf(0.1, _facts(pot.tea).steep * pow(0.75, on.level("press"))), 0.0, 1.0)
		on.draw_arc(at + Vector2(0.05, 0.16) * big, big * 0.5, -PI / 2, -PI / 2 + TAU * share, 28, on.tint.steam, big * 0.12)
	elif ready:
		var fresh := _fresh(pot)
		on.box(Rect2(tube.position.x, tube.end.y - tube.size.y * fresh, tube.size.x, tube.size.y * fresh), on.tint.good.lerp(on.tint.bad, 1.0 - fresh), Color.TRANSPARENT, 1, 7)
	var text := ""
	match pot.state:
		"empty": text = "Empty" if _tea == "" else "Fill for %s" % str(_facts(_tea).name).to_lower()
		"heating": text = "Leaves in now!" if in_band else ("Heating: %s" % str(Contracts.HEATS[facts.heat][2]).to_lower() if pot.heat < _band(pot.tea).x else "Too hot!")
		"steeping": text = "Steeping %d s" % int(ceil(pot.left))
		"ready":
			var state := "" if _fresh(pot) > 0.99 else "Stewing: "
			text = "%s%s %d" % [state, "pour" if state != "" else "Pour", pot.cups] if wanted else "%s%d kept warm" % [state, pot.cups]
	on.words(Rect2(rect.position.x + 5, rect.end.y - label - 3, rect.size.x - gauge - 6, label), text, 14, on.tint.good if wanted or in_band else on.tint.ink, 0.5)


func _draw_jar(tea: String) -> void:
	var rect := Rect2()
	for b in on._buttons:
		if b.id == "tea" + tea:
			rect = b.rect
	if rect.size.x <= 0.0:
		return
	var facts := _facts(tea)
	var picked: bool = tea in _mix or tea == _tea
	on.box(rect, Color(facts.colour, 0.55).lerp(on.tint.panel, 0.45) if picked else Color(on.tint.card, 0.92), on.tint.ink if picked else Color(on.tint.ink, 0.25), 3.0 if picked else 1.2)
	if on.focused("tea" + tea):
		on.box(rect.grow(2), Color.TRANSPARENT, on.tint.ink, 3)
	var taste := str(on.teas[tea].taste) if plan.get("blend", false) else ""
	var heat := str(Contracts.HEATS[facts.heat][2]) + " water"
	if rect.size.x < 104.0 and rect.size.y > 72.0:
		# A narrow jar has its leaf over its label.
		var leaf := minf(rect.size.y * 0.15, 14.0)
		Art.leaf(on, tea, Vector2(rect.get_center().x, rect.position.y + leaf * 1.5), leaf, facts.colour)
		var label := Rect2(rect.position.x + 2, rect.position.y + leaf * 2.8, rect.size.x - 4, rect.size.y - leaf * 2.8 - 4)
		var rows := [str(facts.name), heat] if taste == "" else [str(facts.name), taste, heat]
		for i in rows.size():
			on.words(Rect2(label.position + Vector2(0, i * label.size.y / rows.size()), Vector2(label.size.x, label.size.y / rows.size())), rows[i], 15 if i == 0 else 13, on.tint.ink, 0.5)
		return
	var big := minf(rect.size.y * 0.24, 15.0)
	Art.leaf(on, tea, Vector2(rect.position.x + big * 1.5 + 2, rect.get_center().y), big, facts.colour)
	var words := Rect2(rect.position.x + big * 3 + 3, rect.position.y + 4, rect.size.x - big * 3 - 7, rect.size.y - 8)
	on.words(Rect2(words.position, Vector2(words.size.x, words.size.y * 0.55)), "%s: %s" % [facts.name, taste] if taste != "" else str(facts.name), 15, on.tint.ink, 0.0, 0.7)
	on.words(Rect2(words.position + Vector2(0, words.size.y * 0.55), Vector2(words.size.x, words.size.y * 0.45)), heat, 12.5, on.tint.ink, 0.0, 0.2)
