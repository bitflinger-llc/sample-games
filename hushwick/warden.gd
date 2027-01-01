extends RefCounted
## How a warden walks and what it sees. A warden is a Dictionary so that a
## round can be worked out ahead of time as easily as it is played.

const Room := preload("room.gd")


## A round is squares `[x, y, x, y, ...]`, walked there and back. One square
## and a number, `[x, y, turn]`, is a warden who stands and turns, that many
## degrees a second.
static func make(round: Array) -> Dictionary:
	var stops: Array[Vector2] = []
	for i in range(0, round.size() - 1, 2):
		stops.append(Vector2(float(round[i]) + 0.5, float(round[i + 1]) + 0.5))
	if stops.is_empty():
		return {}
	var out := {"at": stops[0], "round": stops, "leg": 0, "back": false, "facing": Vector2.DOWN, "turn": 0.0, "rest": 0.0, "path": [], "called": false}
	if stops.size() > 1:
		out.leg = 1
		out.facing = (stops[1] - stops[0]).normalized()
	elif round.size() == 3:
		out.turn = deg_to_rad(float(round[2]))
	return out


static func copy(warden: Dictionary) -> Dictionary:
	var out := warden.duplicate()
	out.path = warden.path.duplicate()
	return out


## Sends a warden to look at a square, if there is a way there.
static func call_to(warden: Dictionary, room: Room, to: Vector2i) -> bool:
	var path := room.route(Vector2i(warden.at.floor()), to)
	if path.is_empty() and Vector2i(warden.at.floor()) != to:
		return false
	warden.path = path
	warden.called = true
	warden.rest = 0.0
	return true


static func walk(warden: Dictionary, room: Room, pace: float, delta: float) -> void:
	if warden.rest > 0.0:
		warden.rest -= delta
		if warden.called:
			warden.facing = warden.facing.rotated(delta * 1.6)
			if warden.rest <= 0.0:
				# Nothing here. Back to the nearest corner of the round.
				var near := 0
				for i in warden.round.size():
					if warden.at.distance_to(warden.round[i]) < warden.at.distance_to(warden.round[near]):
						near = i
				warden.path = room.route(Vector2i(warden.at.floor()), Vector2i(warden.round[near].floor()))
				warden.leg = near
				warden.called = false
		return
	var goal: Vector2
	if not warden.path.is_empty():
		goal = Vector2(warden.path[0]) + Vector2(0.5, 0.5)
	elif warden.called:
		warden.rest = 5.0
		return
	elif warden.round.size() == 1 and warden.at.distance_to(warden.round[0]) < 0.01:
		warden.facing = warden.facing.rotated(warden.turn * delta)
		return
	else:
		goal = warden.round[warden.leg]
	var to: Vector2 = goal - warden.at
	var step := pace * delta
	if to.length() > step:
		var ahead := Vector2i((warden.at + to.normalized() * minf(0.55, to.length())).floor())
		if ahead != Vector2i(warden.at.floor()) and room.solid(ahead):
			# A bookcase or a shut door is in the way: turn back.
			warden.rest = 0.5
			if not warden.path.is_empty():
				warden.path = []
				warden.called = true
				warden.rest = 1.5
			elif warden.round.size() > 1:
				var last: int = warden.round.size() - 1
				warden.leg = clampi(warden.leg + (1 if warden.back else -1), 0, last)
				warden.back = not warden.back
			return
		warden.at += to.normalized() * step
		warden.facing = _turn(warden.facing, to.normalized(), delta * 6.0)
		return
	warden.at = goal
	if not warden.path.is_empty():
		warden.path.pop_front()
	elif warden.round.size() > 1:
		# Walk the round to its end, then back the way it came.
		if (not warden.back and warden.leg == warden.round.size() - 1) or (warden.back and warden.leg == 0):
			warden.back = not warden.back
		warden.leg += -1 if warden.back else 1


static func _turn(from: Vector2, to: Vector2, amount: float) -> Vector2:
	var gap := angle_difference(from.angle(), to.angle())
	# Right about always goes the same way, so a round is the same every time.
	if absf(gap) > PI - 0.05:
		gap = absf(gap)
	return Vector2.from_angle(from.angle() + gap * minf(1.0, amount))


## Whether nothing stands between two points.
static func clear(room: Room, from: Vector2, to: Vector2) -> bool:
	var steps := int(from.distance_to(to) / 0.12) + 1
	for i in steps:
		if room.dark(Vector2i(from.lerp(to, float(i) / steps).floor())):
			return false
	return true


static func sees(warden: Dictionary, room: Room, who: Vector2, reach: float, spread: float) -> bool:
	var to: Vector2 = who - warden.at
	var gap := to.length()
	if gap > reach or gap < 0.01:
		return gap < 0.01
	if absf(warden.facing.angle_to(to)) > deg_to_rad(spread) / 2.0:
		return false
	if room.mark(Vector2i(who.floor())) == "~" and gap > 1.5:
		return false
	return clear(room, warden.at, who)
