extends RefCounted
## One room as the game understands it, with nothing drawn: what is wall,
## what is open, where the bookcases stand and what each lever has done.
## A room is rows of text plus `things`, a Dictionary from a letter on the map
## to what stands there. README-style reference: `offers` in variation.json.

const WAYS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## Things too solid to walk through.
const STANDS := ["lever", "mirror", "lantern", "crystal", "prism", "glyph", "book", "chime", "hourglass"]
## Of those, the ones low or thin enough for lamplight to pass.
const LOW := ["mirror", "lantern", "crystal", "prism"]
## What the act button works on.
const USES := ["lever", "mirror", "glyph", "book", "chime", "hourglass"]

var rows: Array = []
var things := {}
var squares := {}                    # letter -> Array[Vector2i]
var start := Vector2i.ZERO
var exit := Vector2i.ZERO
var page := Vector2i(-1, -1)
var keepsake := Vector2i(-1, -1)
var width := 0
var height := 0

# What changes while you play.
var shelves: Array[Vector2i] = []
var on := {}                         # letter -> bool: levers, runes, plates, crystals, doors, glows
var turned := {}                     # mirror letter -> true when it leans like a backslash
var left := {}                       # hourglass letter -> seconds of sand left
var said: Array = []                 # glyphs touched so far, in order
var answered := false                # the glyphs were touched in the right order
var has_page := false
var has_keepsake := false
var beams: Array = []                # [from, to] in squares, for drawing


func _init(room: Dictionary) -> void:
	rows = room.get("map", [])
	things = room.get("things", {})
	height = rows.size()
	for y in height:
		width = maxi(width, str(rows[y]).length())
		for x in str(rows[y]).length():
			var mark: String = str(rows[y])[x]
			var at := Vector2i(x, y)
			match mark:
				"P": start = at
				"E": exit = at
				"L": page = at
				"K": keepsake = at
				"S": shelves.append(at)
			if things.has(mark):
				if not squares.has(mark):
					squares[mark] = []
				squares[mark].append(at)
	for id in things:
		if kind(id) == "mirror" and str(things[id].get("lean", "/")) == "\\":
			turned[id] = true
	settle([start])


func kind(id: String) -> String:
	return str(things[id].get("kind", "")) if things.has(id) else ""


func mark(at: Vector2i) -> String:
	if at.y < 0 or at.y >= height or at.x < 0 or at.x >= str(rows[at.y]).length():
		return "#"
	return str(rows[at.y])[at.x]


## Whether a walker is stopped by this square. A bookcase stops wardens; you
## can push one, so `push` is asked first.
func solid(at: Vector2i) -> bool:
	var m := mark(at)
	if m == "#" or shelves.has(at):
		return true
	match kind(m):
		"door": return not on.get(m, false)
		"": return false
		var k: return k in STANDS


## Whether lamplight is stopped by this square.
func dark(at: Vector2i) -> bool:
	return solid(at) and not (kind(mark(at)) in LOW and not shelves.has(at))


## Whether standing here shows you to the whole house.
func lit(at: Vector2i) -> bool:
	var m := mark(at)
	return kind(m) == "glow" and not on.get(m, false)


func takes_shelf(at: Vector2i) -> bool:
	return not shelves.has(at) and (mark(at) in [".", " ", "~", "S"] or kind(mark(at)) == "plate")


## Pushes the bookcase at `at` one square `way`. False when it can't move.
func push(at: Vector2i, way: Vector2i) -> bool:
	var i := shelves.find(at)
	if i < 0 or not takes_shelf(at + way):
		return false
	shelves[i] = at + way
	return true


## What the act button would work on from `at`: the thing in the square you
## face, else any beside you. "" when there is nothing.
func usable(at: Vector2i, facing: Vector2i) -> String:
	for way in [facing] + WAYS:
		if way != Vector2i.ZERO and not shelves.has(at + way):
			var id := mark(at + way)
			if kind(id) in USES:
				return id
	return ""


## Works the thing `id`. Gives back what happened: "on", "off", "turned",
## "said", "answered", "wrong", "sand", or "" for things the house handles.
func use(id: String) -> String:
	match kind(id):
		"lever":
			on[id] = not on.get(id, false)
			return "on" if on[id] else "off"
		"mirror":
			if turned.has(id): turned.erase(id)
			else: turned[id] = true
			return "turned"
		"hourglass":
			left[id] = float(things[id].get("seconds", 10.0))
			return "sand"
		"glyph":
			if answered:
				return ""
			if said.has(id):
				said.clear()
				return "off"
			said.append(id)
			# Only a whole answer is judged, so a wrong one teaches nothing
			# about which touch was wrong.
			if said.size() < glyphs().size():
				return "said"
			for i in said.size():
				if int(things[said[i]].get("place", 0)) != i:
					said.clear()
					return "wrong"
			answered = true
			return "answered"
	return ""


func glyphs() -> Array:
	return things.keys().filter(func(id): return kind(id) == "glyph")


func holds(needs: Array) -> bool:
	for need in needs:
		var text := str(need)
		if text.begins_with("!") == is_on(text.trim_prefix("!")):
			return false
	return true


## Whether something a door can wait for has happened. `*` is the glyphs.
func is_on(id: String) -> bool:
	if id == "*":
		return answered
	if kind(id) == "hourglass":
		return left.get(id, 0.0) > 0.0
	return on.get(id, false)


## Works out plates, moonbeams, crystals, lights and doors from what stands
## where. `walkers` hold doors open so that none ever shuts on somebody; the
## first of them is you, who can also hold down a plate.
func settle(walkers: Array) -> void:
	for id in things:
		match kind(id):
			"plate":
				on[id] = squares.get(id, []).any(func(at): return shelves.has(at) or (not walkers.is_empty() and walkers[0] == at))
			"door", "glow", "crystal":
				on[id] = false
	for _again in 6:
		beams.clear()
		var struck := {}
		for id in things:
			if kind(id) == "lantern":
				for at in squares.get(id, []):
					_shine(at, WAYS["urdl".find(str(things[id].get("way", "r")))], struck, 0)
		var changed := false
		for id in things:
			var now: bool = on.get(id, false)
			match kind(id):
				"crystal":
					now = struck.has(id)
				"door":
					now = holds(things[id].get("when", [])) or squares.get(id, []).any(func(at): return walkers.has(at))
				"glow":
					now = holds(things[id].get("when", []))
			if now != on.get(id, false):
				on[id] = now
				changed = true
		if not changed:
			break


func _shine(from: Vector2i, way: Vector2i, struck: Dictionary, deep: int) -> void:
	var at := from
	for _step in 80:
		var next := at + way
		var id := mark(next)
		var k := kind(id)
		if id == "#" or shelves.has(next) or (k == "door" and not on.get(id, false)) or (k in STANDS and not k in LOW) or k == "lantern":
			beams.append([Vector2(from) + Vector2(0.5, 0.5), Vector2(at) + Vector2(0.5, 0.5) + Vector2(way) * 0.5])
			return
		at = next
		if k == "crystal":
			struck[id] = true
			beams.append([Vector2(from) + Vector2(0.5, 0.5), Vector2(at) + Vector2(0.5, 0.5)])
			return
		if k == "mirror" or k == "prism":
			beams.append([Vector2(from) + Vector2(0.5, 0.5), Vector2(at) + Vector2(0.5, 0.5)])
			var back: bool = turned.has(id) if k == "mirror" else str(things[id].get("lean", "/")) == "\\"
			var bent := Vector2i(way.y, way.x) if back else Vector2i(-way.y, -way.x)
			if deep > 6:
				return
			if k == "prism":
				_shine(at, way, struck, deep + 1)
			_shine(at, bent, struck, deep + 1)
			return


## Takes what lies in the square you stand on. Gives back "page",
## "keepsake", "rune" or "".
func pick(at: Vector2i) -> String:
	if at == page and not has_page:
		has_page = true
		return "page"
	if at == keepsake and not has_keepsake:
		has_keepsake = true
		return "keepsake"
	var id := mark(at)
	if kind(id) == "rune" and not on.get(id, false):
		on[id] = true
		return "rune"
	return ""


## Where the looking glass in this square comes out, or (-1, -1).
func through(at: Vector2i) -> Vector2i:
	var id := mark(at)
	if kind(id) != "glass":
		return Vector2i(-1, -1)
	return squares.get(str(things[id].get("to", "")), [Vector2i(-1, -1)])[0]


## The way on foot between two squares, for a warden who was called. Empty
## when there is none.
func route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came := {from: from}
	var todo: Array[Vector2i] = [from]
	var i := 0
	while i < todo.size():
		var at := todo[i]
		i += 1
		if at == to:
			var out: Array[Vector2i] = []
			while at != from:
				out.push_front(at)
				at = came[at]
			return out
		for step in WAYS:
			var next: Vector2i = at + step
			if not came.has(next) and not solid(next):
				came[next] = at
				todo.append(next)
	return []


## Everything that changes, to undo a move or to carry on from a save.
func snapshot() -> Dictionary:
	var pulled := []
	for id in things:
		if kind(id) in ["lever", "rune"] and on.get(id, false):
			pulled.append(id)
	return {"shelves": shelves.duplicate(), "pulled": pulled, "turned": turned.keys(), "answered": answered, "said": said.duplicate(), "page": has_page, "keepsake": has_keepsake}


## Puts a snapshot back. False, changing nothing, when it doesn't fit this
## room: a save from an older version, or one that was damaged.
func restore(from: Variant) -> bool:
	if not from is Dictionary:
		return false
	var cases: Variant = from.get("shelves")
	if not cases is Array or cases.size() != shelves.size():
		return false
	var seen := {}
	for at in cases:
		if not at is Vector2i or seen.has(at) or not (mark(at) in [".", " ", "~", "S"] or kind(mark(at)) == "plate"):
			return false
		seen[at] = true
	for list in ["pulled", "turned", "said"]:
		if not from.get(list) is Array:
			return false
	for id in from.pulled:
		if not kind(str(id)) in ["lever", "rune"]:
			return false
	for id in from.turned:
		if kind(str(id)) != "mirror":
			return false
	for id in from.said:
		if kind(str(id)) != "glyph":
			return false
	shelves.assign(cases)
	for id in things:
		if kind(id) in ["lever", "rune"]:
			on[id] = from.pulled.has(id)
	turned.clear()
	for id in from.turned:
		turned[str(id)] = true
	said = from.said.duplicate()
	answered = from.get("answered") is bool and from.answered
	has_page = from.get("page") is bool and from.page
	has_keepsake = from.get("keepsake") is bool and from.keepsake
	return true
