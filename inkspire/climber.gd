extends "res://layers/paper-run/hero.gd"
## Paper Run's hero with two more moves, each switched by a rule: an air dash
## (the D button, or J) and sliding down and jumping off walls.

var _dash_left := 0.0
var _dash_ready := true
var _dash_way := Vector2.RIGHT
var _lock := 0.0
var _has_button := false


func _init() -> void:
	colour = Color("2ee6c5")


func _physics_process(delta: float) -> void:
	if pad != null and not _has_button:
		_has_button = true
		pad.add_button("dash", "D", KEY_J)
	var input := read_input()
	var can_dash: bool = Variations.rule("climber.dash", true)
	var can_climb: bool = Variations.rule("climber.climb", true)
	_lock = maxf(0.0, _lock - delta)
	if is_on_floor():
		_dash_ready = true
		_jumps = 0
	if can_dash and _dash_ready and _dash_left <= 0.0 and pad != null and pad.take("dash"):
		_dash_ready = false
		_dash_left = float(Variations.rule("climber.dash_time", 0.16))
		_dash_way = Vector2(float(input.x), pad.y)
		if _dash_way.length() < 0.3:
			_dash_way = Vector2(facing, 0)
		_dash_way = _dash_way.normalized()
		Variations.emit_event("hero.dashed", {"hero": self})
	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = _dash_way * float(Variations.rule("climber.dash_speed", 950.0))
		if _dash_left <= 0.0:
			velocity *= 0.45
	else:
		if _lock <= 0.0:
			velocity.x = move_toward(velocity.x, float(input.x) * float(Variations.rule("hero.speed", 330.0)), 2600.0 * delta)
		velocity.y += float(Variations.rule("world.gravity", 1700.0)) * delta
		var on_wall := can_climb and is_on_wall_only()
		if on_wall and velocity.y > 0.0:
			velocity.y = minf(velocity.y, float(Variations.rule("climber.slide", 140.0)))
		if input.jump_pressed:
			if is_on_floor():
				velocity.y = -float(Variations.rule("hero.jump", 720.0))
				_squash = 1.35
				Variations.emit_event("hero.jumped", {"hero": self})
			elif on_wall:
				velocity = Vector2(get_wall_normal().x * 430.0, -660.0)
				_lock = 0.13
				_squash = 1.35
				Variations.emit_event("hero.jumped", {"hero": self})
	Variations.emit_event("hero.physics", {"hero": self, "delta": delta,
		"jump_pressed": input.jump_pressed, "jump_held": input.jump_held})
	move_and_slide()
	if absf(velocity.x) > 10.0:
		facing = signf(velocity.x)
	_squash = lerpf(_squash, 1.0, 10.0 * delta)
	_blink = maxf(0.0, _blink - delta)
	if position.y > float(Variations.rule("world.fall_limit", 900.0)):
		hurt()
	queue_redraw()


func _draw() -> void:
	super()
	if _dash_left > 0.0:
		for i in 3:
			draw_rect(Rect2(Vector2(-size.x / 2.0, -size.y) - _dash_way * (18.0 + i * 16.0), size), Color(colour, 0.3 - i * 0.08))
	elif not _dash_ready:
		draw_rect(Rect2(-size.x / 2.0, -size.y - 10.0, size.x, 4.0), Color(Kit.INK, 0.4))
