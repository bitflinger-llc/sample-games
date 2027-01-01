extends Control
## The drawing and pressing every screen shares. Screens are laid out in
## points: about 390 wide on an upright phone, and about 390 tall on its side
## or on a computer. Everything that can be pressed is a button in one list,
## so a finger, a mouse and the arrow keys always reach the same things.

const FALLBACK := {
	"back": "17141f", "kettle": "e3386b", "steam": "f6b93b", "card": "4a3c96", "ink": "f0ecfa", "dim": "9d94b8",
	"brass": "e0a33a", "wall": "2b2140", "floor": "3d2a35", "good": "5fd39a", "bad": "ff8a65", "panel": "241c38",
}

var tint := {}
var unit := 1.0            # window units in a point
var page := Vector2(390, 844)
var origin := Vector2.ZERO # the page's corner, in window units
var upright := true
var clock := 0.0
var _buttons: Array = []
var _focus := ""
var _keys := false         # the last press came from a keyboard
var _measured := {}
var _font: Font


func read_tints() -> void:
	tint.clear()
	var colours: Dictionary = Variations.rule("colours", {})
	for key in FALLBACK:
		tint[key] = Color(str(colours.get(key, FALLBACK[key])))
	for key in colours:
		tint[key] = Color(str(colours[key]))


func measure() -> void:
	_font = ThemeDB.fallback_font
	var area := Rect2(Vector2.ZERO, size)
	upright = area.size.x < area.size.y * 0.95
	unit = minf(area.size.x / 390.0, area.size.y / 690.0) if upright else minf(area.size.x / 660.0, area.size.y / 390.0)
	unit = maxf(unit, 0.05)
	origin = area.position
	page = area.size / unit


## Drawing in points again, after a piece of text or a picture moved the pen.
func plain() -> void:
	draw_set_transform(origin, 0.0, Vector2(unit, unit))


func at(spot: Vector2, scale_by := 1.0, turn := 0.0) -> void:
	draw_set_transform(origin + spot * unit, turn, Vector2(unit, unit) * scale_by)


func box(rect: Rect2, fill: Color, line := Color.TRANSPARENT, wide := 1.5, round_by := 10.0) -> void:
	var points := rounded(rect, round_by)
	if fill.a > 0.0:
		draw_colored_polygon(points, fill)
	if line.a > 0.0:
		points.append(points[0])
		draw_polyline(points, line, wide, true)


static func rounded(rect: Rect2, by: float) -> PackedVector2Array:
	by = clampf(by, 0.3, maxf(0.31, minf(rect.size.x, rect.size.y) * 0.48))
	var out := PackedVector2Array()
	var corners := [[rect.position + Vector2(by, by), PI], [Vector2(rect.end.x - by, rect.position.y + by), PI * 1.5],
		[rect.end - Vector2(by, by), 0.0], [Vector2(rect.position.x + by, rect.end.y - by), PI * 0.5]]
	for corner in corners:
		for i in 5:
			out.append(corner[0] + Vector2.from_angle(corner[1] + i * PI / 8.0) * by)
	return out


func meter(rect: Rect2, full: float, colour: Color) -> void:
	box(rect, Color(tint.back, 0.75), Color(tint.ink, 0.35), 1.0, rect.size.y * 0.5)
	full = clampf(full, 0.0, 1.0)
	if full > 0.01:
		box(Rect2(rect.position, Vector2(maxf(rect.size.y, rect.size.x * full), rect.size.y)), colour, Color.TRANSPARENT, 1.0, rect.size.y * 0.5)


## How big `text` can be, at most `most` points, to fit in `space`.
func fitting(text: String, space: Vector2, most: float) -> float:
	var key := "%s|%d|%d|%.1f|%.3f" % [text, space.x, space.y, most, unit]
	if _measured.has(key):
		return _measured[key]
	if _measured.size() > 1500:
		_measured.clear()
	var points := most
	while points > 8.0:
		if _height(text, space.x, points) <= space.y + 1.0 and _widest(text, points) <= space.x - 5.0:
			break
		points -= 0.5
	_measured[key] = points
	return points


func _height(text: String, wide: float, points: float) -> float:
	# A little narrower than it is drawn, so no last letter is lost to rounding.
	return _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, wide - 5.0) * unit, _px(points)).y / unit


func _widest(text: String, points: float) -> float:
	var wide := 0.0
	for word in text.split(" "):
		wide = maxf(wide, _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(points)).x / unit)
	return wide


func _px(points: float) -> int:
	return maxi(1, int(points * unit))


## Words in a rectangle: wrapped, made smaller if they must be, never cut.
## `across` and `down` are 0 for left or top, 0.5 for the middle, 1 for the end.
func words(rect: Rect2, text: String, most: float, colour: Color, across := 0.0, down := 0.5) -> float:
	if text == "":
		return 0.0
	var points := fitting(text, rect.size, most)
	var tall := _height(text, rect.size.x, points)
	var side := HORIZONTAL_ALIGNMENT_LEFT if across == 0.0 else (HORIZONTAL_ALIGNMENT_CENTER if across == 0.5 else HORIZONTAL_ALIGNMENT_RIGHT)
	var top := rect.position.y + (rect.size.y - tall) * down
	draw_set_transform(Vector2.ZERO)
	draw_multiline_string(_font, origin + Vector2(rect.position.x, top) * unit + Vector2(0, _font.get_ascent(_px(points))), text, side, rect.size.x * unit, _px(points), -1, colour)
	plain()
	return tall


# --- pressing ---------------------------------------------------------------

## One thing to press. `does` runs when it is pressed; `key` is the key that
## also presses it; `draws` false leaves the drawing to the screen.
func button(id: String, rect: Rect2, text: String, does: Callable, more := {}) -> void:
	_buttons.append({"id": id, "rect": rect, "text": text, "does": does, "on": more.get("on", true), "key": more.get("key", 0),
		"main": more.get("main", false), "draws": more.get("draws", true), "small": more.get("small", ""), "picked": more.get("picked", false)})


func has_button(id: String) -> bool:
	return _buttons.any(func(b: Dictionary) -> bool: return b.id == id)


func button_at(spot: Vector2) -> Dictionary:
	for i in range(_buttons.size() - 1, -1, -1):
		if _buttons[i].rect.has_point(spot):
			return _buttons[i]
	return {}


func focused(id: String) -> bool:
	return _keys and _focus == id


func draw_buttons(ready_to_press: bool) -> void:
	for b in _buttons:
		if b.draws:
			var fill: Color = tint.brass if b.main else tint.card
			var ink: Color = readable(fill) if b.main else tint.ink
			if b.picked:
				fill = tint.card.lerp(tint.good, 0.45)
			if not b.on or not ready_to_press:
				fill = fill.lerp(tint.panel, 0.65)
				ink = Color(tint.ink, 0.6)
			box(b.rect, fill, tint.good if b.picked else Color(tint.ink, 0.35), 2.0 if b.picked else 1.2)
			var inside: Rect2 = b.rect.grow_individual(-8, -4, -8, -4)
			if b.small == "":
				words(inside, b.text, 17, ink, 0.5)
			else:
				words(Rect2(inside.position, Vector2(inside.size.x, inside.size.y * 0.5)), b.text, 16, ink, 0.5, 0.6)
				words(Rect2(inside.position + Vector2(0, inside.size.y * 0.5), Vector2(inside.size.x, inside.size.y * 0.5)), b.small, 12.5, ink, 0.5, 0.4)
		if focused(b.id):
			box(b.rect.grow(3), Color.TRANSPARENT, tint.ink, 3.0, 12.0)


## Whichever of the palette's two ends shows up better on `fill`.
func readable(fill: Color) -> Color:
	var here := fill.get_luminance()
	return tint.back if absf(tint.back.get_luminance() - here) > absf(tint.ink.get_luminance() - here) else tint.ink


## The button nearest the focused one in the way an arrow key points.
func move_focus(way: Vector2) -> void:
	_keys = true
	var from: Dictionary = {}
	for b in _buttons:
		if b.id == _focus:
			from = b
	if from.is_empty():
		if not _buttons.is_empty():
			_focus = _first()
		return
	var best := INF
	var start: Vector2 = from.rect.get_center()
	for b in _buttons:
		if b.id == _focus:
			continue
		var to: Vector2 = b.rect.get_center() - start
		var ahead := to.dot(way)
		if ahead < 4.0:
			continue
		var cost := ahead + absf(to.dot(way.orthogonal())) * 2.2
		if cost < best:
			best = cost
			_focus = b.id


func _first() -> String:
	for b in _buttons:
		if b.main and b.on:
			return b.id
	return _buttons[0].id
