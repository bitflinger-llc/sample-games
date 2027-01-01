extends RefCounted
## One match on the rink, with no pictures and no input: the puck, the
## strikers, the boards and the score. `rink.gd` runs it and draws it, and a
## test can run it by itself.
##
## The rink is 1280 by 720 units. You defend the left goal. A striker hits
## the puck by passing on its own speed, so a fast swipe is a hard shot.

const Rival := preload("rival.gd")

const RINK := Vector2(1280, 720)
const PUCK := 22.0
const STRIKER := 44.0
const EDGE := 24.0
const YOU_FASTEST := 2400.0
## How far past touching a push can reach.
const REACH := 50.0
## A face-off holds the puck this long, so nobody hits it by surprise.
const FACE_OFF := 0.8
const YOUR_WAIT := 0.25
## The fastest a striker can knock the puck back toward its own goal.
const OWN_GOAL := 260.0

## What the match is played with. `rink.gd` fills these from the game's rules.
var fastest := 1500.0
var slide := 0.82
var goal_width := 240.0          # yours
var their_goal_width := 240.0
var corner := 120.0              # how round the corners are
var long_after := 0.0            # seconds of play after which the goals start to widen; 0 for never
var shot_clock := 10.0           # seconds a puck may stay in one half; 0 for ever
var posts: Array = []            # {at, r, sway, every}: round posts, some moving
var patches: Array = []          # {at, r, slide}: slow snow or fast ice

var you := Vector2(200, 360)
var you_speed := Vector2.ZERO
var pucks: Array = []            # each a Dictionary: see _new_puck
var rivals: Array = []           # each a Rival
var score := [0, 0]
var clock := 0.0                 # seconds of play so far
var happened: Array = []         # what the picture and the sound should show: drained by rink.gd

var _wider := 0.0
var _last_you_speed := Vector2.ZERO


func _new_puck(at: Vector2) -> Dictionary:
	return {
		"at": at, "speed": Vector2.ZERO,
		"held": FACE_OFF,        # seconds until it can be hit
		"waited": 0.0,           # seconds on its spot so far
		"side": 0.0,             # seconds in this half
		"still": 0.0,            # seconds lying still
		"boards": 0,             # boards touched since a striker last hit it
		"by": 0,                 # who hit it last: 1 you, 2 the rival
		"weight": 1.0,           # over 1, it knocks a rival's striker back
		"spot": 0.0,             # where across the rink its face-off is
	}


## Puts every puck on its spot. With two pucks, each side gets one.
func face_off(toward_you: bool, count := 1) -> void:
	pucks.clear()
	for i in count:
		var puck := _new_puck(Vector2.ZERO)
		puck.spot = 0.0 if count == 1 else (-110.0 if i == 0 else 110.0)
		pucks.append(puck)
		_spot(puck, toward_you if i % 2 == 0 else not toward_you)


func _spot(puck: Dictionary, toward_you: bool) -> void:
	puck.at = _clear_of_posts(RINK / 2.0 + Vector2(-140 if toward_you else 140, puck.spot), PUCK + 6.0)
	puck.speed = Vector2.ZERO
	puck.held = FACE_OFF
	puck.waited = 0.0
	puck.side = 0.0
	puck.still = 0.0
	puck.boards = 0
	puck.by = 0
	puck.weight = 1.0


## The corners can't be rounder than the ends of the rink have room for.
func corner_radius() -> float:
	return clampf(corner, PUCK + 1.0, maxf(PUCK + 1.0, (RINK.y - EDGE * 2.0 - maxf(goal_width, their_goal_width)) / 2.0))


## Keeps something round, `r` across the middle, on the ice of `low` to `high`:
## off the boards and out of the corners.
func inside(at: Vector2, r: float, low := Vector2(EDGE, EDGE), high := RINK - Vector2(EDGE, EDGE)) -> Vector2:
	at = at.clamp(low + Vector2(r, r), high - Vector2(r, r))
	var round_ := maxf(corner_radius(), r)
	var middle := at.clamp(Vector2(EDGE + round_, EDGE + round_), RINK - Vector2(EDGE + round_, EDGE + round_))
	var out := at - middle
	if out.x != 0.0 and out.y != 0.0 and out.length() > round_ - r:
		at = middle + out.normalized() * (round_ - r)
	return at


func _clear_of_posts(at: Vector2, r: float) -> Vector2:
	for post in posts:
		var gap: Vector2 = at - post.now
		if gap.length() < r + post.r:
			at = post.now + (gap.normalized() if gap.length() > 0.01 else Vector2.LEFT) * (r + post.r)
	return at


## Keeps a striker in its own half, on the ice and off the posts.
func hold(at: Vector2, left: bool, r := STRIKER) -> Vector2:
	var low := Vector2(EDGE if left else RINK.x / 2.0, EDGE)
	var high := Vector2(RINK.x / 2.0 if left else RINK.x - EDGE, RINK.y - EDGE)
	return inside(_clear_of_posts(inside(at, r, low, high), r), r, low, high)


## The puck nearest your striker.
func nearest() -> Dictionary:
	var best: Dictionary = pucks[0] if not pucks.is_empty() else _new_puck(RINK / 2.0)
	for puck in pucks:
		if puck.at.distance_to(you) < best.at.distance_to(you):
			best = puck
	return best


func in_reach(puck: Dictionary) -> bool:
	return puck.held <= 0.0 and puck.at.distance_to(you) <= PUCK + STRIKER + REACH


## Sends the nearest puck off at `speed`, if your striker can reach it. A
## `weight` over 1 makes it a heavy one, that knocks a rival back.
func push(speed: Vector2, weight := 1.0) -> bool:
	var puck := nearest()
	if not in_reach(puck):
		return false
	puck.speed = speed.limit_length(fastest)
	puck.by = 1
	puck.boards = 0
	puck.weight = weight
	return true


func place_posts() -> void:
	for post in posts:
		var before: Vector2 = post.get("now", post.at)
		var every: float = post.get("every", 0.0)
		post.now = post.at + (post.sway * sin(clock * TAU / every) if every > 0.0 else Vector2.ZERO)
		post.moved = post.now - before


## Plays on by `delta` seconds, with your striker making for `aim`.
func advance(delta: float, aim: Vector2, your_pace := YOU_FASTEST) -> void:
	clock += delta
	# A long match settles itself: both goals grow, a little at a time.
	if long_after > 0.0 and clock > long_after and _wider < 180.0:
		if _wider == 0.0:
			happened.append({"kind": "wider"})
		var more := minf(3.0 * delta, 180.0 - _wider)
		_wider += more
		goal_width += more
		their_goal_width += more
	place_posts()
	for post in posts:
		post.speed = post.moved / delta
	var next := hold(you.move_toward(aim, your_pace * delta), true)
	you_speed = (next - you) / delta
	# A screen faster than the finger is read moves the striker every other
	# frame. Two frames together give the speed it really has.
	var swing := (you_speed + _last_you_speed) / 2.0 if delta < 1.0 / 90.0 else you_speed
	_last_you_speed = you_speed
	for rival in rivals:
		rival.think(self, delta)
	for puck in pucks:
		puck.held = maxf(0.0, puck.held - delta)
		puck.waited += delta
		# Your own serve needn't wait: the first touch takes it. Only a moment,
		# in case the puck was put down where your striker already is.
		if puck.held > 0.0 and is_finite(puck.held) and puck.by == 0 and puck.at.x < RINK.x / 2.0 and puck.waited > YOUR_WAIT and puck.at.distance_to(you + you_speed * delta) < PUCK + STRIKER:
			puck.held = 0.0
	var steps := maxi(1, ceili(delta * 360.0))
	var part := delta / steps
	for step in steps:
		you += you_speed * part
		for rival in rivals:
			rival.at += rival.speed * part
		for puck in pucks:
			if puck.held > 0.0:
				continue
			_move(puck, part, swing)
			if puck.at.x < 0.0 or puck.at.x > RINK.x:
				_goal(puck)
				return
		if pucks.size() == 2:
			_knock(pucks[0], pucks[1])
	for puck in pucks:
		if puck.held <= 0.0:
			_after(puck, delta)


func _move(puck: Dictionary, part: float, swing: Vector2) -> void:
	puck.at += puck.speed * part
	if _hit(puck, you, swing, STRIKER, 1):
		pass
	for rival in rivals:
		if _hit(puck, rival.at, rival.speed, rival.r, 2) and puck.weight > 1.0:
			# It takes the shot and staggers. The puck drops close by.
			rival.reel(puck.speed, puck.weight)
			puck.speed *= 0.45
			puck.weight = 1.0
			happened.append({"kind": "rocked"})
	for post in posts:
		_hit(puck, post.now, post.speed, post.r, 0)
	_boards(puck)
	# Squeezed between a striker and the boards: it squirts out along them,
	# as a real puck does, so nothing can sit on it for good.
	_squeezed(puck, you, STRIKER)
	for rival in rivals:
		_squeezed(puck, rival.at, rival.r)


func _hit(puck: Dictionary, striker: Vector2, striker_speed: Vector2, r: float, by: int) -> bool:
	var gap: Vector2 = puck.at - striker
	var apart := gap.length()
	if apart >= PUCK + r:
		return false
	var out := gap / apart if apart > 0.001 else (Vector2.RIGHT if by == 1 else Vector2.LEFT)
	puck.at = striker + out * (PUCK + r)
	var against: Vector2 = puck.speed - striker_speed
	var into := against.dot(out)
	if into < 0.0:
		puck.speed = (against - out * into * 1.9 + striker_speed).limit_length(fastest)
		if by > 0:
			# Pulling back into the puck can't fire it at your own goal: it
			# comes slowly enough to catch.
			var home := -1.0 if by == 1 else 1.0
			if striker_speed.x * home > 200.0 and puck.speed.x * home > OWN_GOAL:
				puck.speed.x = OWN_GOAL * home
			puck.by = by
			puck.boards = 0
		if into < -40.0:
			happened.append({"kind": "hit", "at": puck.at - out * PUCK, "hard": -into, "by": by})
	return true


func _knock(one: Dictionary, two: Dictionary) -> void:
	if one.held > 0.0 or two.held > 0.0:
		return
	var gap: Vector2 = two.at - one.at
	var apart := gap.length()
	if apart >= PUCK * 2.0:
		return
	var out := gap / apart if apart > 0.001 else Vector2.DOWN
	var over := (PUCK * 2.0 - apart) / 2.0
	one.at -= out * over
	two.at += out * over
	var into: float = (two.speed - one.speed).dot(out)
	if into < 0.0:
		one.speed += out * into * 0.95
		two.speed -= out * into * 0.95


func _boards(puck: Dictionary) -> void:
	var at: Vector2 = puck.at
	# In the mouth of a goal: only the posts at its sides, and then it's in.
	var left := at.x < RINK.x / 2.0
	var half := (goal_width if left else their_goal_width) / 2.0 - PUCK * 0.5
	var deep := EDGE + PUCK - at.x if left else at.x - (RINK.x - EDGE - PUCK)
	if deep > 0.0:
		var side := at.y - RINK.y / 2.0
		if absf(side) < half:
			if deep > PUCK:
				puck.speed.x += -30.0 if left else 30.0
			return
		if deep > 8.0 and absf(side) < half + PUCK:
			puck.at.y = RINK.y / 2.0 + half * signf(side)
			if puck.speed.y * side > 0.0:
				puck.speed.y *= -0.8
			return
	var kept := inside(at, PUCK)
	if kept == at:
		return
	var out := (at - kept).normalized()
	puck.at = kept
	var into: float = puck.speed.dot(out)
	if into > 0.0:
		puck.speed -= out * into * 2.0
		if into > 30.0:
			puck.boards += 1
			happened.append({"kind": "board", "at": kept + out * PUCK, "hard": into})


func _squeezed(puck: Dictionary, striker: Vector2, r: float) -> void:
	var gap: Vector2 = puck.at - striker
	var over := PUCK + r - gap.length()
	if over < 0.5:
		return
	var out := gap.normalized() if gap.length() > 0.001 else Vector2.LEFT
	var along := out.orthogonal()
	# Whichever way it already leans, and out toward the middle when it doesn't.
	var lean: float = puck.speed.dot(along)
	if absf(lean) < 5.0:
		lean = (RINK / 2.0 - puck.at).dot(along)
	if lean < 0.0:
		along = -along
	puck.at = inside(puck.at + along * (over + 0.5), PUCK)
	if puck.speed.dot(along) < 260.0:
		puck.speed += along * (260.0 - puck.speed.dot(along))


func _after(puck: Dictionary, delta: float) -> void:
	var keeps := slide
	for patch in patches:
		if puck.at.distance_to(patch.at) < patch.r:
			keeps = patch.slide
	puck.speed = (puck.speed * pow(keeps, delta)).limit_length(fastest)
	if puck.speed.length() < 500.0:
		puck.weight = 1.0
	if shot_clock <= 0.0:
		return
	var yours: bool = puck.at.x < RINK.x / 2.0
	if yours != puck.get("yours", yours):
		puck.side = 0.0
		puck.still = 0.0
	puck.yours = yours
	puck.side += delta
	puck.still = puck.still + delta if puck.speed.length() < 25.0 else 0.0
	# Too long in one half, or lying dead in theirs: the other side serves.
	if puck.side > shot_clock or (not yours and puck.still > 3.0):
		happened.append({"kind": "too_long", "yours": yours})
		_spot(puck, not yours)
		puck.erase("yours")


## Seconds left before this puck goes to the other side.
func time_left(puck: Dictionary) -> float:
	return shot_clock - puck.side if shot_clock > 0.0 else INF


func _goal(puck: Dictionary) -> void:
	var by_you: bool = puck.at.x > RINK.x / 2.0
	score[0 if by_you else 1] += 1
	happened.append({"kind": "goal", "by_you": by_you, "banked": puck.boards > 0 and puck.by == (1 if by_you else 2),
		"y": puck.at.y, "own": puck.by == (2 if by_you else 1), "heavy": puck.weight > 1.0, "puck": puck})
