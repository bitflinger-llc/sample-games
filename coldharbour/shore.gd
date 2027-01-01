extends Control
## The shore: walking, gathering, making, hunger, cold, tides, weather and the
## night, for both ways to play. A place is a grid of tiles. Standing beside a
## thing gathers it, and a fire or a shelter goes where you stand.
## Keys: WASD or arrows walk, 1 to 9 make, E or space act, Escape for the menu.

const Art := preload("art.gd")
const Hud := preload("hud.gd")

const SAVE_VERSION := 1
const HEIGHTS := {"~": 0.0, "w": 0.0, ",": 0.4, ".": 0.6, "#": 1.0}
const BOONS := {"boots": "Iron boots", "coat": "Waxed coat", "lantern": "Lantern"}
const LOOKS := {"fish": ["fish", "9fc4d8"], "rope": ["rope", "d8c7a0"], "tea": ["pot", "a8d8c0"], "stew": ["pot", "c97b3c"], "lens": ["dot", "9fe3ee"]}
const PAD := 4                       # tiles of beach and sea round "One night"
const MARGIN := 14.0

var hud: Hud
var mode := ""                       # "", "classic" or "journey"
var _across := 20
var _down := 10
var _land: PackedStringArray = []    # one string a row, one letter a tile
var _you := Vector2.ZERO
var _facing := 1.0
var _moving := false
var _drift := Vector2.ZERO           # the boat's speed
var _things := {}                    # Vector2i -> {kind, back, work, node}
var _places := {}                    # id -> {at, facts, stage, have, left, done, met, node}
var _fires: Array[Dictionary] = []   # {at, left, reach, node}
var _shelter := Vector2(-1, -1)
var _shelter_node: Node2D
var _held := {}
var _made := {}                      # recipe -> true, for tools you keep
var _boons := {}
var _fed := 1.0
var _warm := 1.0
var _clock := 0.0
var _night := false
var _over := false
var _torch := 0.0
var _ch := {}                        # the chapter's facts
var _at := 0                         # which chapter
var _step := 0
var _nights := 0
var _step_nights := 0
var _choice := ""
var _rung: Array = []
var _open := {}                      # gate -> true
var _load := ""                      # the crate you carry
var _follow := ""                    # who is following you
var _trail: Array[Vector2] = []
var _cast := {}                      # fishing: {bite, pull}
var _gust := {"wait": 14.0, "blow": 0.0, "way": Vector2.RIGHT}
var _wind := Vector2.RIGHT
var _cloud := 0.0
var _ate := false
var _lit := false                    # a fire has been lit in this chapter
var _spent := 0.0                    # seconds in this chapter
var _faints := 0
var _found: Array = []               # keepsakes found in this chapter
var _seed := 0
var _sure := {"what": "", "until": 0.0}
var _cards: Array = []               # cards waiting their turn
var _time := 0.0
var _since_snap := 0.0
var _good := {}                      # the last safe moment, to wake up in
var _fade := 0.0

# Kept between visits.
var _reached := 0
var _won := {}                       # chapter -> {found, faints, spent}
var _ends: Array = []
var _best := {"played": 0, "won": 0, "row": 0, "best_row": 0}
var _gentle := false
var _can_save := true

var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _wait_release := false           # keys held through a card don't walk

var _tint := {}
var _rng := RandomNumberGenerator.new()
var _world: Node2D
var _ground: ColorRect
var _actors: Node2D
var _you_node: Node2D
var _dark: ColorRect
var _fx: Control
var _cell := 40.0


## Something standing on the shore, drawn by whoever made it.
class Prop extends Node2D:
	var pen: Callable
	var live := false                # drawn again every frame
	func _draw() -> void:
		if pen.is_valid():
			pen.call(self)
	func _process(_delta: float) -> void:
		if live and visible:
			queue_redraw()


# --- Setting up -----------------------------------------------------------

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours := {"day": "6fa35c", "night": "1b2145", "you": "f0ecfa", "fire": "f6b93b", "shelter": "7b4fe0", "ink": "f0ecfa", "button": "4a3c96", "sand": "e6d3a3", "sea": "2f7f96"}
	colours.merge(Variations.rule("colours", {}), true)
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_world = Node2D.new()
	add_child(_world)
	_ground = ColorRect.new()
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.material = _shader(Art.GROUND)
	_world.add_child(_ground)
	_actors = Node2D.new()
	_actors.y_sort_enabled = true
	_world.add_child(_actors)
	_dark = ColorRect.new()
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.material = _shader(Art.DARK)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	hud = Hud.new()
	hud.ink = _tint.ink
	hud.button_colour = _tint.button
	add_child(hud)
	hud.craft_pressed.connect(func(recipe: String) -> void: _craft(recipe))
	hud.action_pressed.connect(func() -> void: _act())
	hud.menu_pressed.connect(_pause)
	hud.chosen.connect(_chosen)
	Variations.save_part("coldharbour", _keep)
	_restore(Variations.loaded("coldharbour"))
	_begin()                          # something to look at behind the title
	mode = ""
	_title()


func _shader(code: String) -> ShaderMaterial:
	var material_ := ShaderMaterial.new()
	material_.shader = Shader.new()
	material_.shader.code = code
	return material_


func _chapters() -> Array:
	return Variations.rule("chapters", [])


func _prop(at: Vector2, pen: Callable, live := false) -> Prop:
	var prop := Prop.new()
	prop.position = at
	prop.pen = pen
	prop.live = live
	_actors.add_child(prop)
	return prop


func _clear() -> void:
	for child in _actors.get_children():
		child.free()
	_things.clear()
	_places.clear()
	_fires.clear()
	_held.clear()
	_made.clear()
	_rung.clear()
	_open.clear()
	_trail.clear()
	_cast.clear()
	_found = []
	_shelter = Vector2(-1, -1)
	_shelter_node = null
	_fed = 1.0
	_warm = 1.0
	_clock = 0.0
	_night = false
	_over = false
	_torch = 0.0
	_step = 0
	_nights = 0
	_step_nights = 0
	_choice = ""
	_load = ""
	_follow = ""
	_drift = Vector2.ZERO
	_ate = false
	_lit = false
	_spent = 0.0
	_faints = 0
	_gust = {"wait": 14.0, "blow": 0.0, "way": Vector2.RIGHT}
	_sure = {"what": "", "until": 0.0}
	_let_go()
	_you_node = _prop(_you, _draw_you, true)


## Stops all walking: a finger or a key held from before doesn't count.
func _let_go() -> void:
	_stick_touch = -1
	_stick = Vector2.ZERO
	_wait_release = true


## One night: a random shore, two minutes, the same rules since 1.0.
func _begin() -> void:
	mode = "classic"
	_ch = {}
	var grid: Array = Variations.rule("shore.size")
	_across = int(grid[0])
	_down = int(grid[1])
	_land = []
	for y in _down:
		_land.append("g".repeat(_across))
	var seed_rule := int(Variations.rule("seed", 0))
	if seed_rule == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_rule
	_you = Vector2(_across, _down) / 2.0
	_clear()
	var known: Dictionary = Variations.rule("shore.things")
	for kind in known:
		for i in int(known[kind].get("many", 0)):
			for attempt in 20:
				var square := Vector2i(_rng.randi_range(0, _across - 1), _rng.randi_range(0, _down - 1))
				if not _things.has(square) and Vector2(square).distance_to(_you) > 2.0:
					_put(square, kind)
					break
	_paint()
	hud.say("Gather wood and stone, then build a fire or a shelter before dark", 8.0)


func _known() -> Dictionary:
	var known: Dictionary = (Variations.rule("shore.things") as Dictionary).duplicate()
	if mode == "journey":
		known.merge(Variations.rule("journey.things", {}))
	return known


## What can be made here, in key order. Owned tools leave the journey's list.
func _recipes() -> Dictionary:
	var out := {}
	if _ch.get("sail", false):
		return out
	var base: Dictionary = Variations.rule("recipes")
	for recipe in base:
		# `chapters` keeps a recipe to the chapters it names.
		if not base[recipe].has("chapters") or str(_ch.get("id", "")) in base[recipe].chapters:
			out[recipe] = base[recipe]
	if mode == "journey":
		var more: Dictionary = Variations.rule("journey.recipes", {})
		for recipe in _ch.get("recipes", []):
			if more.has(recipe) and not out.has(recipe):
				out[recipe] = more[recipe]
	return out


## Every recipe there is, for what an owned tool does.
func _every_recipe() -> Dictionary:
	var out: Dictionary = (Variations.rule("recipes") as Dictionary).duplicate()
	out.merge(Variations.rule("journey.recipes", {}))
	return out


func _put(square: Vector2i, kind: String) -> void:
	var facts: Dictionary = _known()[kind]
	var plain: String = ["peak", "block", "dot"][_known().keys().find(kind) % 3]
	var look := str(facts.get("shape", facts.get("look", plain)))
	var colour := Color(str(facts.get("colour", "f0ecfa")))
	var node := _prop(Vector2(square) + Vector2(0.5, 0.72), func(c: CanvasItem) -> void: Art.thing(c, look, colour))
	node.scale = Vector2.ONE * (1.25 if look == "tree" else 1.1)
	_things[square] = {"kind": kind, "back": 0.0, "work": 0.0, "node": node}


# --- The land -------------------------------------------------------------

func _tile(at: Vector2) -> String:
	var x := floori(at.x)
	var y := floori(at.y)
	if x < 0 or y < 0 or x >= _across or y >= _down:
		return "~" if _ch.get("sail", false) else "#"
	var letter := _land[y][x]
	var gates: Dictionary = _ch.get("gates", {})
	if gates.has(letter):
		return "p" if _open.has(letter) else str(gates[letter])
	return letter


func _solid(at: Vector2) -> bool:
	var letter := _tile(at)
	if _ch.get("sail", false):
		return letter == "#"
	return letter in ["#", "T", "~", "w"]


func _free(at: Vector2) -> bool:
	for off in [Vector2(-0.25, -0.15), Vector2(0.25, -0.15), Vector2(-0.25, 0.15), Vector2(0.25, 0.15)]:
		if _solid(at + off):
			return false
	return true


## 0 when the flats are dry, 1 at high water.
func _sea() -> float:
	if not _ch.has("tide"):
		return 0.0
	return 0.5 + 0.5 * cos(_clock_all() * TAU / float(_ch.tide))


func _clock_all() -> float:
	return _spent


func _wading() -> bool:
	return _tile(_you) == "," and _sea() > 0.55


## Whether the flats are dry, and for how many seconds that stays so.
func _tide() -> Array:
	var part := fposmod(_clock_all() / float(_ch.tide), 1.0)
	var out := acos(0.1) / TAU        # where _sea() passes 0.55
	if part < out:
		return [false, (out - part) * float(_ch.tide)]
	if part < 1.0 - out:
		return [true, (1.0 - out - part) * float(_ch.tide)]
	return [false, (1.0 + out - part) * float(_ch.tide)]


## Hands the ground shader each tile's height and kind.
func _paint() -> void:
	var pad := PAD if mode != "journey" else 0
	var wide := _across + pad * 2
	var high := _down + pad * 2
	var picture := Image.create(wide, high, false, Image.FORMAT_RGBA8)
	for y in high:
		for x in wide:
			var letter := "~"
			var at := Vector2i(x - pad, y - pad)
			if at.x >= 0 and at.y >= 0 and at.x < _across and at.y < _down:
				letter = _tile(Vector2(at))
			elif at.x >= -1 and at.y >= -1 and at.x <= _across and at.y <= _down:
				letter = "."
			var height: float = HEIGHTS.get(letter, 0.8)
			# "One night" is a grass island: its edge tiles are sand.
			picture.set_pixel(x, y, Color(height, 1.0 if letter == "m" else 0.0, 1.0 if letter == "p" else 0.0, 1.0 if letter == "T" else 0.0))
	_ground.position = -Vector2.ONE * (MARGIN + pad)
	_ground.size = Vector2(wide, high) + Vector2.ONE * MARGIN * 2.0
	var ground: ShaderMaterial = _ground.material
	ground.set_shader_parameter("mask", ImageTexture.create_from_image(picture))
	ground.set_shader_parameter("grid", Vector2(wide, high))
	ground.set_shader_parameter("margin", MARGIN)
	ground.set_shader_parameter("grass", _tint.day)
	ground.set_shader_parameter("sand", _tint.sand)
	ground.set_shader_parameter("water", _tint.sea)


# --- The journey ----------------------------------------------------------

## Sets a chapter up from the start. `from` is a moment kept earlier.
func _enter(index: int, from := {}) -> void:
	mode = "journey"
	hud.say("", 0.0)
	_at = clampi(index, 0, _chapters().size() - 1)
	_ch = _chapters()[_at]
	var tools := {} if from.is_empty() else _made.duplicate()
	if from.is_empty():
		for recipe in _tools_kept:    # a meal made last time isn't made this time
			if _is_tool(_every_recipe().get(recipe, {})):
				tools[recipe] = true
	var twice := 2                    # each letter of a map is two tiles across
	var rows: Array = _ch.map
	_across = str(rows[0]).length() * twice
	_down = rows.size() * twice
	_land = []
	var spots := {}
	var gates: Dictionary = _ch.get("gates", {})
	var facts: Dictionary = _ch.get("places", {})
	for y in rows.size():
		var row := ""
		for x in str(rows[y]).length():
			var letter := str(rows[y])[x]
			if letter == "S" or facts.has(letter):
				spots[letter] = Vector2(x + 0.5, y + 0.5) * twice
				letter = "~" if _ch.get("sail", false) else str(facts.get(letter, {}).get("on", "g"))
			row += letter.repeat(twice)
		for again in twice:
			_land.append(row)
	_you = spots.get("S", Vector2(_across, _down) / 2.0)
	_seed = int(from.get("seed", 0))
	if _seed == 0:
		_seed = int(Variations.rule("seed", 0))
		if _seed == 0:
			_rng.randomize()
			_seed = _rng.randi_range(1, 1 << 30)
	_rng.seed = _seed
	_clear()
	_made = tools
	_fed = float(_ch.get("fed", 0.9))
	for id in facts:
		_add_place(id, spots.get(id, _you))
	_scatter()
	for y in _down:
		for x in _across:
			if _land[y][x] == "T" and (x + y) % 2 == 0:
				var tall := 0.95 + _rng.randf() * 0.35
				var green := (_tint.day as Color).darkened(0.35 + _rng.randf() * 0.12).lerp(Color("1f5a56"), 0.45)
				_prop(Vector2(x + 0.5 + _rng.randf_range(-0.2, 0.2), y + 0.9), func(c: CanvasItem) -> void: Art.pine(c, tall, green)).scale = Vector2.ONE * 1.55
	_place_keepsakes()
	_wind = Vector2.RIGHT
	if _ch.get("dark", false):
		_clock = float(_ch.get("day", 1.0))
		_night = true
	_since_snap = 0.0
	if not from.is_empty():
		_recall(from)
	_paint()
	for id in _places:
		_places[id].node.visible = _place_shown(id)
	if from.is_empty():
		var lines: Array = _ch.get("open", [])
		_ask("%d. %s" % [_at + 1, _ch.name], lines, [["go", "Begin"]])
		_snap()
		Variations.emit_event("chapter.began", {"id": str(_ch.id)})
		_save()


var _tools_kept := {}                # tools carried from chapter to chapter


func _add_place(id: String, at: Vector2) -> void:
	var facts: Dictionary = _ch.places[id]
	var place := {"at": at, "facts": facts, "stage": 0, "have": {}, "left": 0.0, "done": false, "met": false, "node": null}
	_places[id] = place
	var look := str(facts.get("look", ""))
	var live: bool = look in ["signal", "shoal", "buoy"] or facts.has("burns") or facts.kind in ["person", "chooser", "lost"]
	place.node = _prop(at + Vector2(0, 0.3), func(c: CanvasItem) -> void:
		if look != "":
			Art.place(c, look, _along(place), float(place.left) if facts.kind != "stone" else float(id in _rung), _time, str(facts.get("mark", "")))
		if facts.kind == "lost" or facts.kind == "chooser":
			Art.person(c, Color(str(facts.get("coat", "5a8fc4"))), _time, _follow == id and _moving, -1.0)
		elif facts.kind == "person":
			c.draw_set_transform(Vector2(0.95, 0.25))
			Art.person(c, Color(str(facts.get("coat", "5a8fc4"))), 0.0, false, -1.0)
			c.draw_set_transform(Vector2.ZERO), live)
	if facts.kind == "sight" or look in ["hut", "house"]:
		place.node.position = at


## How built a place is, from 0 to 1.
func _along(place: Dictionary) -> float:
	if place.done or place.facts.kind in ["hall"]:
		return 1.0
	var stages := _stages(place)
	if stages.is_empty():
		return 0.0
	var need := 0.0
	var have := 0.0
	var stage := mini(place.stage, stages.size() - 1)
	for thing in stages[stage]:
		need += float(stages[stage][thing])
		have += float(place.have.get(thing, 0))
	return (stage + have / maxf(need, 1.0)) / stages.size()


func _stages(place: Dictionary) -> Array:
	return place.facts.get("stages", [place.facts.needs] if place.facts.has("needs") else [])


## A place that belongs to a choice shows only once that choice is made.
func _place_shown(id: String) -> bool:
	var facts: Dictionary = _places[id].facts
	if facts.has("if") and facts["if"] != _choice:
		return false
	return not (facts.kind == "crate" and _places[id].done) and not (facts.kind == "lost" and _places[id].done)


## Every tile you can walk to from the start, with the gates as they are.
func _reach_from(start: Vector2i, gates_open: bool) -> Dictionary:
	var seen := {start: true}
	var line: Array[Vector2i] = [start]
	var gates: Dictionary = _ch.get("gates", {})
	while not line.is_empty():
		var here: Vector2i = line.pop_back()
		for way in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = here + way
			if seen.has(next) or next.x < 0 or next.y < 0 or next.x >= _across or next.y >= _down:
				continue
			var letter := _land[next.y][next.x]
			if gates.has(letter) and not gates_open:
				continue
			if letter in ["#", "T", "~", "w"]:
				continue
			seen[next] = true
			line.append(next)
	return seen


## Lays out what grows here. Two thirds of each kind is on this side of any
## gate, so a chapter never needs something you can't get to yet, and all of
## it grows back.
func _scatter() -> void:
	if _ch.get("sail", false):
		return
	var near := _reach_from(Vector2i(_you), false)
	var all := _reach_from(Vector2i(_you), true)
	var many: Dictionary = _ch.get("things", {}).duplicate()
	var known := _known()
	var base: Dictionary = Variations.rule("shore.things")
	for kind in base:                 # what a child added grows here too
		if not many.has(kind):
			many[kind] = int(base[kind].get("many", 0))
	for kind in many:
		if not known.has(kind):
			continue
		var zone := str(known[kind].get("zone", "g"))
		var close := int(_ch.get("close", {}).get(kind, 0))
		for i in int(many[kind]):
			var ground: Dictionary = near if i < ceili(int(many[kind]) * 0.66) else all
			var fits := _squares(ground, zone)
			if i < close:
				var by := fits.filter(func(square: Vector2i) -> bool: return (Vector2(square) + Vector2(0.5, 0.5)).distance_to(_you) < 5.0)
				fits = by if not by.is_empty() else fits
			if fits.is_empty():
				fits = _squares(all, zone)
			if fits.is_empty():
				fits = _squares(near, "g")
			if not fits.is_empty():
				_put(fits[_rng.randi_range(0, fits.size() - 1)], kind)


func _squares(ground: Dictionary, zone: String) -> Array:
	var out := []
	for square in ground:
		if not _land[square.y][square.x] in zone:
			continue
		if Vector2(square).distance_to(_you) < 2.0 or _things.has(square):
			continue
		var crowded := false
		for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			crowded = crowded or _things.has(square + side)
		for id in _places:
			crowded = crowded or _places[id].at.distance_to(Vector2(square) + Vector2(0.5, 0.5)) < 2.0
		if not crowded:
			out.append(square)
	return out


## Three shells in each chapter, off the way, for anyone who looks.
func _place_keepsakes() -> void:
	if _ch.get("sail", false):
		return
	var far := []
	for square in _reach_from(Vector2i(_you), true):
		if Vector2(square).distance_to(_you) > 9.0 and not _things.has(square) and _land[square.y][square.x] in "g.":
			far.append(square)
	for i in 3:
		if far.is_empty():
			return
		var square: Vector2i = far[_rng.randi_range(0, far.size() - 1)]
		var at := Vector2(square) + Vector2(0.5, 0.5)
		far = far.filter(func(other: Vector2i) -> bool: return Vector2(other).distance_to(at) > 8.0)
		var id := "keepsake%d" % i
		_places[id] = {"at": at, "facts": {"kind": "keepsake", "look": "keepsake", "name": ""}, "stage": 0, "have": {}, "left": 0.0, "done": false, "met": false}
		_places[id].node = _prop(at + Vector2(0, 0.2), func(c: CanvasItem) -> void: Art.place(c, "keepsake", 0.0, 0.0, _time), true)


func _goals() -> Array:
	return (_ch.get("goals", []) as Array).filter(func(goal: Dictionary) -> bool: return not goal.has("if") or goal["if"] == _choice)


func _goal() -> Dictionary:
	var goals := _goals()
	return goals[_step] if mode == "journey" and _step < goals.size() else {}


## A goal's parts as [words, met].
func _parts(goal: Dictionary) -> Array:
	var out := []
	for want in goal.get("want", []):
		match str(want[0]):
			"have":
				var have := int(_held.get(want[1], 0))
				out.append(["%s %d of %d" % [str(want[1]).capitalize(), mini(have, int(want[2])), int(want[2])], have >= int(want[2])])
			"made": out.append([str(want[1]).capitalize() if _made.has(want[1]) else _recipe_words(want[1]), _made.has(want[1])])
			"ate": out.append(["Eat something", _ate])
			"fire": out.append(["Fire lit" if _lit else _recipe_words("fire"), _lit])
			"roof": out.append(["A roof for the night" if _has_roof() else _roof_words(), _has_roof()])
			"nights":
				var seen: bool = _nights - (0 if want.size() > 2 else _step_nights) >= int(want[1])
				out.append(["Morning came" if seen else "See the morning", seen])
			"met": out.append([_places[want[1]].facts.name if _places[want[1]].met else "Someone by the lamp", _places[want[1]].met])
			"stage": out.append([_needs_words(want[1]), _places[want[1]].stage >= int(want[2]) or _places[want[1]].done])
			"done":
				if _ch.get("gates", {}).has(want[1]):
					out.append(["Stones awake: %d of %d" % [_rung.size(), _ch.get("order", []).size()], _open.has(want[1])])
				else:
					out.append([_needs_words(want[1]), _places[want[1]].done])
			"any":
				var count: int = want[1].filter(func(id: String) -> bool: return _places[id].done).size()
				out.append(["%s: %d of %d" % [goal.get("words", "Brought in"), mini(count, int(want[2])), int(want[2])], count >= int(want[2])])
			"lit":
				for id in want[1]:
					out.append(["%s%s" % [_places[id].facts.name, "" if _places[id].left <= 0.0 else ", burning"], _places[id].left > 0.0])
			"watch":
				for id in want[1]:
					out.append(["%s: %s" % [_places[id].facts.name, "out!" if _places[id].left <= 0.0 else ("low" if _places[id].left < 20.0 else "burning")], _places[id].left > 0.0])
				out.append(["Hold until dawn", false])
	return out


## What making this still takes, or that you can make it now.
func _recipe_words(recipe: String) -> String:
	var short := _short(_recipes().get(recipe, {}))
	var title := recipe.capitalize()
	return "%s: %s" % [title, "ready, tap it below" if short.is_empty() else "you need " + _list(short)]


func _has_roof() -> bool:
	return _shelter.x >= 0.0 or _roofs().any(func(id: String) -> bool: return _places[id].done)


func _roofs() -> Array:
	return _places.keys().filter(func(id: String) -> bool: return _places[id].facts.get("roof", false) and _places[id].facts.kind == "site")


## The roofs to choose between, and what each still takes.
func _roof_words() -> String:
	var out := []
	for id in _roofs():
		var still := []
		var stages := _stages(_places[id])
		for thing in stages[_places[id].stage]:
			var more := int(stages[_places[id].stage][thing]) - int(_places[id].have.get(thing, 0))
			if more > 0:
				still.append("%d %s" % [more, thing])
		out.append("%s (%s)" % [str(_places[id].facts.name).to_lower(), _list(still)])
	return "A roof: " + (" or ".join(out) if not out.is_empty() else "a shelter of your own")


func _needs_words(id: String) -> String:
	var place: Dictionary = _places[id]
	var stages := _stages(place)
	if place.done or stages.is_empty() or place.stage >= stages.size() or (place.facts.kind == "person" and not place.met):
		return str(place.facts.name)
	var still := []
	for thing in stages[place.stage]:
		var more := int(stages[place.stage][thing]) - int(place.have.get(thing, 0))
		if more > 0:
			still.append("%d %s" % [more, thing])
	return "%s still needs %s" % [place.facts.name, _list(still)]


func _list(words: Array) -> String:
	if words.size() < 2:
		return "" if words.is_empty() else str(words[0])
	return ", ".join(words.slice(0, -1)) + " and " + str(words[-1])


func _check_goal() -> void:
	var goal := _goal()
	if goal.is_empty() or hud.card_open or _over:
		return
	for part in _parts(goal):
		if not part[1]:
			return
	_goal_done()


func _goal_done() -> void:
	_step += 1
	_step_nights = _nights
	Variations.emit_event("goal.reached", {"chapter": str(_ch.id), "goal": _step})
	if _step >= _goals().size():
		_finish()
		return
	hud.say("Done. Next: %s" % _goal().say, 5.0)
	_snap()
	_save()


func _finish() -> void:
	_over = true
	_let_go()
	var id := str(_ch.id)
	var was: Dictionary = _won.get(id, {})
	_won[id] = {"found": maxi(_found.size(), int(was.get("found", 0))), "faints": mini(_faints, int(was.get("faints", 99))), "spent": _spent}
	_tools_kept = {}
	for recipe in _made:
		if _is_tool(_every_recipe().get(recipe, {})):
			_tools_kept[recipe] = true
	var stop: bool = _choice != "" and _ch.get("stop", "") == _choice
	var last := _at >= _chapters().size() - 1 or stop
	var end := _choice if stop else "raft"
	if last and not end in _ends:
		_ends.append(end)
	if not stop:
		_reached = maxi(_reached, mini(_at + 1, _chapters().size() - 1))
	_good = {}
	Variations.emit_event("chapter.ended", {"id": id, "nights": _nights})
	_save()
	var words := str((_ch.get("ends", {}) as Dictionary).get(_choice, _ch.get("end", "")))
	var lines := [words, "%s   Nights: %d   Times you fainted: %d%s" % [_minutes(_spent), _nights, _faints, "" if _ch.get("sail", false) else "   Shells found: %d of 3" % _found.size()]]
	_ask("%s: done" % _ch.name if not last else "The end", lines, [["next", "Next chapter"], ["title", "Menu"]] if not last else [["title", "Menu"]])


func _minutes(seconds: float) -> String:
	return "%d min %02d s" % [int(seconds) / 60, int(seconds) % 60]


# --- Making things --------------------------------------------------------

func _can(recipe: String) -> bool:
	var facts: Dictionary = _recipes().get(recipe, {})
	return _short(facts).is_empty() and (not facts.get("by_fire", false) or _by_fire())


func _short(facts: Dictionary) -> Array:
	var out := []
	var needs: Dictionary = facts.get("needs", {})
	for thing in needs:
		var more := int(needs[thing]) - int(_held.get(thing, 0))
		if more > 0:
			out.append("%d more %s" % [more, thing])
	return out


## A tool is something you keep: it does its work for as long as you have it.
func _is_tool(facts: Dictionary) -> bool:
	for key in ["doubles", "slows_cold", "carries", "sails"]:
		if facts.has(key):
			return true
	return false


func _craft(recipe: String) -> void:
	var recipes := _recipes()
	if _over or hud.card_open or not recipes.has(recipe):
		return
	var facts: Dictionary = recipes[recipe]
	var title := recipe.capitalize().to_lower()
	if _is_tool(facts) and _made.has(recipe):
		hud.say("You already have the %s" % title)
		return
	var short := _short(facts)
	if not short.is_empty():
		hud.say("For the %s you need %s" % [title, _list(short)])
		return
	if facts.get("by_fire", false) and not _by_fire():
		hud.say("Stand beside a burning fire for that")
		return
	if facts.has("feeds") and _fed > 0.92:
		hud.say("You're full. Save it for later")
		return
	if (facts.has("warms") or facts.get("shelters", false)) and (_wading() or _tile(_you) == ","):
		hud.say("Not on the flats: the tide would have it")
		return
	if facts.has("warms"):
		for fire in _fires:
			if fire.at.distance_to(_you) < 1.4 and fire.left > 0.0:
				hud.say("There's already a fire here. Build the next one further off")
				return
	if facts.get("shelters", false) and _shelter.x >= 0.0 and not (_sure.what == recipe and _time < _sure.until):
		_sure = {"what": recipe, "until": _time + 5.0}
		hud.say("You have a shelter. Tap again to move it here")
		return
	for gift in facts.get("gives", {}):
		if int(_held.get(gift, 0)) >= _pack():
			hud.say("You can't carry any more %s" % gift)
			return
	for thing in facts.get("needs", {}):
		_held[thing] = int(_held.get(thing, 0)) - int(facts.needs[thing])
	if facts.has("warms"):
		_lit = true
		_add_fire(_you, float(Variations.rule("journey.fire_seconds", 80.0)) if mode == "journey" else INF, float(facts.warms))
	if facts.get("shelters", false):
		_set_shelter(_you)
	if facts.has("feeds"):
		_fed = minf(1.0, _fed + float(facts.feeds))
		_ate = true
	if facts.has("lights"):
		_torch = float(facts.lights)
	for gift in facts.get("gives", {}):
		_held[gift] = int(_held.get(gift, 0)) + int(facts.gives[gift])
	_made[recipe] = true
	hud.say(_made_words(recipe, facts))
	Variations.emit_event("recipe.crafted", {"recipe": recipe})


func _made_words(recipe: String, facts: Dictionary) -> String:
	if facts.has("doubles"):
		return "%s made. You now get twice the %s" % [recipe.capitalize(), facts.doubles]
	if facts.has("slows_cold"):
		return "%s made. The cold takes longer to reach you" % recipe.capitalize()
	if facts.has("carries"):
		return "%s made. You can carry more" % recipe.capitalize()
	if facts.has("warms"):
		return "The fire is lit. It warms you inside the ring"
	if facts.get("shelters", false):
		return "The shelter is up. Stand in it to keep warm"
	if facts.has("feeds"):
		return "That's better"
	if facts.has("lights"):
		return "The torch burns for about a minute, and keeps some of the cold off"
	return "Made: %s" % recipe.capitalize().to_lower()


func _add_fire(at: Vector2, left: float, reach: float) -> void:
	for fire in _fires.duplicate():   # a new fire replaces dead ash under it
		if fire.at.distance_to(at) < 1.4 and fire.left <= 0.0:
			fire.node.free()
			_fires.erase(fire)
	var fire := {"at": at, "left": left, "reach": reach, "node": null}
	fire.node = _prop(at, func(c: CanvasItem) -> void: Art.fire(c, minf(fire.left, 60.0), _time, _tint.fire), true)
	_fires.append(fire)


func _set_shelter(at: Vector2) -> void:
	if _shelter_node != null:
		_shelter_node.free()
	_shelter = at
	_shelter_node = _prop(at + Vector2(0, -0.05), func(c: CanvasItem) -> void: Art.shelter(c, _tint.shelter)) if at.x >= 0.0 else null


func _pack() -> int:
	if mode != "journey":
		return 1 << 20
	var most := int(Variations.rule("journey.pack", 14))
	var every := _every_recipe()
	for recipe in _made:
		most += int((every.get(recipe, {}) as Dictionary).get("carries", 0))
	return most


## How much of a thing one gathering gives.
func _each(gives: String) -> int:
	var every := _every_recipe()
	for recipe in _made:
		var doubles: Variant = (every.get(recipe, {}) as Dictionary).get("doubles", "")
		if gives in doubles if doubles is Array else str(doubles) == gives:
			return 2
	return 1


# --- Doing things ---------------------------------------------------------

## The one thing the action button does here: [words, what, which].
func _action() -> Array:
	if mode != "journey" or _over or _ch.get("sail", false):
		return []
	if not _cast.is_empty():
		return ["Pull!" if _cast.bite <= 0.0 else "Waiting for a bite", "pull", ""]
	if _load != "":
		var to: Dictionary = _places[_places[_load].facts.to]
		return ["Set it down" if _you.distance_to(to.at) < 2.6 else "Put it down here", "drop", ""]
	var near := ""
	var how_near := 1.9
	for id in _places:
		var place: Dictionary = _places[id]
		if not _place_shown(id) or place.facts.kind in ["keepsake", "camp", "hall"] or id == _follow:
			continue
		var gap: float = _you.distance_to(place.at) + (0.8 if place.facts.kind == "sight" else 0.0)
		if gap < how_near:
			near = id
			how_near = gap
	if near != "":
		var place: Dictionary = _places[near]
		var facts: Dictionary = place.facts
		match str(facts.kind):
			"crate": return ["Pick up", "lift", near]
			"stone": return ["Touch the stone", "ring", near] if not near in _rung else []
			"sight": return ["Read it" if facts.has("mark") else "Look", "look", near]
			"shoal": return ["Cast a line", "cast", near]
			"lost": return ["Take their hand", "lead", near]
			"chooser": return ["Talk to %s" % facts.name, "choose", near] if not place.done else []
			"person":
				if not place.done:
					return ["Talk", "talk", near] if not place.met else ["Give" if _gift(place) != "" else "Talk", "talk", near]
			"site":
				if not place.done:
					var gift := _gift(place)
					if gift != "":
						return ["Put in %s" % gift, "build", near]
					if not (facts.get("roof", false) and _night):
						return ["What it needs", "needs", near]
				elif facts.has("burns") and place.left < 170.0 and not (facts.get("roof", false) and _can_sleep()):
					return ["Add wood", "stoke", near] if int(_held.get("wood", 0)) > 0 else ["Needs wood", "needs_wood", near]
	if _sheltered() and _can_sleep():
		return ["Sleep until morning" if _night else "Rest until morning", "sleep", ""]
	if mode == "journey":
		for fire in _fires:
			if _you.distance_to(fire.at) < 1.7 and fire.left < 150.0 and int(_held.get("wood", 0)) > 0:
				return ["Feed the fire", "feed", str(_fires.find(fire))]
	return []


func _can_sleep() -> bool:
	if (_clock < _day() * float(_ch.get("rest_from", 0.5)) and not _night) or _ch.get("dark", false):
		return false
	for want in _goal().get("want", []):
		if str(want[0]) == "watch":
			return false
	return true


## The first thing you hold that this place still needs.
func _gift(place: Dictionary) -> String:
	var stages := _stages(place)
	if place.stage >= stages.size():
		return ""
	for thing in stages[place.stage]:
		if int(_held.get(thing, 0)) > 0 and int(place.have.get(thing, 0)) < int(stages[place.stage][thing]):
			return thing
	return ""


func _act() -> void:
	if hud.card_open:
		return
	var action := _action()
	if action.is_empty():
		return
	var id: String = action[2]
	var place: Dictionary = _places.get(id, {})
	match str(action[1]):
		"pull": _pull()
		"drop": _set_down()
		"lift":
			_load = id
			hud.say("It's heavy. You can't gather while you carry it")
		"ring": _ring(id)
		"look": _ask(str(place.facts.name), [str(place.facts.get("say", "The ship lies on her side, picked clean by the tide. Whatever floated free is out on the bars."))], [["go", "Go on"]])
		"cast":
			if int(_held.get("fish", 0)) >= _pack():
				hud.say("You can't carry any more fish")
				return
			_cast = {"bite": _rng.randf_range(1.2, 3.8), "pull": 0.85}
			hud.say("Hold still. When it bites, pull at once", 3.0)
		"lead":
			if _follow != "":
				hud.say("You can only lead one at a time")
				return
			_follow = id
			_trail = [_you]
			hud.say("%s is following. Don't get too far ahead" % place.facts.name)
		"choose": _ask(str(place.facts.name), [str(place.facts.ask)], place.facts.choices.map(func(one: Array) -> Array: return ["choose:" + one[0], one[1]]) + [["go", "Not yet"]])
		"talk":
			if not place.met:
				place.met = true
				_ask(str(place.facts.name), [str(place.facts.ask)], [["go", "Go on"]])
			elif _gift(place) != "":
				_give(id)
			else:
				_ask(str(place.facts.name), [str(place.facts.ask), _needs_words(id) + "."], [["go", "Go on"]])
		"build": _give(id)
		"needs": hud.say(_needs_words(id))
		"needs_wood": hud.say("You have no wood to add")
		"stoke":
			_held["wood"] = int(_held["wood"]) - 1
			place.left = minf(180.0, place.left + 26.0)
			hud.say("%s burns higher" % place.facts.name, 2.0)
		"sleep": _sleep()
		"feed":
			_held["wood"] = int(_held["wood"]) - 1
			_fires[int(id)].left = minf(170.0, _fires[int(id)].left + 26.0)
			hud.say("The fire burns higher", 2.0)


## Puts in everything you hold that the place still needs.
func _give(id: String) -> void:
	var place: Dictionary = _places[id]
	var stages := _stages(place)
	var needs: Dictionary = stages[place.stage]
	var full := true
	for thing in needs:
		var give := mini(int(_held.get(thing, 0)), int(needs[thing]) - int(place.have.get(thing, 0)))
		if give > 0:
			_held[thing] = int(_held[thing]) - give
			place.have[thing] = int(place.have.get(thing, 0)) + give
		full = full and int(place.have.get(thing, 0)) >= int(needs[thing])
	place.node.queue_redraw()
	if not full:
		hud.say(_needs_words(id))
		return
	_stage_done(id)


func _stage_done(id: String) -> void:
	var place: Dictionary = _places[id]
	place.stage += 1
	place.have = {}
	if place.stage < _stages(place).size():
		hud.say(str(place.facts.get("said", [])[place.stage - 1]) if place.facts.has("said") else _needs_words(id), 7.0)
	else:
		_place_done(id)
	place.node.queue_redraw()


func _place_done(id: String) -> void:
	var place: Dictionary = _places[id]
	place.done = true
	place.left = float(place.facts.get("burns", 0.0))
	_lit = _lit or place.left > 0.0
	if place.facts.has("opens"):
		_open[place.facts.opens] = true
		_paint()
	if place.facts.has("boon"):
		_boons[place.facts.boon] = true
		_ask(str(place.facts.name), [str(place.facts.say), "You have the %s." % str(BOONS.get(place.facts.boon, place.facts.boon)).to_lower()], [["go", "Go on"]])
	elif place.facts.kind == "person":
		_ask(str(place.facts.name), [str(place.facts.say)], [["go", "Go on"]])
	else:
		hud.say(str(place.facts.get("say", "Done")), 6.0)
	place.node.visible = _place_shown(id)
	Variations.emit_event("place.finished", {"chapter": str(_ch.id), "place": id})


func _set_down() -> void:
	var crate: Dictionary = _places[_load]
	var id := _load
	var to_id := str(crate.facts.to)
	_load = ""
	if _you.distance_to(_places[to_id].at) < 2.6:
		if crate.facts.has("as"):
			var to: Dictionary = _places[to_id]
			var stages := _stages(to)
			if to.stage >= stages.size() or not stages[to.stage].has(crate.facts["as"]):
				crate.at = _you + Vector2(0, 0.4)
				_move_node(id)
				hud.say("It's safe here until you need it")
				return
			_place_done(id)
			_stage_done(to_id)
		else:
			_place_done(id)
	else:
		if _tile(_you) == ",":
			hud.say("Not on the flats: the tide would take it")
			_load = id
			return
		crate.at = _you
		_move_node(id)


func _move_node(id: String) -> void:
	_places[id].node.position = _places[id].at + Vector2(0, 0.3)


func _ring(id: String) -> void:
	var order: Array = _ch.get("order", [])
	if str(order[_rung.size()]) == id:
		_rung.append(id)
		if _rung.size() == order.size():
			for gate in _ch.get("gates", {}):
				if gate != "b":
					_open[gate] = true
			_paint()
			_ask("The stones are awake", ["Far to the south, rock grinds on rock. A way has opened."], [["go", "Go on"]])
		else:
			hud.say("The %s wakes, and hums" % str(_places[id].facts.name).to_lower())
	else:
		_rung.clear()
		hud.say("The stones fall silent. That wasn't the order")
	for other in order:
		_places[other].node.queue_redraw()


func _pull() -> void:
	if _cast.bite > 0.0:
		hud.say("Too soon. It swam off")
	else:
		var count := _each("fish")
		_held["fish"] = mini(_pack(), int(_held.get("fish", 0)) + count)
		hud.say("Got %s" % ("one" if count == 1 else "two, with the net"))
		Variations.emit_event("thing.gathered", {"thing": "fish", "held": _held["fish"]})
	_cast.clear()


func _sleep() -> void:
	_fade = 1.6
	var left := _day() + _night_long() - _clock
	_fed = maxf(0.12, _fed - 0.25)
	_warm = 1.0
	for fire in _fires:
		fire.left = maxf(0.0, fire.left - left)
	_spent += left
	_dawn()
	hud.say("You slept until morning, and you're hungry")


# --- Time and weather -----------------------------------------------------

func _day() -> float:
	return float(_ch.get("day", 120.0)) if mode == "journey" else float(Variations.rule("day.seconds", 70.0))


func _night_long() -> float:
	return float(_ch.get("night", 60.0)) if mode == "journey" else float(Variations.rule("night.seconds", 45.0))


func _dawn() -> void:
	var goal := _goal()
	_clock = 0.0
	_night = false
	_nights += 1
	Variations.emit_event("night.ended", {"survived": true})
	for want in goal.get("want", []):
		if str(want[0]) == "watch":
			var out: Array = want[1].filter(func(id: String) -> bool: return _places[id].left <= 0.0)
			if out.is_empty():
				_goal_done()
				return
			hud.say("Dawn, but a fire was out. Stock up, and try again tonight", 8.0)
	_snap()
	_save()


func _sheltered() -> bool:
	if _shelter.x >= 0.0 and _you.distance_to(_shelter) < (1.1 if mode == "journey" else 0.95):
		return true
	for id in _places:
		var place: Dictionary = _places[id]
		if place.facts.get("roof", false) and (place.done or place.facts.kind == "hall") and _you.distance_to(place.at) < 2.2:
			return true
	return false


func _by_fire() -> bool:
	for fire in _fires:
		if fire.left > 0.0 and _you.distance_to(fire.at) < fire.reach:
			return true
	for id in _places:
		if _places[id].left > 0.0 and _you.distance_to(_places[id].at) < 2.5:
			return true
	return false


## Rock or trees close by keep a gust off you.
func _in_the_lee(at: Vector2) -> bool:
	for y in range(-2, 3):
		for x in range(-2, 3):
			if _tile(at + Vector2(x, y)) in ["#", "T"]:
				return true
	return _sheltered()


func _cold_factor() -> float:
	var out := 0.6 if _boons.has("coat") else 1.0
	var every := _every_recipe()
	for recipe in _made:
		if (every.get(recipe, {}) as Dictionary).has("slows_cold"):
			out *= float(every[recipe].slows_cold)
	if _torch > 0.0:
		out *= 0.65
	if _gust.blow > 0.0 and not _in_the_lee(_you):
		out *= 3.0
	return out * (0.5 if _gentle and mode == "journey" else 1.0)


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	_fade = maxf(0.0, _fade - delta)
	var still := _over or hud.card_open or mode == ""
	if not still:
		_play(delta)
	else:
		_moving = false
	_look(delta)
	if not hud.card_open and not _cards.is_empty():
		var card: Array = _cards.pop_front()
		_let_go()
		hud.card(card[0], card[1], card[2])


func _keys() -> Vector2:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if _wait_release:
		if keys != Vector2.ZERO:
			return Vector2.ZERO
		_wait_release = false
	return keys


func _play(delta: float) -> void:
	_clock += delta
	_spent += delta
	_torch = maxf(0.0, _torch - delta)
	var push := (_keys() + _stick).limit_length(1.0)
	if _ch.get("sail", false):
		_sail(push, delta)
	else:
		_walk(push, delta)
		_gather(delta)
		_weather(delta)
		_body(delta)
	if _over:
		return
	_find_places()
	if mode == "journey":
		_check_goal()
		if _ch.has("tide") and _tile(_you) == ",":
			var tide := _tide()
			if tide[0] and tide[1] < 7.0 and tide[1] + delta >= 7.0:
				hud.say("The sea is coming back. Get to camp, or wait on a sand bar%s" % (" and put the crate down" if _load != "" else ""), 6.0)
		_since_snap += delta
		if _since_snap > 12.0 and _danger() == "" and not hud.card_open and not _over:
			_snap()
			_save()


## Why this moment isn't one to wake up in, or "" if it is.
func _danger() -> String:
	if _wading():
		return "you're in the water"
	if _gust.blow > 0.0:
		return "a gust has hold of you"
	if _warm <= 0.55:
		return "you're too cold"
	return "you're too hungry" if _fed <= 0.35 else ""


## Keeps this very moment, if it is a safe one, before the player goes.
func _keep_now() -> void:
	if mode == "journey" and not _over and _danger() == "":
		_snap()
		_save()


func _ago() -> String:
	var seconds := maxi(1, roundi(_since_snap))
	return "1 second" if seconds == 1 else "%d seconds" % seconds


func _walk(push: Vector2, delta: float) -> void:
	var fast := 4.5
	if mode == "journey":
		fast = 4.0 * (1.25 if _boons.has("boots") else 1.0)
		if _load != "":
			fast *= 0.62
		if _tile(_you) == "m":
			fast *= 0.7
		if _wading():
			fast *= 0.55
	_moving = push.length() > 0.1
	if absf(push.x) > 0.1:
		_facing = signf(push.x)
	var step := push * fast * delta
	if _gust.blow > 0.0 and not _in_the_lee(_you):
		step += _gust.way * 3.4 * delta
	if mode != "journey":
		_you = (_you + step).clamp(Vector2(0.3, 0.3), Vector2(_across - 0.3, _down - 0.3))
	else:
		if _free(_you + Vector2(step.x, 0)):
			_you.x += step.x
		if _free(_you + Vector2(0, step.y)):
			_you.y += step.y
	if _moving and not _cast.is_empty():
		_cast.clear()
		hud.say("You moved, and the line went slack")
	if not _cast.is_empty():
		if _cast.bite > 0.0:
			_cast.bite -= delta
		else:
			_cast.pull -= delta
			if _cast.pull <= 0.0:
				_cast.clear()
				hud.say("It got away. Pull the moment it bites")
	if _follow != "":
		if _trail.is_empty() or _trail[-1].distance_to(_you) > 0.25:
			_trail.append(_you)
		var who: Dictionary = _places[_follow]
		if who.at.distance_to(_you) < 6.5:
			if _trail.size() > 4:
				var way: Vector2 = _trail[0] - who.at
				if way.length() < 0.2:
					_trail.pop_front()
				who.at += way.limit_length(4.2 * delta)
		elif hud.said() == "":
			hud.say("%s can't keep up. Go back" % who.facts.name)
		_move_node(_follow)
		if who.at.distance_to(_places[who.facts.to].at) < 2.8:
			var id := _follow
			_follow = ""
			_place_done(id)
			_snap()
			_save()


func _gather(delta: float) -> void:
	var known := _known()
	for square in _things:
		var thing: Dictionary = _things[square]
		if thing.back > 0.0:
			thing.back -= delta
			if thing.back <= 0.0:
				thing.node.visible = true
			continue
		var facts: Dictionary = known.get(thing.kind, {})
		var gives := str(facts.get("gives", thing.kind))
		var near: float = (Vector2(square) + Vector2(0.5, 0.5)).distance_to(_you)
		if near >= (0.7 if mode != "journey" else 0.95) or _load != "":
			thing.work = 0.0
			continue
		var each := _each(gives)
		if int(_held.get(gives, 0)) >= _pack():
			if hud.said() == "":
				hud.say("You can't carry any more %s" % gives, 3.0)
			continue
		if mode == "journey":
			thing.work += delta * (2.2 if each == 2 else 1.0) / float(facts.get("work", 1.1))
			if thing.work < 1.0:
				continue
		thing.work = 0.0
		_held[gives] = mini(_pack(), int(_held.get(gives, 0)) + each)
		var regrow := float(facts.get("regrow", 0))
		if mode == "journey" and regrow <= 0.0:
			regrow = 75.0
		thing.back = regrow if regrow > 0.0 else 1e9
		thing.node.visible = false
		_pops.append({"at": Vector2(square) + Vector2(0.5, -0.2), "words": "+%d %s" % [each, gives], "age": 0.0})
		Variations.emit_event("thing.gathered", {"thing": gives, "held": _held[gives]})


var _pops: Array = []                # "+2 wood", floating up


func _weather(delta: float) -> void:
	if not _night and _clock >= _day():
		_night = true
		hud.say("Night. Stay by a fire or in a shelter" if mode != "journey" else "Night is here, and the cold with it")
		Variations.emit_event("night.fell", {})
		if mode == "journey" and _warm > 0.4 and _fed > 0.3:
			_snap()
			_save()
	_cloud += delta
	for fire in _fires:
		fire.left = maxf(0.0, fire.left - delta * (1.35 if _ch.get("rain", false) else 1.0))
	for id in _places:
		var place: Dictionary = _places[id]
		if place.left > 0.0:
			var was: float = place.left
			place.left = maxf(0.0, place.left - delta * _drench(place.at))
			if was > 0.0 and place.left <= 0.0 and place.facts.has("burns"):
				hud.say("%s has gone out" % place.facts.name, 6.0)
			elif was > 18.0 and place.left <= 18.0:
				hud.say("%s is burning low" % place.facts.name)
	if _ch.get("wind", false):
		if _gust.blow > 0.0:
			_gust.blow -= delta
			if _gust.blow <= 0.0:
				_gust.wait = _rng.randf_range(11.0, 17.0)
		else:
			_gust.wait -= delta
			if _gust.wait < 2.6 and _gust.wait + delta >= 2.6:
				_gust.way = Vector2.from_angle(_rng.randf_range(-0.5, 0.5))
				hud.say("A gust is coming! Get beside a cliff or trees", 2.6)
			if _gust.wait <= 0.0:
				_gust.blow = 2.6


## How fast a fire at a place burns: the heavy cloud drowns what it covers.
func _drench(at: Vector2) -> float:
	if not _ch.get("rain", false) or _ch.get("wind", false):
		return 1.0
	return 2.8 if at.distance_to(_cloud_at()) < 6.0 else 1.0


func _cloud_at() -> Vector2:
	var angle := _cloud * TAU / 66.0
	return Vector2(_across * (0.5 + 0.25 * cos(angle)), _down * (0.45 + 0.25 * sin(angle)))


func _body(delta: float) -> void:
	var easy := 2.0 if _gentle and mode == "journey" else 1.0
	_fed -= delta / (float(Variations.rule("journey.hunger_seconds" if mode == "journey" else "hunger.seconds", 60.0)) * easy)
	var safe := _sheltered() or _by_fire()
	var cold := float(Variations.rule("journey.cold_seconds" if mode == "journey" else "cold.seconds", 14.0))
	if _wading():
		_warm -= delta / 12.0 * _cold_factor()
	elif safe:
		_warm = minf(1.0, _warm + delta * 0.2)
	elif _night:
		_warm -= delta / cold * _cold_factor()
	elif _ch.get("rain", false):
		_warm -= delta / (cold * 3.0) * _cold_factor()
	elif mode == "journey":
		_warm = minf(1.0, _warm + delta * 0.03)
	if _fed <= 0.0 or _warm <= 0.0:
		_end(false, "Hunger got you" if _fed <= 0.0 else "The cold got you")
	elif _clock >= _day() + _night_long():
		if mode == "journey":
			_dawn()
			if not hud.card_open:
				hud.say("Morning")
		else:
			_end(true, "Dawn")


func _sail(push: Vector2, delta: float) -> void:
	_wind = Vector2.from_angle(sin(_spent * TAU / float(_ch.get("wind_turns", 24.0)) / 2.0) * 1.5)
	var sail := 1.0
	var every := _every_recipe()
	for recipe in _made:
		sail *= float((every.get(recipe, {}) as Dictionary).get("sails", 1.0))
	var with_wind := 0.72 + 0.38 * push.normalized().dot(_wind) if push.length() > 0.1 else 0.0
	_drift += push * 3.7 * with_wind * sail * delta
	_drift += _wind * 0.35 * delta
	_drift *= pow(0.42, delta)
	_moving = push.length() > 0.1
	if absf(_drift.x) > 0.2:
		_facing = signf(_drift.x)
	var step := _drift * delta
	for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
		var next: Vector2 = _you + axis
		if next.x < 0.6 or next.y < 0.6 or next.x > _across - 0.6 or next.y > _down - 0.6:
			_drift *= 0.5
			continue
		if _free(next):
			_you = next
		else:
			var hit := _drift.length()
			_drift = -_drift * 0.6
			if hit > 0.5:
				_warm -= (0.1 + hit * 0.06) * (0.5 if _gentle else 1.0)
				hud.say("Rocks! The hull is taking water")
			break
	_warm = minf(1.0, _warm + delta * 0.004)
	if _warm <= 0.0:
		_end(false, "The rocks got her")


func _find_places() -> void:
	for id in _places:
		var place: Dictionary = _places[id]
		if place.done:
			continue
		if place.facts.kind == "keepsake" and _you.distance_to(place.at) < 0.9:
			place.done = true
			place.node.visible = false
			_found.append(id)
			hud.say("A pink shell. %d of 3 on this shore" % _found.size())
		elif place.facts.kind == "buoy" and _you.distance_to(place.at) < 2.2:
			var goal := _goal()
			if not goal.is_empty() and str(goal.want[0][1]) == id:
				_place_done(id)


## The end of a night, or of you. In the journey you wake at the last safe
## moment; "One night" is simply over.
func _end(survived: bool, words: String) -> void:
	_over = true
	_let_go()
	if mode == "journey":
		_faints += 1
		if not _good.is_empty():
			_good.faints = _faints
		Variations.emit_event("night.ended", {"survived": false})
		_save()
		var back := "You wake at your last safe moment, %s earlier. What you gathered or built since then is undone." % _ago()
		_ask(words, [back, "Gentle, in the menu, halves hunger and cold."] if not _gentle else [back], [["wake", "Wake up"], ["title", "Menu"]])
		return
	_best.played += 1
	if survived:
		_best.won += 1
		_best.row += 1
		_best.best_row = maxi(_best.best_row, _best.row)
	else:
		_best.row = 0
	Variations.emit_event("night.ended", {"survived": survived})
	_save()
	var built := _made.keys().map(func(recipe: String) -> String: return recipe.capitalize().to_lower())
	_ask("You lasted the night" if survived else words, [
		"The sun comes up over the water, and you're there to see it." if survived else "The shore is quiet again. There's always another night.",
		"You made: %s" % (_list(built) if not built.is_empty() else "nothing"),
		"Nights in a row: %d   Best: %d" % [_best.row, _best.best_row]],
		[["again", "Another night"], ["title", "Menu"]])


# --- Cards and menus ------------------------------------------------------

func _ask(title: String, lines: Array, buttons: Array) -> void:
	_cards.append([title, lines, buttons])


func _title() -> void:
	_let_go()
	hud.say("", 0.0)
	hud.show_goal("", [], "")
	var chapters := _chapters()
	var buttons := []
	if not chapters.is_empty():
		if not _good.is_empty():
			buttons.append(["resume", "Continue: %s" % chapters[clampi(int(_good.chapter), 0, chapters.size() - 1)].name])
		elif _reached > 0:
			buttons.append(["chapter:%d" % _reached, "Continue: %s" % chapters[_reached].name])
		else:
			buttons.append(["chapter:0", "Start the journey"])
	buttons.append(["again", "One night (2 minutes)"])
	if _reached > 0 or not _won.is_empty():
		buttons.append(["chapters", "Chapters"])
	if not chapters.is_empty():
		buttons.append(["gentle", "Gentle: %s" % ("on" if _gentle else "off")])
	var lines := ["Gather, make a fire, and see the morning."]
	if not chapters.is_empty():
		lines.append("The journey is %d chapters, from the wreck to a way home. Gentle halves its hunger and cold." % chapters.size())
	if not _good.is_empty():
		lines.append(_good_words())
	if not _can_save:
		lines.append("This save is from a newer Coldharbour, so this visit isn't saved.")
	elif Variations.save_slot() == 0:
		lines.append("This visit isn't being saved.")
	_ask(str(Variations.layers[-1].name), lines, buttons)


## Where Continue takes you.
func _good_words() -> String:
	var chapter: Dictionary = _chapters()[clampi(_int(_good.get("chapter")), 0, _chapters().size() - 1)]
	var goals: Array = (chapter.get("goals", []) as Array).filter(func(goal: Dictionary) -> bool: return not goal.has("if") or goal["if"] == str(_good.get("choice", "")))
	var step := _int(_good.get("step"))
	var when := "night" if _good.get("night") == true else "day"
	var out := "Continue goes to your last safe moment: %s %d" % [when, _int(_good.get("nights")) + 1]
	if chapter.get("sail", false) or chapter.get("dark", false):
		out = "Continue goes to your last safe moment"
	return out + (", at \"%s\"." % goals[step].say if step >= 0 and step < goals.size() else ".")


func _pause() -> void:
	if hud.card_open or not _cards.is_empty() or _over:
		return
	var goal := _goal()
	var lines := []
	if not goal.is_empty():
		lines.append("%s. %s" % [goal.say, goal.tip])
	if mode == "journey":
		var goals := _goals()
		if _step + 1 < goals.size() and not _ch.has("fog"):
			lines.append("After that: %s." % str(goals[_step + 1].say).to_lower())
		var danger := _danger()
		if danger == "":
			lines.append("It's safe here: the main menu keeps this moment%s." % ("" if _can_save and Variations.save_slot() != 0 else " until you close the game"))
		else:
			lines.append("Not a safe moment to keep: %s. If you leave now, Continue goes back %s, and what you did since is undone." % [danger, _ago()])
	lines.append("Drag anywhere to walk, or use WASD or the arrow keys. E or space does what the orange button says. 1 to 9 make things.")
	var tools := _made.keys().filter(func(recipe: String) -> bool: return _is_tool(_every_recipe().get(recipe, {}))).map(func(recipe: String) -> String: return recipe.capitalize().to_lower())
	tools.append_array(_boons.keys().map(func(boon: String) -> String: return str(BOONS.get(boon, boon)).to_lower()))
	if not tools.is_empty() and mode == "journey":
		lines.append("You have: %s." % _list(tools))
	var buttons := [["go", "Go on"]]
	if mode == "journey":
		buttons.append(["gentle_here", "Gentle: %s" % ("on" if _gentle else "off")])
		buttons.append(["wake", "Go back %d s" % maxi(1, roundi(_since_snap))])
	else:
		buttons.append(["again", "Start this night again"])
	buttons.append(["title", "Main menu"])
	_ask("Paused", lines, buttons)


func _chosen(what: String) -> void:
	_let_go()
	if what.begins_with("chapter:"):
		_good = {}
		_boons_for(int(what.get_slice(":", 1)))
		_enter(int(what.get_slice(":", 1)))
		return
	if what.begins_with("choose:"):
		_choice = what.get_slice(":", 1)
		for id in _places:
			if _places[id].facts.kind == "chooser":
				_places[id].done = true
				hud.say(str(_places[id].facts.say))
			_places[id].node.visible = _place_shown(id)
		return
	match what:
		"again":
			_begin()
		"resume", "wake":
			if _good.is_empty():
				_enter(_at)
			else:
				_enter(int(_good.chapter), _good)
				hud.say("You're back. %s" % str(_goal().get("say", "")))
		"next":
			_enter(_at + 1)
		"gentle":
			_gentle = not _gentle
			_save()
			_title()
		"gentle_here":
			_gentle = not _gentle
			hud.say("Gentle is on: hunger and cold are halved" if _gentle else "Gentle is off")
			_save()
		"chapters":
			var chapters := _chapters()
			var buttons := []
			for i in mini(_reached + 1, chapters.size()):
				var won: Dictionary = _won.get(str(chapters[i].id), {})
				buttons.append(["chapter:%d" % i, "%d. %s%s" % [i + 1, chapters[i].name, "" if won.is_empty() else ("  ✓" if chapters[i].get("sail", false) else "  ✓ %d of 3" % int(won.get("found", 0)))]])
			buttons.append(["title", "Back"])
			_ask("Chapters", ["Starting a chapter again replaces the one you're in. The number is how many shells you've found there."], buttons)
		"title":
			_keep_now()
			if mode == "classic" and not _over:
				_over = true
			mode = "" if mode != "journey" else mode
			_over = true
			_title()


## Starting early chapters again shouldn't bring gifts from later ones.
func _boons_for(index: int) -> void:
	var village := -1
	for i in _chapters().size():
		if str(_chapters()[i].id) == "village":
			village = i
	if index <= village:
		_boons = {}
	if index == 0:
		_tools_kept = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if hud != null:
			_let_go()
			if mode != "" and not _over:
				_keep_now()
				_pause()


## What must be heard even over a button: the walking finger lifting, and a
## second finger while the first one walks.
func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch or _stick_touch == -1:
		return
	if event.pressed:
		if event.index != _stick_touch and not hud.card_open and not _over:
			hud.tap(event.position)
	elif event.index == _stick_touch:
		_stick_touch = -1
		_stick = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		var key: int = event.physical_keycode if event.keycode == 0 else event.keycode
		if hud.card_open:
			if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				hud.press_first()
			return
		if key >= KEY_1 and key <= KEY_9:
			var shown := _shown_recipes()
			if key - KEY_1 < shown.size():
				_craft(shown[key - KEY_1])
		elif key in [KEY_E, KEY_SPACE, KEY_ENTER]:
			_act()
		elif key in [KEY_ESCAPE, KEY_P]:
			_pause()
		return
	if hud.card_open or _over:
		return
	if event is InputEventScreenTouch and event.pressed and _stick_touch == -1 and not hud.covers(event.position):
		_stick_touch = event.index
		_stick_from = event.position
		_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		var pull: Vector2 = (event.position - _stick_from) / (62.0 * hud.u)
		if pull.length() > 1.0:       # the ring follows a finger that goes far
			_stick_from = event.position - pull.normalized() * 62.0 * hud.u
		_stick = pull.limit_length(1.0)


# --- Showing it -----------------------------------------------------------

func _shown_recipes() -> Array:
	var out := []
	var recipes := _recipes()
	for recipe in recipes:
		if not (mode == "journey" and _is_tool(recipes[recipe]) and _made.has(recipe)):
			out.append(recipe)
	return out


func _look(_delta: float) -> void:
	var area := hud.play_area
	var tall := area.size.y / area.size.x
	if mode == "journey":
		_cell = maxf(area.size.x / 21.0, area.size.y / 12.0) if tall < 1.0 else area.size.y / 15.0
	else:
		_cell = minf(area.size.x / (_across + 1.6), area.size.y / (_down + 1.0))
		if tall > 0.75:               # a tall screen looks closer and follows
			_cell = minf(area.size.y / (_down + 1.0), area.size.x / 11.0)
	var focus := _you
	var seen := area.size / _cell
	for axis in 2:
		var long: float = [_across, _down][axis]
		var spare := 1.0 if mode != "journey" else 0.0
		if seen[axis] >= long + spare * 2.0:
			focus[axis] = long / 2.0
		else:
			focus[axis] = clampf(focus[axis], seen[axis] / 2.0 - spare, long - seen[axis] / 2.0 + spare)
	_world.scale = Vector2.ONE * _cell
	_world.position = (area.get_center() - focus * _cell).round()
	_you_node.position = _you + Vector2(0, 0.12)
	(_ground.material as ShaderMaterial).set_shader_parameter("sea", 0.3 + 0.2 * _sea() if _ch.has("tide") else 0.36)
	_light()
	_fx.queue_redraw()
	_show_hud()


## 0 by day, 1 in the middle of the night.
func _dusk() -> float:
	if mode == "classic" and _over:
		return 0.12 if _clock >= _day() + _night_long() else 0.7
	if _ch.get("sail", false):
		return 0.0
	var into := clampf((_clock - _day() + 14.0) / 14.0, 0.0, 1.0)
	return into * clampf((_day() + _night_long() - _clock) / 7.0, 0.15, 1.0)


func _screen(at: Vector2) -> Vector2:
	return _world.position + at * _cell


func _light() -> void:
	var dark: ShaderMaterial = _dark.material
	var lights: Array[Vector3] = []
	for fire in _fires:
		if fire.left > 0.0:
			var at := _screen(fire.at)
			lights.append(Vector3(at.x, at.y, _cell * (fire.reach + 1.2 + 0.12 * sin(_time * 8.0))))
	for id in _places:
		if _places[id].left > 0.0 or (_places[id].facts.get("look", "") in ["house", "hut"]):
			var at := _screen(_places[id].at)
			lights.append(Vector3(at.x, at.y, _cell * (4.5 if _places[id].left > 0.0 else 2.6)))
	var yours := _screen(_you)
	var carried := 5.0 if _torch > 0.0 else (4.0 if _boons.has("lantern") else 0.0)
	if carried > 0.0:
		lights.push_front(Vector3(yours.x, yours.y, _cell * carried))
	lights = lights.filter(func(one: Vector3) -> bool: return Rect2(Vector2.ZERO, size).grow(one.z).has_point(Vector2(one.x, one.y)))
	lights.resize(mini(lights.size(), 12))
	dark.set_shader_parameter("screen", size)
	dark.set_shader_parameter("count", lights.size())
	if not lights.is_empty():
		dark.set_shader_parameter("lights", PackedVector3Array(lights))
	var night: Color = _tint.night
	var share := _dusk() * (0.66 if not _ch.get("dark", false) else 0.8)
	if _ch.get("rain", false):
		share = maxf(share, 0.2)
	night.a = maxf(share, clampf(_fade, 0.0, 1.0))
	dark.set_shader_parameter("night", night)
	dark.set_shader_parameter("fog", float(_ch.get("fog", 0.0)))
	dark.set_shader_parameter("you", Vector3(yours.x, yours.y, _cell * (6.0 + (2.0 if carried > 0.0 else 0.0))))
	dark.set_shader_parameter("drift", Vector2(_time * 14.0, 0) - _world.position)


func _draw_you(c: CanvasItem) -> void:
	if _ch.get("sail", false):
		Art.boat(c, _time, clampf(_drift.x * 0.05, -0.15, 0.15), Color("efe6d0"))
		return
	Art.person(c, _tint.you, _time, _moving and not hud.card_open, _facing)
	if _torch > 0.0:
		c.draw_line(Vector2(0.24 * _facing, -0.3), Vector2(0.34 * _facing, -0.75), Color("5b4030"), 0.06)
		Art.flame(c, Vector2(0.34 * _facing, -0.72), 0.26, _time, _tint.fire)
	elif _boons.has("lantern") and _night:
		c.draw_circle(Vector2(0.28 * _facing, -0.32), 0.09, Color("ffd98a"))


func _draw_fx() -> void:
	var font := ThemeDB.fallback_font
	var small := roundi(14 * hud.u)
	# How far a fire warms, and where a shelter counts.
	for fire in _fires:
		if fire.left > 0.0:
			_ring_at(fire.at, fire.reach, Color(_tint.fire, 0.5))
	if _shelter.x >= 0.0 and _you.distance_to(_shelter) < 4.0:
		_ring_at(_shelter, 1.1 if mode == "journey" else 0.95, Color(_tint.shelter.lightened(0.4), 0.7))
	for id in _places:
		var place: Dictionary = _places[id]
		if not _place_shown(id) or str(place.facts.name) == "" or _ch.get("sail", false):
			continue
		var gap: float = _you.distance_to(place.at)
		if gap < 5.0 and mode == "journey" and not hud.card_open:
			var words := str(place.facts.name)
			if place.facts.has("burns") and place.done:
				words += " %d s" % ceili(place.left)
			var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			var at := _screen(place.at) + Vector2(-wide / 2.0, _cell * 0.75)
			_fx.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, roundi(5 * hud.u), Color("14162a", clampf(5.0 - gap, 0.0, 1.0)))
			_fx.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(_tint.ink, clampf(5.0 - gap, 0.0, 1.0)))
	for square in _things:
		if _things[square].work > 0.0:
			var at := _screen(Vector2(square) + Vector2(0.5, 0.1))
			_fx.draw_arc(at, _cell * 0.3, 0, TAU, 24, Color(0, 0, 0, 0.4), 6.0 * hud.u)
			_fx.draw_arc(at, _cell * 0.3, -PI / 2, -PI / 2 + TAU * minf(_things[square].work, 1.0), 24, Color("2ee6c5"), 4.0 * hud.u)
	if _load != "":
		_fx.draw_set_transform(_screen(_you) + Vector2(0, -_cell * 0.55), 0.0, Vector2.ONE * _cell * 0.75)
		_fx.draw_rect(Rect2(-0.4, -0.6, 0.8, 0.6), Color("c09562"))
		_fx.draw_rect(Rect2(-0.4, -0.6, 0.8, 0.6), Color("6b4a30"), false, 0.06)
		_fx.draw_set_transform(Vector2.ZERO)
	if not _cast.is_empty():
		var from := _screen(_you + Vector2(0.2 * _facing, -0.7))
		var bob := _screen(_you + Vector2(1.7, 0.3)) + Vector2(0, (8.0 * sin(_time * 24.0) if _cast.bite <= 0.0 else 2.0 * sin(_time * 3.0)) * hud.u)
		_fx.draw_line(from, bob, Color(1, 1, 1, 0.8), 1.5 * hud.u)
		_fx.draw_circle(bob, 5.0 * hud.u, Color("e3386b"))
		if _cast.bite <= 0.0:
			_fx.draw_string_outline(font, bob + Vector2(-5, -14) * hud.u, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(34 * hud.u), roundi(6 * hud.u), Color("14162a"))
			_fx.draw_string(font, bob + Vector2(-5, -14) * hud.u, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(34 * hud.u), Color("ffd98a"))
	for pop in _pops.duplicate():
		pop.age += get_process_delta_time()
		if pop.age > 1.1:
			_pops.erase(pop)
			continue
		var at: Vector2 = _screen(pop.at) + Vector2(-20, -pop.age * 26.0) * hud.u
		_fx.draw_string_outline(font, at, pop.words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, roundi(5 * hud.u), Color("14162a", 1.1 - pop.age))
		_fx.draw_string(font, at, pop.words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(_tint.ink, 1.1 - pop.age))
	if _ch.get("rain", false):
		if not _ch.get("wind", false):
			_fx.draw_set_transform(_screen(_cloud_at()), 0.0, Vector2(1, 0.8))
			for i in 3:
				_fx.draw_circle(Vector2.ZERO, _cell * (6.0 - i), Color(0.05, 0.07, 0.16, 0.11))
			_fx.draw_set_transform(Vector2.ZERO)
		var lean := 0.12 + (1.6 if _gust.blow > 0.0 else 0.0)
		for i in 70:
			var x := fposmod(i * 197.3 + _time * 900.0 * lean, size.x + 200.0) - 100.0
			var y := fposmod(i * 131.7 + _time * (820.0 + (i % 5) * 70.0), size.y + 60.0) - 30.0
			_fx.draw_line(Vector2(x, y), Vector2(x + 26.0 * lean, y + 24.0), Color(0.8, 0.88, 1.0, 0.3), 1.6)
	if mode == "journey" and not hud.card_open:
		_labels.clear()
		for one in _pointers():
			_draw_pointer(one[0], one[1])
	if _stick_touch != -1:
		var reach := 62.0 * hud.u
		_fx.draw_circle(_stick_from, reach, Color(1, 1, 1, 0.09))
		_fx.draw_arc(_stick_from, reach, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0 * hud.u)
		_fx.draw_circle(_stick_from + _stick * reach, 24.0 * hud.u, Color(1, 1, 1, 0.35))
	elif mode == "classic" and not _over and _clock < 5.0 and not hud.card_open:
		var at := _screen(_you) + Vector2(sin(_time * 3.0) * _cell, _cell * 1.2)
		_fx.draw_circle(at, 12.0 * hud.u, Color(1, 1, 1, 0.35))


func _ring_at(at: Vector2, reach: float, colour: Color) -> void:
	_fx.draw_arc(_screen(at), reach * _cell, 0, TAU, 48, colour, 2.0 * hud.u)


## Where the goal is, when it is one place you've been told how to reach.
func _goal_place() -> String:
	if _load != "":
		return str(_places[_load].facts.to)
	if _follow != "":
		return str(_places[_follow].facts.to)
	for want in _goal().get("want", []):
		if _ch.get("fog", 0.0) > 0.0 and str(want[0]) == "done" and want[1] != "B":
			return ""
		if str(want[0]) in ["done", "stage"] and _places.has(want[1]) and not _places[want[1]].done:
			if str(want[0]) == "stage" and _places[want[1]].stage >= int(want[2]):
				continue
			for id in _places:         # the lens, before the place it goes
				if _places[id].facts.kind == "crate" and _places[id].facts.has("as") and _place_shown(id) and _stages(_places[want[1]])[_places[want[1]].stage].has(_places[id].facts["as"]):
					return id
			return want[1]
	return ""


## What the arrows point at, as [where, name]: the goal's one place, or each
## place it lets you choose between.
func _pointers() -> Array:
	var out := []
	var one := _goal_place()
	if one != "":
		out.append([_places[one].at, str(_places[one].facts.name)])
	if _load != "" or _follow != "":
		return out
	for want in _goal().get("want", []):
		match str(want[0]):
			"any":
				var done: int = want[1].filter(func(id: String) -> bool: return _places[id].done).size()
				for id in want[1]:
					if done < int(want[2]) and not _places[id].done:
						out.append([_places[id].at, str(_places[id].facts.name)])
			"roof":
				if not _has_roof():
					for id in _roofs():
						out.append([_places[id].at, str(_places[id].facts.name)])
			"have":
				if int(_held.get(want[1], 0)) < int(want[2]):
					var at := _nearest(str(want[1]))
					if at.x >= 0.0:
						out.append([at, str(want[1]).capitalize()])
			"nights":
				if _night and not _sheltered():
					var home := _shelter
					for id in _roofs():
						if _places[id].done and (home.x < 0.0 or _you.distance_to(_places[id].at) < _you.distance_to(home)):
							home = _places[id].at
					if home.x >= 0.0:
						out.append([home, "Your roof"])
	return out


## The nearest of something you can gather or fish for.
func _nearest(gives: String) -> Vector2:
	var best := Vector2(-1, -1)
	var known := _known()
	var spots := []
	for square in _things:
		if _things[square].back <= 0.0 and str(known[_things[square].kind].get("gives", _things[square].kind)) == gives:
			spots.append(Vector2(square) + Vector2(0.5, 0.5))
	if gives == "fish":
		for id in _places:
			if _places[id].facts.kind == "shoal":
				spots.append(_places[id].at)
	for at in spots:
		if best.x < 0.0 or _you.distance_to(at) < _you.distance_to(best):
			best = at
	return best


var _labels: Array[Rect2] = []       # arrows' words this frame, kept apart


## An arrow at the edge of the screen toward a place that is out of sight,
## with its name and how many steps off it is.
func _draw_pointer(at: Vector2, words: String) -> void:
	var area := hud.play_area.grow(-30.0 * hud.u)
	var to := _screen(at)
	if area.has_point(to):
		return
	var middle := area.get_center()
	var way := to - middle
	var share := minf(absf(area.size.x / 2.0 / way.x) if way.x != 0.0 else INF, absf(area.size.y / 2.0 / way.y) if way.y != 0.0 else INF)
	var tip := middle + way * share
	var card := hud.goal_rect().grow(20.0 * hud.u)
	if card.has_point(tip):           # below the task, not under it
		tip.y = card.end.y
	way = way.normalized() * 18.0 * hud.u
	_fx.draw_colored_polygon(PackedVector2Array([tip + way, tip - way * 0.6 + way.orthogonal() * 0.7, tip - way * 0.6 - way.orthogonal() * 0.7]), Color("ffd98a", 0.9))
	var font := ThemeDB.fallback_font
	var small := roundi(14 * hud.u)
	var text := "%s, %d steps" % [words, roundi(_you.distance_to(at))]
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small)
	var from := tip - way * 1.2 - Vector2(wide.x * (0.5 + 0.5 * signf(way.x) * minf(1.0, absf(way.x) / (12.0 * hud.u))), -small * 0.35)
	from.x = clampf(from.x, 8.0 * hud.u, size.x - wide.x - 8.0 * hud.u)
	if absf(way.y) > absf(way.x):
		from.y -= signf(way.y) * small * 0.6
	var box := Rect2(from - Vector2(0, small), Vector2(wide.x, small * 1.2))
	if _labels.any(func(other: Rect2) -> bool: return other.intersects(box)):
		return
	_labels.append(box)
	_fx.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, small, roundi(5 * hud.u), Color("14162a"))
	_fx.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color("ffd98a"))


func _show_hud() -> void:
	if mode == "":
		hud.show_status([], "")
		hud.show_action("")
		return
	var sail: bool = _ch.get("sail", false)
	var bars := [["Fed", _fed, Color("f6b93b")], ["Warm", _warm, Color("e3386b")]] if not sail else [["Hull", _warm, Color("2ee6c5")]]
	var when := ""
	if sail:
		when = "Wind %s" % ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"][posmod(roundi(_wind.angle() / (TAU / 8.0)), 8)]
	elif _ch.get("dark", false):
		when = "Gust!" if _gust.blow > 0.0 else ("Gust coming" if _gust.wait < 2.6 else "Storm")
	else:
		when = "Dusk in %d" % ceili(_day() - _clock) if not _night else "Dawn in %d" % ceili(maxf(0.0, _day() + _night_long() - _clock))
	if _ch.has("tide"):
		var tide := _tide()
		when += "\n%s tide %d s" % ["Low" if tide[0] else "High", ceili(tide[1])]
	elif _by_fire() or _sheltered():
		when += "\nBy the fire" if _by_fire() else "\nSheltered"
	elif _torch > 0.0:
		when += "\nTorch %d" % ceili(_torch)
	hud.show_status(bars, when)
	var goal := _goal()
	if goal.is_empty():
		hud.show_goal("", [], "")
	else:
		hud.show_goal(str(goal.say), _parts(goal), str(goal.tip))
	var known := _known()
	var bag := {}
	if not sail:
		for thing in _held:
			if int(_held[thing]) > 0:
				var facts := {}
				for kind in known:
					if str(known[kind].get("gives", kind)) == thing:
						facts = known[kind]
				var spare: Array = LOOKS.get(thing, ["dot", "f0ecfa"])
				var look := str(facts.get("shape", facts.get("look", spare[0])))
				bag[thing] = {"count": int(_held[thing]), "look": "handful" if look == "bush" else look, "colour": Color(str(facts.get("colour", spare[1])))}
	hud.show_bag(bag)
	var recipes := _recipes()
	var rows := []
	for recipe in _shown_recipes():
		var facts: Dictionary = recipes[recipe]
		var needs := []
		for thing in facts.get("needs", {}):
			needs.append("%d %s" % [int(facts.needs[thing]), thing])
		var owned: bool = _is_tool(facts) and _made.has(recipe)
		rows.append({"name": recipe, "title": recipe.capitalize(), "needs": "You have it" if owned else ", ".join(needs), "can": _can(recipe) and not owned})
	hud.show_recipes(rows)
	var action := _action() if not hud.card_open else []
	hud.show_action("" if action.is_empty() else str(action[0]))


# --- Keeping it -----------------------------------------------------------

## This moment, as plain values: enough to set the chapter up again.
func _snap() -> void:
	_since_snap = 0.0
	if mode != "journey" or _over:
		return
	var gone := []
	for square in _things:
		if _things[square].back > 0.0:
			gone.append([square.x, square.y, _things[square].back])
	var places := {}
	for id in _places:
		var place: Dictionary = _places[id]
		places[id] = {"at": [place.at.x, place.at.y], "stage": place.stage, "have": place.have.duplicate(), "left": place.left, "done": place.done, "met": place.met}
	_good = {
		"chapter": _at, "id": str(_ch.id), "seed": _seed, "step": _step, "clock": _clock, "night": _night, "nights": _nights, "step_nights": _step_nights,
		"you": [_you.x, _you.y], "held": _held.duplicate(), "made": _made.keys(), "boons": _boons.keys(), "fed": _fed, "warm": _warm, "torch": _torch,
		"fires": _fires.map(func(fire: Dictionary) -> Array: return [fire.at.x, fire.at.y, fire.left, fire.reach]),
		"shelter": [_shelter.x, _shelter.y], "gone": gone, "places": places, "open": _open.keys(), "rung": _rung.duplicate(), "found": _found.duplicate(),
		"choice": _choice, "ate": _ate, "lit": _lit, "spent": _spent, "faints": _faints, "load": _load,
	}


## Puts a kept moment back, using only what makes sense in it.
func _recall(from: Dictionary) -> void:
	var at := _pair(from.get("you"), _you)
	if _free(at):
		_you = at
	_choice = str(from.get("choice", ""))
	_step = clampi(_int(from.get("step")), 0, maxi(0, _goals().size() - 1))
	_night = from.get("night") == true
	_clock = clampf(_num(from.get("clock")), _day() if _night else 0.0, _day() + _night_long() if _night else _day())
	_nights = maxi(0, _int(from.get("nights")))
	_step_nights = clampi(_int(from.get("step_nights")), 0, _nights)
	_held = _counts(from.get("held"))
	_made = _names(from.get("made"))
	_boons = _names(from.get("boons"))
	_open = _names(from.get("open"))
	_fed = clampf(_num(from.get("fed"), 1.0), 0.45, 1.0)
	_warm = clampf(_num(from.get("warm"), 1.0), 0.6, 1.0)
	_torch = clampf(_num(from.get("torch")), 0.0, 120.0)
	_ate = from.get("ate") == true
	_lit = from.get("lit") == true
	_spent = maxf(0.0, _num(from.get("spent")))
	_faints = maxi(0, _int(from.get("faints")))
	for fire in _list_of(from.get("fires")):
		if fire is Array and fire.size() == 4:
			_add_fire(_pair(fire, _you), clampf(_num(fire[2]), 0.0, 170.0), clampf(_num(fire[3]), 0.5, 12.0))
	var home := _pair(from.get("shelter"), Vector2(-1, -1))
	if home.x >= 0.0:
		_set_shelter(home)
	for one in _list_of(from.get("gone")):
		if one is Array and one.size() == 3:
			var square := Vector2i(_int(one[0]), _int(one[1]))
			if _things.has(square):
				_things[square].back = clampf(_num(one[2]), 0.0, 600.0)
				_things[square].node.visible = _things[square].back <= 0.0
	var places: Dictionary = from.get("places") if from.get("places") is Dictionary else {}
	for id in _places:
		if not places.get(id) is Dictionary:
			continue
		var kept: Dictionary = places[id]
		var place: Dictionary = _places[id]
		var spot := _pair(kept.get("at"), place.at)
		if place.facts.kind in ["crate", "lost"] and spot != place.at:
			place.at = spot
			_move_node(id)
		place.done = kept.get("done") == true
		place.met = kept.get("met") == true
		place.stage = clampi(_int(kept.get("stage")), 0, _stages(place).size())
		place.have = _counts(kept.get("have"))
		place.left = clampf(_num(kept.get("left")), 0.0, 180.0)
		if place.facts.kind == "keepsake" and place.done:
			_found.append(id)
			place.node.visible = false
	for id in _list_of(from.get("rung")):
		if _places.has(id) and _rung.size() < _ch.get("order", []).size():
			_rung.append(id)
	var carried := str(from.get("load", ""))
	if _places.has(carried) and _places[carried].facts.kind == "crate" and not _places[carried].done:
		_load = carried


func _keep() -> Dictionary:
	return {"version": SAVE_VERSION, "reached": _reached, "won": _won.duplicate(true), "ends": _ends.duplicate(), "best": _best.duplicate(), "gentle": _gentle, "tools": _tools_kept.keys(), "boons": _boons.keys(), "now": _good.duplicate(true)}


func _save() -> void:
	if not _can_save or Variations.save_slot() == 0:
		return
	var label := "One night: %d in a row" % _best.row
	if not _chapters().is_empty() and (mode == "journey" or _reached > 0 or not _good.is_empty()):
		var at := int(_good.chapter) if not _good.is_empty() else _reached
		label = "Chapter %d: %s" % [at + 1, _chapters()[clampi(at, 0, _chapters().size() - 1)].name]
	Variations.checkpoint(label)


func _restore(kept: Variant) -> void:
	if not kept is Dictionary:
		return
	if _int(kept.get("version")) > SAVE_VERSION:
		_can_save = false
		return
	var last := maxi(0, _chapters().size() - 1)
	_reached = clampi(_int(kept.get("reached")), 0, last)
	_gentle = kept.get("gentle") == true
	_tools_kept = _names(kept.get("tools"))
	_boons = _names(kept.get("boons"))
	for end in _list_of(kept.get("ends")):
		if end is String and not end in _ends:
			_ends.append(end)
	if kept.get("best") is Dictionary:
		for key in _best:
			_best[key] = maxi(0, _int(kept.best.get(key)))
	if kept.get("won") is Dictionary:
		for id in kept.won:
			if kept.won[id] is Dictionary:
				_won[str(id)] = {"found": clampi(_int(kept.won[id].get("found")), 0, 3), "faints": maxi(0, _int(kept.won[id].get("faints"))), "spent": _num(kept.won[id].get("spent"))}
	var now: Variant = kept.get("now")
	if now is Dictionary and not _chapters().is_empty():
		var index := _int(now.get("chapter"), -1)
		if index >= 0 and index <= last and str(now.get("id", "")) == str(_chapters()[index].id):
			_good = now


func _num(value: Variant, fallback := 0.0) -> float:
	return float(value) if (value is int or value is float) and is_finite(float(value)) else fallback


func _int(value: Variant, fallback := 0) -> int:
	return int(clampf(_num(value, fallback), -1e9, 1e9))


func _list_of(value: Variant) -> Array:
	return value if value is Array else []


func _pair(value: Variant, fallback: Vector2) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(clampf(_num(value[0]), -1.0, _across), clampf(_num(value[1]), -1.0, _down))
	return fallback


func _counts(value: Variant) -> Dictionary:
	var out := {}
	if value is Dictionary:
		for key in value:
			if key is String and _int(value[key]) > 0:
				out[key] = mini(_int(value[key]), 99)
	return out


func _names(value: Variant) -> Dictionary:
	var out := {}
	for one in _list_of(value):
		if one is String:
			out[one] = true
	return out
