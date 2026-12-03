extends Control
## One run. The world only moves when the hero does: a step, a strike or a
## wait is a turn, and then every creature that has seen the hero takes one.

var floor_number := 1
var hero := Vector2i.ZERO
var health := 0
var most_health := 0
var strike := 0
var felled := 0
var _open := {}                      # Vector2i -> true, the dug squares
var _seen := {}                      # Vector2i -> true, squares ever in sight
var _stair := Vector2i.ZERO
var _creatures: Array[Dictionary] = []   # {at, kind, health, awake}
var _finds := {}                     # Vector2i -> name
var _over := false
var _over_at := 0
var _note := ""
var _swipe_from := Vector2.ZERO
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_begin()


func _begin() -> void:
	var seed_rule := int(Variations.rule("seed", 0))
	if seed_rule == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_rule
	var facts: Dictionary = Variations.rule("hero")
	most_health = int(facts.get("health", 20))
	health = most_health
	strike = int(facts.get("strike", 3))
	felled = 0
	floor_number = 1
	_over = false
	_note = "Find the stair down"
	Variations.emit_event("run.started", {"hero": facts})
	_dig()


## Rooms scattered on the floor, each joined to the one before by a bent
## corridor, so every room can be reached.
func _dig() -> void:
	var grid: Array = Variations.rule("floor.size")
	var across := int(grid[0])
	var down := int(grid[1])
	_open.clear()
	_seen.clear()
	_creatures.clear()
	_finds.clear()
	var middles: Array[Vector2i] = []
	for attempt in int(Variations.rule("floor.rooms", 7)) * 4:
		if middles.size() >= int(Variations.rule("floor.rooms", 7)):
			break
		var room := Rect2i(_rng.randi_range(1, across - 8), _rng.randi_range(1, down - 6), _rng.randi_range(4, 7), _rng.randi_range(3, 5))
		var clear := true
		for x in range(room.position.x - 1, room.end.x + 1):
			for y in range(room.position.y - 1, room.end.y + 1):
				if _open.has(Vector2i(x, y)):
					clear = false
		if not clear:
			continue
		for x in range(room.position.x, room.end.x):
			for y in range(room.position.y, room.end.y):
				_open[Vector2i(x, y)] = true
		middles.append(room.get_center())
	for i in range(1, middles.size()):
		var from := middles[i - 1]
		var to := middles[i]
		for x in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
			_open[Vector2i(x, from.y)] = true
		for y in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
			_open[Vector2i(to.x, y)] = true
	hero = middles[0]
	_stair = middles[middles.size() - 1]
	var free: Array = _open.keys().filter(func(square: Vector2i) -> bool:
		return square != _stair and (square - hero).length() > 5.0)
	var known: Dictionary = Variations.rule("creatures")
	var kinds: Array = known.keys().filter(func(kind: String) -> bool:
		return int(known[kind].get("floor", 1)) <= floor_number)
	var range_rule: Array = Variations.rule("floor.creatures")
	var count := _rng.randi_range(int(range_rule[0]), int(range_rule[1])) + floor_number - 1
	for i in mini(count, free.size()):
		var at: Vector2i = free.pop_at(_rng.randi() % free.size())
		var kind: String = kinds[_rng.randi() % kinds.size()]
		_creatures.append({"at": at, "kind": kind, "health": int(known[kind].get("health", 1)), "awake": false})
	# A find with "scatter": false is never left lying about at random. Only a
	# game built on this one puts it down, with `place_find`.
	var known_finds: Dictionary = Variations.rule("finds")
	var finds: Array = known_finds.keys().filter(func(find: String) -> bool:
		return bool(known_finds[find].get("scatter", true)))
	for i in (mini(int(Variations.rule("floor.finds", 3)), free.size()) if not finds.is_empty() else 0):
		var at: Vector2i = free.pop_at(_rng.randi() % free.size())
		_finds[at] = finds[_rng.randi() % finds.size()]
	_look()
	Variations.emit_event("floor.entered", {"floor": floor_number, "floors": int(Variations.rule("floors", 5)), "free": free, "place_find": _place_find, "place_creature": _place_creature})
	queue_redraw()


## Puts a find on an empty square. Handed out with `floor.entered`.
func _place_find(at: Vector2i, find: String) -> bool:
	if not _open.has(at) or _finds.has(at) or at == hero or at == _stair or not (Variations.rule("finds") as Dictionary).has(find):
		return false
	_finds[at] = find
	queue_redraw()
	return true


## Puts a creature on an empty square, asleep until it sees you.
func _place_creature(at: Vector2i, kind: String) -> bool:
	var known: Dictionary = Variations.rule("creatures")
	if not _open.has(at) or at == hero or at == _stair or _creature_at(at) != null or not known.has(kind):
		return false
	_creatures.append({"at": at, "kind": kind, "health": int(known[kind].get("health", 1)), "awake": false})
	queue_redraw()
	return true


func _sight() -> float:
	return float((Variations.rule("hero") as Dictionary).get("sight", 6))


## True when nothing solid lies on the straight line between two squares.
func _clear(from: Vector2i, to: Vector2i) -> bool:
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	for i in range(1, steps):
		var at := Vector2i((Vector2(from) + Vector2(to - from) * float(i) / steps).round())
		if not _open.has(at):
			return false
	return true


func _in_sight(square: Vector2i) -> bool:
	return Vector2(square - hero).length() <= _sight() and _clear(hero, square)


func _look() -> void:
	var reach := int(_sight()) + 1
	for x in range(hero.x - reach, hero.x + reach + 1):
		for y in range(hero.y - reach, hero.y + reach + 1):
			if _in_sight(Vector2i(x, y)):
				_seen[Vector2i(x, y)] = true
	for creature in _creatures:
		if _in_sight(creature.at):
			creature.awake = true


func _creature_at(square: Vector2i) -> Variant:
	for creature in _creatures:
		if creature.at == square:
			return creature
	return null


func _cell() -> float:
	var grid: Array = Variations.rule("floor.size")
	return minf(size.x / int(grid[0]), size.y * 0.86 / int(grid[1]))


func _origin() -> Vector2:
	var grid: Array = Variations.rule("floor.size")
	return Vector2((size.x - _cell() * int(grid[0])) / 2.0, size.y * 0.12)


func _unhandled_input(event: InputEvent) -> void:
	if _over:
		var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT, KEY_A: _turn(Vector2i.LEFT)
			KEY_RIGHT, KEY_D: _turn(Vector2i.RIGHT)
			KEY_UP, KEY_W: _turn(Vector2i.UP)
			KEY_DOWN, KEY_S: _turn(Vector2i.DOWN)
			KEY_SPACE: _turn(Vector2i.ZERO)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_swipe_from = event.position
			return
		# A swipe steps the way it went; a tap steps toward where it landed.
		var pull: Vector2 = event.position - _swipe_from
		if pull.length() < 30.0:
			pull = event.position - (_origin() + (Vector2(hero) + Vector2(0.5, 0.5)) * _cell())
			if pull.length() < _cell() * 0.5:
				_turn(Vector2i.ZERO)
				return
		if absf(pull.x) > absf(pull.y):
			_turn(Vector2i.RIGHT if pull.x > 0.0 else Vector2i.LEFT)
		else:
			_turn(Vector2i.DOWN if pull.y > 0.0 else Vector2i.UP)


func _turn(way: Vector2i) -> void:
	var to := hero + way
	var known: Dictionary = Variations.rule("creatures")
	var there: Variant = _creature_at(to) if way != Vector2i.ZERO else null
	if there != null:
		there.health -= strike
		there.awake = true
		_note = "You strike the %s" % there.kind
		if there.health <= 0:
			_creatures.erase(there)
			felled += 1
			_note = "The %s falls" % there.kind
			Variations.emit_event("creature.felled", {"creature": there.kind})
	elif way != Vector2i.ZERO:
		if not _open.has(to):
			return
		hero = to
		_note = ""
		if _finds.has(hero):
			_take(str(_finds[hero]))
			_finds.erase(hero)
		if hero == _stair:
			if floor_number >= int(Variations.rule("floors", 5)):
				_end(true)
				return
			floor_number += 1
			_note = "Floor %d" % floor_number
			_dig()
			return
	_look()
	# Every creature that has seen the hero closes in or strikes.
	for creature in _creatures:
		if not creature.awake:
			continue
		var gap: Vector2i = hero - creature.at
		if absi(gap.x) + absi(gap.y) == 1:
			var hurt := int(known[creature.kind].get("strike", 1))
			health -= hurt
			_note += ("  " if _note != "" else "") + "The %s hits for %d" % [creature.kind, hurt]
			if health <= 0:
				_end(false)
				return
			continue
		var ways: Array[Vector2i] = [Vector2i(signi(gap.x), 0), Vector2i(0, signi(gap.y))]
		if absi(gap.y) > absi(gap.x):
			ways.reverse()
		for step in ways:
			var next: Vector2i = creature.at + step
			if step != Vector2i.ZERO and _open.has(next) and next != hero and _creature_at(next) == null:
				creature.at = next
				break
	queue_redraw()


func _take(find: String) -> void:
	var facts: Dictionary = (Variations.rule("finds") as Dictionary).get(find, {})
	most_health += int(facts.get("health", 0))
	health = mini(most_health, health + int(facts.get("mends", 0)) + int(facts.get("health", 0)))
	strike += int(facts.get("strike", 0))
	_note = "You take the %s" % find
	Variations.emit_event("find.taken", {"find": find})


func _end(won: bool) -> void:
	_over = true
	_over_at = Time.get_ticks_msec()
	_note = "You reached the bottom. Touch to go again" if won else "You fell on floor %d. Touch to start over" % floor_number
	Variations.emit_event("run.ended", {"won": won, "floor": floor_number, "felled": felled})
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var cell := _cell()
	var origin := _origin()
	draw_rect(Rect2(Vector2.ZERO, size), _tint.dark)
	for square in _seen:
		var lit := _in_sight(square)
		var rect := Rect2(origin + Vector2(square) * cell, Vector2(cell, cell)).grow(-1.0)
		var ground: Color = _tint.floor
		if not _open.has(square):
			draw_rect(rect, _tint.wall)
			continue
		draw_rect(rect, ground if lit else ground.darkened(0.3))
		if square == _stair:
			draw_rect(rect.grow(-cell * 0.2), _tint.stair)
		if _finds.has(square):
			var facts: Dictionary = (Variations.rule("finds") as Dictionary).get(_finds[square], {})
			draw_circle(rect.get_center(), cell * 0.2, Color(str(facts.get("colour", "f0ecfa"))))
	var known: Dictionary = Variations.rule("creatures")
	for creature in _creatures:
		if _in_sight(creature.at):
			var middle: Vector2 = origin + (Vector2(creature.at) + Vector2(0.5, 0.5)) * cell
			var colour := Color(str(known[creature.kind].get("colour", "f0ecfa")))
			draw_colored_polygon([middle + Vector2(0, -cell * 0.4), middle + Vector2(cell * 0.38, cell * 0.36), middle + Vector2(-cell * 0.38, cell * 0.36)], colour)
			draw_string(font, middle + Vector2(-cell * 0.5, -cell * 0.45), str(creature.health), HORIZONTAL_ALIGNMENT_CENTER, cell, 14, ink)
	draw_circle(origin + (Vector2(hero) + Vector2(0.5, 0.5)) * cell, cell * 0.36, _tint.hero)
	var top := "Floor %d of %d     Health %d of %d     Strike %d     Felled %d" % [floor_number, int(Variations.rule("floors", 5)), maxi(health, 0), most_health, strike, felled]
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.06), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.1), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink.darkened(0.15))
