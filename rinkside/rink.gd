extends Control
## The rink is 1280 by 720 units. You defend the left goal. A striker hits
## the puck by passing on its own speed, so a fast swipe is a hard shot.

const RINK := Vector2(1280, 720)
const PUCK := 22.0
const STRIKER := 44.0
const EDGE := 24.0

var _puck := RINK / 2.0
var _puck_speed := Vector2.ZERO
var _you := Vector2(200, 360)
var _you_speed := Vector2.ZERO
var _you_goal := Vector2(200, 360)     # where the finger wants the striker
var _bot := Vector2(1080, 360)
var _bot_speed := Vector2.ZERO
var _score := [0, 0]
var _pause := 1.0
var _drag := -1
var _over := false
var _over_at := 0
var _note := "First to %d" % int(Variations.rule("goals.to_win", 5))
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_face_off(true)


func _fit() -> float:
	return minf(size.x / RINK.x, size.y / RINK.y)


func _face_off(toward_you: bool) -> void:
	_puck = RINK / 2.0 + Vector2(-140 if toward_you else 140, 0)
	_puck_speed = Vector2.ZERO
	_pause = 0.8


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_score = [0, 0]
			_over = false
			_note = ""
			_face_off(true)
		return
	# Every touch and key goes to the games built on this one first. One that
	# sets `handled` takes it, and the rink ignores it.
	var asked := {"event": event, "handled": false, "striker": _you, "puck": _puck, "push": _push}
	Variations.emit_event("player.input", asked)
	if asked.handled:
		return
	if event is InputEventScreenTouch:
		_drag = event.index if event.pressed else (-1 if event.index == _drag else _drag)
	if (event is InputEventScreenTouch or event is InputEventScreenDrag) and event.index == _drag:
		_you_goal = (event.position - (size - RINK * _fit()) / 2.0) / _fit()


## Sends the puck off at `speed`, if your striker is close enough to reach
## it. Handed to games built on this one with `player.input`.
func _push(speed: Vector2) -> bool:
	if _pause > 0.0 or _puck.distance_to(_you) > PUCK + STRIKER + 50.0:
		return false
	_puck_speed = speed.limit_length(float(Variations.rule("puck.fastest", 1500.0)))
	return true


## Keep a striker in its own half and off the boards.
func _hold(at: Vector2, left: bool) -> Vector2:
	var low := Vector2(EDGE + STRIKER if left else RINK.x / 2.0 + STRIKER, EDGE + STRIKER)
	var high := Vector2(RINK.x / 2.0 - STRIKER if left else RINK.x - EDGE - STRIKER, RINK.y - EDGE - STRIKER)
	return at.clamp(low, high)


func _hit(striker: Vector2, striker_speed: Vector2) -> void:
	var gap := _puck - striker
	var apart := gap.length()
	if apart >= PUCK + STRIKER or apart < 0.001:
		return
	var out := gap / apart
	_puck = striker + out * (PUCK + STRIKER)
	var against := _puck_speed - striker_speed
	var into := against.dot(out)
	if into < 0.0:
		_puck_speed = against - out * into * 1.9 + striker_speed


func _process(delta: float) -> void:
	queue_redraw()
	if _over:
		return
	delta = minf(delta, 0.05)
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if keys != Vector2.ZERO:
		_you_goal = _you + keys * 80.0
	var you_next := _hold(_you.move_toward(_you_goal, 2400.0 * delta), true)
	_you_speed = (you_next - _you) / delta
	_you = you_next
	# The bot: go home when the puck is in your half, otherwise get behind
	# the puck and drive through it toward your goal.
	var home := Vector2(RINK.x - 170.0, clampf(_puck.y, 220.0, 500.0))
	var want := home
	if _puck.x > RINK.x / 2.0 - 20.0 and _pause <= 0.0:
		var shot := (Vector2(0, RINK.y / 2.0) - _puck).normalized()
		var behind := _puck - shot * (PUCK + STRIKER + 30.0)
		want = _puck + shot * 30.0 if _bot.distance_to(behind) < 60.0 or (_bot - _puck).dot(shot) < -20.0 else behind
	var bot_next := _hold(_bot.move_toward(want, float(Variations.rule("bot.speed", 520.0)) * delta), false)
	_bot_speed = (bot_next - _bot) / delta
	_bot = bot_next
	if _pause > 0.0:
		_pause -= delta
		return
	var steps := 6
	var half_goal := float(Variations.rule("goal.width", 240.0)) / 2.0
	for step in steps:
		_puck += _puck_speed * delta / steps
		_hit(_you, _you_speed)
		_hit(_bot, _bot_speed)
		if _puck.y < EDGE + PUCK:
			_puck.y = EDGE + PUCK
			_puck_speed.y = absf(_puck_speed.y)
		elif _puck.y > RINK.y - EDGE - PUCK:
			_puck.y = RINK.y - EDGE - PUCK
			_puck_speed.y = -absf(_puck_speed.y)
		var in_mouth := absf(_puck.y - RINK.y / 2.0) < half_goal - PUCK * 0.5
		if _puck.x < EDGE + PUCK and not in_mouth:
			_puck.x = EDGE + PUCK
			_puck_speed.x = absf(_puck_speed.x)
		elif _puck.x > RINK.x - EDGE - PUCK and not in_mouth:
			_puck.x = RINK.x - EDGE - PUCK
			_puck_speed.x = -absf(_puck_speed.x)
		if _puck.x < -PUCK or _puck.x > RINK.x + PUCK:
			_goal(_puck.x > RINK.x)
			return
	_puck_speed = (_puck_speed * pow(float(Variations.rule("puck.slide", 0.82)), delta)).limit_length(float(Variations.rule("puck.fastest", 1500.0)))


func _goal(by_you: bool) -> void:
	_score[0 if by_you else 1] += 1
	_note = "Goal" if by_you else "The bot scores"
	Variations.emit_event("goal.scored", {"by_you": by_you, "you": _score[0], "bot": _score[1]})
	if maxi(_score[0], _score[1]) >= int(Variations.rule("goals.to_win", 5)):
		_over = true
		_over_at = Time.get_ticks_msec()
		_note = ("You win %d to %d. Touch to play again" if by_you else "The bot wins %d to %d. Touch to play again") % [maxi(_score[0], _score[1]), mini(_score[0], _score[1])]
		Variations.emit_event("match.ended", {"won": by_you})
	_face_off(by_you == false)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_rect(Rect2(Vector2.ZERO, size), _tint.line)
	draw_set_transform((size - RINK * _fit()) / 2.0, 0.0, Vector2(_fit(), _fit()))
	draw_rect(Rect2(Vector2.ZERO, RINK).grow(-EDGE), _tint.ice)
	draw_line(Vector2(RINK.x / 2.0, EDGE), Vector2(RINK.x / 2.0, RINK.y - EDGE), _tint.line, 4.0)
	draw_arc(RINK / 2.0, 110.0, 0.0, TAU, 48, _tint.line, 4.0)
	var half_goal := float(Variations.rule("goal.width", 240.0)) / 2.0
	draw_rect(Rect2(0, RINK.y / 2.0 - half_goal, EDGE, half_goal * 2.0), _tint.you)
	draw_rect(Rect2(RINK.x - EDGE, RINK.y / 2.0 - half_goal, EDGE, half_goal * 2.0), _tint.bot)
	draw_circle(_you, STRIKER, _tint.you)
	draw_circle(_bot, STRIKER, _tint.bot)
	draw_circle(_puck, PUCK, _tint.puck)
	draw_string(font, Vector2(0, 80), "%d   %d" % [_score[0], _score[1]], HORIZONTAL_ALIGNMENT_CENTER, RINK.x, 44, ink)
	draw_string(font, Vector2(0, RINK.y - 50), _note, HORIZONTAL_ALIGNMENT_CENTER, RINK.x, 26, ink)
