extends Control
## The pages between matches: a title, some words and buttons. `rink.gd` says
## what is on a page; this lays it out for any shape of screen, draws it and
## answers touches and keys.
##
## A button only counts when the press began on this page, so the finger or
## the key that ended a match can't choose anything.

var tint := {}
var unit := 1.8
var face: Callable              # draws a rival's head: canvas, rival, middle, size
var pressed: Callable           # told when a button is used, for its sound

var _page := {}
var _boxes: Array = []          # where each button is
var _words: Array = []          # {text, at, size, colour, width}
var _art := Rect2()
var _down := -1
var _finger := -1
var _focus := 0
var _keys := false              # show which button the keys are on
var _since := 0.0


func open(page: Dictionary) -> void:
	_page = page
	_down = -1
	_finger = -1
	_since = 0.0
	_focus = 0
	for i in page.buttons.size():
		if page.buttons[i].get("main", false):
			_focus = i
	visible = true
	lay_out()


func close() -> void:
	_page = {}
	visible = false


func is_open() -> bool:
	return not _page.is_empty()


func _process(delta: float) -> void:
	_since += delta


func use(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_keys = false
		if event.pressed:
			if _finger == -1:
				_finger = event.index
				_down = _at(event.position)
		elif event.index == _finger:
			var chosen := _down if _down == _at(event.position) else -1
			_finger = -1
			_down = -1
			if chosen >= 0:
				_choose(chosen)
		queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		match key:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if _keys or _page.buttons[_focus].get("main", false):
					_choose(_focus)
			KEY_ESCAPE, KEY_BACKSPACE:
				if _page.has("back"):
					_page.back.call()
			KEY_LEFT, KEY_A: _move(Vector2.LEFT)
			KEY_RIGHT, KEY_D: _move(Vector2.RIGHT)
			KEY_UP, KEY_W: _move(Vector2.UP)
			KEY_DOWN, KEY_S: _move(Vector2.DOWN)


func _at(point: Vector2) -> int:
	for i in _boxes.size():
		if _boxes[i].grow(3.0 * unit).has_point(point):
			return i
	return -1


func _choose(i: int) -> void:
	# A page that takes over from play waits a moment before it listens.
	if _since < float(_page.get("wait", 0.15)) or _page.buttons[i].get("dim", false):
		return
	if pressed.is_valid():
		pressed.call()
	_page.buttons[i].do.call()


func _move(way: Vector2) -> void:
	if not _keys:
		_keys = true
		queue_redraw()
		return
	var here: Vector2 = _boxes[_focus].get_center()
	var best := INF
	var next := _focus
	for i in _boxes.size():
		var gap: Vector2 = _boxes[i].get_center() - here
		if i == _focus or gap.dot(way) < 4.0:
			continue
		var far := gap.dot(way) + absf(gap.dot(way.orthogonal())) * 2.5
		if far < best:
			best = far
			next = i
	_focus = next
	queue_redraw()


## Lays the page out, a little smaller each time until it all fits.
func lay_out() -> void:
	if _page.is_empty():
		return
	for shrink in [1.0, 0.92, 0.85, 0.78, 0.7, 0.62, 0.55]:
		if _lay(unit * shrink) <= size.y - 12.0 * unit:
			break
	queue_redraw()


func _lay(u: float) -> float:
	var font := ThemeDB.fallback_font
	var tall := size.y > size.x
	var wide := minf(size.x - 24.0 * u, (380.0 if tall else 680.0) * u)
	var left := (size.x - wide) / 2.0
	_boxes = []
	_words = []
	_art = Rect2()
	var y := 0.0
	# Puts words at a height, and answers how much room they took.
	var words := func(text: String, at_size: float, from: float) -> float:
		var s := int(at_size * u)
		_words.append({"text": text, "at": Vector2(left, from + font.get_ascent(s)), "size": s, "colour": tint.ink, "width": wide})
		return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, s).y
	y += words.call(str(_page.title), 25.0, y) + 4.0 * u
	if _page.has("art"):
		_art = Rect2(left, y, wide, float(_page.get("art_high", 84.0)) * u)
		y += _art.size.y + 6.0 * u
	for line in _page.get("lines", []):
		y += words.call(str(line), 14.0, y) + 5.0 * u
	y += 6.0 * u
	var across: int = _page.get("tall", 1) if tall else _page.get("wide", 2)
	var gap := 8.0 * u
	var column := 0
	var high := 0.0
	for button in _page.buttons:
		var whole: bool = button.get("whole", false)
		if (whole and column > 0) or column >= across:
			y += high + gap
			column = 0
			high = 0.0
		var w := wide if whole else (wide - gap * (across - 1)) / across
		var h := _button_height(button, w, u)
		_boxes.append(Rect2(left + column * (w + gap), y, w, h))
		high = maxf(high, h)
		column = across if whole else column + 1
	y += high
	# Buttons side by side are as high as the highest of them.
	for box in _boxes.size():
		for other in _boxes:
			if absf(other.position.y - _boxes[box].position.y) < 1.0:
				_boxes[box].size.y = maxf(_boxes[box].size.y, other.size.y)
	var down := maxf(6.0 * u, (size.y - y) / 2.0)
	for word in _words:
		word.at.y += down
	for i in _boxes.size():
		_boxes[i].position.y += down
	_art.position.y += down
	_scale = u
	return y


var _scale := 1.8


func _button_height(button: Dictionary, w: float, u: float) -> float:
	var font := ThemeDB.fallback_font
	var h := 26.0 * u + font.get_multiline_string_size(str(button.text), HORIZONTAL_ALIGNMENT_CENTER, _room(button, w, u), int(16.0 * u)).y - font.get_height(int(16.0 * u)) + 18.0 * u
	if button.has("note"):
		h += font.get_multiline_string_size(str(button.note), HORIZONTAL_ALIGNMENT_CENTER, _room(button, w, u), int(12.5 * u)).y
	if button.has("of"):
		h += 18.0 * u
	return maxf(h, 60.0 * u if button.has("rival") else 0.0)


func _room(button: Dictionary, w: float, u: float) -> float:
	return w - (76.0 if button.has("rival") else 16.0) * u


func _draw() -> void:
	if _page.is_empty():
		return
	var font := ThemeDB.fallback_font
	var u := _scale
	draw_rect(Rect2(Vector2.ZERO, size), Color(tint.ice.darkened(0.45), 0.9))
	for word in _words:
		draw_multiline_string(font, word.at, word.text, HORIZONTAL_ALIGNMENT_CENTER, word.width, word.size, -1, word.colour)
	if _page.has("art"):
		_page.art.call(self, _art)
	for i in _boxes.size():
		var button: Dictionary = _page.buttons[i]
		var box: Rect2 = _boxes[i]
		var dim: bool = button.get("dim", false)
		var fill: Color = tint.line.darkened(0.15) if button.get("main", false) else tint.ice.lightened(0.09)
		if dim:
			fill = tint.ice.darkened(0.1)
		if i == _down:
			fill = fill.lightened(0.15)
		_plate(box, 10.0 * u, fill, tint.ink if _keys and i == _focus else (tint.line if not dim else tint.ice.lightened(0.1)), (3.0 if _keys and i == _focus else 1.5) * u)
		var ink: Color = tint.ink if not dim else tint.ink.lerp(tint.ice, 0.45)
		var x := box.position.x + 8.0 * u
		var w := _room(button, box.size.x, u)
		if button.has("rival"):
			face.call(self, button.rival, Vector2(box.position.x + 36.0 * u, box.get_center().y), 23.0 * u, dim)
			x = box.position.x + 68.0 * u
		var s := int(16.0 * u)
		var note_size := int(12.5 * u)
		var text_box := font.get_multiline_string_size(str(button.text), HORIZONTAL_ALIGNMENT_CENTER, w, s)
		var note_high := 0.0
		if button.has("note"):
			note_high = font.get_multiline_string_size(str(button.note), HORIZONTAL_ALIGNMENT_CENTER, w, note_size).y
		var stars := 18.0 * u if button.has("of") else 0.0
		var y := box.position.y + (box.size.y - text_box.y - note_high - stars) / 2.0
		draw_multiline_string(font, Vector2(x, y + font.get_ascent(s)), str(button.text), HORIZONTAL_ALIGNMENT_CENTER, w, s, -1, ink)
		y += text_box.y
		if button.has("note"):
			draw_multiline_string(font, Vector2(x, y + font.get_ascent(note_size)), str(button.note), HORIZONTAL_ALIGNMENT_CENTER, w, note_size, -1, ink.lerp(tint.ice, 0.2))
			y += note_high
		if button.has("of"):
			var many := int(button.of)
			for n in many:
				star(self, Vector2(x + w / 2.0 + (n - (many - 1) / 2.0) * 17.0 * u, y + 9.0 * u), 7.0 * u, ink if n < int(button.stars) else Color(ink, 0.6), n < int(button.stars))


func _plate(box: Rect2, r: float, fill: Color, edge: Color, line: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(int(maxf(1.0, line)))
	style.set_corner_radius_all(int(r))
	draw_style_box(style, box)


## A star: filled when it's yours, an outline when it isn't yet.
static func star(on: CanvasItem, at: Vector2, r: float, colour: Color, filled: bool) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.UP.rotated(i * TAU / 10.0) * (r if i % 2 == 0 else r * 0.45))
	if filled:
		on.draw_colored_polygon(points, colour)
	else:
		points.append(points[0])
		on.draw_polyline(points, colour, maxf(1.0, r * 0.18))
