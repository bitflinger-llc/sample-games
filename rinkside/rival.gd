extends RefCounted
## How a rival plays. Every rival sees the puck a little late, moves at its own
## pace, and has one habit, its `style`, that you can learn and use.
##
##   plain    comes home, gets behind the puck, and drives it at your goal
##   wall     never leaves its goal, and only clears
##   charger  waits at the middle line and rushes everything
##   banker   shoots off the boards
##   mirror   guards against you, not the puck
##   dozer    plays well, then nods off
##   trapper  stops the puck, takes aim, and shoots at the side you left open
##   feinter  the same, but changes its mind just before it shoots
##   drifter  can't stop: it slides past where it wants to be
##   all      changes habit after every goal

const PUCK := 22.0
const RINK := Vector2(1280, 720)
const HABITS := ["trapper", "banker", "charger", "wall"]
const AWAKE := 5.0
const ASLEEP := 2.4
const FEINT := 0.22          # how long before the shot a feinter turns

var at := Vector2(1080, 360)
var speed := Vector2.ZERO
var r := 44.0
var style := "plain"
var pace := 520.0            # units a second
var late := 0.0              # seconds behind what it sees
var miss := 0.0              # how far its aim can be off, in radians
var power := 1000.0          # a trapper's shot
var windup := 0.9            # how long a trapper takes to aim
var lane := Vector2(0, 720)  # the part of the rink it covers

var habit := "plain"         # the style right now
var asleep := false
var aiming := 0.0            # over 0 while it takes aim
var aim := Vector2.LEFT
var reeling := 0.0

var _seen: Array = []
var _awake_for := 0.0
var _off := 0.0
var _spot := 0.0             # which part of your goal it goes for, -1 to 1
var _driving := false
var _rest := 0.0
var _slip := Vector2.ZERO


func setup(how: Dictionary) -> void:
	style = str(how.get("style", "plain"))
	pace = float(how.get("pace", pace))
	late = float(how.get("late", late))
	miss = float(how.get("miss", miss))
	power = float(how.get("power", power))
	windup = float(how.get("windup", windup))
	r = float(how.get("r", r))
	lane = how.get("lane", lane)
	at = how.get("at", at)
	new_habit(0)


func new_habit(goals: int) -> void:
	habit = HABITS[goals % HABITS.size()] if style == "all" else style


## Back to its place for a face-off, awake and not aiming.
func settle() -> void:
	aiming = 0.0
	_driving = false
	_seen.clear()
	_slip = Vector2.ZERO
	reeling = 0.0


## Struck by a heavy puck: knocked back, and out of it for a moment.
func reel(from: Vector2, weight: float) -> void:
	reeling = 0.8 * weight
	aiming = 0.0
	_slip = Vector2(absf(from.x) * 0.25 + 150.0, -from.y * 0.15)


func think(game: RefCounted, delta: float) -> void:
	var want := at
	var fast := pace
	_rest = maxf(0.0, _rest - delta)
	if habit == "dozer":
		_awake_for += delta
		if _awake_for > AWAKE + ASLEEP:
			_awake_for = 0.0
		if asleep != (_awake_for > AWAKE):
			asleep = not asleep
			game.happened.append({"kind": "asleep" if asleep else "awake"})
	if reeling > 0.0:
		reeling -= delta
		_go(game, game.hold(at + _slip * delta, false, r), delta)
		_slip *= pow(0.05, delta)
		return
	var puck := _watch(game, delta)
	if asleep:
		_go(game, at, delta)
		return
	if puck.is_empty():
		want = Vector2(RINK.x - 170.0, 360)
	else:
		var mine: bool = puck.at.x > RINK.x / 2.0 - 20.0 and puck.held <= 0.0 and _in_lane(puck.at) \
			and puck.speed.x < 700.0        # a hard shot is blocked first, then played
		match habit:
			"wall":
				want = _guard(game, puck, RINK.x - 100.0)
				if mine and puck.at.x > 800.0 and puck.speed.length() < 420.0:
					want = _attack(game, puck)
			"charger":
				want = Vector2(RINK.x / 2.0 + 90.0, clampf(puck.at.y, 130.0, 590.0))
				if mine and _rest <= 0.0:
					want = _attack(game, puck)
					fast = pace * 1.25
			"mirror":
				want = Vector2(RINK.x - 130.0, clampf(game.you.y, 200.0, 520.0))
				if mine and puck.speed.length() < 300.0:
					want = _attack(game, puck)
			"trapper", "feinter":
				want = _guard(game, puck, RINK.x - 170.0)
				if aiming > 0.0:
					want = at
					_take_aim(game, delta)
				elif mine:
					want = _attack(game, puck)
					_try_to_trap(game)
			_:
				want = _guard(game, puck, RINK.x - 170.0)
				if mine:
					want = _attack(game, puck)
	if habit == "drifter":
		# It has weight: it speeds up slowly and slides on.
		_slip = (_slip + (want - at).limit_length(200.0) / 200.0 * pace * 5.0 * delta).limit_length(pace * 1.5)
		_slip *= pow(0.25, delta)
		var next: Vector2 = game.hold(at + _slip * delta, false, r)
		_slip = _slip if next.distance_to(at + _slip * delta) < 0.5 else (next - at) / delta
		_go(game, next, delta)
		return
	_go(game, game.hold(at.move_toward(want, fast * delta), false, r), delta)


func _go(_game: RefCounted, next: Vector2, delta: float) -> void:
	speed = (next - at) / delta


func _in_lane(p: Vector2) -> bool:
	return p.y >= lane.x and p.y <= lane.y


## The puck it should care about, as it was `late` seconds ago and run on to
## where that would put it now.
func _watch(game: RefCounted, delta: float) -> Dictionary:
	var best := {}
	var worst := -INF
	for puck in game.pucks:
		# The nearest its goal, and more so when it's coming.
		var danger: float = puck.at.x + (puck.speed.x * 0.3 if puck.held <= 0.0 else 0.0) - (0.0 if _in_lane(puck.at) else 400.0)
		if danger > worst:
			worst = danger
			best = puck
	if best.is_empty():
		return best
	_seen.append({"at": best.at, "speed": best.speed, "held": best.held, "when": 0.0})
	for old in _seen:
		old.when += delta
	while _seen.size() > 1 and _seen[1].when >= late + delta:
		_seen.pop_front()
	var old: Dictionary = _seen[0]
	var now: Vector2 = game.inside(old.at + old.speed * (old.when - delta), PUCK)
	return {"at": now, "speed": old.speed, "held": best.held}


## In front of its goal, where the puck will come.
func _guard(game: RefCounted, puck: Dictionary, x: float) -> Vector2:
	var y: float = puck.at.y
	if habit == "wall" and puck.speed.x > 60.0:
		# It reads straight shots well, and boards badly.
		y += puck.speed.y * clampf((x - puck.at.x) / puck.speed.x, 0.0, 0.7)
	var low := maxf(220.0, lane.x + 60.0)
	var high := minf(500.0, lane.y - 60.0)
	if habit == "wall":
		var half: float = game.their_goal_width / 2.0
		low = 360.0 - half + 20.0
		high = 360.0 + half - 20.0
	return Vector2(x, clampf(y, low, high))


## Gets behind the puck and drives through it.
func _attack(game: RefCounted, puck: Dictionary) -> Vector2:
	var shot := _shot(game, puck.at)
	var touch := PUCK + r
	# The best way to push it from a place this striker can get to. Against
	# the boards or in a corner, that is along them and out.
	var best := -INF
	var from: Vector2 = puck.at + Vector2(touch, 0)
	var way := Vector2.LEFT
	for i in 24:
		var tried: Vector2 = game.hold(puck.at - shot.rotated(i * TAU / 24.0) * (touch + 24.0), false, r)
		var push: Vector2 = puck.at - tried
		if push.length() < touch - 3.0:
			continue
		push = push.normalized()
		var ahead: Vector2 = puck.at + push * 40.0
		var good: float = push.dot(shot) - game.inside(ahead, PUCK).distance_to(ahead) * 0.05
		if push.x > 0.3:
			good -= 1.0        # not at its own goal
		if good > best:
			best = good
			from = tried
			way = push
	if at.distance_to(from) < 34.0 and not _driving:
		_driving = true
	if _driving and ((puck.at - at).dot(way) < 10.0 or at.distance_to(puck.at) > touch + 90.0):
		_driving = false
		_rest = 0.5
		_off = randf_range(-miss, miss)
		_spot = randf_range(-1.0, 1.0)
	if _driving:
		return puck.at + way * 60.0
	# Round the puck, not through it.
	var line: Vector2 = from - at
	if line.length() > 1.0:
		var near := Geometry2D.get_closest_point_to_segment(puck.at, at, from)
		if near.distance_to(puck.at) < touch + 4.0 and near.distance_to(from) > 8.0:
			var side: Vector2 = line.normalized().orthogonal()
			if side.dot(at - puck.at) < 0.0:
				side = -side
			var round_: Vector2 = game.hold(puck.at + side * (touch + 30.0) - line.normalized() * 10.0, false, r)
			if round_.distance_to(at) > 12.0:
				return round_
	return from


func _shot(game: RefCounted, from: Vector2) -> Vector2:
	var goal := Vector2(0, 360.0 + _spot * game.goal_width * 0.35)
	if habit == "banker":
		# Off the nearer long board: aim at the goal's reflection in it.
		var board := 46.0 if from.y < 360.0 else 674.0
		goal.y = board * 2.0 - goal.y
	return (goal - from).normalized().rotated(_off)


func _try_to_trap(game: RefCounted) -> void:
	for puck in game.pucks:
		if puck.held <= 0.0 and puck.at.distance_to(at) < PUCK + r + 16.0 and puck.at.x < at.x + 10.0 and puck.at.x > 660.0 and puck.speed.length() < 900.0:
			aiming = windup
			_off = randf_range(-miss, miss)
			_choose_side(game, puck, false)
			game.happened.append({"kind": "aims"})
			return


## At the side of your goal that you are further from.
func _choose_side(game: RefCounted, puck: Dictionary, other: bool) -> void:
	var up: bool = game.you.y > 360.0
	if other:
		up = not up
	var goal := Vector2(20, 360.0 + game.goal_width * 0.3 * (-1.0 if up else 1.0))
	aim = (goal - puck.at).normalized().rotated(_off)


func _take_aim(game: RefCounted, delta: float) -> void:
	var held := {}
	for puck in game.pucks:
		if puck.at.distance_to(at) < PUCK + r + 60.0 and puck.at.x > RINK.x / 2.0:
			held = puck
	if held.is_empty():
		aiming = 0.0
		return
	var before := aiming
	aiming -= delta
	held.speed *= pow(0.0005, delta)
	held.side = 0.0
	held.still = 0.0
	if habit == "feinter" and before > FEINT and aiming <= FEINT:
		_choose_side(game, held, true)
	if aiming <= 0.0:
		aiming = 0.0
		held.speed = aim * minf(power, game.fastest)
		held.by = 2
		held.boards = 0
		held.at = game.inside(at + aim * (PUCK + r + 1.0), PUCK) if (held.at - at).dot(aim) < 0.0 else held.at
		game.happened.append({"kind": "hit", "at": held.at, "hard": power, "by": 2})
