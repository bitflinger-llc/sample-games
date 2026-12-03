extends Control
## The sky is 1280 by 720 units, scaled to the screen. Everything is a point
## with a size; a hit is two points close enough.

const BOARD := Vector2(1280, 720)

var points := 0
var lives := 0
var _kite := Vector2(640, 600)
var _lines := 1
var _fire := 0.0
var _safe := 0.0                       # seconds of mercy after a hit
var _clock := 0.0
var _next := 0                         # the next flight on the timetable
var _queued: Array[Dictionary] = []    # {at, kind, x} raiders still to appear
var _raiders: Array[Dictionary] = []   # {at, kind, health, age, wait, home}
var _shots: Array[Vector2] = []
var _theirs: Array[Dictionary] = []    # {at, way}
var _charms: Array[Vector2] = []
var _downed := 0
var _drag := -1
var _over := false
var _over_at := 0
var _note := ""
var _note_until := 0.0
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_begin()


func _begin() -> void:
	points = 0
	lives = int(Variations.rule("kite.lives", 3))
	_kite = Vector2(640, 600)
	_lines = 1
	_clock = 0.0
	_next = 0
	_downed = 0
	_safe = 0.0
	_queued.clear()
	_raiders.clear()
	_shots.clear()
	_theirs.clear()
	_charms.clear()
	_over = false
	_note = "Drag to fly"


func _fit() -> float:
	return minf(size.x / BOARD.x, size.y / BOARD.y)


func _raider(kind: String) -> Dictionary:
	return (Variations.rule("raiders") as Dictionary).get(kind, {})


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventScreenTouch:
		_drag = event.index if event.pressed else (-1 if event.index == _drag else _drag)
	elif event is InputEventScreenDrag and event.index == _drag:
		# The kite moves as far as the finger does, wherever the finger is.
		_kite += event.relative / _fit() * 1.2


func _end(won: bool) -> void:
	_over = true
	_over_at = Time.get_ticks_msec()
	_note = ("The sky is clear. %d points. Touch to fly again" if won else "The kite is down. %d points. Touch to try again") % points
	Variations.emit_event("game.ended", {"won": won, "points": points})


## Calls in `count` raiders of `kind`, a third of a second apart, across the
## sky at `x` from 0 (left) to 1 (right). Handed out with `clock.tick`.
func _send_flight(kind: String, count: int, x: float) -> bool:
	if not (Variations.rule("raiders") as Dictionary).has(kind):
		return false
	for i in clampi(count, 0, 30):
		_queued.append({"at": _clock + i * 0.35, "kind": kind, "x": clampf(x, 0.05, 0.95) * BOARD.x})
	return true


## Shows a line of text at the top for a few seconds.
func _say(text: String) -> void:
	_note = text
	_note_until = _clock + 3.0


func _process(delta: float) -> void:
	queue_redraw()
	if _over:
		return
	var second_before := int(_clock)
	_clock += delta
	# Once a second, a tick for games built on this one, with a way to call in
	# raiders of their own.
	if int(_clock) > second_before:
		Variations.emit_event("clock.tick", {"seconds": int(_clock), "send_flight": _send_flight, "note": _say})
	_safe = maxf(0.0, _safe - delta)
	if (_clock > 2.5 and _note == "Drag to fly") or (_note_until > 0.0 and _clock > _note_until):
		_note = ""
		_note_until = 0.0
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	_kite = (_kite + keys * 520.0 * delta).clamp(Vector2(30, 80), BOARD - Vector2(30, 30))
	# The timetable: a flight is a file of raiders, one every third of a second.
	var flights: Array = Variations.rule("flights")
	while _next < flights.size() and float(flights[_next][0]) <= _clock:
		var flight: Array = flights[_next]
		for i in int(flight[2]):
			_queued.append({"at": _clock + i * 0.35, "kind": str(flight[1]), "x": float(flight[3]) * BOARD.x})
		_next += 1
	for waiting in _queued.duplicate():
		if waiting.at <= _clock:
			_queued.erase(waiting)
			var facts := _raider(waiting.kind)
			_raiders.append({"at": Vector2(waiting.x, -40.0), "kind": waiting.kind, "health": int(facts.get("health", 1)), "age": 0.0, "wait": float(facts.get("shots", 0.0)), "home": waiting.x})
	_fire -= delta
	if _fire <= 0.0:
		_fire = float(Variations.rule("kite.pace", 0.16))
		for line in _lines:
			_shots.append(_kite + Vector2((line - (_lines - 1) / 2.0) * 18.0, -20.0))
	for i in range(_shots.size() - 1, -1, -1):
		_shots[i].y -= 900.0 * delta
		if _shots[i].y < -20.0:
			_shots.remove_at(i)
	for raider in _raiders.duplicate():
		var facts := _raider(raider.kind)
		var reach := float(facts.get("size", 20))
		raider.age += delta
		raider.at.y += float(facts.get("speed", 100)) * delta
		# The biggest raiders stop a third of the way down and hold there.
		if reach > 50.0:
			raider.at.y = minf(raider.at.y, 170.0)
		raider.at.x = clampf(raider.home + sin(raider.age * 1.8) * float(facts.get("sway", 0)), reach, BOARD.x - reach)
		if float(facts.get("shots", 0.0)) > 0.0:
			raider.wait -= delta
			if raider.wait <= 0.0 and raider.at.y > 0.0:
				raider.wait = float(facts.get("shots", 1.0))
				_theirs.append({"at": raider.at, "way": (_kite - raider.at).normalized()})
		for i in range(_shots.size() - 1, -1, -1):
			if _shots[i].distance_to(raider.at) < reach:
				_shots.remove_at(i)
				raider.health -= int(Variations.rule("kite.harm", 1))
		if raider.health <= 0:
			_raiders.erase(raider)
			points += int(facts.get("points", 10))
			_downed += 1
			Variations.emit_event("raider.downed", {"raider": raider.kind, "points": points})
			if _downed % maxi(1, int(Variations.rule("charm.every", 8))) == 0:
				_charms.append(raider.at)
		elif raider.at.y > BOARD.y + 60.0:
			_raiders.erase(raider)
		elif raider.at.distance_to(_kite) < reach + 12.0:
			_hit()
	for shot in _theirs.duplicate():
		shot.at += shot.way * 240.0 * delta
		if shot.at.distance_to(_kite) < 14.0:
			_theirs.erase(shot)
			_hit()
		elif shot.at.y > BOARD.y + 20.0 or shot.at.y < -60.0 or shot.at.x < -20.0 or shot.at.x > BOARD.x + 20.0:
			_theirs.erase(shot)
	for i in range(_charms.size() - 1, -1, -1):
		_charms[i].y += 140.0 * delta
		if _charms[i].distance_to(_kite) < 34.0:
			_charms.remove_at(i)
			_lines = mini(5, _lines + 1)
			Variations.emit_event("charm.caught", {"lines": _lines})
		elif _charms[i].y > BOARD.y + 20.0:
			_charms.remove_at(i)
	if not _over and _next >= flights.size() and _queued.is_empty() and _raiders.is_empty():
		_end(true)


func _hit() -> void:
	if _safe > 0.0 or _over:
		return
	lives -= 1
	_safe = 2.0
	_lines = maxi(1, _lines - 1)
	Variations.emit_event("kite.hit", {"lives": lives})
	if lives <= 0:
		_end(false)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_set_transform((size - BOARD * _fit()) / 2.0, 0.0, Vector2(_fit(), _fit()))
	# Stars drifting down, placed by sums so they need no list.
	for star in 40:
		var x := fmod(star * 197.3, BOARD.x)
		var y := fmod(star * 91.7 + _clock * (30.0 + star % 5 * 14.0), BOARD.y)
		draw_circle(Vector2(x, y), 1.5 + star % 3, _tint.star)
	for shot in _shots:
		draw_rect(Rect2(shot - Vector2(2.5, 9), Vector2(5, 18)), _tint.shot)
	for charm in _charms:
		draw_circle(charm, 13.0, _tint.charm)
		draw_arc(charm, 18.0, 0.0, TAU, 20, _tint.charm, 2.0)
	for raider in _raiders:
		var facts := _raider(raider.kind)
		var reach := float(facts.get("size", 20))
		var at: Vector2 = raider.at
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, reach), at + Vector2(reach, -reach * 0.6), at + Vector2(0, -reach * 0.2), at + Vector2(-reach, -reach * 0.6)]), Color(str(facts.get("colour", "f0ecfa"))))
	for shot in _theirs:
		draw_circle(shot.at, 7.0, _tint.their_shot)
	if not _over and (_safe <= 0.0 or int(_safe * 12.0) % 2 == 0):
		draw_colored_polygon(PackedVector2Array([_kite + Vector2(0, -24), _kite + Vector2(20, 8), _kite + Vector2(0, 22), _kite + Vector2(-20, 8)]), _tint.kite)
	draw_string(font, Vector2(30, 44), "Points %d     Lives %d     Lines of fire %d" % [points, maxi(lives, 0), _lines], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(0, 380), _note, HORIZONTAL_ALIGNMENT_CENTER, BOARD.x, 26, ink)
