extends Control
## The page. A stroke is kept once, as points measured from the middle, and
## drawn once for every wedge.
##
## Each brush paints on a sheet of its own: a Control behind the page, with
## the brush's `material` on it. So a brush with a shader changes how all of
## its strokes look, while they are being drawn and after. Sheets stack in the
## order of the `brushes` rule, so a later brush's strokes sit on top.

var _strokes: Array[Dictionary] = []   # each: colour, width, wedges, points, brush
var _sheets: Array[Control] = []       # one for each brush
var _brush := 0
var _pen := -1                         # the finger painting, or -1
var _colour := 0
var _wedge := 0                        # which of the mirrors rule is in use
var _kept := 0
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	var brushes := _brushes()
	for index in brushes.size():
		var sheet := Control.new()
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Behind the page, so the bar along the bottom stays on top.
		sheet.show_behind_parent = true
		var material: Variant = brushes[index].get("material")
		if material is Material:
			sheet.material = material
		sheet.draw.connect(_paint.bind(sheet, index))
		add_child(sheet)
		_sheets.append(sheet)


func _brushes() -> Array:
	return Variations.rule("brushes", [{"name": "Plain"}])


## Redraw every sheet and the page.
func _refresh() -> void:
	for sheet in _sheets:
		sheet.queue_redraw()
	queue_redraw()


func _middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.45)


func _palette() -> Array:
	return Variations.rule("palette")


func _wedges() -> int:
	var steps: Array = Variations.rule("mirrors")
	return maxi(1, int(steps[_wedge % steps.size()])) if not steps.is_empty() else 1


## The bar along the bottom: the colours, then Mirrors, Brush, Undo and Clear.
func _button(index: int) -> Rect2:
	var count := _palette().size() + 4
	var wide := size.x * 0.92 / count
	return Rect2(size.x * 0.04 + wide * index, size.y * 0.88, wide, size.y * 0.1).grow(-6.0)


func _undo() -> void:
	if not _strokes.is_empty():
		var gone: Dictionary = _strokes.pop_back()
		_kept -= (gone.points as PackedVector2Array).size()
		_refresh()


func _clear() -> void:
	_strokes.clear()
	_kept = 0
	_pen = -1
	_refresh()
	Variations.emit_event("page.cleared", {})


func _press(index: int) -> void:
	var shades := _palette().size()
	if index < shades:
		_colour = index
	elif index == shades:
		_wedge += 1
	elif index == shades + 1:
		_brush = (_brush + 1) % _brushes().size()
	elif index == shades + 2:
		_undo()
	else:
		_clear()
	_refresh()


func _add(point: Vector2) -> void:
	var stroke: Dictionary = _strokes.back()
	var points: PackedVector2Array = stroke.points
	var at := point - _middle()
	if not points.is_empty() and points[points.size() - 1].distance_to(at) < 3.0:
		return
	points.append(at)
	stroke.points = points
	_kept += 1
	var most := int(Variations.rule("points.most", 6000))
	while _kept > most and _strokes.size() > 1:
		var gone: Dictionary = _strokes.pop_front()
		_kept -= (gone.points as PackedVector2Array).size()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			for i in _palette().size() + 4:
				if _button(i).has_point(event.position):
					_press(i)
					return
			if _pen == -1 and event.position.y < size.y * 0.87:
				_pen = event.index
				_strokes.append({
					"colour": Color(str(_palette()[_colour % _palette().size()])),
					"width": float(Variations.rule("brush.width", 6.0)),
					"wedges": _wedges(),
					"points": PackedVector2Array(),
					"brush": _brush,
				})
				_add(event.position)
		elif event.index == _pen:
			_pen = -1
			Variations.emit_event("stroke.drawn", {"points": (_strokes.back().points as PackedVector2Array).size(), "strokes": _strokes.size()})
	elif event is InputEventScreenDrag and event.index == _pen:
		_add(Vector2(event.position.x, minf(event.position.y, size.y * 0.87)))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode < KEY_1 + _palette().size():
			_press(event.keycode - KEY_1)
		elif event.keycode == KEY_M:
			_press(_palette().size())
		elif event.keycode == KEY_B:
			_press(_palette().size() + 1)
		elif event.keycode == KEY_Z:
			_press(_palette().size() + 2)
		elif event.keycode == KEY_C:
			_press(_palette().size() + 3)


## Draw one brush's strokes on its sheet. The first sheet also has the
## guide lines, under everything.
func _paint(sheet: Control, brush: int) -> void:
	var middle := _middle()
	if brush == 0:
		var wedges := _wedges()
		for i in wedges:
			sheet.draw_line(middle, middle + Vector2.RIGHT.rotated(TAU * i / wedges) * size.x, Color(_tint.guide, 0.6), 1.0)
	var flip: bool = Variations.rule("flip", true)
	for stroke in _strokes:
		if stroke.brush != brush:
			continue
		var points: PackedVector2Array = stroke.points
		var colour: Color = stroke.colour
		var width: float = stroke.width
		var turns: int = stroke.wedges
		for i in turns:
			for side in (2 if flip else 1):
				sheet.draw_set_transform(middle, TAU * i / turns, Vector2(1, -1 if side == 1 else 1))
				if points.size() >= 2:
					sheet.draw_polyline(points, colour, width, true)
				for end in [0, points.size() - 1]:
					sheet.draw_circle(points[end], width * 0.5, colour)
	sheet.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var wedges := _wedges()
	draw_rect(Rect2(0, size.y * 0.87, size.x, size.y * 0.13), _tint.back)
	var shades := _palette()
	var labels := ["Mirrors %d" % wedges, str(_brushes()[_brush].get("name", "Brush")), "Undo", "Clear"]
	for i in shades.size() + 4:
		var rect := _button(i)
		if i < shades.size():
			draw_rect(rect, Color(str(shades[i])))
			if i == _colour:
				draw_rect(rect.grow(4.0), ink, false, 3.0)
		else:
			draw_rect(rect, _tint.button)
			draw_rect(rect, Color(ink, 0.5), false, 2.0)
			draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.62), labels[i - shades.size()], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, ink)
	if _strokes.is_empty():
		draw_string(font, Vector2(0, size.y * 0.08), "Drag a finger anywhere to paint", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(ink, 0.7))
