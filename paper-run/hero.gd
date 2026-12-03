extends CharacterBody2D
## The side-on hero. Its origin is at its feet. Everything tunable is a rule,
## and `hero.physics` is emitted before it moves so a layer can change how it
## moves. A layer that fills the hero slot extends this script and overrides
## `read_input` or `_draw`.

const Kit := preload("res://layers/paper-run/kit.gd")

var pad: CanvasLayer
var spawn := Vector2(120, 600)
var size := Vector2(38, 50)
var colour := Color("e8503a")
var facing := 1.0
var _jumps := 0
var _blink := 0.0
var _squash := 1.0


func _ready() -> void:
	add_to_group("hero")
	position = spawn
	var box := RectangleShape2D.new()
	box.size = size
	var collider := CollisionShape2D.new()
	collider.shape = box
	collider.position = Vector2(0, -size.y / 2.0)
	add_child(collider)


## {x, jump_pressed, jump_held}. Overridden by heroes that are not on the pad.
func read_input() -> Dictionary:
	if pad == null:
		return {"x": 0.0, "jump_pressed": false, "jump_held": false}
	return {"x": pad.x, "jump_pressed": pad.take_jump(), "jump_held": pad.jump_held}


func _physics_process(delta: float) -> void:
	var input := read_input()
	var speed: float = Variations.rule("hero.speed", 330.0)
	velocity.x = move_toward(velocity.x, float(input.x) * speed, 2600.0 * delta)
	velocity.y += float(Variations.rule("world.gravity", 1700.0)) * delta
	if is_on_floor():
		if _jumps > 0 or _squash > 1.05:
			_squash = 0.7
		_jumps = 0
	var most := 2 if Variations.rule("hero.double_jump", false) else 1
	if input.jump_pressed and _jumps < most and (is_on_floor() or _jumps > 0 or most > 1):
		velocity.y = -float(Variations.rule("hero.jump", 720.0))
		_jumps += 1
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


## Sends the hero back to the start.
func hurt() -> void:
	if _blink > 0.0:
		return
	position = spawn
	velocity = Vector2.ZERO
	_blink = 1.0
	Variations.emit_event("hero.hurt", {"hero": self})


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
