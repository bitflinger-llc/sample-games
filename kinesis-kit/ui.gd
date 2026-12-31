extends RefCounted
## What every screen in the kit draws with: text that grows on a small
## screen, wraps, and is measured before anything is laid out round it.


## How much larger than on a desk everything is written. A phone held in the
## hand, or a window as small as one, needs more.
static func grow(on: Control, controls: CanvasLayer) -> float:
	var small := on.get_window() != null and on.get_window().size.y < 560
	return 1.4 if small or (controls != null and controls.device == "touch") else 1.0


static func font() -> Font:
	return ThemeDB.fallback_font


## How tall `text` stands when wrapped to `width`.
static func tall(text: String, width: float, size: int, most := -1) -> float:
	if text == "":
		return 0.0
	return font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, maxf(width, 40.0), size, most).y


## Draws `text` wrapped, with `at` its top left, and returns its height.
static func write(on: CanvasItem, text: String, at: Vector2, width: float, size: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT, most := -1) -> float:
	if text == "":
		return 0.0
	on.draw_multiline_string(font(), at + Vector2(0, font().get_ascent(size)), text, align, maxf(width, 40.0), size, most, colour)
	return tall(text, width, size, most)


## The largest size, no larger than `size`, at which `text` fits `width` on
## one line.
static func fit(text: String, width: float, size: int, least := 12) -> int:
	while size > least and font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


## A button: filled when it is the one that would be pressed, with a mark
## beside its words as well, so it doesn't rest on colour.
static func button(on: CanvasItem, box: Rect2, text: String, focused: bool, size: int, dim := false) -> void:
	on.draw_rect(box, Jewel.AMETHYST if focused else Color("2a2638"))
	on.draw_rect(box, Color(Jewel.PEARL, 1.0 if focused else 0.4), false, 3.0 if focused else 1.5)
	var words := ("> " + text) if focused else text
	var at := fit(words, box.size.x - 20.0, size)
	on.draw_string(font(), Vector2(box.position.x, box.get_center().y + at * 0.36), words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, at, Color(Jewel.PEARL, 0.45 if dim else 1.0))


## A question over everything else, with its answers in a row underneath.
## Returns where each answer was drawn.
static func ask(on: Control, text: String, answers: Array, at: int, scale: float) -> Array:
	var size := int(20 * scale)
	var wide := minf(on.size.x - 80.0, 760.0 * minf(scale, 1.25))
	var words := tall(text, wide - 60.0, size)
	var high := 56.0 * scale
	var box := Rect2((on.size.x - wide) / 2.0, (on.size.y - words - high - 100.0) / 2.0, wide, words + high + 100.0)
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(Jewel.INK, 0.7))
	on.draw_rect(box, Color("1d1a29"))
	on.draw_rect(box, Color(Jewel.PEARL, 0.6), false, 2.0)
	write(on, text, box.position + Vector2(30, 28), wide - 60.0, size, Jewel.PEARL)
	var out := []
	var each := (wide - 60.0 - 16.0 * (answers.size() - 1)) / answers.size()
	for i in answers.size():
		var rect := Rect2(box.position + Vector2(30 + i * (each + 16.0), words + 60.0), Vector2(each, high))
		button(on, rect, str(answers[i]), i == at, size)
		out.append(rect)
	return out
