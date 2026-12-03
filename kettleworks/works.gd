extends Control
## The kettle on the left, the machines on the right. Keys: space taps the
## kettle, 1 to 9 buy a machine.

var cups := 0.0
var brewed := 0.0            # every cup ever brewed this sitting
var _owned := {}
var _taps := 0
var _clock := 0.0
var _puff := 0.0
var _done := false
var _done_at := 0
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_begin()


func _begin() -> void:
	cups = 0.0
	brewed = 0.0
	_owned.clear()
	_taps = 0
	_clock = 0.0
	_done = false


func _names() -> Array:
	return (Variations.rule("machines") as Dictionary).keys()


func _price(machine: String) -> float:
	var facts: Dictionary = (Variations.rule("machines") as Dictionary)[machine]
	var price: Callable = Variations.rule("price")
	return maxf(1.0, ceilf(float(price.call(float(facts.get("cost", 1)), int(_owned.get(machine, 0))))))


func _rate() -> float:
	var machines: Dictionary = Variations.rule("machines")
	var rate := 0.0
	for machine in machines:
		rate += float(machines[machine].get("brews", 0)) * int(_owned.get(machine, 0))
	return rate


## Big numbers in a few characters: 1.2k, 34.5M.
func _short(amount: float) -> String:
	for step in [[1e9, "B"], [1e6, "M"], [1e3, "k"]]:
		if amount >= step[0]:
			return "%.1f%s" % [amount / step[0], step[1]]
	return str(int(amount)) if amount >= 10.0 or is_equal_approx(amount, roundf(amount)) else "%.1f" % amount


func _kettle() -> Vector2:
	return Vector2(size.x * 0.27, size.y * 0.56)


func _card(index: int) -> Rect2:
	var tall := minf(size.y * 0.15, size.y * 0.8 / maxi(_names().size(), 1))
	return Rect2(size.x * 0.54, size.y * 0.14 + index * tall, size.x * 0.43, tall - 8.0)


func _tap() -> void:
	var gain := float(Variations.rule("tap.cups", 1.0)) + _rate() * float(Variations.rule("tap.share", 0.05))
	cups += gain
	brewed += gain
	_taps += 1
	_puff = 0.15


func _buy(index: int) -> void:
	if index < 0 or index >= _names().size():
		return
	var machine: String = _names()[index]
	var price := _price(machine)
	if cups >= price:
		cups -= price
		_owned[machine] = int(_owned.get(machine, 0)) + 1
		Variations.emit_event("machine.bought", {"machine": machine, "owned": _owned[machine]})


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _done:
		if pressed and Time.get_ticks_msec() - _done_at > 1500:
			_begin()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_tap()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			_buy(event.keycode - KEY_1)
	elif event is InputEventScreenTouch and event.pressed:
		if event.position.distance_to(_kettle()) < size.y * 0.24:
			_tap()
			return
		for i in _names().size():
			if _card(i).has_point(event.position):
				_buy(i)
				return


func _process(delta: float) -> void:
	queue_redraw()
	_puff = maxf(0.0, _puff - delta)
	if _done:
		return
	_clock += delta
	var gain := _rate() * delta
	cups += gain
	brewed += gain
	if brewed >= float(Variations.rule("goal", 1000000.0)):
		_done = true
		_done_at = Time.get_ticks_msec()
		Variations.emit_event("goal.reached", {"seconds": _clock, "taps": _taps})


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var goal := float(Variations.rule("goal", 1000000.0))
	draw_string(font, Vector2(0, size.y * 0.13), "%s cups" % _short(cups), HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.54, 44, ink)
	draw_string(font, Vector2(0, size.y * 0.19), "%s a second" % _short(_rate()), HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.54, 24, ink)
	var kettle := _kettle()
	var reach := size.y * (0.2 - 0.02 * _puff / 0.15)
	draw_circle(kettle, reach, _tint.kettle)
	draw_rect(Rect2(kettle + Vector2(-reach * 0.3, -reach * 1.2), Vector2(reach * 0.6, reach * 0.3)), _tint.kettle)
	draw_colored_polygon(PackedVector2Array([kettle + Vector2(reach * 0.8, -reach * 0.2), kettle + Vector2(reach * 1.5, -reach * 0.7), kettle + Vector2(reach * 0.9, reach * 0.3)]), _tint.kettle)
	if _puff > 0.0:
		draw_circle(kettle + Vector2(reach * 1.6, -reach * 0.95), reach * 0.18, _tint.steam)
	draw_string(font, Vector2(kettle.x - 200, kettle.y + 10), "Tap", HORIZONTAL_ALIGNMENT_CENTER, 400, 30, _tint.back)
	var bar := Rect2(size.x * 0.06, size.y * 0.9, size.x * 0.42, size.y * 0.03)
	draw_rect(bar, _tint.dim)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(brewed / goal, 0.0, 1.0), bar.size.y)), _tint.kettle)
	var under := "%s of %s brewed     %d:%02d" % [_short(brewed), _short(goal), int(_clock) / 60, int(_clock) % 60]
	if _done:
		under = "Goal brewed in %d:%02d with %d taps. Touch to start again" % [int(_clock) / 60, int(_clock) % 60, _taps]
	draw_string(font, Vector2(bar.position.x, bar.position.y - 12), under, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	var machines: Dictionary = Variations.rule("machines")
	var names := _names()
	for i in names.size():
		var rect := _card(i)
		var price := _price(names[i])
		var can := cups >= price
		draw_rect(rect, _tint.card)
		draw_rect(rect, ink if can else _tint.dim, false, 3.0)
		var shade: Color = ink if can else _tint.dim
		draw_string(font, rect.position + Vector2(18, rect.size.y * 0.42), "%s  x%d" % [str(names[i]).capitalize(), int(_owned.get(names[i], 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, shade)
		draw_string(font, rect.position + Vector2(18, rect.size.y * 0.8), "brews %s a second each" % _short(float(machines[names[i]].get("brews", 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, shade)
		draw_string(font, rect.position + Vector2(0, rect.size.y * 0.6), "%s cups" % _short(price), HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 18, 24, shade)
