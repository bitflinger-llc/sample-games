extends CharacterBody2D
## The side-on hero. Its origin is at its feet. Everything tunable is a rule,
## and `hero.physics` is emitted before it moves so a layer can change how it
## moves. A layer that fills the hero slot extends this script and overrides
## `read_input`, `step` or `_draw`.
##
## Jumping is forgiving in three ways, each a rule: a jump pressed a moment
## before landing still happens (`hero.jump_buffer`), a jump pressed a moment
## after running off a ledge still happens (`hero.coyote`), and letting go of
## jump early makes a smaller hop (`hero.short_hop`).

const Kit := preload("res://layers/paper-run/kit.gd")

var pad: CanvasLayer
var spawn := Vector2(120, 600)
var size := Vector2(38, 50)
var colour := Color("e8503a")
var facing := 1.0
## A stand-in that tests use to try moves out of sight: it sends no events,
## draws nothing and can't be hurt.
var ghost := false
var _jumps := 0
var _air_jumps := 0
var _coyote := 0.0
var _buffer := 0.0
var _rising := false
var _blink := 0.0
var _squash := 1.0


func _ready() -> void:
	add_to_group("ghost" if ghost else "hero")
	if ghost:
		collision_layer = 0
		visible = false
	else:
		position = spawn
	var box := RectangleShape2D.new()
	box.size = size
	var collider := CollisionShape2D.new()
	collider.shape = box
	collider.position = Vector2(0, -size.y / 2.0)
	add_child(collider)


## {x, y, jump_pressed, jump_held}. Overridden by heroes that are not on the pad.
func read_input() -> Dictionary:
	if pad == null:
		return {"x": 0.0, "y": 0.0, "jump_pressed": false, "jump_held": false}
	return pad.read()


func _physics_process(delta: float) -> void:
	step(read_input(), delta)


## One physics step with this input. Tests call it on a ghost to look ahead.
func step(input: Dictionary, delta: float) -> void:
	var speed: float = Variations.rule("hero.speed", 330.0)
	velocity.x = move_toward(velocity.x, float(input.x) * speed, 2600.0 * delta)
	velocity.y = minf(velocity.y + float(Variations.rule("world.gravity", 1700.0)) * delta, 1100.0)
	_jump(input, delta)
	_emit("hero.physics", {"hero": self, "delta": delta,
		"jump_pressed": input.jump_pressed, "jump_held": input.jump_held})
	_travel(delta)


## Starts a jump when one is asked for and allowed, and cuts a jump short when
## jump is let go on the way up.
func _jump(input: Dictionary, delta: float) -> void:
	if is_on_floor():
		if _jumps > 0 or _squash > 1.05:
			_squash = 0.7
		_jumps = 0
		_air_jumps = 0
		_coyote = float(Variations.rule("hero.coyote", 0.1))
	else:
		_coyote -= delta
	if input.jump_pressed:
		_buffer = float(Variations.rule("hero.jump_buffer", 0.12))
	else:
		_buffer -= delta
	if _buffer > 0.0:
		var spare := 1 if Variations.rule("hero.double_jump", false) else 0
		if _coyote > 0.0 and _jumps == 0:
			_launch()
		elif _air_jumps < spare and not is_on_floor():
			_air_jumps += 1
			_launch()
	if _rising and velocity.y < 0.0 and not input.jump_held:
		velocity.y *= float(Variations.rule("hero.short_hop", 0.45))
		_rising = false
	if velocity.y >= 0.0:
		_rising = false


func _launch() -> void:
	velocity.y = -float(Variations.rule("hero.jump", 720.0))
	_jumps += 1
	_buffer = 0.0
	_coyote = 0.0
	_rising = true
	_squash = 1.35
	# A jump from a spring goes much higher. Let go early for a smaller one.
	var course: Node = _course() if _jumps == 1 else null
	if course != null and course.spring_under(position, size.x / 2.0):
		velocity.y = -float(Variations.rule("spring.jump", 1180.0))
		_squash = 1.6
		_emit("hero.sprung", {"hero": self})
	_emit("hero.jumped", {"hero": self})


func _travel(delta: float) -> void:
	move_and_slide()
	if absf(velocity.x) > 10.0:
		facing = signf(velocity.x)
	_squash = lerpf(_squash, 1.0, 10.0 * delta)
	_blink = maxf(0.0, _blink - delta)
	if position.y > float(Variations.rule("world.fall_limit", 900.0)):
		hurt()
	if not ghost:
		queue_redraw()


## The course this hero runs on: the one beside it in the world.
func _course() -> Node:
	var world := get_parent()
	if world == null:
		return null
	for node in world.get_children():
		if not node.is_queued_for_deletion() and node.has_method("spring_under"):
			return node
	return null


func _emit(event_name: String, payload: Dictionary) -> void:
	if not ghost:
		Variations.emit_event(event_name, payload)


## Whether the hero is flashing after a hurt and can't be hurt again yet.
func blinking() -> bool:
	return _blink > 0.0


## Sends the hero back to its spawn: the start, or the last checkpoint.
func hurt() -> void:
	if _blink > 0.0 or ghost:
		return
	position = spawn
	velocity = Vector2.ZERO
	_blink = 1.0
	_buffer = 0.0
	_rising = false
	Variations.emit_event("hero.hurt", {"hero": self})


## Copies where another hero is and how it is moving, so a ghost can carry on
## from there.
func copy_from(other: CharacterBody2D) -> void:
	position = other.position
	velocity = other.velocity
	facing = other.facing
	_jumps = other._jumps
	_air_jumps = other._air_jumps
	_coyote = other._coyote
	_buffer = other._buffer
	_rising = other._rising


## Where a ghost is and how it is moving, to put it back later.
func state() -> Dictionary:
	return {"position": position, "velocity": velocity, "facing": facing, "jumps": _jumps,
		"air": _air_jumps, "coyote": _coyote, "buffer": _buffer, "rising": _rising}


func restore(saved: Dictionary) -> void:
	position = saved.position
	velocity = saved.velocity
	facing = saved.facing
	_jumps = saved.jumps
	_air_jumps = saved.air
	_coyote = saved.coyote
	_buffer = saved.buffer
	_rising = saved.rising


## The box the hero takes up, in world pixels.
func body_rect() -> Rect2:
	return Rect2(global_position - Vector2(size.x / 2.0, size.y), size)


func _draw() -> void:
	if _blink > 0.0 and int(_blink * 12.0) % 2 == 0:
		return
	var w := size.x / _squash
	var h := size.y * _squash
	draw_rect(Rect2(-w / 2.0 + 6, -h + 6, w, h), Color(Kit.INK, 0.18))
	draw_rect(Rect2(-w / 2.0, -h, w, h), colour)
	draw_rect(Rect2(-w / 2.0, -h * 0.35, w, h * 0.12), colour.darkened(0.25))
	for side in [-1.0, 1.0]:
		var eye := Vector2(facing * 6.0 + side * 7.0, -h * 0.7)
		draw_circle(eye, 5.5, Color("f3ead7"))
		draw_circle(eye + Vector2(facing * 2.0, 0), 2.5, Kit.INK)
