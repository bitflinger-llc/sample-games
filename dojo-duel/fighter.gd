extends "res://layers/paper-run/hero.gd"
## A fighter: the Paper Run hero's running and jumping with a body, strikes,
## a guard and health. The player's fighter reads the pad; a rival overrides
## `read_input` with a small brain of its own, set by its `style`.
##
## Every strike winds up before it lands, and a rival's wind-up shows: it
## leans back and a mark flashes over its head. Guarding takes most of a
## hit away. A rival notices a move used again and again, and guards it.

const MOVES := {
	"punch": {"wind": 0.08, "seconds": 0.3, "reach": 80.0, "rule": "fight.punch"},
	"kick": {"wind": 0.14, "seconds": 0.46, "reach": 106.0, "rule": "fight.kick"},
}

var foe: CharacterBody2D
var rival := false
## How a rival fights: {wind, guard, aggression, speed, kicks, combo, jumps, reads}.
var style := {}
var health := 100.0
var down := false
var frozen := false
var guarding := false
var trim := Color("2b6cb0")
var _move := ""
var _move_time := 0.0
var _landed := false
var _stun := 0.0
var _wait := 0.8
var _step_phase := 0.0
var _delta := 0.016
var _guard_left := 0.0
var _combo_left := 0
var _spark := 0.0
var _spark_at := Vector2.ZERO
var _seen: Array = []
var _time := 0.0
var _quick := false
var _counter := false
var _recoil := 0.0   # bounced off a guard: can cover up, can't strike yet
var _feint := false   # this wind-up stops short: a fake
var _retreat_left := 0.0  # skipping back out of reach after a strike
## A rival's dice. Dojo Duel seeds it for each round, so a round plays the
## same way when the player does the same things.
var rng := RandomNumberGenerator.new()


func _init() -> void:
	size = Vector2(44, 116)
	colour = Color("efe6d2")


func read_input() -> Dictionary:
	var still := {"x": 0.0, "y": 0.0, "jump_pressed": false, "jump_held": false}
	if down or frozen or _stun > 0.0:
		guarding = false
		return still
	if rival:
		return _think()
	var input := super.read_input()
	guarding = pad.held("guard") and is_on_floor() and _move == ""
	if _move == "" and not guarding and _recoil <= 0.0:
		if pad.take("punch"):
			_strike("punch")
		elif pad.take("kick"):
			_strike("kick")
	else:
		pad.take("punch")
		pad.take("kick")
	if _move != "" or guarding:
		input.x = float(input.x) * (0.0 if guarding else 0.15)
		input.jump_pressed = false
	return input


## Whether this fighter is winding up a strike, the moment to guard or step back.
func winding() -> bool:
	return _move != "" and _move_time < float(MOVES[_move].wind) * _wind_scale()


func _wind_scale() -> float:
	if not rival:
		return 1.0
	return (0.16 if _quick else float(style.get("wind", 0.08))) / 0.08


## The rival closes in, strikes when in range (winding up first, long enough
## to be seen), guards what it sees coming, and backs off a little.
func _think() -> Dictionary:
	var gap := foe.position.x - position.x
	var x := 0.0
	var speed := float(style.get("speed", 0.8))
	var want := float(style.get("range", 90.0))
	if absf(gap) > want + 6.0:
		x = signf(gap) * speed
		# A rusher closes a long gap fast.
		if absf(gap) > 200.0:
			x *= float(style.get("rush", 1.0))
	elif absf(gap) < 52.0:
		x = -signf(gap) * 0.6
	# A hit-and-run rival skips back out of reach after it strikes.
	if _retreat_left > 0.0:
		_retreat_left -= _delta
		if _move == "" and absf(gap) < 260.0:
			x = -signf(gap) * speed
	_wait -= _delta
	_guard_left = maxf(0.0, _guard_left - _delta)
	guarding = _guard_left > 0.0 and is_on_floor()
	# Guard a strike it sees coming, more often one it has seen a lot.
	var repeats := _seen.count(foe._move) if foe._move != "" else 0
	var reading: bool = style.get("reads", false) and repeats >= 2
	# A rival that reads a move drops its own wind-up to guard it.
	var free := _move == "" or (reading and winding())
	if foe.winding() and not guarding and free and absf(gap) < 130.0 and not foe.get_meta("judged", false):
		foe.set_meta("judged", true)
		var chance := 0.95 if reading else float(style.get("guard", 0.2))
		if rng.randf() < chance:
			_move = ""
			_guard_left = 0.5
			guarding = true
	if not foe.winding():
		foe.set_meta("judged", false)
	if _counter and _move == "" and absf(gap) < 100.0:
		# Just guarded a hit: strike back at once, while the other recovers.
		_counter = false
		_guard_left = 0.0
		guarding = false
		_quick = true
		_strike("punch")
	if guarding:
		return {"x": 0.0, "y": 0.0, "jump_pressed": false, "jump_held": false}
	if _move == "" and absf(gap) < 112.0 and _wait <= 0.0 and not foe.down and _recoil <= 0.0 and _retreat_left <= 0.0:
		var kick := rng.randf() < float(style.get("kicks", 0.35)) or absf(gap) > 86.0
		_strike("kick" if kick else "punch")
		_combo_left = int(style.get("combo", 0))
		_wait = rng.randf_range(0.5, 1.2) / float(style.get("aggression", 1.0))
	if _move == "" and _combo_left > 0 and _wait > 0.2:
		_combo_left -= 1
		_strike("punch")
	if _move != "":
		x = 0.0
	var jump := _move == "" and rng.randf() < float(style.get("jumps", 0.003))
	return {"x": x, "y": 0.0, "jump_pressed": jump, "jump_held": jump}


func _strike(move: String) -> void:
	_move = move
	_move_time = 0.0
	_landed = false
	# A faker's wind-up sometimes stops short, and the real strike follows.
	_feint = rival and not _quick and _combo_left == 0 and rng.randf() < float(style.get("feints", 0.0))
	if rival:
		_emit("fight.winding", {"fighter": self, "move": move})


func _physics_process(delta: float) -> void:
	_delta = delta
	_time += delta
	_stun = maxf(0.0, _stun - delta)
	_recoil = maxf(0.0, _recoil - delta)
	_spark = maxf(0.0, _spark - delta)
	if foe != null and _move == "" and not down and foe.position.x != position.x:
		facing = signf(foe.position.x - position.x)
	if _move != "":
		_move_time += delta
		var move: Dictionary = MOVES[_move]
		var wind := float(move.wind) * _wind_scale()
		if _feint and _move_time > wind * 0.7:
			_feint = false
			_move = ""
			_wait = 0.3
			_emit("fight.feint", {"fighter": self})
			move = {}
		if move.is_empty():
			pass
		elif not _landed and _move_time > wind:
			_landed = true
			var gap := foe.position.x - position.x
			if signf(gap) == facing and absf(gap) < float(move.reach) and absf(foe.position.y - position.y) < 70.0 and not foe.down:
				foe.take_hit(float(Variations.rule(move.rule, 8.0)), facing, _move, self)
		if not move.is_empty() and _move_time > wind + float(move.seconds):
			_move = ""
			_quick = false
			if rival and float(style.get("retreat", 0.0)) > 0.0 and _landed:
				_retreat_left = float(style.get("retreat", 0.0))
	var keep := facing
	super._physics_process(delta)
	facing = keep
	_step_phase += absf(velocity.x) * delta * 0.045


func take_hit(damage: float, from: float, move: String, by: CharacterBody2D) -> void:
	if rival:
		_seen.append(move)
		if _seen.size() > 4:
			_seen.pop_front()
	var blocked := guarding and signf(by.position.x - position.x) == facing
	if blocked:
		damage *= float(Variations.rule("fight.guard", 0.2))
		velocity = Vector2(from * 180.0, 0)
		_stun = 0.0
		# The strike bounces off the guard, so the striker can cover up in time.
		by._move = ""
		by._recoil = float(Variations.rule("fight.recoil", 0.35))
		if rival:
			_counter = true
	else:
		_stun = 0.3
		_move = ""
		velocity = Vector2(from * 300.0, -200.0)
	health = maxf(0.0, health - damage)
	_spark = 0.25
	_spark_at = Vector2(-from * 12.0, -86)
	_emit("fight.hit", {"fighter": self, "health": health, "guarded": blocked, "move": move})
	if health <= 0.0:
		down = true
		guarding = false
		_emit("fight.ko", {"loser": self})


func stand(at: Vector2) -> void:
	position = at
	velocity = Vector2.ZERO
	health = float(Variations.rule("fight.health", 100.0))
	down = false
	guarding = false
	_move = ""
	_stun = 0.0
	_guard_left = 0.0
	_combo_left = 0
	_wait = 1.0
	_quick = false
	_counter = false
	_recoil = 0.0
	_feint = false
	_retreat_left = 0.0
	_seen.clear()


func hurt() -> void:
	pass


func _draw() -> void:
	var f := facing
	if down:
		draw_set_transform(Vector2(0, -12), -f * PI / 2.0)
	var flash := _stun > 0.15
	var cloth := Color.WHITE if flash else colour
	var skin := Color.WHITE if flash else Color("d9a066")
	var hip := Vector2(0, -52)
	var neck := Vector2(f * 2.0, -98)
	var swing := sin(_step_phase) * 16.0 if is_on_floor() else 10.0
	var foot_back := Vector2(-f * 12.0 - swing, 0)
	var foot_front := Vector2(f * 14.0 + swing, 0)
	var hand_back := neck + Vector2(f * 14.0, 22)
	var hand_front := neck + Vector2(f * 26.0, 8)
	if _move != "":
		var move: Dictionary = MOVES[_move]
		var wind := float(move.wind) * _wind_scale()
		if _move_time < wind:
			# The wind-up: lean back and draw the arm or leg in.
			var pull := _move_time / maxf(wind, 0.01)
			neck += Vector2(-f * 8.0 * pull, 2)
			hand_front = neck + Vector2(-f * 6.0 * pull, 14)
			if _move == "kick":
				foot_front = hip + Vector2(-f * 4.0, 40)
		else:
			var reach := sin(clampf((_move_time - wind) / float(move.seconds), 0.0, 1.0) * PI)
			if _move == "punch":
				hand_front = neck + Vector2(f * (26.0 + 46.0 * reach), 6)
			else:
				foot_front = hip + Vector2(f * (30.0 + 66.0 * reach), 52.0 - 60.0 * reach)
	if guarding:
		hand_front = neck + Vector2(f * 20.0, -4)
		hand_back = neck + Vector2(f * 16.0, 10)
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
	if guarding:
		draw_arc(neck + Vector2(f * 26.0, 6), 30.0, -PI / 2.0 * f - 0.9, -PI / 2.0 * f + 0.9, 12, Color(Jewel.AQUA, 0.8), 4.0)
	draw_set_transform(Vector2.ZERO)
	if rival and winding():
		# The tell: a bright mark over the head while it winds up.
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -150), Vector2(8, -150), Vector2(3, -128), Vector2(-3, -128)]), Jewel.CITRINE)
		draw_circle(Vector2(0, -120), 4.0, Jewel.CITRINE)
	if _spark > 0.0:
		var burst := Kit.star_points(26.0 * (1.0 - _spark * 2.0) + 14.0, 7.0)
		var moved := PackedVector2Array()
		for p in burst:
			moved.append(p + _spark_at + Vector2(f * 30.0, 0))
		draw_colored_polygon(moved, Color(Jewel.CITRINE, 0.9))
	if down:
		for i in 3:
			var a := _time * 3.0 + i * TAU / 3.0
			var at := Vector2(f * -40.0, -40) + Vector2(cos(a) * 22.0, sin(a) * 7.0)
			var small := PackedVector2Array()
			for p in Kit.star_points(7.0, 3.0):
				small.append(p + at)
			draw_colored_polygon(small, Jewel.CITRINE)
