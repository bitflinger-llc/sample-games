extends Control
## The shore is a grid of squares. Walking into a thing gathers it. A fire
## and a shelter are built where you stand. Keys: WASD walks, 1 to 9 craft.

var _across := 20
var _down := 10
var _you := Vector2.ZERO
var _things := {}           # Vector2i -> {kind, back} (back: seconds until it regrows)
var _held := {}
var _made := {}             # recipe -> true, for tools you keep
var _fires: Array[Vector2] = []
var _shelter := Vector2(-1, -1)
var _fed := 1.0
var _warm := 1.0
var _clock := 0.0
var _night := false
var _over := false
var _over_at := 0
var _note := ""
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_begin()


func _begin() -> void:
	var grid: Array = Variations.rule("shore.size")
	_across = int(grid[0])
	_down = int(grid[1])
	var seed_rule := int(Variations.rule("seed", 0))
	if seed_rule == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_rule
	_you = Vector2(_across, _down) / 2.0
	_things.clear()
	_held.clear()
	_made.clear()
	_fires.clear()
	_shelter = Vector2(-1, -1)
	var known: Dictionary = Variations.rule("shore.things")
	for kind in known:
		for i in int(known[kind].get("many", 0)):
			for attempt in 20:
				var square := Vector2i(_rng.randi_range(0, _across - 1), _rng.randi_range(0, _down - 1))
				if not _things.has(square) and Vector2(square).distance_to(_you) > 2.0:
					_things[square] = {"kind": kind, "back": 0.0}
					break
	_fed = 1.0
	_warm = 1.0
	_clock = 0.0
	_night = false
	_over = false
	_note = "Night is coming. Gather wood and stone, and build a fire or a shelter"


func _cell() -> float:
	return minf(size.x / _across, size.y * 0.7 / _down)


func _origin() -> Vector2:
	return Vector2((size.x - _cell() * _across) / 2.0, size.y * 0.12)


func _recipe_rect(index: int, count: int) -> Rect2:
	var wide := size.x * 0.94 / maxi(count, 1)
	return Rect2(size.x * 0.03 + index * wide, size.y * 0.85, wide - 10.0, size.y * 0.12)


func _can(recipe: String) -> bool:
	var needs: Dictionary = (Variations.rule("recipes") as Dictionary)[recipe].get("needs", {})
	for thing in needs:
		if int(_held.get(thing, 0)) < int(needs[thing]):
			return false
	return true


func _craft(index: int) -> void:
	var recipes: Dictionary = Variations.rule("recipes")
	if index < 0 or index >= recipes.size():
		return
	var recipe: String = recipes.keys()[index]
	var facts: Dictionary = recipes[recipe]
	if not _can(recipe):
		_note = "Not enough for a %s" % recipe
		return
	if facts.has("doubles") and _made.has(recipe):
		_note = "You already have a %s" % recipe
		return
	for thing in facts.get("needs", {}):
		_held[thing] = int(_held.get(thing, 0)) - int(facts.needs[thing])
	if facts.has("warms"):
		_fires.append(_you)
	if facts.get("shelters", false):
		_shelter = _you
	if facts.has("feeds"):
		_fed = minf(1.0, _fed + float(facts.feeds))
	_made[recipe] = true
	_note = "Made a %s" % recipe
	Variations.emit_event("recipe.crafted", {"recipe": recipe})


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		_craft(event.keycode - KEY_1)
	elif event is InputEventScreenTouch:
		var count := (Variations.rule("recipes") as Dictionary).size()
		if event.pressed:
			for i in count:
				if _recipe_rect(i, count).has_point(event.position):
					_craft(i)
					return
			if _stick_touch == -1:
				_stick_touch = event.index
				_stick_from = event.position
		elif event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick = ((event.position - _stick_from) / 80.0).limit_length(1.0)


func _sheltered() -> bool:
	return _shelter.x >= 0.0 and _you.distance_to(_shelter) < 0.9


func _by_fire() -> bool:
	var recipes: Dictionary = Variations.rule("recipes")
	var reach := 2.5
	for recipe in recipes:
		if recipes[recipe].has("warms"):
			reach = float(recipes[recipe].warms)
	for fire in _fires:
		if _you.distance_to(fire) < reach:
			return true
	return false


func _process(delta: float) -> void:
	queue_redraw()
	if _over:
		return
	_clock += delta
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	_you = (_you + (keys + _stick).limit_length(1.0) * 4.5 * delta).clamp(Vector2(0.3, 0.3), Vector2(_across - 0.3, _down - 0.3))
	var known: Dictionary = Variations.rule("shore.things")
	var recipes: Dictionary = Variations.rule("recipes")
	for square in _things:
		var thing: Dictionary = _things[square]
		if thing.back > 0.0:
			thing.back -= delta
		elif (Vector2(square) + Vector2(0.5, 0.5)).distance_to(_you) < 0.7:
			var gives := str(known[thing.kind].get("gives", thing.kind))
			var count := 1
			for recipe in _made:
				if str(recipes.get(recipe, {}).get("doubles", "")) == gives:
					count = 2
			_held[gives] = int(_held.get(gives, 0)) + count
			var regrow := float(known[thing.kind].get("regrow", 0))
			thing.back = regrow if regrow > 0.0 else 1e9
			Variations.emit_event("thing.gathered", {"thing": gives, "held": _held[gives]})
	var day := float(Variations.rule("day.seconds", 70.0))
	if not _night and _clock >= day:
		_night = true
		_note = "Night. Stay by a fire or in a shelter"
		Variations.emit_event("night.fell", {})
	_fed -= delta / float(Variations.rule("hunger.seconds", 60.0))
	if _night:
		if _sheltered() or _by_fire():
			_warm = minf(1.0, _warm + delta * 0.2)
		else:
			_warm -= delta / float(Variations.rule("cold.seconds", 14.0))
	if _fed <= 0.0 or _warm <= 0.0:
		_end(false, "Hunger got you" if _fed <= 0.0 else "The cold got you")
	elif _clock >= day + float(Variations.rule("night.seconds", 45.0)):
		_end(true, "Dawn. You lasted the night")


func _end(survived: bool, words: String) -> void:
	_over = true
	_over_at = Time.get_ticks_msec()
	_note = "%s. Touch to wash ashore again" % words
	Variations.emit_event("night.ended", {"survived": survived})


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var cell := _cell()
	var origin := _origin()
	var day := float(Variations.rule("day.seconds", 70.0))
	var dusk := clampf((_clock - day + 10.0) / 10.0, 0.0, 1.0)
	var ground: Color = (_tint.day as Color).lerp(_tint.night, dusk)
	draw_rect(Rect2(Vector2.ZERO, size), ground.darkened(0.3))
	draw_rect(Rect2(origin, Vector2(_across, _down) * cell), ground)
	var known: Dictionary = Variations.rule("shore.things")
	for square in _things:
		var thing: Dictionary = _things[square]
		if thing.back > 0.0:
			continue
		var middle: Vector2 = origin + (Vector2(square) + Vector2(0.5, 0.5)) * cell
		var colour := Color(str(known[thing.kind].get("colour", "f0ecfa"))).lerp(_tint.night, dusk * 0.4)
		var shape := str(known[thing.kind].get("shape", ["peak", "block", "dot"][known.keys().find(thing.kind) % 3]))
		match shape:
			"peak": draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -cell * 0.42), middle + Vector2(cell * 0.34, cell * 0.36), middle + Vector2(-cell * 0.34, cell * 0.36)]), colour)
			"block": draw_rect(Rect2(middle - Vector2(cell, cell) * 0.28, Vector2(cell, cell) * 0.56), colour)
			"diamond": draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -cell * 0.4), middle + Vector2(cell * 0.28, 0), middle + Vector2(0, cell * 0.4), middle + Vector2(-cell * 0.28, 0)]), colour)
			_: draw_circle(middle, cell * 0.24, colour)
	if _shelter.x >= 0.0:
		var at := origin + _shelter * cell
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -cell * 0.7), at + Vector2(cell * 0.7, cell * 0.5), at + Vector2(-cell * 0.7, cell * 0.5)]), _tint.shelter)
	for fire in _fires:
		draw_circle(origin + fire * cell, cell * 2.5, Color(_tint.fire, 0.12))
		draw_circle(origin + fire * cell, cell * (0.22 + 0.04 * sin(_clock * 9.0)), _tint.fire)
	draw_circle(origin + _you * cell, cell * 0.26, _tint.you)
	var night := float(Variations.rule("night.seconds", 45.0))
	var when := ("Dusk in %d" % int(day - _clock)) if not _night else "Dawn in %d" % int(maxf(0.0, day + night - _clock))
	var holding := []
	for thing in _held:
		holding.append("%s %d" % [thing, _held[thing]])
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.055), "%s     Fed %d%%     Warm %d%%     %s" % [when, int(maxf(_fed, 0.0) * 100.0), int(maxf(_warm, 0.0) * 100.0), "   ".join(holding)], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.095), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink.darkened(0.15))
	var recipes: Dictionary = Variations.rule("recipes")
	var names := recipes.keys()
	for i in names.size():
		var rect := _recipe_rect(i, names.size())
		var can := _can(names[i])
		draw_rect(rect, _tint.button)
		draw_rect(rect, ink if can else ink.darkened(0.6), false, 2.0)
		var needs := []
		for thing in recipes[names[i]].get("needs", {}):
			needs.append("%d %s" % [int(recipes[names[i]].needs[thing]), thing])
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.42), str(names[i]).capitalize(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, ink if can else ink.darkened(0.5))
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.78), ", ".join(needs), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, ink.darkened(0.3))
