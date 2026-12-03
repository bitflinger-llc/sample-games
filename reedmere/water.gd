extends Control
## The water, the boat and the line. Nothing uses physics: the hook takes
## whatever swims within its own length of it.

const SURFACE := 0.22          # where the water starts, in parts of the screen

var points := 0
var _boat := 0.5               # across the screen, 0 to 1
var _aim := 0.5
var _row := 0                  # keys: -1, 0 or 1
var _held := false
var _depth := 0.0              # the hook, 0 at the boat to 1 at the bed
var _on_hook := {}             # what the hook holds, or empty
var _swimmers: Array[Dictionary] = []
var _left := 0.0
var _landed := 0
var _last := ""
var _over := false
var _over_at := 0
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rng.randomize()
	_begin()


func _begin() -> void:
	points = 0
	_landed = 0
	_depth = 0.0
	_on_hook = {}
	_last = "Lower the line"
	_over = false
	_left = float(Variations.rule("outing.seconds", 90.0))
	_swimmers.clear()
	var kinds: Array = Variations.rule("fish")
	for kind: Dictionary in kinds:
		for i in int(kind.get("count", 1)):
			_swimmers.append(_spawn(kind, _rng.randf()))
	for i in int(Variations.rule("snags", 4)):
		_swimmers.append(_spawn({"name": "boot", "colour": "", "depth": [0.2, 0.9], "speed": 25.0, "length": 40.0, "points": 0}, _rng.randf()))


func _spawn(kind: Dictionary, across: float) -> Dictionary:
	var band: Array = kind.depth
	return {
		"kind": kind,
		"x": across,
		"y": _rng.randf_range(float(band[0]), float(band[1])),
		"way": 1.0 if _rng.randf() < 0.5 else -1.0,
		"pace": float(kind.speed) * _rng.randf_range(0.75, 1.25),
		"wobble": _rng.randf() * TAU,
	}


func _hook_at() -> Vector2:
	var top := size.y * SURFACE
	return Vector2(_boat * size.x, top + _depth * (size.y * 0.96 - top))


func _place(swimmer: Dictionary) -> Vector2:
	var top := size.y * SURFACE
	return Vector2(float(swimmer.x) * size.x, top + float(swimmer.y) * (size.y * 0.96 - top))


func _unhandled_input(event: InputEvent) -> void:
	if _over:
		if (event is InputEventScreenTouch or event is InputEventKey) and event.pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventScreenTouch:
		_held = event.pressed
		if event.pressed:
			_aim = event.position.x / size.x
	elif event is InputEventScreenDrag:
		_aim = event.position.x / size.x
	elif event is InputEventKey and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_DOWN, KEY_S]:
			_held = event.pressed
		elif event.keycode in [KEY_LEFT, KEY_A]:
			_row = -1 if event.pressed else (0 if _row == -1 else _row)
		elif event.keycode in [KEY_RIGHT, KEY_D]:
			_row = 1 if event.pressed else (0 if _row == 1 else _row)


func _process(delta: float) -> void:
	queue_redraw()
	if _over:
		return
	_left -= delta
	if _left <= 0.0:
		_over = true
		_over_at = Time.get_ticks_msec()
		Variations.emit_event("outing.ended", {"points": points, "landed": _landed})
		return
	var reach := float(Variations.rule("boat.speed", 420.0)) * delta / size.x
	if _row != 0:
		_aim = clampf(_boat + _row * 0.05, 0.04, 0.96)
	# The boat only rows while the line is up, or nearly.
	if _depth < 0.08:
		_boat = move_toward(_boat, clampf(_aim, 0.04, 0.96), reach)
	var pace := float(Variations.rule("line.speed", 0.55))
	if not _on_hook.is_empty():
		_depth -= pace * delta * (0.5 if str(_on_hook.kind.name) == "boot" else 1.0)
	elif _held:
		_depth += pace * delta
	else:
		_depth -= pace * 1.6 * delta
	_depth = clampf(_depth, 0.0, 1.0)
	for swimmer in _swimmers:
		swimmer.x = float(swimmer.x) + float(swimmer.way) * float(swimmer.pace) * delta / size.x
		swimmer.wobble = float(swimmer.wobble) + delta * 2.0
		if float(swimmer.x) > 1.08:
			swimmer.way = -1.0
		elif float(swimmer.x) < -0.08:
			swimmer.way = 1.0
	if _on_hook.is_empty() and _depth > 0.05:
		var hook := _hook_at()
		for swimmer in _swimmers:
			if _place(swimmer).distance_to(hook) < float(swimmer.kind.length) * 0.5:
				_on_hook = swimmer
				_swimmers.erase(swimmer)
				Variations.emit_event("fish.hooked", {"kind": str(swimmer.kind.name)})
				break
	elif not _on_hook.is_empty() and _depth <= 0.0:
		var kind: Dictionary = _on_hook.kind
		var worth := int(kind.points)
		points += worth
		if worth > 0:
			_landed += 1
			_last = "A %s: %d" % [str(kind.name), worth]
		else:
			_last = "An old boot"
		Variations.emit_event("fish.landed", {"kind": str(kind.name), "points": worth, "total": points})
		# Another of the same comes in from the side.
		var fresh := _spawn(kind, -0.08 if _rng.randf() < 0.5 else 1.08)
		_swimmers.append(fresh)
		_on_hook = {}


func _fish(at: Vector2, kind: Dictionary, way: float, wobble: float) -> void:
	var length := float(kind.length)
	if str(kind.name) == "boot":
		draw_rect(Rect2(at + Vector2(-length * 0.2, -length * 0.5), Vector2(length * 0.4, length * 0.8)), _tint.snag)
		draw_rect(Rect2(at + Vector2(-length * 0.2, length * 0.1), Vector2(length * 0.7, length * 0.25)), _tint.snag)
		return
	var colour := Color(str(kind.colour))
	var body := PackedVector2Array()
	for i in 16:
		var turn := TAU * i / 16.0
		body.append(at + Vector2(cos(turn) * length * 0.5, sin(turn) * length * 0.22))
	draw_colored_polygon(body, colour)
	var tail := at - Vector2(way * length * 0.45, 0)
	var flick := sin(wobble * 4.0) * length * 0.08
	draw_primitive(PackedVector2Array([tail, tail + Vector2(-way * length * 0.3, -length * 0.22 + flick), tail + Vector2(-way * length * 0.3, length * 0.22 + flick)]), PackedColorArray([colour, colour, colour]), PackedVector2Array())
	draw_circle(at + Vector2(way * length * 0.3, -length * 0.05), maxf(2.0, length * 0.04), _tint.deep)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var top := size.y * SURFACE
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, top)), _tint.sky)
	var bands := 14
	for i in bands:
		var from := top + (size.y - top) * i / bands
		draw_rect(Rect2(0, from, size.x, (size.y - top) / bands + 1.0), (_tint.water as Color).lerp(_tint.deep, float(i) / (bands - 1)))
	for swimmer in _swimmers:
		_fish(_place(swimmer) + Vector2(0, sin(float(swimmer.wobble)) * 4.0), swimmer.kind, float(swimmer.way), float(swimmer.wobble))
	var boat := Vector2(_boat * size.x, top)
	var hook := _hook_at()
	draw_line(boat + Vector2(0, -34), hook, _tint.line, 2.0)
	draw_arc(hook + Vector2(-5, 0), 6.0, 0.0, PI, 10, _tint.line, 3.0)
	if not _on_hook.is_empty():
		_fish(hook + Vector2(0, 14), _on_hook.kind, 1.0, 0.0)
	draw_colored_polygon(PackedVector2Array([boat + Vector2(-70, -16), boat + Vector2(70, -16), boat + Vector2(48, 10), boat + Vector2(-48, 10)]), _tint.boat)
	draw_line(boat + Vector2(-20, -16), boat + Vector2(0, -34), _tint.boat, 4.0)
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.08), "Catch %d" % points, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	draw_string(font, Vector2(0, size.y * 0.08), _last, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, ink)
	draw_string(font, Vector2(0, size.y * 0.08), "%d s" % ceili(maxf(_left, 0.0)), HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.96, 30, ink)
	if _over:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_tint.deep, 0.7))
		draw_string(font, Vector2(0, size.y * 0.45), "The light has gone", HORIZONTAL_ALIGNMENT_CENTER, size.x, 50, ink)
		draw_string(font, Vector2(0, size.y * 0.56), "%d fish for %d. Touch to go out again" % [_landed, points], HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, ink)
