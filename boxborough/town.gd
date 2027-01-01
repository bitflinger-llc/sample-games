extends RefCounted
## One town, with nothing drawn: what stands where, what it all adds up to,
## and what happens each second. The board and the buttons only ask this.
##
## Every number comes from the `build.<id>` rules. A building gives `homes`,
## `food`, `jobs`, `joy`, `coins` or `sells`, and more or less of them for each
## neighbour named under `beside`. Neighbours share a side, never a corner.

const SIDES := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const KEYS := ["homes", "food", "jobs", "joy", "coins", "sells"]
const LAND := {"~": "water", "T": "trees", "^": "rock"}
const UNDO_MOST := 20

var size := 10
var built := {}            # Vector2i -> building id
var land := {}             # Vector2i -> "water", "trees" or "rock"
var coins := 0.0
var people := 0
var season := {}           # building id -> how much of its usual it gives
var strange: Array = []    # saved buildings this version doesn't know, kept as they were
var _undo: Array[Dictionary] = []
var _sums := {}


func start(board: int, chapter: Dictionary) -> void:
	size = board
	coins = float(chapter.get("coins", 40))
	people = int(chapter.get("people", 6))
	season = chapter.get("season", {})
	built.clear()
	land.clear()
	strange.clear()
	_undo.clear()
	var rows: Array = chapter.get("land", [])
	for y in rows.size():
		for x in str(rows[y]).length():
			var tile := Vector2i(x, y)
			if on_board(tile) and LAND.has(str(rows[y])[x]):
				land[tile] = LAND[str(rows[y])[x]]
	for entry in chapter.get("seed", []):
		var tile := Vector2i(int(entry[1]), int(entry[2]))
		if known(str(entry[0])) and why_not_here(str(entry[0]), tile) == "":
			built[tile] = str(entry[0])
	_sums = {}


func known(id: String) -> bool:
	return Variations.items().has(id) and Variations.rule("build." + id) is Dictionary


func facts(id: String) -> Dictionary:
	var found: Variant = Variations.rule("build." + id, {})
	return found if found is Dictionary else {}


func label(id: String) -> String:
	return str(facts(id).get("label", id.capitalize()))


## "a home", "an emporium", "trees": how a sentence names it.
func named(id: String) -> String:
	if not known(id):
		return id if id in ["water", "trees"] else "a " + id
	var plain := label(id).to_lower()
	return ("an " if plain.left(1) in "aeiou" else "a ") + plain


func _start(id: String) -> String:
	var words := named(id)
	return words.left(1).to_upper() + words.substr(1)


func on_board(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < size and tile.y < size


func what(tile: Vector2i) -> String:
	return built.get(tile, land.get(tile, ""))


func count(id: String) -> int:
	return built.values().count(id)


## The first few of a kind cost the same. After that each costs more than the
## one before it, so a big town still has to choose.
func price(id: String) -> int:
	return _risen(float(facts(id).get("cost", 0)), id)


func grow_price(id: String) -> int:
	var grows: Dictionary = facts(id).get("grows", {})
	return _risen(float(grows.get("cost", 0)), str(grows.get("to", "")))


func _risen(cost: float, id: String) -> int:
	var over := maxi(0, count(id) - int(Variations.rule("town.rise_after", 4)))
	return roundi(cost * (1.0 + float(Variations.rule("town.rise", 0.0)) * over))


func refund(id: String) -> int:
	return floori(float(facts(id).get("cost", 0)) * clampf(float(Variations.rule("town.refund", 0.5)), 0.0, 1.0))


# --- What the player may do. Each `why_not` is "" when it can be done. ------

func why_not_here(id: String, tile: Vector2i) -> String:
	if not on_board(tile):
		return "That is off the edge of town"
	if built.has(tile):
		return "There is already %s here" % named(built[tile])
	match land.get(tile, ""):
		"water": return "Nothing stands on water"
		"rock": return "The rock is too hard to build on"
		"trees": return "Trees grow here. Clear them first"
	var need := str(facts(id).get("needs", ""))
	if need != "" and not _touches(tile, need):
		return "%s has to stand beside %s" % [_start(id), named(need)]
	return ""


func why_not_build(id: String, tile: Vector2i) -> String:
	var why := why_not_here(id, tile)
	if why == "" and coins < price(id):
		return "%s costs %d coins. You have %d" % [_start(id), price(id), floori(coins)]
	return why


func build(id: String, tile: Vector2i) -> bool:
	if not known(id) or why_not_build(id, tile) != "":
		return false
	var paid := price(id)
	coins -= paid
	built[tile] = id
	_did({"tile": tile, "was": "", "spent": paid})
	return true


func why_not_clear(tile: Vector2i) -> String:
	if built.has(tile):
		return ""
	match land.get(tile, ""):
		"trees":
			var cost := int(Variations.rule("town.felling", 4))
			return "" if coins >= cost else "Clearing trees costs %d coins" % cost
		"water", "rock": return "The %s stays" % land[tile]
	return "There is nothing here to clear"


func clear(tile: Vector2i) -> bool:
	if why_not_clear(tile) != "":
		return false
	if built.has(tile):
		var back := refund(built[tile])
		_did({"tile": tile, "was": built[tile], "spent": -back})
		built.erase(tile)
		coins += back
	else:
		var cost := int(Variations.rule("town.felling", 4))
		_did({"tile": tile, "was": "trees", "spent": cost})
		land.erase(tile)
		coins -= cost
	_sums = {}
	return true


## Growing turns a building into a bigger one, if its neighbours suit it.
func why_not_grow(tile: Vector2i) -> String:
	if not built.has(tile):
		return "Choose a building to grow"
	var grows: Dictionary = facts(built[tile]).get("grows", {})
	if grows.is_empty() or not known(str(grows.get("to", ""))):
		return "%s doesn't grow any bigger" % _start(built[tile])
	var near: Array = grows.get("beside", [])
	if not near.is_empty() and not near.any(func(id: Variant) -> bool: return _touches(tile, str(id))):
		return "%s grows only beside %s" % [_start(built[tile]), " or ".join(near.map(func(id: Variant) -> String: return named(str(id))))]
	if coins < grow_price(built[tile]):
		return "Growing this costs %d coins. You have %d" % [grow_price(built[tile]), floori(coins)]
	return ""


func grow(tile: Vector2i) -> bool:
	if why_not_grow(tile) != "":
		return false
	var grows: Dictionary = facts(built[tile]).grows
	var paid := grow_price(built[tile])
	coins -= paid
	_did({"tile": tile, "was": built[tile], "spent": paid})
	built[tile] = str(grows.to)
	_sums = {}
	return true


func why_not_undo() -> String:
	if _undo.is_empty():
		return "There is nothing to undo"
	return "" if coins + int(_undo[-1].spent) >= 0 else "You have spent the coins that came back"


## Takes back the last thing done, and its coins. Returns the tile.
func undo() -> Vector2i:
	if why_not_undo() != "":
		return Vector2i(-1, -1)
	var last: Dictionary = _undo.pop_back()
	coins += int(last.spent)
	built.erase(last.tile)
	if last.was == "trees":
		land[last.tile] = "trees"
	elif last.was != "":
		built[last.tile] = last.was
	_sums = {}
	return last.tile


func _did(step: Dictionary) -> void:
	_undo.append(step)
	if _undo.size() > UNDO_MOST:
		_undo.pop_front()
	_sums = {}


# --- What it adds up to -----------------------------------------------------

func _touches(tile: Vector2i, id: String) -> bool:
	return SIDES.any(func(side: Vector2i) -> bool: return what(tile + side) == id)


## What the building on a tile gives, its neighbours counted.
func gives(tile: Vector2i) -> Dictionary:
	var out := {}
	var mine := facts(built[tile])
	var share := float(season.get(built[tile], 1.0))
	for key in KEYS:
		out[key] = float(mine.get(key, 0)) * share
	var beside: Dictionary = mine.get("beside", {})
	if not beside.is_empty():
		for side in SIDES:
			var extra: Dictionary = beside.get(what(tile + side), {})
			for key in extra:
				if out.has(key):
					out[key] += float(extra[key]) * share
	for key in ["homes", "food", "jobs", "sells"]:
		out[key] = maxf(0.0, out[key])
	return out


func sums() -> Dictionary:
	if _sums.is_empty():
		for key in KEYS:
			_sums[key] = 0.0
		for tile in built:
			var given := gives(tile)
			for key in KEYS:
				_sums[key] += given[key]
	return _sums


## What building here would change, neighbours and all.
func preview(id: String, tile: Vector2i) -> Dictionary:
	var before: Dictionary = sums().duplicate()
	var stood: Variant = built.get(tile)
	built[tile] = id
	_sums = {}
	var after: Dictionary = sums().duplicate()
	if stood == null:
		built.erase(tile)
	else:
		built[tile] = stood
	_sums = before
	var out := {}
	for key in KEYS:
		if not is_equal_approx(after[key], before[key]):
			out[key] = after[key] - before[key]
	return out


func room() -> int:
	return mini(int(sums().homes), int(sums().food))


func mood() -> float:
	return clampf(0.5 + 2.0 * sums().joy / maxf(1.0, people), 0.25, 1.0)


func workers() -> int:
	return mini(people, int(sums().jobs))


## Coins a second: wages, a little from everyone, trade between neighbours,
## and spare food sold at market. A cheerful town earns more. Each building
## past the first few costs a little to look after.
func income() -> float:
	var earned := workers() * float(Variations.rule("town.wage", 0.2)) + people * float(Variations.rule("town.tax", 0.05))
	if people > 0:
		earned += sums().coins
		earned += clampf(sums().food - people, 0.0, sums().sells) * float(Variations.rule("town.food_price", 0.15))
	var care := maxi(0, built.size() - int(Variations.rule("town.care_after", 14))) * float(Variations.rule("town.care", 0.0))
	return maxf(0.0, earned * mood() - care)


## A town on its last coins is helped until it can afford a home and a farm,
## so no town is ever past saving. Clearing gives back less than building
## costs, and help stops at a small sum, so neither can be farmed for coins.
func helped() -> bool:
	return income() < 1.0 and coins < float(Variations.rule("town.help", 60.0))


## One second passes.
func tick() -> void:
	var gap := room() - people
	people += signi(gap) * mini(absi(gap), maxi(1, ceili(absi(gap) / 8.0)))
	coins += 1.0 if helped() else income()


## Why nobody new is coming, or "" while they are.
func short_of() -> String:
	if people < room():
		return ""
	if int(sums().homes) <= int(sums().food):
		return "homes"
	return "food"


# --- Goals ------------------------------------------------------------------

## How far along a goal is, as [have, need]. A goal is an Array: its kind,
## anything the kind needs, and the number wanted.
func reach(goal: Array) -> Array:
	match str(goal[0]):
		"people": return [people, int(goal[1])]
		"homes", "food", "jobs": return [int(sums()[goal[0]]), int(goal[1])]
		"mood": return [int(mood() * 100.0), int(goal[1])]
		"coins": return [floori(coins), int(goal[1])]
		"income": return [floori(income()), int(goal[1])]
		"spare": return [maxi(0, int(sums().food) - people), int(goal[1])]
		"working": return [workers(), int(goal[1])]
		"built": return [count(str(goal[1])), int(goal[2])]
		"beside":
			var near := 0
			for tile in built:
				if built[tile] == str(goal[1]) and _touches(tile, str(goal[2])):
					near += 1
			return [near, int(goal[3])]
		"apart":
			var bad := 0
			for tile in built:
				if built[tile] == str(goal[1]) and _touches(tile, str(goal[2])):
					bad += 1
			return [0 if bad > 0 else 1, 1]
		"most": return [1 if count(str(goal[1])) <= int(goal[2]) else 0, 1]
		"trees": return [land.values().count("trees"), int(goal[1])]
		"leafy": return [_dwellings("trees"), int(goal[1])]
		"lit": return [_dwellings("lantern"), int(goal[1])]
		"around", "ringed":
			# The most of something round any one building of a kind.
			var best := 0
			for tile in built:
				if built[tile] == str(goal[1]):
					var round_it := 0
					for side in SIDES:
						var next := what(tile + side)
						if next == str(goal[2]) if goal[0] == "around" else _is_dwelling(next):
							round_it += 1
					best = maxi(best, round_it)
			return [best, int(goal[-1])]
	return [0, 1]


func _is_dwelling(id: String) -> bool:
	return float(facts(id).get("homes", 0)) > 0.0


func _dwellings(near: String) -> int:
	var found := 0
	for tile in built:
		if _is_dwelling(built[tile]) and _touches(tile, near):
			found += 1
	return found


func met(goals: Array) -> bool:
	return goals.all(func(goal: Array) -> bool:
		var now := reach(goal)
		return now[0] >= now[1])


# --- Keeping it -------------------------------------------------------------

func keep() -> Dictionary:
	var tiles: Array = []
	for tile in built:
		tiles.append([built[tile], tile.x, tile.y])
	var trees: Array = []
	for tile in land:
		if land[tile] == "trees":
			trees.append([tile.x, tile.y])
	return {"coins": coins, "people": people, "tiles": tiles, "trees": trees, "strange": strange.duplicate(true)}


## Puts a kept town back, over a freshly started one. Anything that doesn't
## fit the board is left out; a kind of building this game doesn't have is
## put aside and kept, in case the game it came from is played again.
func bring_back(kept: Dictionary) -> void:
	coins = clampf(_number(kept.get("coins"), coins), 0.0, 1.0e9)
	people = whole(kept.get("people"), people, 100000)
	built.clear()
	strange.clear()
	if kept.get("trees") is Array:
		var standing := {}
		for entry in kept.trees:
			if entry is Array and entry.size() == 2:
				standing[_tile(entry[0], entry[1])] = true
		for tile in land.keys():
			if land[tile] == "trees" and not standing.has(tile):
				land.erase(tile)
	for entry in (kept.get("tiles") if kept.get("tiles") is Array else []) + (kept.get("strange") if kept.get("strange") is Array else []):
		if not (entry is Array and entry.size() == 3 and entry[0] is String):
			continue
		var tile := _tile(entry[1], entry[2])
		if not on_board(tile) or built.has(tile) or land.has(tile):
			continue
		if known(entry[0]):
			built[tile] = entry[0]
		else:
			strange.append(entry)
	_undo.clear()
	_sums = {}


## A saved place on the board, or (-1, -1) for anything that isn't one. The
## numbers are looked at before they are made whole: a huge one would wrap round
## to a tile that is really there.
func _tile(x: Variant, y: Variant) -> Vector2i:
	var across := _number(x, -1.0)
	var down := _number(y, -1.0)
	if across != floorf(across) or down != floorf(down) or across < 0.0 or down < 0.0 or across >= size or down >= size:
		return Vector2i(-1, -1)
	return Vector2i(int(across), int(down))


## A saved count, kept between 0 and `most`.
static func whole(value: Variant, fallback: int, most: int) -> int:
	return int(clampf(_number(value, fallback), 0.0, most))


static func _number(value: Variant, fallback: float) -> float:
	return float(value) if (value is int or value is float) and is_finite(float(value)) else fallback
