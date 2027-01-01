extends "res://layers/paper-run/hero.gd"
## Paper Run's hero with two more moves, each switched by a rule: a dash in
## any of eight directions (the Dash button, or J, aimed with the arrows or
## WASD) that comes back on landing, and sliding down and kicking off walls.
## Jumping keeps everything the parent gives it: the short hop, the late
## jump off a ledge and the early press before landing.

var _dash_left := 0.0
var _dash_ready := true
var _dash_way := Vector2.RIGHT
var _lock := 0.0
var _has_button := false
var _glow := 0.0


func _init() -> void:
	colour = Color("2ee6c5")


func read_input() -> Dictionary:
	var input := super.read_input()
	if pad != null:
		if not _has_button:
			_has_button = true
			pad.add_button("dash", "Dash", KEY_J)
			pad.jump_keys = [KEY_SPACE, KEY_Z]
		input.dash = pad.take("dash")
	return input


func step(input: Dictionary, delta: float) -> void:
	var can_dash: bool = Variations.rule("climber.dash", true)
	var can_climb: bool = Variations.rule("climber.climb", true)
	_lock = maxf(0.0, _lock - delta)
	_glow = maxf(0.0, _glow - delta)
	if is_on_floor() and not _dash_ready and _dash_left <= 0.0:
		_dash_ready = true
		_glow = 0.3
	if can_dash and _dash_ready and _dash_left <= 0.0 and input.get("dash", false):
		_dash_ready = false
		_dash_left = float(Variations.rule("climber.dash_time", 0.16))
		var way: Vector2 = input.get("way", Vector2.ZERO)
		if way == Vector2.ZERO:
			way = Vector2(float(input.x), float(input.get("y", 0.0)))
		if way.length() < 0.3:
			way = Vector2(facing, 0)
		_dash_way = way.normalized()
		_rising = false
		_buffer = 0.0
		_emit("hero.dashed", {"hero": self})
	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = _dash_way * float(Variations.rule("climber.dash_speed", 950.0))
		if _dash_left <= 0.0:
			velocity *= 0.45
		_emit("hero.physics", {"hero": self, "delta": delta,
			"jump_pressed": input.jump_pressed, "jump_held": input.jump_held})
		_travel(delta)
		return
	if _lock <= 0.0:
		velocity.x = move_toward(velocity.x, float(input.x) * float(Variations.rule("hero.speed", 330.0)), 2600.0 * delta)
	velocity.y = minf(velocity.y + float(Variations.rule("world.gravity", 1700.0)) * delta, 1100.0)
	var on_wall := can_climb and is_on_wall_only()
	if on_wall and velocity.y > 0.0 and signf(float(input.x)) == -signf(get_wall_normal().x):
		velocity.y = minf(velocity.y, float(Variations.rule("climber.slide", 140.0)))
	if input.jump_pressed and on_wall:
		velocity = Vector2(get_wall_normal().x * 430.0, -660.0)
		_lock = 0.13
		_squash = 1.35
		_rising = true
		_buffer = 0.0
		_emit("hero.jumped", {"hero": self})
		_jump({"jump_pressed": false, "jump_held": input.jump_held}, delta)
	else:
		_jump(input, delta)
	_emit("hero.physics", {"hero": self, "delta": delta,
		"jump_pressed": input.jump_pressed, "jump_held": input.jump_held})
	_travel(delta)


## Whether the dash is ready: it comes back on landing.
func dash_ready() -> bool:
	return _dash_ready and _dash_left <= 0.0


func extra_state() -> Dictionary:
	return {"dash": _dash_ready, "left": _dash_left, "lock": _lock}


func restore_extra(saved: Dictionary) -> void:
	_dash_ready = saved.get("dash", true)
	_dash_left = saved.get("left", 0.0)
	_lock = saved.get("lock", 0.0)


func _draw() -> void:
	super()
	if _dash_left > 0.0:
		for i in 3:
			draw_rect(Rect2(Vector2(-size.x / 2.0, -size.y) - _dash_way * (18.0 + i * 16.0), size), Color(colour, 0.3 - i * 0.08))
	elif Variations.rule("climber.dash", true):
		# A gem over the head: lit when the dash is ready, hollow when spent.
		var gem := PackedVector2Array([Vector2(0, -size.y - 24), Vector2(8, -size.y - 14), Vector2(0, -size.y - 4), Vector2(-8, -size.y - 14)])
		if _dash_ready:
			draw_colored_polygon(gem, Color("f0ecfa") if _glow > 0.0 else colour.lightened(0.3))
		else:
			gem.append(gem[0])
			draw_polyline(gem, Color(Kit.INK, 0.7), 2.0)
