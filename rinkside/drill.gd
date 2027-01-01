extends RefCounted
## One drill: a row of pucks to shoot, stop or dig out, one at a time, with
## no rival. The first lesson is a drill too, with steps instead of a count.

const PUCK := 22.0
const RINK := Vector2(1280, 720)
const STEPS := [
	"Drag anywhere to move your striker. It is the one at your goal.",
	"Now hit the puck over the middle line. Swipe through it.",
	"Put it in the far goal.",
	"Here comes one at you. Get in its way.",
]
const KEY_STEPS := [
	"Move your striker with WASD, the arrow keys or the mouse button held down.",
	"Now hit the puck over the middle line. Run into it from behind.",
	"Put it in the far goal.",
	"Here comes one at you. Get in its way.",
]

var about: Dictionary
var number := 0                 # which puck, from 0; for the lesson, which step
var good := 0
var results: Array = []         # true or false for each puck so far
var done := false
var lit := 0                    # "lane": -1 the low numbers side, 1 the other
var left := 0.0                 # seconds left for this puck, when it has a limit
var said := ""                  # what just happened, for the court to show

var _wait := 0.0
var _live := false              # you have touched this puck, or it was sent
var _far := false               # it has been well over the middle line
var _since := 0.0
var _travelled := 0.0


func begin(game: RefCounted, what: Dictionary) -> void:
	about = what
	game.shot_clock = 0.0
	_put(game)


func total() -> int:
	return STEPS.size() if about.kind == "first" else int(about.pucks)


## 0 to 3: nothing, bronze, silver, gold.
func medal() -> int:
	var out := 0
	for needed in about.get("medals", []):
		if good >= int(needed):
			out += 1
	return out


func _kind() -> String:
	return ["move", "clear", "score", "save"][number] if about.kind == "first" else str(about.kind)


func _put(game: RefCounted) -> void:
	_live = false
	_far = false
	_since = 0.0
	_travelled = 0.0
	said = ""
	left = float(about.get("seconds", 0.0))
	lit = (1 if number % 3 != 1 else -1) if about.get("off", "") == "lane" else 0
	game.face_off(true)
	var puck: Dictionary = game.pucks[0]
	var lesson: bool = about.kind == "first"
	if _kind() == "move":
		puck.at = Vector2(900, 360)
		puck.held = INF
		return
	var spots: Array = [Vector2(400, 360)] if lesson else about.spots
	puck.at = game.inside(spots[number % spots.size()], PUCK)
	if _kind() == "save":
		if lesson:
			puck.at = Vector2(1000, 360)
		puck.speed = _sent(game, puck.at) * (430.0 if lesson else float(about.speed))
		puck.by = 2
	elif about.has("speed"):
		# Passed to you, to shoot when it comes.
		puck.by = 2
		puck.speed = (Vector2(200, 360) - puck.at).normalized() * float(about.speed)


func _sent(game: RefCounted, from: Vector2) -> Vector2:
	# At a third of the goal each time, never the same one twice running.
	var goal := Vector2(20, 360.0 + game.goal_width * 0.28 * [0, 1, -1, 1, 0, -1][number % 6])
	if about.get("bank", false):
		goal.y = (46.0 if number % 2 == 0 else 674.0) * 2.0 - goal.y
	return (goal - from).normalized()


## After each step of the match: `happened` is what the match just did.
func step(game: RefCounted, delta: float, happened: Array) -> void:
	if done:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			if number >= total():
				done = true
			else:
				_put(game)
		return
	var puck: Dictionary = game.pucks[0]
	var kind := _kind()
	if kind == "move":
		_travelled += game.you_speed.length() * delta
		if _travelled > 700.0:
			_score(true, "Good")
		return
	if puck.held > 0.0:
		return
	if puck.by == 1:
		_live = true
	if _live or kind == "save" or about.get("rally", false):
		_since += delta
	for what in happened:
		if what.kind != "goal":
			continue
		if not what.by_you:
			_score(false, "In your goal")
		elif kind == "score":
			if about.get("off", "") == "bank" and not what.banked:
				_score(false, "No board")
			elif about.get("off", "") == "heavy" and not what.heavy:
				_score(false, "Not at full power")
			elif lit != 0 and (what.y - 360.0) * lit < 0.0:
				_score(false, "Wrong side")
			else:
				_score(true, "Goal")
		else:
			_score(true, "Goal")
		return
	match kind:
		"score":
			# Gone and come back, or gone and stopped.
			_far = _far or (_live and puck.at.x > 760.0)
			if about.get("rally", false):
				# Against a rival: until it goes in, or for 15 seconds.
				if _since > 15.0:
					_score(false, "Time")
			elif _live and ((puck.at.x < 600.0 and _far) or (puck.at.x > 640.0 and puck.speed.length() < 40.0) or _since > 8.0):
				_score(false, "Missed")
		"save":
			if (puck.by == 1 and puck.speed.x > 0.0) or _since > 5.0:
				_score(true, "Saved")
		"clear":
			if puck.at.x > 640.0 + PUCK:
				_score(true, "Out")
			elif left > 0.0:
				left -= delta
				if left <= 0.0:
					left = 0.0
					_score(false, "Too slow")


func _score(well: bool, words: String) -> void:
	said = words
	_wait = 0.9
	if about.kind == "first" and not well:
		return                     # the lesson lets you try again
	results.append(well)
	if well:
		good += 1
	number += 1


func waiting() -> bool:
	return _wait > 0.0


func say(keys: bool) -> String:
	if about.kind == "first":
		return (KEY_STEPS if keys else STEPS)[mini(number, STEPS.size() - 1)]
	return str(about.say)
