extends Control
## The field, the seed tray and the day. Touch a seed to choose it, then touch
## a plot: an empty plot is planted, a dry one watered, a ripe one picked.
## Keys: 1 to 9 choose a seed, space ends the day.

var plots: Array[Dictionary] = []   # {crop, age, wet}
var coins := 0
var day := 1
var energy := 0
var _across := 6
var _down := 4
var _seed_names: Array = []
var _chosen := 0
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
	_begin()


func _begin() -> void:
	var grid: Array = Variations.rule("field.size")
	_across = int(grid[0])
	_down = int(grid[1])
	plots.clear()
	for i in _across * _down:
		plots.append({"crop": "", "age": 0, "wet": false})
	_seed_names = (Variations.rule("crops") as Dictionary).keys()
	_chosen = 0
	coins = int(Variations.rule("purse.start", 12))
	day = 1
	energy = int(Variations.rule("day.energy", 14))
	_rng.seed = int(Variations.rule("seed", 3))
	_over = false
	_note = "Choose a seed, then touch a plot"
	queue_redraw()


func _crop(crop_name: String) -> Dictionary:
	return (Variations.rule("crops") as Dictionary).get(crop_name, {})


func _plot_rect(index: int) -> Rect2:
	var area := Rect2(size.x * 0.06, size.y * 0.14, size.x * 0.88, size.y * 0.62)
	var cell := minf(area.size.x / _across, area.size.y / _down)
	var origin := area.position + (area.size - Vector2(cell * _across, cell * _down)) / 2.0
	return Rect2(origin + Vector2(index % _across, index / _across) * cell, Vector2(cell, cell)).grow(-cell * 0.05)


func _seed_rect(index: int) -> Rect2:
	# The buttons share the space left of End day, however many crops there are.
	var count := maxi(_seed_names.size(), 1)
	var wide := size.x * minf(0.17, (0.70 - (count - 1) * 0.015) / count)
	return Rect2(size.x * 0.06 + index * (wide + size.x * 0.015), size.y * 0.81, wide, size.y * 0.14)


func _sleep_rect() -> Rect2:
	return Rect2(size.x * 0.78, size.y * 0.81, size.x * 0.16, size.y * 0.14)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _over:
			if Time.get_ticks_msec() - _over_at > 1200:
				_begin()
		elif event.keycode == KEY_SPACE:
			_sleep()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9 and event.keycode - KEY_1 < _seed_names.size():
			_chosen = event.keycode - KEY_1
			queue_redraw()
	elif event is InputEventScreenTouch and event.pressed:
		if _over:
			if Time.get_ticks_msec() - _over_at > 1200:
				_begin()
			return
		if _sleep_rect().has_point(event.position):
			_sleep()
			return
		for i in _seed_names.size():
			if _seed_rect(i).has_point(event.position):
				_chosen = i
				queue_redraw()
				return
		for i in plots.size():
			if _plot_rect(i).has_point(event.position):
				_work(i)
				return


## The one job a plot wants: pick it, plant it or water it.
func _work(index: int) -> void:
	var plot := plots[index]
	var crop := _crop(plot.crop)
	var ripe: bool = plot.crop != "" and plot.age >= int(crop.get("days", 1))
	if not ripe and plot.crop != "" and plot.wet:
		_note = "That plot is growing. It needs a night"
	elif energy <= 0:
		_note = "You are worn out. End the day"
	elif ripe:
		energy -= 1
		coins += int(crop.get("sells", 0))
		_note = "Sold a %s for %d" % [plot.crop, int(crop.get("sells", 0))]
		Variations.emit_event("crop.picked", {"crop": plot.crop, "coins": int(crop.get("sells", 0))})
		plot.crop = ""
		plot.age = 0
	elif plot.crop == "":
		var seed_name: String = _seed_names[_chosen]
		var cost := int(_crop(seed_name).get("cost", 0))
		if cost > coins:
			_note = "A %s seed costs %d" % [seed_name, cost]
		else:
			energy -= 1
			coins -= cost
			plot.crop = seed_name
			plot.age = 0
			_note = "Planted a %s. Water it" % seed_name
			Variations.emit_event("crop.planted", {"crop": seed_name, "plot": Vector2i(index % _across, index / _across)})
	else:
		energy -= 1
		plot.wet = true
		_note = "Watered"
	queue_redraw()


func _sleep() -> void:
	for plot in plots:
		if plot.crop != "" and plot.wet:
			plot.age += 1
		plot.wet = false
	if day >= int(Variations.rule("season.days", 12)):
		_over = true
		_over_at = Time.get_ticks_msec()
		_note = "The season is over. You made %d coins. Touch to farm again" % coins
		Variations.emit_event("season.ended", {"coins": coins})
	else:
		day += 1
		energy = int(Variations.rule("day.energy", 14))
		var rained := _rng.randf() < float(Variations.rule("rain.chance", 0.25))
		if rained:
			for plot in plots:
				plot.wet = plot.crop != ""
		_note = "It rained in the night. Nothing needs water" if rained else "A dry morning"
		Variations.emit_event("day.began", {"day": day, "rained": rained})
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var top := "Day %d of %d     Coins %d     Energy %d" % [day, int(Variations.rule("season.days", 12)), coins, energy]
	draw_string(font, Vector2(size.x * 0.06, size.y * 0.085), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	draw_string(font, Vector2(size.x * 0.06, size.y * 0.125), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink.lightened(0.2))
	for i in plots.size():
		var plot := plots[i]
		var rect := _plot_rect(i)
		draw_rect(rect, _tint.wet if plot.wet else _tint.soil)
		if plot.crop == "":
			continue
		var crop := _crop(plot.crop)
		var grown := clampf(float(plot.age) / maxf(1.0, float(crop.get("days", 1))), 0.0, 1.0)
		var middle := rect.get_center()
		var reach := rect.size.x * (0.12 + 0.26 * grown)
		draw_circle(middle, reach, _tint.leaf)
		if grown >= 1.0:
			draw_circle(middle, reach * 0.62, Color(str(crop.get("colour", "17141f"))))
			draw_arc(middle, reach * 1.12, 0.0, TAU, 24, Color.WHITE, 3.0)
	for i in _seed_names.size():
		var rect := _seed_rect(i)
		var crop := _crop(_seed_names[i])
		draw_rect(rect, _tint.button)
		if i == _chosen:
			draw_rect(rect, ink, false, 4.0)
		draw_circle(rect.position + Vector2(rect.size.y * 0.4, rect.size.y * 0.5), rect.size.y * 0.22, Color(str(crop.get("colour", "17141f"))))
		var left := rect.position.x + rect.size.y * 0.75
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.42), str(_seed_names[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
		var facts := "%d in, %d out, %dd" % [int(crop.get("cost", 0)), int(crop.get("sells", 0)), int(crop.get("days", 1))]
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.75), facts, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink.lightened(0.25))
	var sleep := _sleep_rect()
	draw_rect(sleep, ink)
	draw_string(font, Vector2(sleep.position.x, sleep.position.y + sleep.size.y * 0.6), "End day", HORIZONTAL_ALIGNMENT_CENTER, sleep.size.x, 24, _tint.button)
