extends Control
## Words, buttons and little pictures laid out for any screen, and the rules
## for pressing them. A screen is a title and one or two columns of blocks; an
## upright phone stacks the columns.
##
## Nothing answers until every key and finger has been let go since the screen
## appeared and a moment has passed, so a held key, a key's repeat or the second
## half of a double tap can't press anything.

const WAIT := 0.45
const PANEL := Color(0.09, 0.075, 0.15, 0.9)
const FACE := Color("3b2f73")
const FACE_ON := Color("4a3c96")
const EDGE := Color("7d6bd6")
const CITRINE := Color("f6b93b")
const PEARL := Color("f0ecfa")
const SOFT := Color("c9c2e6")
const GOLD := Color("ffd98a")
const GOOD := Color("8ff0d8")
const BAD := Color("ffa3b5")

var px := 1.0                  # canvas pixels to a design pixel
var phone := true
var upright := true
var items: Array[Dictionary] = []
var panels: Array[Rect2] = []
var focus := -1
var spilled := false           # something didn't fit: the tests look at this
var clear_foot := 0.0          # kept free at the bottom, in design pixels
var shade := 0.45

var _screen := {}
var _age := 0.0
var _let_go := false
var _keys := {}
var _fingers := {}
var _pressed := -1
var _pressed_finger := -1
var _fit := 1.0
var _show_focus := false
var _boxes := {}


func measure() -> void:
	# A design pixel is a real one on a phone. A desktop window gets larger
	# text for its larger size.
	var window := Vector2(get_window().size)
	var scale := maxf(DisplayServer.screen_get_scale(), 1.0)
	if scale < 1.05 and DisplayServer.is_touchscreen_available():
		scale = maxf(DisplayServer.screen_get_dpi() / 160.0, 1.0)
	var short := minf(size.x, size.y)
	upright = size.y > size.x * 1.05
	var real := minf(window.x, window.y) / scale
	if upright and size.y > size.x * 1.35 or size.x > size.y * 1.95:
		real = clampf(real, 340.0, 430.0)
	else:
		real = clampf(real, 360.0, 600.0)
	px = short / real
	phone = real < 480.0


func design() -> Vector2:
	return size / px


# ------------------------------------------------------------------ screens

func show_screen(screen: Dictionary) -> void:
	_screen = screen
	_age = 0.0
	_let_go = false
	_pressed = -1
	focus = -1
	lay_out()
	for i in items.size():
		if items[i].kind == "button" and items[i].get("main", false) and not items[i].get("off", false):
			focus = i
	if focus < 0:
		_step_focus(Vector2(0, 1))


## The same screen with new words: focus and patience are kept.
func change(screen: Dictionary) -> void:
	var was: String = items[focus].id if focus >= 0 and focus < items.size() else ""
	_screen = screen
	lay_out()
	focus = -1
	for i in items.size():
		if items[i].kind == "button" and items[i].id == was:
			focus = i


func clear() -> void:
	_screen = {}
	items.clear()
	panels.clear()
	focus = -1
	queue_redraw()


func ready_to_press() -> bool:
	return _age >= WAIT and _let_go


func tick(delta: float) -> void:
	_age += delta
	if _keys.is_empty() and _fingers.is_empty():
		_let_go = true


func forget_hands() -> void:
	_keys.clear()
	_fingers.clear()
	_pressed = -1


func lay_out() -> void:
	if _screen.is_empty():
		queue_redraw()
		return
	for fit in [1.0, 0.92, 0.84, 0.76, 0.68]:
		_fit = fit
		spilled = not _try()
		if not spilled:
			break
	queue_redraw()


func _try() -> bool:
	items.clear()
	panels.clear()
	var area := design()
	var margin := 10.0
	var top := 12.0 + (24.0 if upright and phone and area.y > area.x * 1.95 else 0.0)
	var low := area.y - 10.0 - clear_foot
	var left: Array = _screen.get("left", [])
	var right: Array = _screen.get("right", [])
	var two := not upright and not right.is_empty()
	var wide := minf(area.x - margin * 2.0, 860.0 if two else 470.0)
	var x := (area.x - wide) * 0.5
	var inner := 14.0
	var y := 0.0
	var head := []
	if _screen.has("title"):
		head.append({"kind": "text", "text": _screen.title, "size": _screen.get("big", 26), "colour": PEARL if _screen.has("big") else GOLD, "align": 1})
	if _screen.has("under"):
		head.append({"kind": "text", "text": _screen.under, "size": 15, "colour": SOFT, "align": 1})
	if not head.is_empty():
		head.append({"kind": "gap", "h": 6.0})
	y = _column(head, x + inner, wide - inner * 2.0, 0.0)
	if two:
		var half := (wide - inner * 2.0 - 20.0) * 0.5
		var a := _column(left, x + inner, half, y)
		var b := _column(right, x + inner + half + 20.0, half, y)
		y = maxf(a, b)
	else:
		y = _column(left + right, x + inner, wide - inner * 2.0, y)
	var tall := y + inner * 2.0
	var room := low - top
	var start := top + maxf(0.0, (room - tall) * (0.5 if not _screen.get("low", false) else 1.0))
	for item in items:
		item.rect = Rect2((item.rect.position + Vector2(0, start + inner)) * px, item.rect.size * px)
	if not _screen.get("open", false):
		panels.append(Rect2(Vector2(x, start) * px, Vector2(wide, tall) * px))
	return tall <= room + 0.5


func _column(blocks: Array, x: float, wide: float, y: float) -> float:
	for block: Dictionary in blocks:
		match str(block.kind):
			"gap":
				y += block.h * _fit * _fit
			"text":
				var points := maxf(15.0, float(block.get("size", 16)) * lerpf(1.0, _fit, 0.8))
				var tall := text_height(str(block.text), wide, points)
				_put(block, Rect2(x, y, wide, tall), points)
				y += tall + 5.0 * _fit
			"button":
				var tall := maxf(44.0, float(block.get("h", 62.0 if block.has("sub") else 50.0)) * _fit)
				if block.has("sub"):
					tall = maxf(tall, 50.0)
				_put(block, Rect2(x, y, wide, tall), 18.0 if not block.has("size") else float(block.size))
				y += tall + 8.0 * _fit
			"row":
				var count: int = block.items.size()
				var gap := 8.0
				var each := (wide - gap * (count - 1)) / count
				var tall := maxf(44.0, float(block.get("h", 48.0)) * _fit)
				for i in count:
					if not block.items[i].is_empty():
						_put(block.items[i], Rect2(x + i * (each + gap), y, each, tall), float(block.items[i].get("size", 17)))
				y += tall + 8.0 * _fit
			"picture":
				var tall := float(block.h) * _fit
				_put(block, Rect2(x, y, wide, tall), 0.0)
				y += tall + 6.0 * _fit
	return y


func _put(block: Dictionary, rect: Rect2, points: float) -> void:
	var item := block.duplicate()
	item.rect = rect
	item.points = points
	if item.kind == "button" and not item.has("id"):
		item.id = str(item.text)
	items.append(item)


func text_height(text: String, wide: float, points: float) -> float:
	var font := ThemeDB.fallback_font
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide * px, int(points * px)).y / px


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if _screen.is_empty():
		return
	if shade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.1, shade))
	for panel in panels:
		plate(panel, PANEL, 16.0, Color(0.6, 0.5, 0.95, 0.5))
	for i in items.size():
		_draw_item(items[i], i == focus and _show_focus, i == _pressed)


func plate(rect: Rect2, colour: Color, corner := 10.0, edge := Color(0, 0, 0, 0), edge_wide := 1.5) -> void:
	plate_on(self, rect, colour, corner, edge, edge_wide)


func plate_on(c: CanvasItem, rect: Rect2, colour: Color, corner := 10.0, edge := Color(0, 0, 0, 0), edge_wide := 1.5) -> void:
	var key := hash([colour, corner, edge, edge_wide, px])
	if not _boxes.has(key):
		if _boxes.size() > 80:
			_boxes.clear()
		var made := StyleBoxFlat.new()
		made.bg_color = colour
		made.set_corner_radius_all(int(corner * px))
		if edge.a > 0.0:
			made.border_color = edge
			made.set_border_width_all(maxi(1, int(edge_wide * px)))
		_boxes[key] = made
	var box: StyleBoxFlat = _boxes[key]
	box.draw(c.get_canvas_item(), rect)


func _draw_item(item: Dictionary, focused: bool, pressed: bool) -> void:
	var font := ThemeDB.fallback_font
	var rect: Rect2 = item.rect
	var tall := int(float(item.points) * px)
	match str(item.kind):
		"text":
			var align := HORIZONTAL_ALIGNMENT_CENTER if int(item.get("align", 0)) == 1 else HORIZONTAL_ALIGNMENT_LEFT
			draw_multiline_string(font, rect.position + Vector2(0, font.get_ascent(tall)), str(item.text), align, rect.size.x, tall, -1, item.get("colour", PEARL))
		"picture":
			item.paint.call(self, rect)
		"button":
			_draw_button(item, rect, tall, focused, pressed)


func _draw_button(item: Dictionary, rect: Rect2, tall: int, focused: bool, pressed: bool) -> void:
	var font := ThemeDB.fallback_font
	var main: bool = item.get("main", false)
	var on: bool = item.get("on", false)
	var off: bool = item.get("off", false)
	var face := CITRINE if main else (FACE_ON if on else FACE)
	var ink := Color("1a1428") if main else PEARL
	var edge := Color(EDGE, 0.55)
	if main:
		edge = Color("ffe0a0")
	elif on:
		edge = Jewel.AQUA
	if off:
		face = Color("231d3c")
		ink = Color("aaa3cb")
		edge = Color(EDGE, 0.2)
	if pressed:
		face = face.darkened(0.25)
	plate(rect, face, 12.0, PEARL if focused else edge, 3.0 if focused else (2.0 if on else 1.0))
	var chip: bool = item.get("chip", false)
	var mark := 20.0 * px if on and not chip else 0.0
	var side := 8.0 * px if chip else 18.0 * px
	var stars := int(item.get("stars", -1))
	var right := 66.0 * px if stars >= 0 else 0.0
	var room := rect.size.x - side - mark - right
	var points := fitting(str(item.text), room, tall)
	var middle := rect.position.y + rect.size.y * 0.5
	var align := HORIZONTAL_ALIGNMENT_LEFT if stars >= 0 else HORIZONTAL_ALIGNMENT_CENTER
	var x := rect.position.x + side * 0.5 + mark + (6.0 * px if stars >= 0 else 0.0)
	if item.has("sub"):
		var small := fitting(str(item.sub), room, int(15.0 * px))
		draw_string(font, Vector2(x, middle - 2.0 * px), str(item.text), align, room, points, ink)
		draw_string(font, Vector2(x, middle + 17.0 * px), str(item.sub), align, room, small, Color(ink, 0.86) if not main else ink)
	else:
		draw_string(font, Vector2(x, middle + font.get_ascent(points) * 0.5 - font.get_descent(points) * 0.5), str(item.text), align, room, points, ink)
	for i in 3 if stars >= 0 else 0:
		star(Vector2(rect.end.x - (60.0 - i * 20.0) * px, middle), 9.0 * px, i < stars, ink if main else Color("a99fd6"))
	if on:
		var at := Vector2(rect.position.x + 17.0 * px, middle)
		if chip:
			at = rect.position + Vector2(rect.size.x - 11.0 * px, 10.0 * px)
		draw_polyline(PackedVector2Array([at + Vector2(-5, 0) * px, at + Vector2(-1, 4) * px, at + Vector2(6, -5) * px]), Jewel.AQUA, 2.6 * px)


## A star, won or yet to win: an empty one is only its outline.
func star(at: Vector2, reach: float, full: bool, empty := Color("a99fd6")) -> void:
	var points := PackedVector2Array()
	for i in 11:
		points.append(at + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * reach * (1.0 if i % 2 == 0 else 0.46))
	if full:
		draw_colored_polygon(points.slice(0, 10), CITRINE)
	draw_polyline(points, Color("ffe0a0") if full else empty, 1.5 * px)


## The largest size up to `points` at which `text` fits `wide` on one line.
func fitting(text: String, wide: float, points: int) -> int:
	var font := ThemeDB.fallback_font
	while points > int(15.0 * px) and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
		points -= maxi(1, int(px * 0.5))
	return points


# ------------------------------------------------------------------- hands

## Keeps count of what is held. Every input goes through here, whatever is on
## the screen.
func note(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.pressed:
			_keys[event.keycode] = true
		else:
			_keys.erase(event.keycode)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = true
		else:
			_fingers.erase(event.index)


func button_at(at: Vector2) -> int:
	for i in items.size():
		if items[i].kind == "button" and not items[i].get("off", false) and (items[i].rect as Rect2).grow(3.0 * px).has_point(at):
			return i
	return -1


## Gives the screen an input. A button acts when a press that began on it ends
## on it.
func take(event: InputEvent) -> void:
	if _screen.is_empty():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_show_focus = false
			if ready_to_press() and _fingers.size() <= 1:
				_pressed = button_at(event.position)
				_pressed_finger = event.index
				queue_redraw()
		elif _pressed >= 0 and event.index == _pressed_finger:
			var chosen := _pressed
			_pressed = -1
			queue_redraw()
			if button_at(event.position) == chosen:
				focus = chosen
				_act(chosen)
	elif event is InputEventKey and event.pressed and not event.echo:
		if not _show_focus:
			_show_focus = true
			queue_redraw()
		var way := Vector2.ZERO
		match event.keycode:
			KEY_UP, KEY_W:
				way = Vector2(0, -1)
			KEY_DOWN, KEY_S:
				way = Vector2(0, 1)
			KEY_LEFT, KEY_A:
				way = Vector2(-1, 0)
			KEY_RIGHT, KEY_D:
				way = Vector2(1, 0)
			KEY_TAB:
				_step_round(-1 if event.shift_pressed else 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if ready_to_press() and focus >= 0:
					_act(focus)
			KEY_ESCAPE, KEY_BACKSPACE:
				if ready_to_press() and _screen.has("back"):
					_screen.back.call()
		if way != Vector2.ZERO:
			_step_focus(way)


func _act(index: int) -> void:
	if index < items.size() and items[index].has("act") and not items[index].get("off", false):
		items[index].act.call()


func _step_round(way: int) -> void:
	for i in range(1, items.size() + 1):
		var at := posmod(focus + i * way, items.size())
		if items[at].kind == "button" and not items[at].get("off", false):
			focus = at
			queue_redraw()
			return


func _step_focus(way: Vector2) -> void:
	var from := Vector2.ZERO if focus < 0 or focus >= items.size() else (items[focus].rect as Rect2).get_center()
	var best := -1
	var least := INF
	for i in items.size():
		if i == focus or items[i].kind != "button" or items[i].get("off", false):
			continue
		var gap: Vector2 = (items[i].rect as Rect2).get_center() - from
		var along := gap.dot(way)
		if along < 4.0 and focus >= 0:
			continue
		var cost := along + absf(gap.dot(way.orthogonal())) * 2.2
		if cost < least:
			least = cost
			best = i
	if best >= 0:
		focus = best
		queue_redraw()
