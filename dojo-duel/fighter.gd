extends "res://layers/paper-run/hero.gd"
## A fighter: the Paper Run hero's movement with a body, strikes and health.
## The player's fighter reads the pad; the rival overrides `read_input` with a
## small brain of its own.

const MOVES := {
	"punch": {"seconds": 0.26, "reach": 78.0, "rule": "fight.punch"},
	"kick": {"seconds": 0.42, "reach": 104.0, "rule": "fight.kick"},
}

var foe: CharacterBody2D
var rival := false
var health := 100.0
var down := false
var frozen := false
var trim := Color("2b6cb0")
var _move := ""
var _move_time := 0.0
var _landed := false
var _stun := 0.0
var _wait := 0.6
var _step := 0.0
var _delta := 0.016


func _init() -> void:
	size = Vector2(44, 116)
	colour = Color("efe6d2")


func read_input() -> Dictionary:
	var still := {"x": 0.0, "jump_pressed": false, "jump_held": false}
	if down or frozen or _stun > 0.0:
		return still
	if rival:
		return _think()
	var input := super.read_input()
	if _move == "":
		if pad.take("punch"):
			_strike("punch")
		elif pad.take("kick"):
			_strike("kick")
	if _move != "":
		input.x = float(input.x) * 0.15
		input.jump_pressed = false
	return input


## The rival closes the distance, strikes when in range and backs off a little.
func _think() -> Dictionary:
	var gap := foe.position.x - position.x
	var x := 0.0
	if absf(gap) > 92.0:
		x = signf(gap) * 0.8
	elif absf(gap) < 50.0:
		x = -signf(gap) * 0.6
	_wait -= _delta
	if _move == "" and absf(gap) < 108.0 and _wait <= 0.0 and not foe.down:
		_strike("kick" if randf() < 0.4 else "punch")
		_wait = randf_range(0.5, 1.2)
	if _move != "":
		x = 0.0
	return {"x": x, "jump_pressed": _move == "" and randf() < 0.004, "jump_held": false}


func _strike(move: String) -> void:
	_move = move
	_move_time = 0.0
	_landed = false


func _physics_process(delta: float) -> void:
	_delta = delta
	_stun = maxf(0.0, _stun - delta)
	if foe != null and _move == "" and not down:
		facing = signf(foe.position.x - position.x) if foe.position.x != position.x else facing
	if _move != "":
		_move_time += delta
		var move: Dictionary = MOVES[_move]
		if not _landed and _move_time > move.seconds * 0.45:
			_landed = true
			var gap := foe.position.x - position.x
			if signf(gap) == facing and absf(gap) < move.reach and absf(foe.position.y - position.y) < 70.0 and not foe.down:
				foe.take_hit(Variations.rule(move.rule, 8.0), facing)
		if _move_time > move.seconds:
			_move = ""
	var keep := facing
	super._physics_process(delta)
	facing = keep
	_step += absf(velocity.x) * delta * 0.045


func take_hit(damage: float, from: float) -> void:
	health = maxf(0.0, health - damage)
	_stun = 0.26
	_move = ""
	velocity = Vector2(from * 300.0, -200.0)
	Variations.emit_event("fight.hit", {"fighter": self, "health": health})
	if health <= 0.0:
		down = true
		Variations.emit_event("fight.ko", {"loser": self})


func stand(at: Vector2) -> void:
	position = at
	velocity = Vector2.ZERO
	health = float(Variations.rule("fight.health", 100.0))
	down = false
	_move = ""
	_stun = 0.0


func hurt() -> void:
	pass


func _draw() -> void:
	var f := facing
	if down:
		draw_set_transform(Vector2(0, -12), -f * PI / 2.0)
	var flash := _stun > 0.12
	var cloth := Color.WHITE if flash else colour
	var skin := Color.WHITE if flash else Color("d9a066")
	var hip := Vector2(0, -52)
	var neck := Vector2(f * 2.0, -98)
	var swing := sin(_step) * 16.0 if is_on_floor() else 10.0
	var foot_back := Vector2(-f * 12.0 - swing, 0)
	var foot_front := Vector2(f * 14.0 + swing, 0)
	var hand_back := neck + Vector2(f * 14.0, 22)
	var hand_front := neck + Vector2(f * 26.0, 8)
	var reach := 0.0
	if _move != "":
		reach = sin(clampf(_move_time / MOVES[_move].seconds, 0.0, 1.0) * PI)
	if _move == "punch":
		hand_front = neck + Vector2(f * (26.0 + 46.0 * reach), 6)
	elif _move == "kick":
		foot_front = hip + Vector2(f * (30.0 + 66.0 * reach), 52.0 - 60.0 * reach)
	draw_line(hip + Vector2(6, 6), Vector2(8, 6), Color(Kit.INK, 0.15), 26.0)
	draw_line(hip, foot_back, cloth.darkened(0.12), 15.0)
	draw_line(neck + Vector2(0, 8), hand_back, cloth.darkened(0.12), 12.0)
	draw_circle(hand_back, 8.0, skin.darkened(0.1))
	draw_line(neck, hip, cloth, 30.0)
	draw_line(hip + Vector2(-16, -4), hip + Vector2(16, -4), trim, 9.0)
	draw_line(hip, foot_front, cloth, 16.0)
	draw_circle(foot_front, 9.0, skin)
	draw_circle(neck + Vector2(f * 2.0, -17), 16.0, skin)
	draw_line(neck + Vector2(-f * 15.0, -24), neck + Vector2(f * 17.0, -24), trim, 6.0)
	draw_line(neck + Vector2(0, 8), hand_front, cloth, 13.0)
	draw_circle(hand_front, 9.0, skin)
