extends Control
## The keep: the map, the hero, the creatures and the drawing. WASD or the
## arrows walk and space swings. On a phone the left half of the screen is a
## stick and a tap on the right half swings.

const TILE := 48.0

var _rows: Array = []
var _hero := Vector2.ZERO
var _start := Vector2.ZERO
var _face := Vector2.RIGHT
var _hearts := 4
var _keys := 0
var _swing := 0.0
var _rest := 0.0
var _safe := 0.0
var _foes: Array[Dictionary] = []
var _things: Array[Dictionary] = []     # keys, hearts, the treasure
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _swing_asked := false
var _note := "Find the keys. Space or a tap on the right swings"
var _note_time := 5.0
var _won := false
var _tint := {}
var _tiles := {}     # marks a child added to the legend, from the `tiles` rule


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_tiles = Variations.rule("tiles", {})
	_reset()


func _reset() -> void:
	_rows.clear()
	_foes.clear()
	_things.clear()
	var y := 0
	for row in Variations.rule("map.rows"):
		var line := ""
		for x in str(row).length():
			var mark: String = str(row)[x]
			var at := Vector2(x + 0.5, y + 0.5) * TILE
			match mark:
				"@": _start = at
				"e": _foes.append({"at": at, "hp": int(Variations.rule("creature.hp", 2)), "brute": false, "push": Vector2.ZERO})
				"B": _foes.append({"at": at, "hp": int(Variations.rule("brute.hp", 8)), "brute": true, "push": Vector2.ZERO})
				"k", "h", "$": _things.append({"at": at, "kind": mark})
			line += mark if mark in "#D" or _tiles.has(mark) else "."
		_rows.append(line)
		y += 1
	_hero = _start
	_hearts = int(Variations.rule("hero.hearts", 4))
	_keys = 0
	_won = false


func _solid(point: Vector2) -> bool:
	var cell := Vector2i((point / TILE).floor())
	if cell.y < 0 or cell.y >= _rows.size() or cell.x < 0 or cell.x >= str(_rows[cell.y]).length():
		return true
	var mark: String = str(_rows[cell.y])[cell.x]
	if mark == ".":
		return false
	if _tiles.has(mark):
		return bool(_tiles[mark].get("solid", false))
	return true


## The legend entry under a point, or an empty one for the keep's own marks.
func _tile_at(point: Vector2) -> Dictionary:
	var cell := Vector2i((point / TILE).floor())
	if cell.y < 0 or cell.y >= _rows.size() or cell.x < 0 or cell.x >= str(_rows[cell.y]).length():
		return {}
	return _tiles.get(str(_rows[cell.y])[cell.x], {})


## Moves a round body, one axis at a time, stopping at walls and doors.
func _slide(from: Vector2, step: Vector2, radius: float) -> Vector2:
	var to := from
	for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
		var next: Vector2 = to + axis
		var blocked := false
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			if _solid(next + corner * radius):
				blocked = true
		if not blocked:
			to = next
	return to


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_J]:
		_swing_asked = true
	elif event is InputEventScreenTouch:
		if event.pressed and event.position.x < size.x / 2.0:
			_stick_touch = event.index
			_stick_from = event.position
			_stick = Vector2.ZERO
		elif event.pressed:
			_swing_asked = true
		elif event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick = ((event.position - _stick_from) / 70.0).limit_length(1.0)


func _process(delta: float) -> void:
	_note_time -= delta
	queue_redraw()
	if _won:
		if _swing_asked:
			_swing_asked = false
			_reset()
		return
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var way := (keys + _stick).limit_length(1.0)
	if way.length() > 0.2:
		_face = way.normalized()
		var before := _hero
		var pace := float(Variations.rule("hero.speed", 230.0)) * float(_tile_at(_hero).get("slows", 1.0))
		_hero = _slide(_hero, way * pace * delta, 15.0)
		if _keys > 0 and _hero.distance_to(before + way * 3.0) > 2.0:
			_try_door(before + _face * 30.0)
	_swing = maxf(0.0, _swing - delta)
	_rest = maxf(0.0, _rest - delta)
	_safe = maxf(0.0, _safe - delta)
	if _swing_asked and _rest <= 0.0:
		_swing = 0.2
		_rest = 0.38
		Variations.emit_event("blade.swung", {})
		_strike()
	_swing_asked = false
	var hurts := int(_tile_at(_hero).get("hurts", 0))
	if hurts > 0 and _safe <= 0.0 and _hurt(hurts, Vector2.ZERO):
		return
	_foes_move(delta)
	_collect()


func _try_door(point: Vector2) -> void:
	var cell := Vector2i((point / TILE).floor())
	if cell.y >= 0 and cell.y < _rows.size() and str(_rows[cell.y])[cell.x] == "D":
		var line: String = _rows[cell.y]
		_rows[cell.y] = line.substr(0, cell.x) + "." + line.substr(cell.x + 1)
		_keys -= 1
		_say("The door opens")
		Variations.emit_event("door.opened", {})


func _strike() -> void:
	var reach := float(Variations.rule("blade.reach", 78.0))
	for foe in _foes.duplicate():
		var off: Vector2 = foe.at - _hero
		var size_of := 30.0 if foe.brute else 18.0
		if off.length() < reach + size_of and off.normalized().dot(_face) > 0.35:
			foe.hp -= 1
			foe.push = off.normalized() * 380.0
			if foe.hp <= 0:
				_foes.erase(foe)
				Variations.emit_event("creature.felled", {"brute": foe.brute})


func _foes_move(delta: float) -> void:
	for foe in _foes:
		var off: Vector2 = _hero - foe.at
		var radius := 28.0 if foe.brute else 16.0
		var step: Vector2 = foe.push * delta
		foe.push = foe.push.move_toward(Vector2.ZERO, 1400.0 * delta)
		if off.length() < 430.0 and foe.push.length() < 40.0:
			step += off.normalized() * float(Variations.rule("creature.speed", 95.0)) * (0.75 if foe.brute else 1.0) * delta
		foe.at = _slide(foe.at, step, radius)
		if off.length() < radius + 15.0 and _safe <= 0.0:
			if _hurt(2 if foe.brute else 1, off.normalized() * 40.0):
				return


## Takes hearts and pushes the hero back. True when the hero fell and the keep
## started again.
func _hurt(hearts: int, push: Vector2) -> bool:
	_hearts -= hearts
	_safe = 1.0
	_hero = _slide(_hero, push, 15.0)
	Variations.emit_event("hero.hurt", {"hearts": maxi(_hearts, 0)})
	if _hearts <= 0:
		_reset()
		_say("You wake at the gate")
		return true
	return false


func _collect() -> void:
	for thing in _things.duplicate():
		if thing.at.distance_to(_hero) < 30.0:
			match thing.kind:
				"k":
					_keys += 1
					_say("A key")
				"h":
					_hearts += 1
				"$":
					_won = true
					_say("The treasure of Thornkeep. Tap to play again")
					_note_time = 999.0
					Variations.emit_event("treasure.found", {})
			_things.erase(thing)


func _say(text: String) -> void:
	_note = text
	_note_time = 3.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _tint.wall)
	var origin := (size - Vector2(str(_rows[0]).length(), _rows.size()) * TILE) / 2.0
	draw_set_transform(origin)
	for y in _rows.size():
		for x in str(_rows[y]).length():
			var mark: String = str(_rows[y])[x]
			var box := Rect2(Vector2(x, y) * TILE, Vector2(TILE, TILE))
			if mark == ".":
				draw_rect(box, _tint.floor.darkened(0.06 * ((x + y) % 2)))
			elif _tiles.has(mark):
				var tile: Dictionary = _tiles[mark]
				draw_rect(box, _tint.floor)
				draw_rect(box.grow(-3), Color(str(tile.get("colour", "f0ecfa"))))
				if int(tile.get("hurts", 0)) > 0:
					for i in 3:
						var foot := box.position + Vector2(6 + i * 13, TILE - 10)
						draw_colored_polygon(PackedVector2Array([foot, foot + Vector2(12, 0), foot + Vector2(6, -22)]), _tint.blade)
			elif mark == "D":
				draw_rect(box.grow(-4), _tint.door)
				draw_circle(box.get_center(), 6.0, _tint.gold)
	for thing in _things:
		match thing.kind:
			"k":
				draw_circle(thing.at + Vector2(-6, 0), 8.0, _tint.gold)
				draw_rect(Rect2(thing.at + Vector2(0, -3), Vector2(16, 6)), _tint.gold)
			"h": _heart(thing.at, 10.0)
			"$":
				draw_rect(Rect2(thing.at - Vector2(18, 12), Vector2(36, 26)), _tint.door)
				draw_rect(Rect2(thing.at - Vector2(18, 14), Vector2(36, 8)), _tint.gold)
	for foe in _foes:
		var radius := 28.0 if foe.brute else 16.0
		draw_circle(foe.at, radius, (_tint.brute if foe.brute else _tint.creature).lightened(clampf(foe.push.length() / 400.0, 0.0, 0.6)))
		draw_circle(foe.at + Vector2(-radius * 0.35, -4), 3.5, Color.WHITE)
		draw_circle(foe.at + Vector2(radius * 0.35, -4), 3.5, Color.WHITE)
	if _safe <= 0.0 or int(_safe * 12.0) % 2 == 0:
		draw_circle(_hero, 15.0, _tint.hero)
		draw_circle(_hero + _face * 8.0, 4.0, _tint.wall)
	if _swing > 0.0:
		var reach := float(Variations.rule("blade.reach", 78.0))
		draw_arc(_hero, reach * 0.8, _face.angle() - 1.1, _face.angle() + 1.1, 12, _tint.blade, 8.0)
	draw_set_transform(Vector2.ZERO)
	for i in _hearts:
		_heart(Vector2(40 + i * 34, 40), 12.0)
	var font := ThemeDB.fallback_font
	if _keys > 0:
		draw_string(font, Vector2(40, 90), "Keys %d" % _keys, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, _tint.gold)
	if _note_time > 0.0:
		draw_string(font, Vector2(0, size.y - 30), _note, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color.WHITE)


func _heart(at: Vector2, radius: float) -> void:
	draw_circle(at + Vector2(-radius * 0.5, -radius * 0.3), radius * 0.6, Color("e3386b"))
	draw_circle(at + Vector2(radius * 0.5, -radius * 0.3), radius * 0.6, Color("e3386b"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-radius, 0), at + Vector2(radius, 0), at + Vector2(0, radius * 1.1)]), Color("e3386b"))
