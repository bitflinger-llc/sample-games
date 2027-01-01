extends "res://layers/crown-round/party_game.gd"
## Keep the crown on the cushion. Hold the side you want to lean to.

const LONG := 25.0

var _lean := 0.0
var _drift := 0.0
var _push := 0.0
var _time := 0.0
var _winds: Array[float] = []
var _downs := {}


func _init() -> void:
	title = "Balancing Act"
	how = "Keep the crown from sliding off. Hold the left or right side of the screen to push it that way"
	skill = "Balance"
	single = false
	step = 0.1


func begin() -> void:
	# The same gusts for everyone, but each seat may get them mirrored.
	var mirror := 1.0 if luck.randf() < 0.5 else -1.0
	for i in 40:
		_winds.append(fair.randf_range(0.35, 0.9) * (1.0 if fair.randf() < 0.5 else -1.0) * mirror)
	_drift = _winds[0] * 0.2


func shown(score: float) -> String:
	return "%.1f seconds" % score


func _process(delta: float) -> void:
	if not _ended:
		_time += delta
		var gust := _winds[int(_time / 1.3) % _winds.size()]
		var grow := (0.55 + 0.1 * level + _time * 0.07) * (0.6 if relaxed else 1.0)
		_drift += (_lean * 1.9 + gust * grow + _push * 2.6) * delta
		_drift *= 1.0 - 0.5 * delta
		_lean += _drift * delta
		if absf(_lean) >= 1.0:
			_lean = signf(_lean) * 1.0
			finish(snappedf(_time, 0.1))
		elif _time >= LONG:
			finish(LONG)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var id: Variant = null
	var side := 0.0
	if event is InputEventScreenTouch:
		id = event.index
		side = 1.0 if where(event).x > room().x / 2.0 else -1.0
	elif event is InputEventKey and not event.echo and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		id = "k%d" % event.keycode
		side = 1.0 if event.keycode in [KEY_RIGHT, KEY_D] else -1.0
	if id == null:
		return
	_downs.erase(id)
	if event.pressed:
		_downs[id] = side
	# The newest press counts, so changing hands is never lost.
	_push = _downs.values()[-1] if not _downs.is_empty() else 0.0


func _draw() -> void:
	start_drawing()
	var here := room()
	for side in [-1.0, 1.0]:
		var half := Rect2(8.0 if side < 0.0 else here.x / 2.0 + 4.0, 36, here.x / 2.0 - 12.0, here.y - 72)
		pen.box(half, Color(tint, 0.22 if _push == side else 0.07), 16.0)
		var arrow := Vector2(half.get_center().x + side * half.size.x * 0.2, half.end.y - 34.0)
		pen.shape(arrow, [Vector2(side * 18.0, 0), Vector2(-side * 10.0, -14), Vector2(-side * 10.0, 14)], Color(1, 1, 1, 0.75 if _push == side else 0.35))
	pen.words("%.1f" % _time, Rect2(0, 0, here.x, 34), 26)
	var mid := Vector2(here.x / 2.0, here.y * 0.56)
	var span := minf(here.x * 0.36, 190.0)
	var tilt := _lean * 0.35
	var along := Vector2.from_angle(tilt)
	draw_line(mid - along * span, mid + along * span, tint, 12.0, true)
	pen.disc(mid - along * span, 9.0, Pen.RUBY)
	pen.disc(mid + along * span, 9.0, Pen.RUBY)
	pen.shape(mid, [Vector2(0, 6), Vector2(26, 64), Vector2(-26, 64)], Pen.CARD_EDGE)
	var slide := mid + along * span * _lean + Vector2(0, -26)
	pen.crown(slide + (Vector2(0, 30) if _ended and _time < LONG else Vector2.ZERO), 24.0)
	draw_clock(LONG - _time, LONG)
