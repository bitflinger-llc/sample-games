extends Node2D
## A walker paces along its ledge and turns at the ends. Land on it to squash
## it; walk into it and you go back to the last checkpoint.
##
## It moves a whole number of physics steps at a time, so where it will be is
## known ahead: `x_at(steps)`. The course sets its `left` and `right`.

const Kit := preload("res://layers/paper-run/kit.gd")
const SIZE := Vector2(46, 36)

var left := 0.0
var right := 0.0
var speed := 90.0
var colour := Color("6b4f9a")
var steps := 0
var _home := 0.0


func _ready() -> void:
	add_to_group("walker")
	_home = position.x
	if right <= left:
		left = _home
		right = _home + 150.0
	add_child(Kit.shape(Kit.rect_points(SIZE), Color(Kit.INK, 0.18), Vector2(-17, -30)))
	add_child(Kit.shape(Kit.rect_points(SIZE), colour, Vector2(-23, -36)))
	for x in [-10.0, 10.0]:
		add_child(Kit.shape(Kit.rect_points(Vector2(8, 10)), Color("f3ead7"), Vector2(x - 4, -28)))
	var touch := Kit.trigger(SIZE, _touched)
	touch.position = Vector2(0, -18)
	add_child(touch)


## Where it paces, set by the course: the ends of the ground it stands on.
func patrol(from: float, to: float) -> void:
	left = from
	right = to


func _physics_process(_delta: float) -> void:
	steps += 1
	position.x = x_at(steps)


## Its x after `at` physics steps, going to and fro between `left` and `right`.
func x_at(at: int) -> float:
	var span := right - left
	if span <= 0.0:
		return left
	var travelled := fposmod(_home - left + at * speed / 60.0, span * 2.0)
	return left + (travelled if travelled <= span else span * 2.0 - travelled)


## The box that hurts, at `at` physics steps, in world pixels.
func hit_rect(at: int) -> Rect2:
	return Rect2(Vector2(x_at(at), global_position.y) - Vector2(SIZE.x / 2.0, SIZE.y), SIZE)


func _touched(body: Node) -> void:
	if is_queued_for_deletion():
		return
	if body.velocity.y > 60.0 and body.position.y < position.y - 14.0:
		body.velocity.y = -float(Variations.rule("walker.bounce", 520.0))
		Variations.emit_event("stomped", {"at": global_position})
		queue_free()
	elif body.has_method("hurt"):
		body.hurt()
