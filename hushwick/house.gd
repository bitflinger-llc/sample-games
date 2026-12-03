extends Control
## Everything is measured in squares. A warden sees you when you are inside
## its cone of lamplight with no wall between, unless you stand in shadow
## and it is more than a square and a half away.

const BODY := 0.3

var _rows: Array = []
var _thief := Vector2.ZERO
var _start := Vector2.ZERO
var _ledger := Vector2.ZERO
var _exit := Vector2.ZERO
var _has_ledger := false
var _wardens: Array[Dictionary] = []   # {at, round, leg, back, facing}
var _alarm := 0.0
var _tries := 1
var _clock := 0.0
var _done := false
var _done_at := 0
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _note := ""
var _tint := {}
var _hud: Control             # the note and the alarm, from the `hud` slot


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	# The HUD is a slot: whatever fills it is laid over the house, and told
	# how things stand every frame through `show_state`.
	_hud = Variations.slot("hud").build.call()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	_rows = Variations.rule("map")
	for y in _rows.size():
		for x in str(_rows[y]).length():
			var middle := Vector2(x + 0.5, y + 0.5)
			match str(_rows[y])[x]:
				"P": _start = middle
				"L": _ledger = middle
				"E": _exit = middle
	_clock = 0.0
	_tries = 1
	_begin()


func _begin() -> void:
	_thief = _start
	_has_ledger = false
	_alarm = 0.0
	_done = false
	_wardens.clear()
	for round in Variations.rule("wardens"):
		var stops: Array[Vector2] = []
		for i in range(0, (round as Array).size() - 1, 2):
			stops.append(Vector2(float(round[i]) + 0.5, float(round[i + 1]) + 0.5))
		if stops.size() >= 2:
			_wardens.append({"at": stops[0], "round": stops, "leg": 1, "back": false, "facing": (stops[1] - stops[0]).normalized()})
	_note = "Take the ledger and leave by the green door"


func _mark(point: Vector2) -> String:
	var square := Vector2i(point.floor())
	if square.y < 0 or square.y >= _rows.size() or square.x < 0 or square.x >= str(_rows[square.y]).length():
		return "#"
	return str(_rows[square.y])[square.x]


func _fits(point: Vector2) -> bool:
	for corner in [Vector2(-BODY, -BODY), Vector2(BODY, -BODY), Vector2(-BODY, BODY), Vector2(BODY, BODY)]:
		if _mark(point + corner) == "#":
			return false
	return true


func _clear(from: Vector2, to: Vector2) -> bool:
	var gap := from.distance_to(to)
	var steps := int(gap / 0.12) + 1
	for i in steps:
		if _mark(from.lerp(to, float(i) / steps)) == "#":
			return false
	return true


func _sees(warden: Dictionary) -> bool:
	var to: Vector2 = _thief - warden.at
	var gap := to.length()
	if gap > float(Variations.rule("lamp.reach", 4.2)) or gap < 0.01:
		return gap < 0.01
	if absf(warden.facing.angle_to(to)) > deg_to_rad(float(Variations.rule("lamp.spread", 64.0))) / 2.0:
		return false
	if _mark(_thief) == "~" and gap > 1.5:
		return false
	return _clear(warden.at, _thief)


func _cell() -> float:
	return minf(size.x / str(_rows[0]).length(), size.y * 0.9 / _rows.size())


func _origin() -> Vector2:
	return Vector2((size.x - _cell() * str(_rows[0]).length()) / 2.0, size.y * 0.1)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _done:
		if pressed and Time.get_ticks_msec() - _done_at > 1200:
			_clock = 0.0
			_tries = 1
			_begin()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _stick_touch == -1:
			_stick_touch = event.index
			_stick_from = event.position
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick = ((event.position - _stick_from) / 80.0).limit_length(1.0)


func _process(delta: float) -> void:
	queue_redraw()
	_hud.show_state({"note": _note, "alarm": clampf(_alarm, 0.0, 1.0), "has_ledger": _has_ledger, "tries": _tries, "seconds": _clock, "hidden": _mark(_thief) == "~"})
	if _done:
		return
	_clock += delta
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var step := (keys + _stick).limit_length(1.0) * float(Variations.rule("thief.speed", 3.4)) * delta
	if _fits(Vector2(_thief.x + step.x, _thief.y)):
		_thief.x += step.x
	if _fits(Vector2(_thief.x, _thief.y + step.y)):
		_thief.y += step.y
	var seen := false
	for warden in _wardens:
		var stops: Array[Vector2] = warden.round
		var goal: Vector2 = stops[warden.leg]
		var to: Vector2 = goal - warden.at
		var pace := float(Variations.rule("warden.speed", 1.6)) * delta
		if to.length() <= pace:
			warden.at = goal
			# Walk the round to its end, then back the way it came.
			if (not warden.back and warden.leg == stops.size() - 1) or (warden.back and warden.leg == 0):
				warden.back = not warden.back
			warden.leg += -1 if warden.back else 1
		else:
			warden.at += to.normalized() * pace
			warden.facing = warden.facing.slerp(to.normalized(), minf(1.0, delta * 6.0)).normalized()
		seen = seen or _sees(warden)
	if seen:
		_alarm += delta / float(Variations.rule("alarm.seconds", 0.9))
		Variations.emit_event("thief.seen", {"alarm": _alarm})
		if _alarm >= 1.0:
			_tries += 1
			Variations.emit_event("thief.caught", {"tries": _tries})
			_begin()
			_note = "Caught. The night starts over"
			return
	else:
		_alarm = maxf(0.0, _alarm - delta * 0.4)
	if not _has_ledger and _thief.distance_to(_ledger) < 0.6:
		_has_ledger = true
		_note = "You have the ledger. Get to the green door"
		Variations.emit_event("ledger.taken", {})
	if _thief.distance_to(_exit) < 0.6:
		if _has_ledger:
			_done = true
			_done_at = Time.get_ticks_msec()
			_note = "Out, in %d seconds and %d %s. Touch to play again" % [int(_clock), _tries, "try" if _tries == 1 else "tries"]
			Variations.emit_event("thief.escaped", {"seconds": _clock, "tries": _tries})
		else:
			_note = "Not without the ledger"


func _draw() -> void:
	var cell := _cell()
	var origin := _origin()
	draw_rect(Rect2(Vector2.ZERO, size), _tint.wall)
	for y in _rows.size():
		for x in str(_rows[y]).length():
			var mark: String = str(_rows[y])[x]
			if mark != "#":
				draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell + 1, cell + 1)), _tint.shadow if mark == "~" else _tint.floor)
	draw_rect(Rect2(origin + (_exit - Vector2(0.4, 0.4)) * cell, Vector2(cell, cell) * 0.8), _tint.exit)
	if not _has_ledger:
		draw_rect(Rect2(origin + (_ledger - Vector2(0.25, 0.3)) * cell, Vector2(cell * 0.5, cell * 0.6)), _tint.ledger)
	# Each cone of lamplight, cut short where a wall stands in it.
	var reach := float(Variations.rule("lamp.reach", 4.2))
	var spread := deg_to_rad(float(Variations.rule("lamp.spread", 64.0)))
	for warden in _wardens:
		var fan := PackedVector2Array([origin + warden.at * cell])
		for ray in 17:
			var way: Vector2 = warden.facing.rotated(spread * (ray / 16.0 - 0.5))
			var far := 0.0
			while far < reach and _mark(warden.at + way * (far + 0.12)) != "#":
				far += 0.12
			fan.append(origin + (warden.at + way * far) * cell)
		# One triangle at a time: a cone pressed flat against a wall is not a
		# shape the polygon drawer accepts.
		var light: Color = _tint.lamp
		var glow := Color(light, 0.22 + 0.3 * _alarm)
		for ray in range(1, fan.size() - 1):
			draw_primitive(PackedVector2Array([fan[0], fan[ray], fan[ray + 1]]), PackedColorArray([glow, glow, glow]), PackedVector2Array())
		draw_circle(origin + warden.at * cell, cell * 0.3, _tint.warden)
	var thief: Color = _tint.thief
	draw_circle(origin + _thief * cell, cell * 0.26, thief.darkened(0.45) if _mark(_thief) == "~" else thief)

