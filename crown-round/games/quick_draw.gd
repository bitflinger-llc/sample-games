extends "res://layers/crown-round/party_game.gd"
## Wait for the lantern to light, then tap. Three lanterns; the average counts.

const TRIES := 3

var _wait := 2.0
var _lit_at := -1.0    # when the lit lantern was on the screen, or -1 before that
var _state := "wait"   # wait, lit, rest
var _times: Array[float] = []
var _early := false


func _init() -> void:
	title = "Lantern Watch"
	how = "Wait for the lantern to light, then tap as fast as you can. Tapping early counts as a whole second"
	skill = "Reactions"
	quick = true


func begin() -> void:
	_wait = luck.randf_range(1.2, 3.4)


func shown(score: float) -> String:
	return "%d ms" % roundi(1000.0 - score)


func _process(delta: float) -> void:
	match _state:
		"wait":
			_wait -= delta
			if _wait <= 0.0:
				_state = "lit"
				_lit_at = -1.0
		"lit":
			# The frame that lit it has been drawn by now, so the time starts here.
			if _lit_at < 0.0:
				_lit_at = now()
			elif now() - _lit_at >= 1.0:
				_mark(1000.0)
		"rest":
			_wait -= delta
			if _wait <= 0.0 and not _ended:
				_state = "wait"
				_early = false
				_wait = luck.randf_range(1.2, 3.4)
	queue_redraw()


func _mark(ms: float) -> void:
	_times.append(ms)
	_state = "rest"
	_wait = 1.0
	if _times.size() == TRIES:
		var sum := 0.0
		for t in _times:
			sum += t
		finish(roundf(1000.0 - sum / TRIES))


func _unhandled_input(event: InputEvent) -> void:
	if not tapped(event) or _ended:
		return
	if _state == "wait" or (_state == "lit" and _lit_at < 0.0):
		# Nobody has seen it lit yet.
		_early = true
		_mark(1000.0)
	elif _state == "lit":
		_mark(minf(1000.0, (now() - _lit_at) * 1000.0))


func _draw() -> void:
	start_drawing()
	var here := room()
	var mid := Vector2(here.x / 2.0, here.y / 2.0 - 14.0)
	var r := minf(here.x, here.y) * 0.27
	var lit := _state == "lit"
	if lit:
		for i in 3:
			pen.disc(mid, r * (1.7 - i * 0.2), Color(Pen.GOLD, 0.16))
	draw_arc(mid + Vector2(0, -r * 0.95), r * 0.45, PI, TAU, 20, Pen.CARD_EDGE, 6.0, true)
	pen.box(Rect2(mid - Vector2(r * 0.75, r), Vector2(r * 1.5, r * 2.0)), Pen.GOLD if lit else Pen.CARD, 22.0, tint, 5.0)
	var says := "TAP!" if lit else "Wait..."
	if _state == "rest":
		says = "Too early" if _early else "%d ms" % roundi(_times[-1])
	pen.words(says, Rect2(mid - Vector2(r * 0.7, r * 0.5), Vector2(r * 1.4, r)), 28, Pen.DEEP if lit else Pen.PEARL)
	for i in TRIES:
		var spot := Rect2(here.x / 2.0 + (i - 1) * 84.0 - 39.0, here.y - 34.0, 78, 28)
		pen.box(spot, Pen.CARD, 8.0, Pen.CARD_EDGE)
		pen.words("%d ms" % roundi(_times[i]) if i < _times.size() else str(i + 1), spot, 14)
