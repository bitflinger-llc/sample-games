extends Control
## The den: the creature in the middle, its needs along the top and the
## things you can do for it along the bottom.

var _levels := {}              # each need, 0 to 1
var _asked := {}               # needs it has already asked for
var _doing := ""               # the care under way, or nothing
var _doing_left := 0.0
var _left := 0.0
var _sum := 0.0                # wellbeing added up over the day
var _seen := 0.0
var _time := 0.0
var _over := false
var _over_at := 0
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_begin()


func _begin() -> void:
	_levels.clear()
	_asked.clear()
	var needs: Dictionary = Variations.rule("needs")
	for need in needs:
		_levels[need] = 0.7
	_doing = ""
	_sum = 0.0
	_seen = 0.0
	_over = false
	_left = float(Variations.rule("day.seconds", 150.0))


func _wellbeing() -> float:
	var total := 0.0
	for need in _levels:
		total += float(_levels[need])
	return total / maxf(1.0, _levels.size())


func _lowest() -> String:
	var worst := ""
	for need in _levels:
		if worst == "" or float(_levels[need]) < float(_levels[worst]):
			worst = need
	return worst


func _button(index: int, count: int) -> Rect2:
	var wide := size.x * 0.84 / count
	return Rect2(size.x * 0.08 + wide * index, size.y * 0.84, wide, size.y * 0.12).grow(-8.0)


func _care(care_name: String) -> void:
	if _doing != "" or _over:
		return
	var care: Dictionary = Variations.rule("care")
	if not care.has(care_name):
		return
	_doing = care_name
	_doing_left = float(care[care_name].get("seconds", 2.0))
	Variations.emit_event("pet.cared", {"care": care_name})


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	var names: Array = (Variations.rule("care") as Dictionary).keys()
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.keycode - KEY_1
		if index >= 0 and index < names.size():
			_care(str(names[index]))
	elif event is InputEventScreenTouch and event.pressed:
		for i in names.size():
			if _button(i, names.size()).has_point(event.position):
				_care(str(names[i]))


func _process(delta: float) -> void:
	queue_redraw()
	_time += delta
	if _over:
		return
	_left -= delta
	var needs: Dictionary = Variations.rule("needs")
	var below := float(Variations.rule("asks.below", 0.35))
	for need in _levels:
		var falls := float(needs[need].get("falls", 0.02))
		# A nap is restful: nothing else runs down as fast while asleep.
		_levels[need] = clampf(float(_levels[need]) - falls * delta * (0.4 if _doing == "Nap" else 1.0), 0.0, 1.0)
		if float(_levels[need]) < below and not _asked.has(need):
			_asked[need] = true
			Variations.emit_event("pet.asked", {"need": need})
		elif float(_levels[need]) >= below:
			_asked.erase(need)
	if _doing != "":
		var care: Dictionary = (Variations.rule("care") as Dictionary)[_doing]
		var gives: Dictionary = care.get("gives", {})
		var share := delta / maxf(0.1, float(care.get("seconds", 2.0)))
		for need in gives:
			if _levels.has(need):
				_levels[need] = clampf(float(_levels[need]) + float(gives[need]) * share, 0.0, 1.0)
		_doing_left -= delta
		if _doing_left <= 0.0:
			_doing = ""
	_sum += _wellbeing() * delta
	_seen += delta
	if _left <= 0.0:
		_over = true
		_over_at = Time.get_ticks_msec()
		Variations.emit_event("day.ended", {"wellbeing": _sum / maxf(0.01, _seen)})


func _creature(at: Vector2, big: float) -> void:
	var fur: Color = _tint.fur
	var ink := Jewel.INK
	var mood := _wellbeing()
	var asleep := _doing == "Nap"
	var bounce := absf(sin(_time * 9.0)) * 40.0 if _doing == "Play" else sin(_time * 2.0) * 4.0
	at.y -= bounce
	draw_circle(at + Vector2(-big * 0.55, -big * 0.8), big * 0.3, fur)
	draw_circle(at + Vector2(big * 0.55, -big * 0.8), big * 0.3, fur)
	draw_circle(at, big, fur)
	draw_circle(at + Vector2(0, big * 0.3), big * 0.6, _tint.belly)
	for side: float in [-1.0, 1.0]:
		var eye := at + Vector2(side * big * 0.36, -big * 0.25)
		if asleep:
			draw_line(eye - Vector2(big * 0.12, 0), eye + Vector2(big * 0.12, 0), ink, 4.0)
		else:
			draw_circle(eye, big * 0.09, ink)
	# The mouth turns up or down with how it feels.
	var mouth := at + Vector2(0, big * 0.12)
	if mood >= 0.5:
		draw_arc(mouth, big * 0.2, 0.15 * PI, 0.85 * PI, 12, ink, 4.0)
	else:
		draw_arc(mouth + Vector2(0, big * 0.25), big * 0.2, 1.15 * PI, 1.85 * PI, 12, ink, 4.0)
	# Dirt shows as it gets grubby.
	if _levels.has("clean"):
		for i in int((1.0 - float(_levels.clean)) * 8.0):
			draw_circle(at + Vector2(cos(i * 2.4) * big * 0.7, sin(i * 2.4) * big * 0.7), big * 0.05, Color(ink, 0.45))
	if _doing == "Wash":
		for i in 7:
			var drift := fposmod(_time * 0.8 + i * 0.37, 1.0)
			draw_arc(at + Vector2(cos(i * 1.9) * big * 0.9, big * 0.6 - drift * big * 1.8), big * 0.1, 0.0, TAU, 12, Color.WHITE, 3.0)
	elif _doing == "Feed":
		draw_circle(at + Vector2(big * 1.3, big * 0.7), big * 0.22, _tint.button)
	elif _doing == "Play":
		draw_circle(Vector2(at.x + sin(_time * 4.0) * big * 2.0, at.y + bounce - big * 0.2 - absf(cos(_time * 4.0)) * big), big * 0.18, _tint.low)
	elif asleep:
		draw_string(ThemeDB.fallback_font, at + Vector2(big * 0.8, -big * 1.0 - fposmod(_time, 1.0) * 20.0), "z z", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, _tint.ink)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_rect(Rect2(0, size.y * 0.68, size.x, size.y * 0.32), _tint.floor)
	var needs: Dictionary = Variations.rule("needs")
	var below := float(Variations.rule("asks.below", 0.35))
	var count := maxi(1, _levels.size())
	var index := 0
	for need in _levels:
		var bar := Rect2(size.x * (0.06 + 0.9 * index / count), size.y * 0.09, size.x * 0.9 / count - 24.0, 16.0)
		draw_string(font, bar.position - Vector2(0, 10), str(need).capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
		draw_rect(bar, Color(ink, 0.15))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(_levels[need]), bar.size.y)), _tint.low if float(_levels[need]) < below else _tint.bar)
		index += 1
	var day := float(Variations.rule("day.seconds", 150.0))
	var grown := 0.0 if _seen <= 0.0 else (_sum / _seen) * (1.0 - _left / day)
	var middle := Vector2(size.x * 0.5, size.y * 0.56)
	_creature(middle, size.y * (0.11 + 0.07 * clampf(grown, 0.0, 1.0)))
	if not _over:
		var worst := _lowest()
		if _doing == "" and worst != "" and float(_levels[worst]) < below:
			var says := str(needs[worst].get("asks", worst))
			var bubble := Rect2(size.x * 0.64, size.y * 0.26, size.x * 0.2, size.y * 0.1)
			draw_rect(bubble, _tint.button)
			draw_string(font, Vector2(bubble.position.x, bubble.position.y + bubble.size.y * 0.65), says, HORIZONTAL_ALIGNMENT_CENTER, bubble.size.x, 28, ink)
		draw_string(font, Vector2(0, size.y * 0.2), "The day has %d s left" % ceili(maxf(_left, 0.0)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(ink, 0.7))
	var names: Array = (Variations.rule("care") as Dictionary).keys()
	for i in names.size():
		var rect := _button(i, names.size())
		draw_rect(rect, _tint.button if _doing == "" or _doing == str(names[i]) else Color(_tint.button, 0.35))
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.62), str(names[i]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 30, ink)
	if _over:
		var care := _sum / maxf(0.01, _seen)
		var verdict := "It is thriving" if care > 0.62 else ("It is content" if care > 0.42 else "It is a little scruffy")
		draw_rect(Rect2(0, size.y * 0.22, size.x, size.y * 0.16), Color(_tint.ink, 0.85))
		draw_string(font, Vector2(0, size.y * 0.29), "Bedtime. %s" % verdict, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, _tint.back)
		draw_string(font, Vector2(0, size.y * 0.35), "Cared for %d in 100. Touch for another day" % int(care * 100.0), HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, _tint.back)
