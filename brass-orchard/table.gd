extends Control
## The table is 420 by 720 units, scaled to the screen's height. The ball is
## moved in many small steps a frame. A rail is a line; a flipper is a line
## that turns, and passes on the speed of the point the ball touches.

const TABLE := Vector2(420, 720)
const RADIUS := 9.0
const STEPS := 10
const FLIPPER := 64.0
const REST := 0.5       # radians below level
const RAISED := -0.55   # radians above level
## The table's outline, in table units.
const SHAPE := [Vector2(40, 110), Vector2(110, 30), Vector2(310, 30), Vector2(380, 110), Vector2(380, 720), Vector2(40, 720)]

const RAILS := [
	[40, 110, 110, 30], [110, 30, 310, 30], [310, 30, 380, 110],
	[40, 110, 40, 505], [380, 110, 380, 505],
	[40, 505, 135, 597], [380, 505, 285, 597],
]

var points := 0
var balls_left := 0
var _ball := Vector2.ZERO
var _speed := Vector2.ZERO
var _in_play := false
var _turn := [REST, REST]        # each flipper's angle, left then right
var _held := [false, false]
var _touches := {}               # touch index -> side
var _lit: Array[bool] = []
var _flash := 0.0
var _over := false
var _over_at := 0
var _note := ""
var _tint := {}
var _rng := RandomNumberGenerator.new()
var _skin: Node2D                # what fills the `skin` slot, drawn under the ball


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rng.randomize()
	# The table's art is a slot. A game built on this one can fill it with a
	# Node2D of its own, drawn on the same 420 by 760 table, under the rails,
	# bumpers, flippers and ball. Without one, the table is a plain shape.
	var skin := Variations.slot("skin")
	if not skin.is_empty():
		_skin = skin.build.call()
		_skin.show_behind_parent = true
		add_child(_skin)
	_begin()


func _begin() -> void:
	points = 0
	balls_left = int(Variations.rule("balls", 3))
	_lit.resize((Variations.rule("lights") as Array).size())
	_lit.fill(false)
	_in_play = false
	_over = false
	_note = "Tap to serve"


func _fit() -> float:
	return size.y / TABLE.y


func _origin() -> Vector2:
	return Vector2((size.x - TABLE.x * _fit()) / 2.0, 0.0)


func _pivot(side: int) -> Vector2:
	return Vector2(135, 600) if side == 0 else Vector2(285, 600)


## The way a flipper points: the left one to the right, the right one to the left.
func _along(side: int) -> Vector2:
	return Vector2(cos(_turn[side]), sin(_turn[side])) if side == 0 else Vector2(-cos(_turn[side]), sin(_turn[side]))


func _serve() -> void:
	_ball = Vector2(_rng.randf_range(150.0, 270.0), 60.0)
	_speed = Vector2(_rng.randf_range(-120.0, 120.0), 80.0)
	_in_play = true
	_note = ""


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = 0 if event.position.x < size.x / 2.0 else 1
			if not _in_play:
				_serve()
		else:
			_touches.erase(event.index)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE and not _in_play:
		_serve()


## Push the ball out of a line it overlaps and bounce it off. `carry` is how
## fast the line itself is moving where the ball touches it.
func _strike(from: Vector2, to: Vector2, bounce: float, carry: Vector2) -> bool:
	var span := to - from
	var near := from + span * clampf((_ball - from).dot(span) / span.length_squared(), 0.0, 1.0)
	var gap := _ball - near
	var apart := gap.length()
	if apart >= RADIUS or apart < 0.0001:
		return false
	var out := gap / apart
	_ball = near + out * RADIUS
	var against := _speed - carry
	var into := against.dot(out)
	if into < 0.0:
		_speed = against - out * into * (1.0 + bounce) + carry
	return true


func _process(delta: float) -> void:
	if _skin:
		_skin.position = _origin()
		_skin.scale = Vector2(_fit(), _fit())
	queue_redraw()
	_flash = maxf(0.0, _flash - delta)
	if _over:
		return
	_held[0] = _touches.values().has(0) or Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
	_held[1] = _touches.values().has(1) or Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
	var swing := float(Variations.rule("flipper.speed", 20.0))
	var step := minf(delta, 0.05) / STEPS
	for i in STEPS:
		var spin := [0.0, 0.0]
		for side in 2:
			var want: float = RAISED if _held[side] else REST
			var before: float = _turn[side]
			_turn[side] = move_toward(before, want, swing * step)
			spin[side] = (_turn[side] - before) / step
		if not _in_play:
			continue
		_speed.y += float(Variations.rule("table.tilt", 950.0)) * step
		_speed = _speed.limit_length(1500.0)
		_ball += _speed * step
		for rail in RAILS:
			_strike(Vector2(rail[0], rail[1]), Vector2(rail[2], rail[3]), 0.45, Vector2.ZERO)
		for side in 2:
			var pivot := _pivot(side)
			var arm: Vector2 = _ball - pivot
			# The speed of the flipper under the ball: a turn about the pivot.
			var turning: float = spin[side] if side == 0 else -spin[side]
			var carry := Vector2(-arm.y, arm.x) * turning
			_strike(pivot, pivot + _along(side) * FLIPPER, 0.35, carry)
		for bumper in Variations.rule("bumpers"):
			var middle := Vector2(float(bumper[0]), float(bumper[1]))
			var reach := float(bumper[2]) + RADIUS
			if _ball.distance_to(middle) < reach:
				var out := (_ball - middle).normalized()
				_ball = middle + out * reach
				_speed = out * float(Variations.rule("bumper.kick", 520.0))
				points += int(Variations.rule("bumper.points", 100))
				_flash = 0.12
				Variations.emit_event("bumper.hit", {"points": points})
		var lights: Array = Variations.rule("lights")
		for light in lights.size():
			if not _lit[light] and _ball.distance_to(Vector2(float(lights[light][0]), float(lights[light][1]))) < RADIUS + 12.0:
				_lit[light] = true
				points += 50
				if not _lit.has(false):
					_lit.fill(false)
					points += int(Variations.rule("lights.bonus", 1000))
					_note = "Every light lit: %d" % int(Variations.rule("lights.bonus", 1000))
					Variations.emit_event("lights.completed", {"points": points})
		if _ball.y > TABLE.y + 30.0:
			_in_play = false
			balls_left -= 1
			Variations.emit_event("ball.drained", {"left": balls_left})
			if balls_left <= 0:
				_over = true
				_over_at = Time.get_ticks_msec()
				_note = "Game over. %d points. Touch to play again" % points
				Variations.emit_event("game.ended", {"points": points})
			else:
				_note = "Tap to serve"
			break


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.1), "Points %d" % points, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, ink)
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.17), "Balls %d" % balls_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.25), _note, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.28, 22, _tint.lit, 3)
	draw_set_transform(_origin(), 0.0, Vector2(_fit(), _fit()))
	if not _skin:
		draw_colored_polygon(PackedVector2Array(SHAPE), _tint.table)
	for rail in RAILS:
		draw_line(Vector2(rail[0], rail[1]), Vector2(rail[2], rail[3]), _tint.rail, 5.0)
	var lights: Array = Variations.rule("lights")
	for light in lights.size():
		var rail_colour: Color = _tint.rail
		draw_circle(Vector2(float(lights[light][0]), float(lights[light][1])), 9.0, _tint.lit if _lit[light] else rail_colour.darkened(0.6))
	for bumper in Variations.rule("bumpers"):
		var body: Color = _tint.bumper
		draw_circle(Vector2(float(bumper[0]), float(bumper[1])), float(bumper[2]), body.lightened(0.4) if _flash > 0.0 else body)
		draw_arc(Vector2(float(bumper[0]), float(bumper[1])), float(bumper[2]) * 0.55, 0.0, TAU, 24, _tint.rail, 2.0)
	for side in 2:
		draw_line(_pivot(side), _pivot(side) + _along(side) * FLIPPER, _tint.flipper, 12.0)
		draw_circle(_pivot(side), 7.0, _tint.flipper)
	if _in_play:
		draw_circle(_ball, RADIUS, _tint.ball)
