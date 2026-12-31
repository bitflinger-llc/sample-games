extends Control
## A conversation: one line at a time along the bottom of the screen. Jump,
## Use or a tap finishes the line that is still appearing, then moves on.
## A line can end in a question, with two or three answers to pick from.

## `picked` is the answer chosen to the last question, from 0, or -1.
signal finished(picked: int)

const Ui := preload("res://layers/kinesis-kit/ui.gd")
const SPEED := 52.0

var controls: CanvasLayer
## True while it waits for an answer.
var choosing := false
var _lines: Array = []
var _at := 0
var _shown := 0.0
var _answer := 0
var _picked := -1
var _answers: Array = []
## Every answer given in this conversation, in order.
var picks: Array[int] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Each line is {"who": "Abe Falk", "text": "..."}; no "who" is narration.
## A line with "choices", a list of texts, waits for one to be picked, and
## "then", a list of lists of lines, is what follows each.
## A speaker named in the rule `kinesis.faces` is shown beside the line.
func start(lines: Array) -> void:
	_lines = lines.duplicate()
	_at = 0
	_shown = 0.0
	_picked = -1
	picks = []
	choosing = false
	visible = not lines.is_empty()
	if not visible:
		finished.emit(-1)
	queue_redraw()


func _choices() -> Array:
	var asked: Variant = _lines[_at].get("choices", [])
	return asked if asked is Array else []


func _process(delta: float) -> void:
	if not visible:
		return
	_shown += SPEED * delta
	var text: String = _lines[_at].get("text", "")
	var tap: Variant = controls.take_tap()
	var press: bool = controls.take("jump") or controls.take("use")
	var step: Vector2i = controls.take_nav()
	queue_redraw()
	if _shown < text.length():
		if press or tap != null:
			_shown = text.length()
		return
	var choices := _choices()
	if choices.is_empty():
		if press or tap != null:
			_next()
		return
	if not choosing:
		# Whatever was pressed to hurry the line along doesn't also answer.
		choosing = true
		_answer = 0
		return
	_answer = posmod(_answer + step.y + step.x, choices.size())
	if tap != null:
		for i in mini(_answers.size(), choices.size()):
			if (_answers[i] as Rect2).has_point(tap):
				answer(i)
				return
	elif press:
		answer(_answer)


## Answers the question on screen.
func answer(which: int) -> void:
	var then: Variant = _lines[_at].get("then", [])
	_picked = clampi(which, 0, _choices().size() - 1)
	picks.append(_picked)
	choosing = false
	if then is Array and _picked < then.size() and then[_picked] is Array:
		var after: Array = then[_picked]
		_lines = _lines.slice(0, _at + 1) + after + _lines.slice(_at + 1)
	_next()


func _next() -> void:
	_at += 1
	_shown = 0.0
	if _at >= _lines.size():
		visible = false
		finished.emit(_picked)


func _draw() -> void:
	if _at >= _lines.size():
		return
	var line: Dictionary = _lines[_at]
	var who: String = line.get("who", "")
	var text: String = line.get("text", "")
	var font := ThemeDB.fallback_font
	var big := Ui.grow(self, controls)
	var letters := int(24 * minf(big, 1.25))
	var width := minf(size.x - 80.0, 980.0 * minf(big, 1.2))
	var choices := _choices()
	var each := 52.0 * minf(big, 1.2)
	# As tall as the whole line needs, so it doesn't grow as it appears.
	var tall := maxf(Ui.tall(text, width - 52.0, letters), letters * 2.4) + 64.0
	var asked := choices.size() * (each + 8.0) if not choices.is_empty() else 0.0
	var box := Rect2((size.x - width) / 2.0, size.y - tall - asked - 32.0, width, tall + asked)
	draw_rect(box, Color(Jewel.INK, 0.94))
	draw_rect(box, Color(Jewel.PEARL, 0.5), false, 2.0)
	var colour := Jewel.PEARL
	var faces: Variant = Variations.rule("kinesis.faces", {})
	if faces is Dictionary and faces.get(who) is Texture2D:
		var wide := minf(236.0, box.position.y - 40.0)
		var face := Rect2(Vector2(box.position.x, box.position.y - wide - 24.0), Vector2(wide, wide))
		draw_rect(face.grow(5), Color(Jewel.INK, 0.93))
		draw_texture_rect(faces[who], face, false)
		draw_rect(face.grow(5), line.get("tint", Jewel.AMETHYST), false, 3.0)
	if who != "":
		var name_letters := int(22 * minf(big, 1.2))
		var plate := Rect2(box.position + Vector2(18, -20), Vector2(font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, name_letters).x + 28, name_letters + 14))
		draw_rect(plate, line.get("tint", Jewel.AMETHYST))
		draw_string(font, plate.position + Vector2(14, name_letters + 3), who, HORIZONTAL_ALIGNMENT_LEFT, -1, name_letters, Jewel.PEARL)
	else:
		colour = Color(Jewel.PEARL, 0.82)
	# Broken into lines whole, and then shown a letter at a time, so a word
	# never jumps to the next line as it is being written.
	var para := TextParagraph.new()
	para.width = width - 52.0
	para.add_string(text, font, letters)
	var left := int(_shown)
	var y := box.position.y + 24.0
	for i in para.get_line_count():
		var part := para.get_line_range(i)
		var piece := text.substr(part.x, part.y - part.x)
		draw_string(font, Vector2(box.position.x + 26.0, y + font.get_ascent(letters)), piece.left(maxi(0, left)), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, colour)
		left -= piece.length()
		y += font.get_height(letters)
	if _shown < text.length():
		return
	_answers = []
	if choices.is_empty():
		var hint: String = "Tap" if controls.device == "touch" else controls.button_name("jump")
		draw_string(font, box.end + Vector2(-130, -12), hint + "  >", HORIZONTAL_ALIGNMENT_RIGHT, 112, int(18 * minf(big, 1.25)), Color(Jewel.PEARL, 0.7))
	for i in choices.size():
		var rect := Rect2(box.position + Vector2(26, tall - 14.0 + i * (each + 8.0)), Vector2(width - 52.0, each))
		_answers.append(rect)
		Ui.button(self, rect, str(choices[i]), i == _answer, int(21 * minf(big, 1.2)))
