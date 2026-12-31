extends Control
## The title screen: the name, a way back to where you were, and who to
## start a new day as. A tap or the stick only chooses; "Start day" starts.

signal chosen(id: String)
signal carry_on

const Students := preload("res://layers/kinesis-kit/students.gd")
const Ui := preload("res://layers/kinesis-kit/ui.gd")

var controls: CanvasLayer
## How things stand with the save: {"state", "label", "held"}. `state` is
## "", "saving", "saved", "failed", "session" or "held". `finished` is true
## once the story has been played to its end. The kit sets it.
var place: Dictionary = {}:
	set(value):
		# A saved place turning up is what most people came back for.
		if str(value.get("label", "")) != "" and str(place.get("label", "")) == "":
			_on = "continue"
		place = value
var _at := 0
## Which button Space would press: "continue" or "start".
var _on := "start"
var _asking := false
## What is being asked: whether to look round a finished story, or to start.
var _revisit := false
## Continue was pressed while the place was still being saved.
var _waiting := false
var _answer := 0
var _answers: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(func() -> void:
		_asking = false
		_waiting = false
		_on = "continue" if str(place.get("label", "")) != "" else "start")


func _can_carry_on() -> bool:
	return str(place.get("label", "")) != "" and str(place.get("state", "")) != "saving"


## The students sit in a row of name tiles. The one chosen is laid out in
## full underneath, so eight fit a phone as well as two do.
func _card(index: int) -> Rect2:
	var count := Students.playable().size()
	var gap := 10.0
	var wide := minf(220.0 * Ui.grow(self, controls), (size.x - 80.0 - gap * (count - 1)) / count)
	var total := count * wide + (count - 1) * gap
	return Rect2((size.x - total) / 2.0 + index * (wide + gap), 176.0, wide, 74.0)


func _sheet() -> Rect2:
	var wide := minf(1100.0, size.x - 80.0)
	return Rect2((size.x - wide) / 2.0, 262.0, wide, maxf(200.0, size.y - 262.0 - 146.0))


## The buttons along the bottom.
func _button(which: String) -> Rect2:
	var sheet := _sheet()
	var tall := 62.0
	var top := sheet.end.y + 12.0
	if str(place.get("label", "")) == "":
		return Rect2(sheet.position.x, top, sheet.size.x, tall) if which == "start" else Rect2()
	var half := (sheet.size.x - 16.0) / 2.0
	return Rect2(sheet.position.x + (0.0 if which == "continue" else half + 16.0), top, half, tall)


func _process(_delta: float) -> void:
	if not visible:
		return
	var step: Vector2i = controls.take_nav()
	if controls.take("next"):
		step.x += 1
	if controls.take("prev"):
		step.x -= 1
	var tap: Variant = controls.take_tap()
	var press: bool = controls.take("jump") or controls.take("use")
	queue_redraw()
	if _waiting and _can_carry_on():
		_waiting = false
		if bool(place.get("finished", false)):
			# A press too many at the end of the story mustn't start it again.
			_asking = true
			_revisit = true
			_answer = 0
			return
		carry_on.emit()
		return
	if _asking:
		if step.x != 0:
			_answer = 1 - _answer
		if tap != null:
			for i in _answers.size():
				if (_answers[i] as Rect2).has_point(tap):
					_answer = i
					press = true
		if press:
			_asking = false
			if _answer == 1 and _revisit:
				carry_on.emit()
			elif _answer == 1:
				chosen.emit(Students.playable()[_at].id)
		elif controls.take("back"):
			_asking = false
		return
	var count := Students.playable().size()
	_at = clampi(_at, 0, count - 1)
	if step.x != 0:
		_at = posmod(_at + step.x, count)
		_on = "start"
	if step.y != 0:
		_on = "start" if _on == "continue" or str(place.get("label", "")) == "" else "continue"
		_waiting = false
	if tap != null:
		for i in count:
			if _card(i).grow(5.0).has_point(tap):
				_at = i
				_on = "start"
		for which in ["continue", "start"]:
			if _button(which).has_area() and _button(which).has_point(tap):
				_on = which
				press = true
	if press:
		if _on == "continue":
			_waiting = true
		elif _on == "start":
			_start()


## Starting over would write over the place that is kept, so it asks first.
func _start() -> void:
	if str(place.get("label", "")) != "" and str(place.get("state", "")) != "session":
		_asking = true
		_revisit = false
		_answer = 0
	else:
		chosen.emit(Students.playable()[_at].id)


## The line under the buttons: what is saved, and only what is known to be.
func _standing() -> String:
	var label := str(place.get("label", ""))
	match str(place.get("state", "")):
		"saving":
			return "Saving..."
		"failed":
			return "Couldn't save the last part. Your saved place is still %s." % label if label != "" else "Couldn't save. Nothing is kept yet."
		"session":
			return "Nothing is saved on this device. You can continue until you close the game."
	if bool(place.get("held", false)):
		return "This save is from a newer version, or can't be read. It has been left as it was, and nothing you do now will be saved."
	if bool(place.get("finished", false)):
		return "%s. It is saved, and you can look round or start a new day." % label
	return "Your place is saved." if label != "" else ""


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var big := Ui.grow(self, controls)
	var words: Dictionary = Variations.rule("kinesis.title", {})
	draw_rect(Rect2(Vector2.ZERO, size), Color(Jewel.INK, 0.72))
	draw_string(font, Vector2(0, 86), str(words.get("title", "K I N E S I S")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 58, Jewel.PEARL)
	draw_line(Vector2(size.x / 2.0 - 250, 104), Vector2(size.x / 2.0, 104), Jewel.AQUA, 3.0)
	draw_line(Vector2(size.x / 2.0, 104), Vector2(size.x / 2.0 + 250, 104), Jewel.CITRINE, 3.0)
	var line := str(words.get("line", "A practice hall. Warm things. Chill things."))
	if bool(place.get("finished", false)):
		line = str(place.get("label", ""))
	draw_string(font, Vector2(0, 148), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.fit(line, size.x - 60.0, int(20 * big)), Color(Jewel.PEARL, 0.75))
	var all := Students.playable()
	for i in all.size():
		var tile := _card(i)
		var who: Dictionary = all[i]
		draw_rect(tile, Color("1f1c2c", 0.96) if i == _at else Color("191724", 0.9))
		draw_rect(Rect2(tile.position, Vector2(6, tile.size.y)), Color(str(who.get("coat", "7b4fe0"))).lightened(0.25))
		draw_rect(tile, Jewel.CITRINE if i == _at else Color(Jewel.PEARL, 0.25), false, 3.0 if i == _at else 1.5)
		var called := str(who.get("short", who.name))
		draw_string(font, tile.position + Vector2(16, 34), ("> " + called) if i == _at else called, HORIZONTAL_ALIGNMENT_LEFT, tile.size.x - 22, int(22 * minf(big, 1.2)), Jewel.PEARL)
		draw_string(font, tile.position + Vector2(16, 60), str(who.role), HORIZONTAL_ALIGNMENT_LEFT, tile.size.x - 22, int(15 * big), Jewel.AQUA)
	var student: Dictionary = all[_at]
	var card := _sheet()
	draw_rect(card, Color("1f1c2c", 0.96))
	draw_rect(card, Color(Jewel.PEARL, 0.3), false, 1.5)
	var half := card.size.x / 2.0
	var at := card.position + Vector2(26, 16)
	var wide := half - 46.0
	var name_line := "Start as %s" % str(student.get("short", student.name))
	at.y += Ui.write(self, name_line, at, wide, int(28 * minf(big, 1.2)), Jewel.PEARL)
	at.y += Ui.write(self, "%s, %d, from %s" % [student.name, student.age, student.from], at, wide, int(16 * big), Color(Jewel.PEARL, 0.7)) + 6.0
	at.y += Ui.write(self, str(student.line), at, wide, int(18 * minf(big, 1.25)), Color(Jewel.PEARL, 0.92)) + 6.0
	at.y += Ui.write(self, str(Students.STYLE_WORDS[student.style]), at, wide, int(15 * minf(big, 1.25)), Color(Jewel.PEARL, 0.7)) + 6.0
	if str(words.get("everyone", "")) != "" and at.y + 24.0 * big < card.end.y:
		Ui.write(self, str(words.everyone), at, wide, int(16 * minf(big, 1.25)), Jewel.AQUA)
	var names := ["focus", "output", "stamina", "mass", "read", "rapport"]
	var each := (card.size.y - 30.0) / names.size()
	for k in names.size():
		var row := card.position + Vector2(half + 20, 15 + each * (k + 0.5) + 6.0)
		var score := int(student.scores[names[k]])
		var left := 104.0 * minf(big, 1.25)
		var long := minf(260.0, half - left - 80.0)
		var letters := int(17 * minf(big, 1.25))
		draw_string(font, row, names[k].capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(Jewel.PEARL, 0.75))
		draw_rect(Rect2(row + Vector2(left, -12), Vector2(long, 11)), Color(Jewel.INK, 0.9))
		draw_rect(Rect2(row + Vector2(left, -12), Vector2(long * score / 15.0, 11)), Jewel.AMETHYST.lerp(Jewel.AQUA, (score - 8) / 7.0))
		draw_string(font, row + Vector2(left + 10 + long, 0), str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Jewel.PEARL)
	if _button("continue").has_area():
		Ui.button(self, _button("continue"), ("Look round again" if bool(place.get("finished", false)) else "Continue: %s" % place.label), _on == "continue" and not _asking, int(21 * minf(big, 1.2)), not _can_carry_on())
	Ui.button(self, _button("start"), "Start day", _on == "start" and not _asking, int(21 * minf(big, 1.2)))
	var help := "Tap a name to choose. Tap Start day to begin."
	if controls.device == "pad":
		help = "Stick or d-pad to choose. A to press."
	elif controls.device == "keys":
		help = "A D or arrows to choose. Space to press."
		if _button("continue").has_area():
			help = "A D: who to be. W S: continue or start. Space to press."
	var foot := _standing() if _standing() != "" else str(words.get("foot", ""))
	var letters := int(16 * minf(big, 1.25))
	draw_string(font, Vector2(20, size.y - 42), help, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40, letters, Color(Jewel.PEARL, 0.65))
	draw_string(font, Vector2(20, size.y - 16), foot, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40, Ui.fit(foot, size.x - 40.0, letters), Color(Jewel.PEARL, 0.75))
	if _asking:
		var short := str(student.get("short", student.name))
		var nothing := bool(place.get("held", false))
		if _revisit:
			_answers = Ui.ask(self, "%s. Look round the places you have been? What you finished stays finished." % place.label, ["Stay here", "Look round"], _answer, big)
			return
		_answers = Ui.ask(self, "Start a new day as %s? %s" % [short, "" if nothing else ("It replaces the day you finished." if bool(place.get("finished", false)) else "It replaces your saved place: %s." % place.label)], ["Keep my place", "Start a new day"], _answer, big)
