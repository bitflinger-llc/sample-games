extends RefCounted
## Stillwater House with no screen: the rooms, what is in them, what each
## thing does, and how each puzzle is solved. layer.gd draws it and turns
## touches and keys into `use` calls; the tests play it on its own.
##
## Two wings share the rooms and the controls. The study wing is the one this
## game plays. The sealed wing, which Stillwater Sealed turns on, has the same
## seven rooms with harder logic of their own: not the same answers recoloured.

const ROOMS := ["study", "library", "observatory", "clockwork", "gallery", "archive", "final"]
const TITLES := {"study": "The Study", "library": "The Library", "observatory": "The Observatory",
	"clockwork": "The Clockwork Room", "gallery": "The Gallery", "archive": "The Archive", "final": "The Front Door"}
const SHAPES := ["circle", "triangle", "square", "diamond", "cross"]
## Colours the books, tiles and seals use, with names to say beside them.
const PAINT := {"ruby": "e3386b", "citrine": "f6b93b", "aqua": "2ee6c5", "sapphire": "2f6bea",
	"amethyst": "7b4fe0", "emerald": "12a87e", "pearl": "f0ecfa"}
const POINTS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const POINT_NAMES := {"N": "north", "NE": "north-east", "E": "east", "SE": "south-east", "S": "south",
	"SW": "south-west", "W": "west", "NW": "north-west"}
const HEIGHTS := ["low", "middle", "high"]
## Which seal each room gives, and the words the front door uses for it.
const SEALS := {"library": "diamond", "observatory": "triangle", "clockwork": "circle", "gallery": "square", "archive": "cross"}
const SEAL_WORDS := {"library": "the missing book", "observatory": "the stars", "clockwork": "the clock",
	"gallery": "the mirror", "archive": "the count"}

var wing := "study"
var code: Array = [2, 0, 3]
var colours: Array = ["e3386b", "f6b93b", "2ee6c5", "2f6bea"]


func sealed() -> bool:
	return wing == "sealed"


## A dial colour's name: the nearest named jewel tone.
func colour_name(index: int) -> String:
	var want := Color(str(colours[posmod(index, colours.size())]))
	var best := "pearl"
	var gap := INF
	for name: String in PAINT:
		var c := Color(PAINT[name])
		var d := Vector3(c.r - want.r, c.g - want.g, c.b - want.b).length()
		if d < gap:
			gap = d
			best = name
	return best


## How a dial setting is said: shape and colour, never colour alone.
func dial_words(index: int) -> String:
	return "the %s %s" % [colour_name(index), SHAPES[posmod(index, colours.size()) % SHAPES.size()]]


# ----------------------------------------------------------------- content

func books() -> Array:
	if sealed():
		return [
			{"n": 1, "paint": "ruby", "shape": "circle"}, {"n": 2, "paint": "citrine", "shape": "square"},
			{"n": 3, "paint": "aqua", "shape": "triangle"}, {"n": 4, "paint": "sapphire", "shape": "diamond"},
			{"n": 5, "paint": "amethyst", "shape": "cross"}, {"n": 6, "paint": "emerald", "shape": "circle"},
			{"n": 7, "paint": "ruby", "shape": "square"}, {"n": 8, "paint": "pearl", "shape": "triangle"},
		]
	return [
		{"n": 1, "paint": "ruby", "shape": "circle"}, {"n": 2, "paint": "citrine", "shape": "triangle"},
		{"n": 3, "paint": "aqua", "shape": "square"}, {"n": 4, "paint": "sapphire", "shape": "diamond"},
		{"n": 5, "paint": "amethyst", "shape": "cross"}, {"n": 6, "paint": "emerald", "shape": "triangle"},
	]


## The catalogue: card A names books by colour and shape, card B by number.
func catalogue() -> Dictionary:
	if sealed():
		return {"a": [["ruby", "circle"], ["aqua", "triangle"], ["amethyst", "cross"], ["emerald", "circle"]], "b": [2, 4, 5]}
	return {"a": [["aqua", "square"], ["amethyst", "cross"], ["ruby", "circle"]], "b": [2, 5, 6]}


func catalogued(book: Dictionary) -> bool:
	var list := catalogue()
	return list.b.has(book.n) or list.a.any(func(pair: Array) -> bool: return pair[0] == book.paint and pair[1] == book.shape)


## The book that opens the way, worked out from the catalogue the way a
## player would, not stored.
func library_answer() -> int:
	var loose := books().filter(func(book: Dictionary) -> bool: return not catalogued(book))
	if not sealed():
		return loose[0].n if loose.size() == 1 else -1
	var shared := loose.filter(func(book: Dictionary) -> bool: return _shares_colour(book))
	return shared[0].n if shared.size() == 1 else -1


func _shares_colour(book: Dictionary) -> bool:
	for other: Dictionary in books():
		if other.n != book.n and catalogued(other) and other.paint == book.paint:
			return true
	return false


## The weathervane points this way, and the moon is in this window.
func sky() -> Dictionary:
	if sealed():
		return {"vane": "W", "moon": "middle"}
	return {"vane": "NE", "moon": "high"}


func observatory_answer() -> Array:
	var at: Dictionary = sky()
	if sealed():
		return [POINTS[(POINTS.find(at.vane) + 4) % 8], HEIGHTS[HEIGHTS.find(at.moon) - 1]]
	return [at.vane, at.moon]


func levers() -> Array:
	return ["circle", "triangle", "square", "diamond", "cross"] if sealed() else ["circle", "triangle", "square", "diamond"]


## Each rule takes an order (an array of shapes) and says whether it holds.
func lever_rules() -> Array:
	var at := func(order: Array, shape: String) -> int: return order.find(shape)
	if sealed():
		return [
			["The cross is pulled in the middle.", func(o: Array) -> bool: return at.call(o, "cross") == 2],
			["The diamond is pulled last.", func(o: Array) -> bool: return at.call(o, "diamond") == 4],
			["The triangle is pulled just before or just after the cross.", func(o: Array) -> bool: return absi(at.call(o, "triangle") - at.call(o, "cross")) == 1],
			["The circle comes before the square, but not straight before it.", func(o: Array) -> bool: return at.call(o, "circle") < at.call(o, "square") - 1],
		]
	return [
		["The circle is pulled first.", func(o: Array) -> bool: return at.call(o, "circle") == 0],
		["The square is pulled straight after the triangle.", func(o: Array) -> bool: return at.call(o, "square") == at.call(o, "triangle") + 1],
		["The diamond is not pulled last.", func(o: Array) -> bool: return at.call(o, "diamond") != 3],
	]


## Every order that keeps every rule. The puzzle is fair when there is one.
func lever_orders() -> Array:
	var out := []
	for order: Array in _orders(levers()):
		if lever_rules().all(func(rule: Array) -> bool: return rule[1].call(order)):
			out.append(order)
	return out


static func _orders(items: Array) -> Array:
	if items.size() <= 1:
		return [items.duplicate()]
	var out := []
	for i in items.size():
		var rest := items.duplicate()
		var first: Variant = rest.pop_at(i)
		for tail: Array in _orders(rest):
			out.append([first] + tail)
	return out


func painting() -> Array:
	if sealed():
		return [[1, 0, 0, 0], [1, 1, 0, 0], [0, 1, 0, 1], [0, 0, 1, 1]]
	return [[1, 0, 0], [1, 1, 0], [0, 1, 1]]


## What the tiles must show: the painting as the mirror (study wing) or the
## still pool under it (sealed wing) would show it.
func gallery_answer() -> Array:
	var out := []
	for row: Array in painting():
		out.append(row.duplicate())
	if sealed():
		out.reverse()
	else:
		for row: Array in out:
			row.reverse()
	return out


func drawers() -> Array:
	return [3, 5, 2, 6, 4, 1, 5, 3] if sealed() else [3, 5, 2, 4, 6, 1]


## The ledger, as it was written before one drawer was misfiled.
func ledger() -> Array:
	if sealed():
		# Each line is the pair of drawers and what the two hold between them.
		var meant := [3, 5, 2, 6, 7, 1, 5, 3]   # drawer 5 should hold 7
		var out := []
		for i in meant.size():
			out.append([i, (i + 1) % meant.size(), meant[i] + meant[(i + 1) % meant.size()]])
		return out
	return [3, 5, 4, 4, 6, 1]                  # drawer 3 should hold 4


## The misfiled drawer, worked out from the counts and the ledger.
func archive_answer() -> int:
	var held := drawers()
	var lines := ledger()
	if not sealed():
		var off := range(held.size()).filter(func(i: int) -> bool: return held[i] != lines[i])
		return off[0] if off.size() == 1 else -1
	var wrong := {}
	for line: Array in lines:
		if held[line[0]] + held[line[1]] != line[2]:
			wrong[line[0]] = wrong.get(line[0], 0) + 1
			wrong[line[1]] = wrong.get(line[1], 0) + 1
	var twice := wrong.keys().filter(func(i: int) -> bool: return wrong[i] == 2)
	return twice[0] if twice.size() == 1 else -1


## The front door's rules about where each room's seal goes, left to right.
func door_rules() -> Array:
	var at := func(order: Array, room: String) -> int: return order.find(room)
	if sealed():
		return [
			["The count's seal is at the left end.", func(o: Array) -> bool: return at.call(o, "archive") == 0],
			["The clock's seal is right next to the count's.", func(o: Array) -> bool: return absi(at.call(o, "clockwork") - at.call(o, "archive")) == 1],
			["The stars' seal is somewhere between the clock's and the mirror's.", func(o: Array) -> bool: return _between(at.call(o, "observatory"), at.call(o, "clockwork"), at.call(o, "gallery"))],
			["The stars' seal is right next to the clock's.", func(o: Array) -> bool: return absi(at.call(o, "observatory") - at.call(o, "clockwork")) == 1],
			["The missing book's seal is not at the right end.", func(o: Array) -> bool: return at.call(o, "library") != 4],
		]
	return [
		["From the left: what the stars gave, what the clock gave, what the mirror gave, what the missing book gave, and what the count gave.",
			func(o: Array) -> bool: return o == ["observatory", "clockwork", "gallery", "library", "archive"]],
	]


static func _between(x: int, a: int, b: int) -> bool:
	return mini(a, b) < x and x < maxi(a, b)


func door_orders() -> Array:
	var out := []
	for order: Array in _orders(SEALS.keys()):
		if door_rules().all(func(rule: Array) -> bool: return rule[1].call(order)):
			out.append(order)
	return out


# ----------------------------------------------------------------- rooms

## A room as it is when you first walk in.
func fresh(room: String) -> Dictionary:
	match room:
		"study":
			return {"dials": [0, 0, 0], "curtain": false, "lamp": false, "open": false, "key": false, "out": false}
		"library":
			return {"pulled": -1, "out": false}
		"observatory":
			return {"bearing": 0, "height": 0, "seen": false, "out": false}
		"clockwork":
			return {"pulled": [], "out": false}
		"gallery":
			var n: int = painting().size()
			var tiles := []
			for r in n:
				var row := []
				row.resize(n)
				row.fill(0)
				tiles.append(row)
			return {"tiles": tiles, "out": false}
		"archive":
			return {"opened": [], "found": false, "out": false}
		"final":
			return {"sockets": ["", "", "", "", ""], "out": false}
	return {}


## The first thing a room asks, shown when you walk in.
func goal(room: String) -> String:
	match room:
		"study": return "Find the key to the study door. The cabinet on this wall wants three dials set right."
		"library": return "One book is the latch for the next door. The catalogue knows every book but that one." if not sealed() \
			else "Two books are missing from the catalogue. Only one of them is the latch."
		"observatory": return "Aim the telescope at the Lantern, the brightest star tonight. The chart says where to look."
		"clockwork": return "Pull the levers in the order the plaque gives. A wrong pull resets the clock."
		"gallery": return "Set the tiles to match the painting as the mirror shows it." if not sealed() \
			else "Set the tiles to match the painting as the still pool under it shows it."
		"archive": return "One drawer is misfiled. Count what each holds and check the ledger."
		"final": return "Set the five seals you found into the front door, in the order its plaque gives."
	return ""


## Three hints for each room, each saying more than the last. Optional.
func hints(room: String) -> Array:
	var s := sealed()
	match room:
		"study":
			return ["Look all the way round: something on each wall belongs to the puzzle.",
				"The painting is behind the curtain, and the lamp shows a card on the desk.",
				("The painting gives the first and last dials. The card says how far round the dial the middle one is from the last." if s
					else "The painting gives the first two dials and the card the third. Pull the handle when all three are set.")]
		"library":
			return ["Read both catalogue cards: one goes by colour and shape, the other by number.",
				"Touch each book to read its spine, and tick off every book either card names.",
				("Two books are named by neither card. Pull the one whose colour another, catalogued book shares." if s
					else "Exactly one book is named by neither card. Pull that one.")]
		"observatory":
			return ["The chart on the far wall tells you what to look for.",
				("The vane in the east window points into the wind. The Lantern is the other way." if s
					else "The vane in the east window shows the bearing."),
				("The moon is in one of the three south windows. Set the height one notch below it." if s
					else "The moon is in one of the three south windows. Set the same height, then look.")]
		"clockwork":
			return ["Read the plaque, then work out the order before you pull anything.",
				("Start with the rules that fix a place: the middle and the end." if s else "The first lever is given. The square and triangle stay together."),
				("Only one place is left for the triangle that keeps the circle and square apart." if s
					else "If the diamond can't go last, the triangle and square must.")]
		"gallery":
			return ["Touch the painting to see it in your notebook.",
				("A pool turns a picture upside down: the top row becomes the bottom." if s
					else "A mirror swaps left and right: the left column becomes the right."),
				"Light a tile by touching it. The panel opens by itself when it is right."]
		"archive":
			return ["Open every drawer once. Your notebook keeps the counts.",
				("Each ledger line adds two neighbouring drawers. Drawer 8's neighbour is drawer 1." if s
					else "Each ledger line gives one drawer's count."),
				("A misfiled drawer spoils both lines it is in. Search the drawer in two wrong lines." if s
					else "Search the drawer whose count doesn't match its line.")]
		"final":
			return ["Each room gave you a seal. Your notebook says which.",
				("Place the count's seal first, then work along from there." if s else "The plaque reads left to right."),
				"Touch a socket to try each seal you hold in it."]
	return []


## Every thing in a room, where it stands, and what kind it is. `wall` is 0
## north, 1 east, 2 south, 3 west; `u` runs left to right across the wall as
## you face it; `y` is height. `act` says a touch acts at once; otherwise the
## first touch only looks and the second does it.
func things(room: String) -> Array:
	var out: Array = []
	match room:
		"study":
			for i in 3:
				out.append({"id": "dial%d" % i, "wall": 0, "u": -0.9 + i * 0.9, "y": 1.55, "kind": "dial", "act": true})
			out.append({"id": "handle", "wall": 0, "u": 1.75, "y": 1.3, "kind": "handle"})
			out.append({"id": "dialring", "wall": 0, "u": 0.0, "y": 2.55, "kind": "plaque", "act": true})
			out.append({"id": "curtain", "wall": 1, "u": 0.0, "y": 1.7, "kind": "curtain", "act": true})
			out.append({"id": "lamp", "wall": 2, "u": -0.8, "y": 1.25, "kind": "lamp", "act": true})
			out.append({"id": "card", "wall": 2, "u": 0.6, "y": 1.0, "kind": "card", "act": true})
		"library":
			var list := books()
			for i in list.size():
				var spread := 3.6 / list.size()
				out.append({"id": "book%d" % list[i].n, "wall": 0, "u": -1.8 + spread * (i + 0.5), "y": 1.45, "kind": "book", "book": list[i]})
			out.append({"id": "cardA", "wall": 2, "u": -0.8, "y": 1.1, "kind": "note", "act": true})
			out.append({"id": "cardB", "wall": 1, "u": 0.0, "y": 1.6, "kind": "note", "act": true})
			if sealed():
				out.append({"id": "slip", "wall": 2, "u": 0.8, "y": 1.1, "kind": "note", "act": true})
		"observatory":
			out.append({"id": "bearing", "wall": 0, "u": -1.0, "y": 1.4, "kind": "wheel", "act": true})
			out.append({"id": "height", "wall": 0, "u": 0.2, "y": 1.4, "kind": "lever", "act": true})
			out.append({"id": "eyepiece", "wall": 0, "u": 1.4, "y": 1.5, "kind": "button"})
			out.append({"id": "vane", "wall": 1, "u": 0.0, "y": 1.9, "kind": "vane", "act": true})
			for i in 3:
				out.append({"id": "window%d" % i, "wall": 2, "u": -1.6 + i * 1.6, "y": 1.0 + i * 0.6, "kind": "window", "act": true})
			out.append({"id": "chart", "wall": 3, "u": -1.4, "y": 1.7, "kind": "note", "act": true})
		"clockwork":
			var list := levers()
			for i in list.size():
				out.append({"id": "lever_" + list[i], "wall": 0, "u": -1.6 + 3.2 * i / maxf(1.0, list.size() - 1), "y": 1.3, "kind": "pull", "shape": list[i], "act": true})
			out.append({"id": "plaque", "wall": 1, "u": 0.0, "y": 1.7, "kind": "note", "act": true})
		"gallery":
			var n: int = painting().size()
			for r in n:
				for c in n:
					var step := 2.0 / n
					out.append({"id": "tile%d_%d" % [r, c], "wall": 0, "u": -1.0 + step * (c + 0.5), "y": 2.55 - step * (r + 0.5), "kind": "tile", "r": r, "c": c, "act": true, "size": step * 0.86})
			out.append({"id": "painting", "wall": 1, "u": 0.0, "y": 1.7, "kind": "painting", "act": true})
			out.append({"id": "mirror" if not sealed() else "pool", "wall": 2, "u": 0.0, "y": 1.6 if not sealed() else 0.35, "kind": "mirror", "act": true})
			out.append({"id": "plaque", "wall": 3, "u": -1.4, "y": 1.6, "kind": "note", "act": true})
		"archive":
			var held := drawers()
			var across := 4 if held.size() > 6 else 3
			for i in held.size():
				out.append({"id": "drawer%d" % (i + 1), "wall": 0, "u": -1.5 + 3.0 * (i % across) / (across - 1), "y": 1.9 - 0.75 * floori(float(i) / across), "kind": "drawer", "n": i})
			out.append({"id": "ledger", "wall": 1, "u": 0.0, "y": 1.6, "kind": "note", "act": true})
		"final":
			for i in 5:
				out.append({"id": "socket%d" % i, "wall": 0, "u": -1.6 + i * 0.8, "y": 1.3, "kind": "socket", "act": true})
			out.append({"id": "plaque", "wall": 0, "u": 0.0, "y": 2.5, "kind": "note", "act": true})
	out.append({"id": "door", "wall": 3, "u": 1.5 if room != "final" else 0.0, "y": 1.25, "kind": "door", "room": room})
	return out


## What a note says, in full.
func note_text(room: String, thing: String) -> String:
	match [room, thing]:
		["study", "dialring"]:
			var names := []
			for i in colours.size():
				names.append(dial_words(i))
			return "Each turn moves a dial one step: %s, then round again." % ", ".join(names)
		["library", "cardA"]:
			var list: Array = catalogue().a.map(func(pair: Array) -> String: return "the %s %s" % pair)
			return "Catalogue, by look: %s." % ", ".join(list)
		["library", "cardB"]:
			return "Catalogue, by number: %s." % ", ".join(catalogue().b.map(func(n: int) -> String: return str(n)))
		["library", "slip"]:
			return "Pinned to the desk: \"Of the books nobody catalogued, the latch is the one whose colour a catalogued book shares.\""
		["observatory", "chart"]:
			return ("\"The Lantern stands opposite the wind. The vane points where the wind comes from. Aim one notch below the moon.\"" if sealed()
				else "\"The Lantern rises where the vane points, and as high as the moon.\"")
		["clockwork", "plaque"]:
			return " ".join(lever_rules().map(func(rule: Array) -> String: return rule[0]))
		["gallery", "plaque"]:
			return "\"Show the painting as the pool beneath it does.\"" if sealed() else "\"Show the painting as the mirror does.\""
		["archive", "ledger"]:
			if sealed():
				return "Ledger: " + "; ".join(ledger().map(func(line: Array) -> String: return "drawers %d and %d hold %d" % [line[0] + 1, line[1] + 1, line[2]])) + "."
			var lines := []
			for i in ledger().size():
				lines.append("drawer %d holds %d" % [i + 1, ledger()[i]])
			return "Ledger: " + "; ".join(lines) + "."
		["final", "plaque"]:
			return " ".join(door_rules().map(func(rule: Array) -> String: return rule[0]))
	return ""


## Does what touching `thing` does. `held` is the seals the player has, as
## room ids. Gives back what to say, a note for the notebook if any, and
## whether the room was solved, a seal given, or the door opened.
func use(room: String, state: Dictionary, thing: String, held: Array = []) -> Dictionary:
	var out := {"say": "", "note": "", "solved": false, "seal": "", "out": false, "changed": true}
	if thing == "door":
		if _solved(room, state):
			state.out = true
			out.out = true
			out.say = "The door swings open." if room != "final" else "The front door opens on the night air. You're out of Stillwater House."
		else:
			out.say = "The door won't open yet." if room != "final" else "The door's five sockets are still wrong or empty."
			out.changed = false
		return out
	var text := note_text(room, thing)
	if text != "" and not thing.begins_with("socket"):
		out.say = text
		out.note = text
		out.changed = false
		return out
	match room:
		"study": _study(state, thing, out)
		"library": _library(state, thing, out)
		"observatory": _observatory(state, thing, out)
		"clockwork": _clockwork(state, thing, out)
		"gallery": _gallery(state, thing, out)
		"archive": _archive(state, thing, out)
		"final": _final(state, thing, held, out)
	return out


## What a touch on `thing` would do, said before it is done. "" when the
## thing acts at once.
func look(room: String, state: Dictionary, thing: String) -> String:
	if thing == "door":
		return "The door out. Touch again to try it."
	match room:
		"study":
			if thing == "handle":
				return "The cabinet's brass handle. Touch again to pull it."
		"library":
			if not thing.begins_with("book"):
				return ""
			var n := int(thing.trim_prefix("book"))
			for book: Dictionary in books():
				if book.n == n:
					return "Book %d: the %s %s on its spine. Touch again to pull it." % [n, book.paint, book.shape]
		"observatory":
			if thing == "eyepiece":
				return "The telescope's eyepiece: %s, %s. Touch again to look." % [POINT_NAMES[POINTS[state.bearing]], HEIGHTS[state.height]]
		"archive":
			if not thing.begins_with("drawer"):
				return ""
			var i := int(thing.trim_prefix("drawer")) - 1
			if state.opened.has(i):
				return "Drawer %d holds %d. Touch again to search behind it." % [i + 1, drawers()[i]]
			return "Drawer %d. Touch again to open it." % [i + 1]
	return ""


func _solved(room: String, state: Dictionary) -> bool:
	match room:
		"study": return state.key
		"library": return state.pulled == library_answer()
		"observatory": return state.seen
		"clockwork": return state.pulled.size() == levers().size()
		"gallery": return state.tiles == gallery_answer()
		"archive": return state.found
		"final": return _sockets_right(state)
	return false


func solved(room: String, state: Dictionary) -> bool:
	return _solved(room, state)


func _study(state: Dictionary, thing: String, out: Dictionary) -> void:
	if thing.begins_with("dial"):
		if state.open:
			out.say = "The cabinet is open. The dials don't turn now."
			out.changed = false
			return
		var i := int(thing.right(1))
		state.dials[i] = (state.dials[i] + 1) % colours.size()
		out.say = "Dial %d: %s." % [i + 1, dial_words(state.dials[i])]
	elif thing == "handle":
		if state.open:
			if not state.key:
				state.key = true
				out.solved = true
				out.say = "You take the key from the cabinet."
			else:
				out.say = "The cabinet is empty."
				out.changed = false
		elif range(3).all(func(i: int) -> bool: return state.dials[i] == posmod(int(code[i]), colours.size())):
			state.open = true
			out.say = "The cabinet clicks open. A key lies inside. Touch the handle again to take it."
		else:
			out.say = "The handle won't move. The dials aren't right."
			out.changed = false
	elif thing == "curtain":
		state.curtain = true
		out.say = "Behind the curtain: a painting with three framed shapes."
		out.note = ("Painting: the first dial is %s and the last is %s. The middle frame is empty." % [dial_words(int(code[0])), dial_words(int(code[2]))] if sealed()
			else "Painting: the first dial is %s and the second is %s." % [dial_words(int(code[0])), dial_words(int(code[1]))])
	elif thing == "lamp":
		state.lamp = true
		out.say = "The lamp is lit. Something shows on the card on the desk."
	elif thing == "card":
		if not state.lamp:
			out.say = "A blank card. It's too dark to see anything on it."
			out.changed = false
		else:
			var steps := posmod(int(code[1]) - int(code[2]), colours.size())
			out.say = ("In lamplight the card reads: \"The middle dial sits %d step%s round from the last.\"" % [steps, "" if steps == 1 else "s"] if sealed()
				else "In lamplight the card shows the third dial: %s." % dial_words(int(code[2])))
			out.note = out.say


func _library(state: Dictionary, thing: String, out: Dictionary) -> void:
	var n := int(thing.trim_prefix("book"))
	if state.pulled == library_answer():
		out.say = "The latch is already open."
		out.changed = false
	elif n == library_answer():
		state.pulled = n
		out.solved = true
		out.seal = "library"
		out.say = "Book %d tips forward. Something clicks in the wall, and a diamond seal drops from behind the shelf. You take it." % n
	else:
		out.say = "Book %d slides back into place. Nothing happens." % n
		out.changed = false


func _observatory(state: Dictionary, thing: String, out: Dictionary) -> void:
	match thing:
		"bearing":
			state.bearing = (state.bearing + 1) % POINTS.size()
			out.say = "The telescope turns to the %s." % POINT_NAMES[POINTS[state.bearing]]
		"height":
			state.height = (state.height + 1) % HEIGHTS.size()
			out.say = "The telescope tilts: %s." % HEIGHTS[state.height]
		"vane":
			out.say = "Through the east window, the weathervane points %s." % POINT_NAMES[sky().vane]
			out.note = "Weathervane: points %s." % POINT_NAMES[sky().vane]
			out.changed = false
		"eyepiece":
			if state.seen:
				out.say = "The Lantern still blazes."
				out.changed = false
			elif [POINTS[state.bearing], HEIGHTS[state.height]] == observatory_answer():
				state.seen = true
				out.solved = true
				out.seal = "observatory"
				out.say = "The Lantern fills the eyepiece. The telescope's cap springs open: a triangle seal. You take it."
			else:
				out.say = "Only dark sky that way."
				out.changed = false
		_:
			if thing.begins_with("window"):
				var i := int(thing.right(1))
				var moon: bool = HEIGHTS[i] == sky().moon
				out.say = "The %s window%s." % [HEIGHTS[i], ": the moon is in it" if moon else ": stars, no moon"]
				if moon:
					out.note = "The moon is in the %s window." % HEIGHTS[i]
				out.changed = false


func _clockwork(state: Dictionary, thing: String, out: Dictionary) -> void:
	var shape := thing.trim_prefix("lever_")
	if state.pulled.size() == levers().size():
		out.say = "The clock is already running."
		out.changed = false
		return
	var want: Array = lever_orders()[0] if lever_orders().size() == 1 else []
	if want.is_empty():
		out.say = "The clockwork can't be solved."
		return
	if state.pulled.has(shape):
		out.say = "That lever is already down."
		out.changed = false
	elif want[state.pulled.size()] == shape:
		state.pulled.append(shape)
		if state.pulled.size() == want.size():
			out.solved = true
			out.seal = "clockwork"
			out.say = "The last lever drops and the clock starts. A circle seal rolls out of its case. You take it."
		else:
			out.say = "The %s lever locks down. The gears hold." % shape
	else:
		state.pulled = []
		out.say = "The %s lever grinds. The gears jam, and every lever springs back up." % shape


func _gallery(state: Dictionary, thing: String, out: Dictionary) -> void:
	if thing == "painting":
		var rows := []
		for row: Array in painting():
			rows.append(" ".join(row.map(func(v: int) -> String: return "lit" if v else "dark")))
		out.say = "The painting: a grid of lit and dark squares, row by row from the top."
		out.note = "Painting, row by row from the top: " + "; ".join(rows) + "."
		out.changed = false
	elif thing == "mirror" or thing == "pool":
		out.say = "The pool at your feet shows the room upside down." if sealed() else "The mirror shows the room with left and right swapped."
		out.changed = false
	elif thing.begins_with("tile"):
		if _solved("gallery", state):
			out.say = "The panel is open."
			out.changed = false
			return
		var parts := thing.trim_prefix("tile").split("_")
		var r := int(parts[0])
		var c := int(parts[1])
		state.tiles[r][c] = 1 - state.tiles[r][c]
		out.say = "Row %d, column %d: %s." % [r + 1, c + 1, "lit" if state.tiles[r][c] else "dark"]
		if _solved("gallery", state):
			out.solved = true
			out.seal = "gallery"
			out.say = "The tiles glow together and the panel slides open: a square seal. You take it."


func _archive(state: Dictionary, thing: String, out: Dictionary) -> void:
	var i := int(thing.trim_prefix("drawer")) - 1
	if not state.opened.has(i):
		state.opened.append(i)
		out.say = "Drawer %d slides out. It holds %d." % [i + 1, drawers()[i]]
		out.note = "Drawer %d holds %d." % [i + 1, drawers()[i]]
	elif state.found:
		out.say = "You already found what was misfiled."
		out.changed = false
	elif i == archive_answer():
		state.found = true
		out.solved = true
		out.seal = "archive"
		out.say = "Behind drawer %d, tucked where it shouldn't be: a cross seal. You take it." % [i + 1]
	else:
		out.say = "Nothing behind drawer %d." % [i + 1]
		out.changed = false


func _final(state: Dictionary, thing: String, held: Array, out: Dictionary) -> void:
	var i := int(thing.trim_prefix("socket"))
	if held.is_empty():
		out.say = "You have no seals to set."
		out.changed = false
		return
	if _solved("final", state):
		out.say = "The seals are set. The door is unlocked."
		out.changed = false
		return
	# Steps through the seals held that aren't in another socket, then empty.
	var free := held.filter(func(room: String) -> bool: return not state.sockets.has(room) or state.sockets[i] == room)
	var at := free.find(state.sockets[i])
	state.sockets[i] = free[at + 1] if at + 1 < free.size() else ""
	var room: String = state.sockets[i]
	out.say = "Socket %d: %s." % [i + 1, ("the %s seal, from %s" % [SEALS[room], TITLES[room].to_lower()]) if room != "" else "empty"]
	if _solved("final", state):
		out.solved = true
		out.say += " The bolts slide back. The front door is unlocked."


func _sockets_right(state: Dictionary) -> bool:
	var orders := door_orders()
	return orders.size() == 1 and state.sockets == orders[0]
