extends RefCounted
## Draws the party: cards, wrapped words, player faces, board icons and gems.
##
## Everything is measured in units, not pixels. A unit is chosen from the size
## of the screen, so 16 units is comfortable to read on a phone held either
## way, in a square window and on a desk. Call `begin` first in `_draw`.

const PEARL := Color("f7f2ff")
const DIM := Color("bcaee0")
const CARD := Color("2a1e4d")
const CARD_EDGE := Color("5a45a0")
const DEEP := Color("1a1233")
const GOLD := Color("f6b93b")
const RUBY := Color("e3386b")
const AQUA := Color("2ee6c5")
const SAPPHIRE := Color("5a8cff")
const EMERALD := Color("1fc48f")
const AMETHYST := Color("a98bff")
## The gems a minigame can ask for. Each has its own colour and its own shape.
const GEMS := [RUBY, AQUA, GOLD, SAPPHIRE, AMETHYST, EMERALD]
const FACES := ["Fox", "Owl", "Frog", "Cat", "Bear", "Rabbit", "Chick", "Mouse"]

var u := 1.0
var wide := Vector2(746, 420)
var _on: CanvasItem
var _boxes := {}
var _fits := {}


## The size of one unit, in canvas pixels, for a screen of this size.
static func unit(area: Vector2) -> float:
	return maxf(0.05, minf(minf(area.x, area.y) / 390.0, sqrt(area.x * area.y) / 560.0))


func begin(on: CanvasItem, area: Vector2, fixed_unit := 0.0) -> void:
	_on = on
	var now := fixed_unit if fixed_unit > 0.0 else unit(area)
	if not is_equal_approx(now, u):
		_fits.clear()
	u = now
	wide = area / u
	_on.draw_set_transform(Vector2.ZERO, 0.0, Vector2(u, u))


func box(rect: Rect2, fill: Color, radius := 10.0, edge := Color.TRANSPARENT, thick := 2.0) -> void:
	var key := [fill, radius, edge, thick]
	if not _boxes.has(key):
		if _boxes.size() > 300:
			_boxes.clear()
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(int(radius))
		style.anti_aliasing_size = 0.6
		if edge.a > 0.0:
			style.border_color = edge
			style.set_border_width_all(int(thick))
		_boxes[key] = style
	_on.draw_style_box(_boxes[key], rect)


## Words in a box: wrapped to its width, and made smaller only when they would
## not fit its height.
func words(text: String, rect: Rect2, points: float, colour := PEARL, align := HORIZONTAL_ALIGNMENT_CENTER, middle := true) -> void:
	if text == "" or rect.size.x < 4.0:
		return
	var font := ThemeDB.fallback_font
	var key := [text, rect.size.round(), points]
	if not _fits.has(key):
		if _fits.size() > 400:
			_fits.clear()
		var tries := points
		var tall := Vector2.ZERO
		while true:
			tall = font.get_multiline_string_size(text, align, rect.size.x * u, maxi(1, int(tries * u)))
			var longest := 0.0
			for word in text.replace("\n", " ").split(" "):
				longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, int(tries * u))).x)
			if (tall.y <= rect.size.y * u + 1.0 and longest <= rect.size.x * u) or tries <= 8.0:
				break
			tries -= 0.5
		_fits[key] = [maxi(1, int(tries * u)), tall.y]
	var fit: Array = _fits[key]
	var top: float = rect.position.y * u
	if middle:
		top += maxf(0.0, (rect.size.y * u - fit[1]) / 2.0)
	_on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_on.draw_multiline_string(font, Vector2(rect.position.x * u, top + font.get_ascent(fit[0])), text, align, rect.size.x * u, fit[0], -1, colour)
	_on.draw_set_transform(Vector2.ZERO, 0.0, Vector2(u, u))


func disc(at: Vector2, r: float, fill: Color, edge := Color.TRANSPARENT, thick := 2.0) -> void:
	_on.draw_circle(at, r, fill, true, -1.0, true)
	if edge.a > 0.0:
		_on.draw_arc(at, r, 0.0, TAU, 40, edge, thick, true)


func shape(at: Vector2, points: Array, fill: Color) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.append(at + p)
	_on.draw_colored_polygon(out, fill)


## A ring of `sides` points, every other one drawn in by `dent` for a star.
func ring(at: Vector2, r: float, sides: int, fill: Color, dent := 1.0, turn := -PI / 2.0) -> void:
	var out := PackedVector2Array()
	var count := sides if dent >= 1.0 else sides * 2
	for i in count:
		out.append(at + Vector2.from_angle(turn + TAU * i / count) * (r * dent if dent < 1.0 and i % 2 else r))
	_on.draw_colored_polygon(out, fill)


func star(at: Vector2, r: float, fill := GOLD) -> void:
	ring(at, r, 5, fill, 0.48)


## One of the gems. The shape says which one as clearly as the colour does.
func gem(at: Vector2, r: float, which: int, lit := 1.0) -> void:
	var base: Color = GEMS[which % GEMS.size()]
	var fill := base.darkened(0.6 * (1.0 - lit))
	var shine := fill.lightened(0.4)
	match which % GEMS.size():
		0:
			ring(at, r, 4, fill)
			ring(at, r * 0.5, 4, shine)
		1:
			disc(at, r * 0.9, fill)
			disc(at, r * 0.45, shine)
		2:
			star(at, r * 1.08, fill)
			star(at, r * 0.5, shine)
		3:
			ring(at, r, 4, fill, 1.0, PI / 4.0)
			ring(at, r * 0.5, 4, shine, 1.0, PI / 4.0)
		4:
			ring(at, r, 3, fill)
			ring(at, r * 0.45, 3, shine)
		5:
			ring(at, r, 6, fill)
			ring(at, r * 0.5, 6, shine)


func crown(at: Vector2, r: float, fill := GOLD) -> void:
	shape(at, [Vector2(-r, r * 0.6), Vector2(-r, -r * 0.45), Vector2(-r * 0.45, r * 0.05), Vector2(0, -r * 0.8), Vector2(r * 0.45, r * 0.05), Vector2(r, -r * 0.45), Vector2(r, r * 0.6)], fill)
	disc(at + Vector2(-r, -r * 0.5), r * 0.14, RUBY)
	disc(at + Vector2(0, -r * 0.85), r * 0.16, AQUA)
	disc(at + Vector2(r, -r * 0.5), r * 0.14, RUBY)
	_on.draw_line(at + Vector2(-r * 0.95, r * 0.4), at + Vector2(r * 0.95, r * 0.4), fill.darkened(0.3), r * 0.12)


## A player's face. `which` is the animal; `colour` is the player's own.
func face(which: int, at: Vector2, r: float, colour: Color, glad := false) -> void:
	var dark := colour.darkened(0.45)
	var pale := colour.lightened(0.55)
	match which:
		0, 3: # fox and cat: pointed ears
			for side in [-1.0, 1.0]:
				shape(at, [Vector2(side * r * 0.95, -r * 1.15), Vector2(side * r * 0.95, -r * 0.05), Vector2(side * r * 0.2, -r * 0.75)], colour)
				shape(at, [Vector2(side * r * 0.82, -r * 0.88), Vector2(side * r * 0.8, -r * 0.3), Vector2(side * r * 0.4, -r * 0.65)], dark)
		1: # owl: tufts
			for side in [-1.0, 1.0]:
				shape(at, [Vector2(side * r * 0.85, -r * 1.1), Vector2(side * r * 0.9, -r * 0.2), Vector2(side * r * 0.1, -r * 0.85)], dark)
		2: # frog: eyes on top
			for side in [-1.0, 1.0]:
				disc(at + Vector2(side * r * 0.55, -r * 0.75), r * 0.42, colour)
		4, 7: # bear and mouse: round ears
			var ear := r * (0.36 if which == 4 else 0.55)
			for side in [-1.0, 1.0]:
				disc(at + Vector2(side * r * 0.78, -r * 0.72), ear, colour)
				disc(at + Vector2(side * r * 0.78, -r * 0.72), ear * 0.55, dark)
		5: # rabbit: long ears
			for side in [-1.0, 1.0]:
				shape(at, [Vector2(side * r * 0.65, -r * 1.7), Vector2(side * r * 0.72, -r * 0.4), Vector2(side * r * 0.1, -r * 0.5), Vector2(side * r * 0.25, -r * 1.6)], colour)
		6: # chick: a tuft
			for lean in [-0.3, 0.0, 0.3]:
				_on.draw_line(at + Vector2(0, -r * 0.8), at + Vector2(lean * r, -r * 1.35), colour, r * 0.16)
	disc(at, r, colour, PEARL, maxf(1.2, r * 0.09))
	if which == 0:
		shape(at, [Vector2(-r * 0.85, r * 0.15), Vector2(0, r * 0.9), Vector2(r * 0.85, r * 0.15), Vector2(0, r * 0.3)], pale)
	elif which in [1, 4, 6]:
		disc(at + Vector2(0, r * 0.35), r * 0.42, pale)
	var eye := Vector2(r * 0.38, -r * 0.1)
	if which == 2:
		eye = Vector2(r * 0.55, -r * 0.75)
	if which == 1:
		for side in [-1.0, 1.0]:
			disc(at + Vector2(side * r * 0.4, -r * 0.15), r * 0.36, PEARL)
	for side in [-1.0, 1.0]:
		var spot := at + Vector2(side * eye.x, eye.y)
		if glad:
			_on.draw_arc(spot, r * 0.17, PI, TAU, 8, DEEP, r * 0.1)
		else:
			disc(spot, r * 0.14, DEEP)
	match which:
		1, 6: shape(at, [Vector2(-r * 0.18, r * 0.1), Vector2(r * 0.18, r * 0.1), Vector2(0, r * 0.42)], Color("ff9a3c"))
		2: _on.draw_arc(at + Vector2(0, r * 0.05), r * 0.5, 0.3, PI - 0.3, 12, DEEP, r * 0.09)
		3:
			for side in [-1.0, 1.0]:
				_on.draw_line(at + Vector2(side * r * 0.3, r * 0.3), at + Vector2(side * r * 0.95, r * 0.2), DEEP, r * 0.05)
				_on.draw_line(at + Vector2(side * r * 0.3, r * 0.4), at + Vector2(side * r * 0.9, r * 0.5), DEEP, r * 0.05)
			disc(at + Vector2(0, r * 0.3), r * 0.11, DEEP)
		5:
			box(Rect2(at + Vector2(-r * 0.16, r * 0.4), Vector2(r * 0.32, r * 0.35)), PEARL, 1.0)
			disc(at + Vector2(0, r * 0.3), r * 0.11, DEEP)
		_: disc(at + Vector2(0, r * 0.35), r * 0.15, DEEP)


## The picture on a board space, a button or a charm.
func icon(kind: String, at: Vector2, r: float, ink := DEEP) -> void:
	match kind:
		"gain": star(at, r, ink)
		"lose": # a thief's mask
			box(Rect2(at - Vector2(r, r * 0.45), Vector2(r * 2.0, r * 0.95)), ink, r * 0.45)
			for side in [-1.0, 1.0]:
				disc(at + Vector2(side * r * 0.45, 0), r * 0.22, PEARL)
		"swap":
			for side in [-1.0, 1.0]:
				var y: float = side * r * 0.4
				_on.draw_line(at + Vector2(-r * 0.7, y), at + Vector2(r * 0.7, y), ink, r * 0.24)
				shape(at + Vector2(side * r * 0.95, y), [Vector2(0, 0), Vector2(-side * r * 0.55, -r * 0.42), Vector2(-side * r * 0.55, r * 0.42)], ink)
		"charm":
			box(Rect2(at + Vector2(-r * 0.25, -r), Vector2(r * 0.5, r * 0.7)), ink, 1.0)
			disc(at + Vector2(0, r * 0.3), r * 0.68, ink)
			disc(at + Vector2(-r * 0.2, r * 0.15), r * 0.18, PEARL)
		"duel":
			for side in [-1.0, 1.0]:
				_on.draw_line(at + Vector2(side * r * 0.85, -r * 0.85), at + Vector2(-side * r * 0.65, r * 0.65), ink, r * 0.22)
				_on.draw_line(at + Vector2(-side * r * 0.85, r * 0.25), at + Vector2(-side * r * 0.25, r * 0.85), ink, r * 0.2)
		"wheel":
			_on.draw_arc(at, r * 0.8, 0, TAU, 24, ink, r * 0.22)
			for i in 6:
				_on.draw_line(at, at + Vector2.from_angle(TAU * i / 6.0) * r * 0.8, ink, r * 0.14)
				disc(at + Vector2.from_angle(TAU * i / 6.0) * r * 0.9, r * 0.2, ink)
		"lantern", "lit":
			_on.draw_arc(at + Vector2(0, -r * 0.6), r * 0.4, PI, TAU, 12, ink, r * 0.16)
			box(Rect2(at + Vector2(-r * 0.6, -r * 0.6), Vector2(r * 1.2, r * 1.45)), ink, r * 0.3)
			box(Rect2(at + Vector2(-r * 0.32, -r * 0.3), Vector2(r * 0.64, r * 0.85)), Color("fff1b0") if kind == "lit" else Color(1, 1, 1, 0.18), r * 0.15)
		"stall":
			for i in 4:
				box(Rect2(at + Vector2(-r + i * r * 0.5, -r * 0.8), Vector2(r * 0.5, r * 0.7)), ink if i % 2 else PEARL, 1.0)
			_on.draw_line(at + Vector2(-r * 0.85, -r * 0.2), at + Vector2(-r * 0.85, r * 0.9), ink, r * 0.16)
			_on.draw_line(at + Vector2(r * 0.85, -r * 0.2), at + Vector2(r * 0.85, r * 0.9), ink, r * 0.16)
			box(Rect2(at + Vector2(-r * 0.85, r * 0.3), Vector2(r * 1.7, r * 0.45)), ink, 1.0)
		"throne": crown(at, r * 0.85, ink)
		"start":
			_on.draw_line(at + Vector2(-r * 0.5, -r * 0.9), at + Vector2(-r * 0.5, r * 0.9), ink, r * 0.18)
			shape(at, [Vector2(-r * 0.5, -r * 0.9), Vector2(r * 0.8, -r * 0.45), Vector2(-r * 0.5, 0)], ink)
		"jewel": gem(at, r, 5)
		"shield": shape(at, [Vector2(-r * 0.8, -r * 0.8), Vector2(r * 0.8, -r * 0.8), Vector2(r * 0.75, r * 0.15), Vector2(0, r), Vector2(-r * 0.75, r * 0.15)], ink)
		"sure": # an exact step: a footprint-like target
			_on.draw_arc(at, r * 0.8, 0, TAU, 24, ink, r * 0.2)
			disc(at, r * 0.32, ink)
		"double":
			star(at + Vector2(-r * 0.4, r * 0.1), r * 0.65, ink)
			star(at + Vector2(r * 0.45, -r * 0.1), r * 0.65, ink)
		"spring":
			for i in 3:
				_on.draw_line(at + Vector2(-r * 0.7, r * 0.8 - i * r * 0.55), at + Vector2(r * 0.7, r * 0.5 - i * r * 0.55), ink, r * 0.2)
			shape(at + Vector2(0, -r * 0.9), [Vector2(-r * 0.5, r * 0.3), Vector2(0, -r * 0.35), Vector2(r * 0.5, r * 0.3)], ink)
		_: disc(at, r * 0.3, ink)
