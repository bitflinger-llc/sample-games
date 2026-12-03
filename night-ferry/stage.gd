extends Control
## One scene at a time: a place behind, the people of the story, and a box
## of words that write themselves out. Keys: space or enter reads on, 1 to 4
## choose.

var _scene := ""
var _shown := 0.0             # letters written out so far
var _endings := {}
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_go(str(Variations.rule("story.start", "")))


func _facts() -> Dictionary:
	return (Variations.rule("story.scenes") as Dictionary).get(_scene, {})


func _go(scene: String) -> void:
	_scene = scene
	_shown = 0.0
	Variations.emit_event("scene.shown", {"scene": scene})
	var facts := _facts()
	if facts.has("ending"):
		_endings[str(facts.ending)] = true
		Variations.emit_event("story.ended", {"ending": str(facts.ending), "found": _endings.size()})
	queue_redraw()


func _written() -> bool:
	return _shown >= str(_facts().get("says", "")).length()


func _choice_rect(index: int, count: int) -> Rect2:
	var tall := size.y * 0.085
	return Rect2(size.x * 0.2, size.y * 0.3 + (index - count / 2.0) * (tall + 12.0), size.x * 0.6, tall)


func _choose(index: int) -> void:
	var choices: Array = _facts().get("choices", [])
	if index >= 0 and index < choices.size():
		Variations.emit_event("choice.made", {"scene": _scene, "choice": str(choices[index][0])})
		_go(str(choices[index][1]))


func _read_on() -> void:
	var facts := _facts()
	if not _written():
		_shown = 100000.0
		queue_redraw()
	elif facts.has("next"):
		_go(str(facts.next))
	elif not facts.has("choices"):
		_go(str(Variations.rule("story.start", "")))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER]:
			_read_on()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_4 and _written():
			_choose(event.keycode - KEY_1)
	elif event is InputEventScreenTouch and event.pressed:
		var choices: Array = _facts().get("choices", [])
		if _written() and not choices.is_empty():
			for i in choices.size():
				if _choice_rect(i, choices.size()).has_point(event.position):
					_choose(i)
					return
		else:
			_read_on()


func _process(delta: float) -> void:
	if not _written():
		_shown += delta * 45.0
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var facts := _facts()
	var places: Dictionary = Variations.rule("story.places")
	var place: Dictionary = places.get(str(facts.get("place", "")), {})
	var sky := Color(str(place.get("sky", "211b33")))
	draw_rect(Rect2(Vector2.ZERO, size), sky)
	draw_circle(Vector2(size.x * 0.82, size.y * 0.2), size.y * 0.07, sky.lightened(0.35))
	draw_rect(Rect2(0, size.y * 0.56, size.x, size.y * 0.44), Color(str(place.get("ground", "17141f"))))
	# Everyone in the story stands in their place; whoever speaks is lit.
	var people: Dictionary = Variations.rule("story.people")
	var speaker := str(facts.get("who", ""))
	for person in people:
		if person != speaker:
			continue
		var x := size.x * (0.24 if str(people[person].get("side", "left")) == "left" else 0.76)
		var colour := Color(str(people[person].get("colour", "f0ecfa")))
		draw_circle(Vector2(x, size.y * 0.3), size.y * 0.075, colour)
		draw_colored_polygon(PackedVector2Array([Vector2(x - size.y * 0.13, size.y * 0.66), Vector2(x - size.y * 0.07, size.y * 0.39), Vector2(x + size.y * 0.07, size.y * 0.39), Vector2(x + size.y * 0.13, size.y * 0.66)]), colour)
	var box := Rect2(size.x * 0.06, size.y * 0.66, size.x * 0.88, size.y * 0.29)
	draw_rect(box, Color(_tint.box, 0.9))
	var top := box.position.y + 44.0
	if speaker != "":
		draw_string(font, Vector2(box.position.x + 28, top), speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(str(people.get(speaker, {}).get("colour", "f0ecfa"))))
		top += 36.0
	var words := str(facts.get("says", "")).substr(0, int(_shown))
	draw_multiline_string(font, Vector2(box.position.x + 28, top), words, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 56, 24, 5, ink if speaker != "" else _tint.teller)
	if not _written():
		return
	var choices: Array = facts.get("choices", [])
	for i in choices.size():
		var rect := _choice_rect(i, choices.size())
		draw_rect(rect, _tint.choice)
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.64), str(choices[i][0]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, _tint.box)
	if facts.has("ending"):
		var total := 0
		for scene in (Variations.rule("story.scenes") as Dictionary).values():
			total += 1 if scene.has("ending") else 0
		draw_string(font, Vector2(0, size.y * 0.3), str(facts.ending), HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, ink)
		draw_string(font, Vector2(0, size.y * 0.38), "Ending %d of %d found. Tap to cross again" % [_endings.size(), total], HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, ink)
	elif choices.is_empty():
		draw_string(font, Vector2(box.end.x - 60, box.end.y - 18), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, _tint.choice)
