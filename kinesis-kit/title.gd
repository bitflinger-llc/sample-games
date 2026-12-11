extends Control
## The title screen: the name, and who to play.

signal chosen(id: String)

const Students := preload("res://layers/kinesis-kit/students.gd")

var controls: CanvasLayer
var _at := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The students sit in a row of name tiles. The one chosen is laid out in
## full underneath, so eight fit a phone as well as two do.
func _card(index: int) -> Rect2:
	var count := Students.playable().size()
	var gap := 10.0
	var wide := minf(220.0, (size.x - 80.0 - gap * (count - 1)) / count)
	var total := count * wide + (count - 1) * gap
	return Rect2((size.x - total) / 2.0 + index * (wide + gap), 196.0, wide, 70.0)


func _sheet() -> Rect2:
	var wide := minf(980.0, size.x - 80.0)
	return Rect2((size.x - wide) / 2.0, 284.0, wide, maxf(200.0, size.y - 284.0 - 64.0))


func _process(_delta: float) -> void:
	if not visible:
		return
	var count := Students.playable().size()
	_at = clampi(_at, 0, count - 1)
	var step: Vector2i = controls.take_nav()
	if controls.take("next"):
		step.x += 1
	if controls.take("prev"):
		step.x -= 1
	if step.x != 0:
		_at = posmod(_at + step.x, count)
	var tap: Variant = controls.take_tap()
	if tap != null:
		if _sheet().has_point(tap):
			chosen.emit(Students.playable()[_at].id)
			return
		for i in count:
			if _card(i).grow(5.0).has_point(tap):
				if _at == i:
					chosen.emit(Students.playable()[_at].id)
					return
				_at = i
	if controls.take("jump") or controls.take("use"):
		chosen.emit(Students.playable()[_at].id)
		return
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var words: Dictionary = Variations.rule("kinesis.title", {})
	draw_rect(Rect2(Vector2.ZERO, size), Color(Jewel.INK, 0.72))
	draw_string(font, Vector2(0, 104), str(words.get("title", "K I N E S I S")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 60, Jewel.PEARL)
	draw_line(Vector2(size.x / 2.0 - 250, 124), Vector2(size.x / 2.0, 124), Jewel.AQUA, 3.0)
	draw_line(Vector2(size.x / 2.0, 124), Vector2(size.x / 2.0 + 250, 124), Jewel.CITRINE, 3.0)
	draw_string(font, Vector2(0, 162), str(words.get("line", "A practice hall. Warm things. Chill things.")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(Jewel.PEARL, 0.7))
	var all := Students.playable()
	for i in all.size():
		var tile := _card(i)
		var who: Dictionary = all[i]
		draw_rect(tile, Color("1f1c2c", 0.96) if i == _at else Color("191724", 0.9))
		draw_rect(Rect2(tile.position, Vector2(6, tile.size.y)), Color(str(who.get("coat", "7b4fe0"))).lightened(0.25))
		draw_rect(tile, Jewel.CITRINE if i == _at else Color(Jewel.PEARL, 0.25), false, 3.0 if i == _at else 1.5)
		draw_string(font, tile.position + Vector2(16, 30), str(who.get("short", who.name)), HORIZONTAL_ALIGNMENT_LEFT, tile.size.x - 22, 22, Jewel.PEARL)
		draw_string(font, tile.position + Vector2(16, 54), str(who.role), HORIZONTAL_ALIGNMENT_LEFT, tile.size.x - 22, 15, Jewel.AQUA)
	var student: Dictionary = all[_at]
	var card := _sheet()
	draw_rect(card, Color("1f1c2c", 0.96))
	draw_rect(card, Color(Jewel.PEARL, 0.3), false, 1.5)
	var half := card.size.x / 2.0
	var at := card.position + Vector2(28, 46)
	draw_string(font, at, str(student.name), HORIZONTAL_ALIGNMENT_LEFT, half - 40, 28, Jewel.PEARL)
	draw_string(font, at + Vector2(0, 28), "%d, from %s" % [student.age, student.from], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Jewel.PEARL, 0.65))
	draw_string(font, at + Vector2(0, 66), str(student.role), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Jewel.AQUA)
	draw_multiline_string(font, at + Vector2(0, 94), str(student.line), HORIZONTAL_ALIGNMENT_LEFT, half - 56, 18, 3, Color(Jewel.PEARL, 0.9))
	draw_multiline_string(font, at + Vector2(0, 166), str(Students.STYLE_WORDS[student.style]), HORIZONTAL_ALIGNMENT_LEFT, half - 56, 16, 2, Color(Jewel.PEARL, 0.65))
	var names := ["focus", "output", "stamina", "mass", "read", "rapport"]
	for k in names.size():
		var row := card.position + Vector2(half + 20, 52 + k * 30)
		if row.y > card.end.y - 12.0:
			break
		var score := int(student.scores[names[k]])
		var long := minf(220.0, half - 190.0)
		draw_string(font, row, names[k].capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Jewel.PEARL, 0.7))
		draw_rect(Rect2(row + Vector2(100, -12), Vector2(long, 11)), Color(Jewel.INK, 0.9))
		draw_rect(Rect2(row + Vector2(100, -12), Vector2(long * score / 15.0, 11)), Jewel.AMETHYST.lerp(Jewel.AQUA, (score - 8) / 7.0))
		draw_string(font, row + Vector2(110 + long, 0), str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Jewel.PEARL)
	var help := "Tap a name, then tap the card to begin."
	if controls.device == "pad":
		help = "Stick or d-pad to choose. A to begin."
	elif controls.device == "keys":
		help = "A D or arrows to choose. Space to begin."
	draw_string(font, Vector2(0, size.y - 36), help, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(Jewel.PEARL, 0.6))
	draw_string(font, Vector2(0, size.y - 12), str(words.get("foot", "")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(Jewel.PEARL, 0.4))
