extends Control
## Mornings are for building. Tap Open and the day's visitors walk the pier,
## each one deciding at every stall. Keys: 1 to 9 choose a stall, space opens.

var coins := 0
var day := 1
var _plots: Array = []                  # null or {kind, level}
var _names: Array = []
var _chosen := 0
var _open := false
var _to_come := 0
var _next_in := 0.0
var _walkers: Array[Dictionary] = []    # {x, done} done: plots already passed
var _coins_up: Array[Dictionary] = []   # {at, amount, left} floating takings
var _takings := 0
var _over := false
var _over_at := 0
var _note := ""
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rng.randomize()
	Variations.event.connect(_on_event)
	_begin()


## Pier Row listens as well as speaks. Any game built on it can send
## `crowd.arrived` while the pier is open, and that many more visitors come.
func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "crowd.arrived" and _open and not _over:
		_to_come += clampi(int(payload.get("count", 0)), 0, 200)
		_next_in = 0.0
		if payload.has("why"):
			_note = str(payload.why)


func _begin() -> void:
	_plots.clear()
	for i in int(Variations.rule("pier.plots", 6)):
		_plots.append(null)
	_names = (Variations.rule("stalls") as Dictionary).keys()
	coins = int(Variations.rule("purse.start", 120))
	day = 1
	_open = false
	_over = false
	_walkers.clear()
	_coins_up.clear()
	_note = "Build a stall or two, then open the pier"


func _stall(kind: String) -> Dictionary:
	return (Variations.rule("stalls") as Dictionary).get(kind, {})


func _plot_rect(index: int) -> Rect2:
	var wide := size.x * 0.9 / _plots.size()
	return Rect2(size.x * 0.05 + index * wide, size.y * 0.3, wide, size.y * 0.24).grow_individual(-8, 0, -8, 0)


func _tray_rect(index: int) -> Rect2:
	var wide := size.x * 0.18
	return Rect2(size.x * 0.03 + index * (wide + 10.0), size.y * 0.84, wide, size.y * 0.13)


func _open_rect() -> Rect2:
	return Rect2(size.x * 0.82, size.y * 0.84, size.x * 0.15, size.y * 0.13)


func _crowd() -> int:
	var crowd := int(Variations.rule("day.visitors", 14))
	for plot in _plots:
		if plot != null:
			crowd += int(_stall(plot.kind).get("draw", 0)) * int(plot.level)
	return crowd


func _build(index: int) -> void:
	if _open:
		_note = "Wait for the evening to build"
		return
	var plot: Variant = _plots[index]
	var kind: String = _names[_chosen] if plot == null else str(plot.kind)
	var cost := int(_stall(kind).get("cost", 0)) * (1 if plot == null else int(plot.level) + 1)
	if plot != null and int(plot.level) >= 3:
		_note = "That stall is as good as it gets"
	elif cost > coins:
		_note = "That costs %d" % cost
	else:
		coins -= cost
		if plot == null:
			_plots[index] = {"kind": kind, "level": 1}
		else:
			plot.level += 1
		_note = "%s, level %d" % [kind.capitalize(), int(_plots[index].level)]
		Variations.emit_event("stall.built", {"stall": kind, "level": int(_plots[index].level)})


func _open_day() -> void:
	if _open:
		return
	_open = true
	_to_come = _crowd()
	_next_in = 0.0
	_takings = 0
	_note = "Day %d. %d visitors on their way" % [day, _to_come]
	Variations.emit_event("day.opened", {"day": day})


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_open_day()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9 and event.keycode - KEY_1 < _names.size():
			_chosen = event.keycode - KEY_1
	elif event is InputEventScreenTouch and event.pressed:
		if _open_rect().has_point(event.position):
			_open_day()
			return
		for i in _names.size():
			if _tray_rect(i).has_point(event.position):
				_chosen = i
				return
		for i in _plots.size():
			if _plot_rect(i).has_point(event.position):
				_build(i)
				return


func _process(delta: float) -> void:
	queue_redraw()
	for coin in _coins_up.duplicate():
		coin.left -= delta
		coin.at.y -= 40.0 * delta
		if coin.left <= 0.0:
			_coins_up.erase(coin)
	if not _open or _over:
		return
	_next_in -= delta
	if _to_come > 0 and _next_in <= 0.0:
		_to_come -= 1
		_next_in = maxf(0.05, 6.0 / maxf(1.0, float(_crowd())))
		_walkers.append({"x": -0.02, "done": 0, "pace": _rng.randf_range(0.16, 0.24)})
	for walker in _walkers.duplicate():
		walker.x += walker.pace * delta
		# Passing the middle of a plot is the moment a visitor decides.
		while walker.done < _plots.size() and walker.x * size.x > _plot_rect(walker.done).get_center().x:
			var plot: Variant = _plots[walker.done]
			if plot != null:
				var facts := _stall(plot.kind)
				var chance := float(facts.get("buys", 0.0)) + 0.06 * (int(plot.level) - 1)
				var left: Variant = _plots[walker.done - 1] if walker.done > 0 else null
				var right: Variant = _plots[walker.done + 1] if walker.done + 1 < _plots.size() else null
				if (left == null or left.kind != plot.kind) and (right == null or right.kind != plot.kind):
					chance += float(Variations.rule("variety.bonus", 0.12))
				if _rng.randf() < chance:
					var paid := int(facts.get("price", 1)) * int(plot.level)
					coins += paid
					_takings += paid
					_coins_up.append({"at": Vector2(walker.x * size.x, size.y * 0.52), "amount": paid, "left": 0.9})
			walker.done += 1
		if walker.x > 1.03:
			_walkers.erase(walker)
	if _to_come <= 0 and _walkers.is_empty():
		_open = false
		Variations.emit_event("day.closed", {"day": day, "takings": _takings})
		if day >= int(Variations.rule("week.days", 7)):
			_over = true
			_over_at = Time.get_ticks_msec()
			_note = "The week is done. You finish with %d coins. Touch to start a new pier" % coins
			Variations.emit_event("week.ended", {"coins": coins})
		else:
			_note = "Day %d took %d. Build, then open again" % [day, _takings]
			day += 1


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_rect(Rect2(0, size.y * 0.62, size.x, size.y * 0.38), _tint.sea)
	draw_rect(Rect2(0, size.y * 0.54, size.x, size.y * 0.14), _tint.boards)
	for i in _plots.size():
		var rect := _plot_rect(i)
		var plot: Variant = _plots[i]
		if plot == null:
			draw_rect(rect, Color(_tint.plot, 0.5))
			draw_rect(rect, _tint.plot, false, 2.0)
			continue
		var colour := Color(str(_stall(plot.kind).get("colour", "f0ecfa")))
		draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y * 0.35, rect.size.x, rect.size.y * 0.65), colour.darkened(0.25))
		draw_colored_polygon(PackedVector2Array([rect.position + Vector2(-6, rect.size.y * 0.35), rect.position + Vector2(rect.size.x / 2.0, 0), rect.position + Vector2(rect.size.x + 6, rect.size.y * 0.35)]), colour)
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.7), str(plot.kind).capitalize(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, Color.WHITE)
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.9), "level %d" % int(plot.level), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, Color.WHITE)
	for walker in _walkers:
		var at := Vector2(walker.x * size.x, size.y * 0.6)
		draw_circle(at + Vector2(0, -22), 9.0, _tint.visitor)
		draw_rect(Rect2(at + Vector2(-7, -13), Vector2(14, 24)), _tint.visitor)
	for coin in _coins_up:
		draw_string(font, coin.at, "+%d" % int(coin.amount), HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color("f9d280"))
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.08), "Day %d of %d     Coins %d     Crowd %d" % [day, int(Variations.rule("week.days", 7)), coins, _crowd()], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.13), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	for i in _names.size():
		var rect := _tray_rect(i)
		var facts := _stall(_names[i])
		draw_rect(rect, _tint.button)
		draw_rect(Rect2(rect.position, Vector2(12, rect.size.y)), Color(str(facts.get("colour", "f0ecfa"))))
		if i == _chosen:
			draw_rect(rect, ink, false, 4.0)
		draw_string(font, rect.position + Vector2(24, rect.size.y * 0.42), "%s  %d" % [str(_names[i]).capitalize(), int(facts.get("cost", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
		draw_string(font, rect.position + Vector2(24, rect.size.y * 0.78), "sells at %d, draws %d" % [int(facts.get("price", 0)), int(facts.get("draw", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	var button := _open_rect()
	draw_rect(button, ink if not _open else Color(ink, 0.3))
	draw_string(font, Vector2(button.position.x, button.position.y + button.size.y * 0.62), "Open", HORIZONTAL_ALIGNMENT_CENTER, button.size.x, 26, _tint.button)
