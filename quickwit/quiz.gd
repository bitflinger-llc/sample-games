extends Control
## One question at a time. Keys: 1 to 4 answer.

var points := 0
var _order: Array = []         # the questions drawn for this round
var _at := 0
var _answers: Array = []       # this question's answers, shuffled
var _right := 0                # which of them is right
var _picked := -1              # what was tapped, or -2 when the clock ran out
var _left := 0.0
var _show := 0.0               # seconds the result stays up
var _streak := 0
var _got := 0
var _over := false
var _over_at := 0
var _tint := {}
var _text := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_text = Variations.rule("strings")
	_rng.randomize()
	_begin()


func _shuffle(pile: Array) -> void:
	for i in range(pile.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var keep: Variant = pile[i]
		pile[i] = pile[j]
		pile[j] = keep


func _begin() -> void:
	_order = (Variations.rule("questions") as Array).duplicate()
	_shuffle(_order)
	_order = _order.slice(0, int(Variations.rule("round.questions", 8)))
	points = 0
	_streak = 0
	_got = 0
	_at = 0
	_over = false
	_ask()


func _ask() -> void:
	var question: Array = _order[_at]
	_answers = question.slice(1)
	_shuffle(_answers)
	_right = _answers.find(question[1])
	_picked = -1
	_left = float(Variations.rule("answer.seconds", 10.0))


func _rect(index: int) -> Rect2:
	return Rect2(size.x * (0.08 + 0.43 * (index % 2)), size.y * (0.46 + 0.22 * (index / 2)), size.x * 0.41, size.y * 0.18)


func _answer(index: int) -> void:
	if _picked != -1 or _over:
		return
	_picked = index
	_show = 1.3
	var right := index == _right
	if right:
		_streak += 1
		_got += 1
		points += int((100.0 + 100.0 * _left / float(Variations.rule("answer.seconds", 10.0))) * mini(_streak, 5))
	else:
		_streak = 0
	Variations.emit_event("question.answered", {"right": right, "streak": _streak, "points": points})


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		_answer(event.keycode - KEY_1)
	elif event is InputEventScreenTouch and event.pressed:
		for i in _answers.size():
			if _rect(i).has_point(event.position):
				_answer(i)


func _process(delta: float) -> void:
	queue_redraw()
	if _over:
		return
	if _picked == -1:
		_left -= delta
		if _left <= 0.0:
			_answer(-2)
		return
	_show -= delta
	if _show <= 0.0:
		_at += 1
		if _at >= _order.size():
			_over = true
			_over_at = Time.get_ticks_msec()
			Variations.emit_event("round.ended", {"points": points, "right": _got})
		else:
			_ask()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_string(font, Vector2(size.x * 0.08, size.y * 0.1), str(_text.points) % points, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	draw_string(font, Vector2(0, size.y * 0.1), (str(_text.streak) % mini(_streak, 5)) if _streak > 1 else "", HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.92, 30, _tint.clock)
	if _over:
		draw_string(font, Vector2(0, size.y * 0.42), str(_text.result) % [_got, _order.size()], HORIZONTAL_ALIGNMENT_CENTER, size.x, 54, ink)
		draw_string(font, Vector2(0, size.y * 0.54), str(_text.again) % points, HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, ink)
		return
	draw_string(font, Vector2(size.x * 0.08, size.y * 0.2), str(_text.question) % [_at + 1, _order.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ink, 0.7))
	draw_multiline_string(font, Vector2(size.x * 0.08, size.y * 0.3), str(_order[_at][0]), HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.84, 40, 2, ink)
	var bar := Rect2(size.x * 0.08, size.y * 0.4, size.x * 0.84, 12)
	draw_rect(bar, Color(ink, 0.15))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(_left / float(Variations.rule("answer.seconds", 10.0)), 0.0, 1.0), 12)), _tint.clock)
	for i in _answers.size():
		var rect := _rect(i).grow(-6.0)
		var colour: Color = _tint.card
		if _picked != -1 and i == _right:
			colour = _tint.right
		elif i == _picked:
			colour = _tint.wrong
		draw_rect(rect, colour)
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.6), str(_answers[i]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 30, ink)
