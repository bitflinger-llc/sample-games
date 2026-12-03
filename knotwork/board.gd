extends Control
## One tangle at a time. Drag a knot with a finger; threads that cross are
## drawn in the warning colour.

var knots: Array[Vector2] = []
var threads: Array[Vector2i] = []
var _level := 0
var _held := -1
var _moves := 0
var _solved := false
var _wait := 0.0
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_make.call_deferred()


func _make() -> void:
	var sizes: Array = Variations.rule("tangles")
	var count := int(sizes[_level % sizes.size()])
	# The same seed always gives the same tangles. 0 means a new one every time.
	var seed_rule := int(Variations.rule("seed", 7))
	if seed_rule == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_rule * 1000 + _level
	# Scatter the knots, then join the nearest pairs whose thread crosses none.
	var flat: Array[Vector2] = []
	for i in count:
		flat.append(Vector2(_rng.randf(), _rng.randf()))
	var pairs := []
	for a in count:
		for b in range(a + 1, count):
			pairs.append([flat[a].distance_to(flat[b]), a, b])
	pairs.sort_custom(func(one: Array, two: Array) -> bool: return one[0] < two[0])
	threads.clear()
	var most := int(count * float(Variations.rule("threads.per_knot", 1.7)))
	for pair in pairs:
		if threads.size() >= most:
			break
		var fits := true
		for thread in threads:
			if _cross(flat[pair[1]], flat[pair[2]], flat[thread.x], flat[thread.y], pair[1], pair[2], thread.x, thread.y):
				fits = false
				break
		if fits:
			threads.append(Vector2i(pair[1], pair[2]))
	# Shuffle the knots onto a ring until the tangle is a tangle.
	var order := range(count)
	knots.resize(count)
	for attempt in 20:
		for i in range(count - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var keep: int = order[i]
			order[i] = order[j]
			order[j] = keep
		for i in count:
			knots[order[i]] = size / 2.0 + Vector2.from_angle(TAU * i / count) * minf(size.x, size.y) * 0.36
		if crossings() > 0:
			break
	_moves = 0
	_solved = false
	queue_redraw()


func _cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ai: int, bi: int, ci: int, di: int) -> bool:
	if ai == ci or ai == di or bi == ci or bi == di:
		return false
	return Geometry2D.segment_intersects_segment(a, b, c, d) != null


func _crossed(index: int) -> bool:
	var one := threads[index]
	for other in threads.size():
		if other != index:
			var two := threads[other]
			if _cross(knots[one.x], knots[one.y], knots[two.x], knots[two.y], one.x, one.y, two.x, two.y):
				return true
	return false


func crossings() -> int:
	var total := 0
	for i in threads.size():
		if _crossed(i):
			total += 1
	return total


func _input(event: InputEvent) -> void:
	if _solved:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_held = -1
			for i in knots.size():
				if knots[i].distance_to(event.position) < 44.0:
					_held = i
		elif _held >= 0:
			_held = -1
			_moves += 1
			var left := crossings()
			Variations.emit_event("knot.moved", {"crossings": left})
			if left == 0:
				_solved = true
				_wait = 1.6
				Variations.emit_event("tangle.solved", {"tangle": _level, "moves": _moves})
		queue_redraw()
	elif event is InputEventScreenDrag and _held >= 0:
		knots[_held] = event.position.clamp(Vector2(30, 30), size - Vector2(30, 30))
		queue_redraw()


func _process(delta: float) -> void:
	if _solved:
		_wait -= delta
		if _wait <= 0.0:
			_level += 1
			_make()


func _draw() -> void:
	for i in threads.size():
		var bad := _crossed(i)
		draw_line(knots[threads[i].x], knots[threads[i].y], _tint.crossed if bad else _tint.thread, 5.0 if bad else 4.0, true)
	for i in knots.size():
		draw_circle(knots[i], 20.0, _tint.held if i == _held else _tint.knot)
		draw_circle(knots[i], 9.0, _tint.back)
	var font := ThemeDB.fallback_font
	var line := "Untangled in %d moves" % _moves if _solved else "Tangle %d    %d threads cross" % [_level + 1, crossings()]
	draw_string(font, Vector2(0, 50), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, _tint.knot)
