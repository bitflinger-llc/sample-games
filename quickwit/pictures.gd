extends RefCounted
## Everything that is drawn and not written: the picture questions, the
## little emblem of each subject, the signs on the buttons, and Quill, the gem
## who asks the questions. All of it is lines and polygons, made here.

const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const SAPPHIRE := Color("5f93ff")
const RUBY := Color("ff6b93")
const CITRINE := Color("f6b93b")
const AQUA := Color("2ee6c5")
const TINTS := {"red": Color("ff4f6d"), "blue": Color("4f8dff"), "yellow": Color("ffd24a"), "white": Color("f7f4ff")}
const SUBJECTS := {"nature": Color("3fd08a"), "space": Color("a98bff"), "numbers": Color("ffc24d"), "words": Color("ff7fa5"), "places": Color("6fa4ff"),
	"history": Color("e6a45c"), "science": Color("39dfd0"), "arts": Color("ff8fd6"), "inventions": Color("a6db5a"), "logic": Color("c7b7ff"), "france": Color("7fb4ff")}


static func colour_of(subject: String) -> Color:
	return SUBJECTS.get(subject, Color("b9a3ff"))


static func _ring(c: Vector2, r: float, points := 32, from := 0.0, to := TAU) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points + 1:
		out.append(c + Vector2.from_angle(lerpf(from, to, float(i) / points)) * r)
	return out


static func _fill(ci: CanvasItem, points: PackedVector2Array, colour: Color) -> void:
	if points.size() >= 3:
		ci.draw_colored_polygon(points, colour)


static func _shape(c: Vector2, r: float, flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(c + Vector2(flat[i], flat[i + 1]) * r)
	return out


static func star_points(c: Vector2, r: float, inner := 0.45) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * r * (1.0 if i % 2 == 0 else inner))
	return out


# ------------------------------------------------------------------- things

## A small thing: star, heart, moon, drop, leaf, key, boat, snail, butterfly.
static func thing(ci: CanvasItem, what: String, c: Vector2, r: float, colour: Color, back := INK) -> void:
	match what:
		"star":
			_fill(ci, star_points(c, r), colour)
		"heart":
			var points := PackedVector2Array()
			for i in 40:
				var t := TAU * i / 40.0
				points.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * r / 17.0)
			_fill(ci, points, colour)
		"moon":
			_fill(ci, _crescent(c, r, 0.55), colour)
		"drop":
			var points := PackedVector2Array([c + Vector2(0, -r)])
			for i in 25:
				points.append(c + Vector2(0, r * 0.3) + Vector2.from_angle(-0.5 + (PI + 1.0) * i / 24.0) * r * 0.68)
			_fill(ci, points, colour)
		"leaf":
			var points := PackedVector2Array()
			for i in 17:
				var t := i / 16.0
				points.append(c + Vector2(lerpf(-0.8, 0.9, t), lerpf(0.8, -0.9, t)) * r + Vector2(-0.7, -0.7) * r * 0.75 * sin(PI * t))
			for i in range(15, 0, -1):
				var t := i / 16.0
				points.append(c + Vector2(lerpf(-0.8, 0.9, t), lerpf(0.8, -0.9, t)) * r + Vector2(0.7, 0.7) * r * 0.75 * sin(PI * t))
			_fill(ci, points, colour)
			ci.draw_line(c + Vector2(-1.0, 1.0) * r, c + Vector2(0.6, -0.6) * r, colour.darkened(0.45), maxf(1.5, r * 0.1), true)
		"key":
			var w := r * 0.24
			ci.draw_arc(c + Vector2(-0.55, 0) * r, r * 0.36, 0, TAU, 28, colour, w, true)
			ci.draw_rect(Rect2(c + Vector2(-0.2 * r, -w / 2), Vector2(1.18 * r, w)), colour)
			ci.draw_rect(Rect2(c + Vector2(0.72 * r, 0), Vector2(w, r * 0.44)), colour)
			ci.draw_rect(Rect2(c + Vector2(0.34 * r, 0), Vector2(w, r * 0.34)), colour)
		"boat":
			_fill(ci, _shape(c, r, [-0.95, 0.42, 0.95, 0.42, 0.62, 0.88, -0.62, 0.88]), colour)
			_fill(ci, _shape(c, r, [0.02, -1.0, 0.02, 0.28, 0.82, 0.28]), colour)
			_fill(ci, _shape(c, r, [-0.12, -0.72, -0.12, 0.28, -0.72, 0.28]), colour)
			ci.draw_line(c + Vector2(-0.05, -1.0) * r, c + Vector2(-0.05, 0.5) * r, colour, maxf(1.5, r * 0.06), true)
		"snail":
			_fill(ci, _shape(c, r, [-1.0, 0.72, -0.7, 0.5, 0.35, 0.5, 0.52, 0.2, 0.55, -0.12, 0.72, -0.24, 0.92, -0.12, 0.94, 0.12, 0.78, 0.55, 0.55, 0.72]), colour)
			ci.draw_circle(c + Vector2(-0.2, 0.0) * r, r * 0.62, colour, true, -1.0, true)
			var coil := PackedVector2Array()
			for i in 50:
				var t := i / 49.0
				coil.append(c + Vector2(-0.2, 0.0) * r + Vector2.from_angle(t * TAU * 2.1) * r * 0.5 * (1.0 - t * 0.9))
			ci.draw_polyline(coil, back, maxf(1.5, r * 0.07), true)
			for x: float in [0.66, 0.86]:
				ci.draw_line(c + Vector2(x, -0.1) * r, c + Vector2(x + 0.1, -0.56) * r, colour, maxf(1.5, r * 0.06), true)
				ci.draw_circle(c + Vector2(x + 0.1, -0.58) * r, r * 0.065, colour)
		"butterfly":
			for side: float in [-1.0, 1.0]:
				var up := PackedVector2Array()
				var low := PackedVector2Array()
				for i in 24:
					var a := TAU * i / 24.0
					var p := Vector2(cos(a) * 0.46, sin(a) * 0.34).rotated(-0.65)
					up.append(c + Vector2((p.x + 0.5) * side, p.y - 0.36) * r)
					var q := Vector2(cos(a) * 0.34, sin(a) * 0.25).rotated(0.75)
					low.append(c + Vector2((q.x + 0.38) * side, q.y + 0.4) * r)
				_fill(ci, up, colour)
				_fill(ci, low, colour)
				ci.draw_line(c + Vector2(0, -0.5) * r, c + Vector2(0.26 * side, -0.98) * r, colour, maxf(1.5, r * 0.045), true)
				ci.draw_circle(c + Vector2(0.26 * side, -0.98) * r, r * 0.05, colour)
			_fill(ci, _shape(c, r, [-0.07, -0.55, 0.07, -0.55, 0.1, 0.0, 0.05, 0.75, -0.05, 0.75, -0.1, 0.0]), colour)


## The lit part of a moon: `lit` from 0 (new) to 1 (full), the light from the right.
static func _crescent(c: Vector2, r: float, lit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 25:
		out.append(c + Vector2.from_angle(-PI / 2 + PI * i / 24.0) * r)
	var bulge := 1.0 - 2.0 * lit
	for i in range(23, 0, -1):
		var a := -PI / 2 + PI * i / 24.0
		out.append(c + Vector2(cos(a) * bulge, sin(a)) * r)
	return out


# ---------------------------------------------------------------- questions

static func say(ci: CanvasItem, words: String, c: Vector2, px: float, colour: Color) -> void:
	var font := ThemeDB.fallback_font
	var size := int(px)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, c + Vector2(-wide / 2, (font.get_ascent(size) - font.get_descent(size)) / 2), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


static func _arrow(ci: CanvasItem, from: Vector2, to: Vector2, colour: Color, w: float) -> void:
	var way := (to - from).normalized()
	ci.draw_line(from, to - way * w * 2.0, colour, w, true)
	_fill(ci, PackedVector2Array([to, to - way * w * 3.4 + way.orthogonal() * w * 1.9, to - way * w * 3.4 - way.orthogonal() * w * 1.9]), colour)


static func _pip_die(ci: CanvasItem, c: Vector2, r: float, n: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PEARL
	box.set_corner_radius_all(int(r * 0.3))
	ci.draw_style_box(box, Rect2(c - Vector2(r, r), Vector2(r, r) * 2))
	var spots := {1: [0, 0], 2: [-1, -1, 1, 1], 3: [-1, -1, 0, 0, 1, 1], 4: [-1, -1, 1, -1, -1, 1, 1, 1], 5: [-1, -1, 1, -1, 0, 0, -1, 1, 1, 1], 6: [-1, -1, -1, 0, -1, 1, 1, -1, 1, 0, 1, 1]}
	var at: Array = spots.get(n, [])
	for i in range(0, at.size(), 2):
		ci.draw_circle(c + Vector2(at[i], at[i + 1]) * r * 0.52, r * 0.17, INK, true, -1.0, true)


static func _gear(ci: CanvasItem, c: Vector2, r: float, teeth: int, turn: float, colour: Color) -> void:
	var out := PackedVector2Array()
	for i in teeth:
		for part: Array in [[0.0, 0.84], [0.28, 0.84], [0.36, 1.06], [0.64, 1.06], [0.72, 0.84]]:
			out.append(c + Vector2.from_angle(turn + TAU * (i + part[0]) / teeth) * r * part[1])
	_fill(ci, out, colour)
	ci.draw_circle(c, r * 0.24, INK, true, -1.0, true)


static func _n(pic: Array, at: int, fallback: float) -> float:
	return float(pic[at]) if at < pic.size() and (pic[at] is int or pic[at] is float) and is_finite(pic[at]) else fallback


## A picture question's picture, inside `box`. `pic` is [name, numbers...].
static func picture(ci: CanvasItem, pic: Array, box: Rect2) -> void:
	var c := box.get_center()
	var r := minf(box.size.x, box.size.y) / 2.0
	var line := maxf(2.0, r * 0.045)
	match pic[0]:
		"clock":
			ci.draw_circle(c, r * 0.97, PEARL, true, -1.0, true)
			ci.draw_arc(c, r * 0.94, 0, TAU, 64, SAPPHIRE, r * 0.07, true)
			for i in 12:
				var way := Vector2.from_angle(TAU * i / 12.0 - PI / 2)
				say(ci, str(12 if i == 0 else i), c + way * r * 0.74, r * 0.22, INK)
			var hour := _n(pic, 1, 0)
			var minute := _n(pic, 2, 0)
			ci.draw_line(c, c + Vector2.from_angle(TAU * (hour + minute / 60.0) / 12.0 - PI / 2) * r * 0.42, INK, r * 0.1, true)
			ci.draw_line(c, c + Vector2.from_angle(TAU * minute / 60.0 - PI / 2) * r * 0.62, Color("b3204d"), r * 0.055, true)
			ci.draw_circle(c, r * 0.08, INK, true, -1.0, true)
		"dice":
			var dice := pic.slice(1)
			var side := minf(r * 0.8, box.size.x / (dice.size() * 2.6))
			for i in dice.size():
				_pip_die(ci, c + Vector2((i - (dice.size() - 1) / 2.0) * side * 2.4, 0), side, int(dice[i]))
		"count":
			var n := int(_n(pic, 2, 5))
			var across := int(ceilf(sqrt(n * box.size.x / box.size.y)))
			var down := int(ceilf(float(n) / across))
			var cell := minf(box.size.x / across, box.size.y / down)
			for i in n:
				var row := i / across
				var in_row := mini(across, n - row * across)
				var wobble := Vector2(sin(i * 5.1), cos(i * 3.7)) * cell * 0.1
				thing(ci, str(pic[1]), c + Vector2((i % across - (in_row - 1) / 2.0) * cell, (row - (down - 1) / 2.0) * cell) + wobble, cell * 0.36, [CITRINE, AQUA, RUBY][i % 3])
		"polygon":
			var n := int(_n(pic, 1, 5))
			var points := PackedVector2Array()
			for i in n:
				points.append(c + Vector2.from_angle(-PI / 2 + TAU * (i + (0.5 if n % 2 == 0 else 0.0)) / n) * r * 0.95)
			_fill(ci, points, AQUA)
			points.append(points[0])
			ci.draw_polyline(points, PEARL, line * 1.4, true)
		"moon":
			ci.draw_circle(c, r * 0.9, Color("3a3558"), true, -1.0, true)
			_fill(ci, _crescent(c, r * 0.9, _n(pic, 1, 0.5)), Color("fff3c4"))
			for i in 7:
				ci.draw_circle(c + Vector2(sin(i * 2.4) * box.size.x * 0.46, cos(i * 3.9) * r * 0.85), line * 0.6, Color(PEARL, 0.7 if absf(sin(i * 2.4) * box.size.x * 0.46) > r else 0.0))
		"bars":
			var tall: Array = pic[1]
			var names: Array = pic[2]
			var most := 8.0
			var foot := box.size.y * 0.17
			var left := box.size.y * 0.12
			var area := Rect2(box.position + Vector2(left, box.size.y * 0.04), box.size - Vector2(left, foot + box.size.y * 0.04))
			area = Rect2(Vector2(c.x - minf(area.size.x, area.size.y * 2.2) / 2 + left / 2, area.position.y), Vector2(minf(area.size.x, area.size.y * 2.2), area.size.y))
			for v in range(0, 9, 2):
				var y := area.end.y - area.size.y * v / most
				ci.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(PEARL, 0.3), 1.5)
				say(ci, str(v), Vector2(area.position.x - left * 0.55, y), box.size.y * 0.1, PEARL)
			var wide := area.size.x / tall.size()
			for i in tall.size():
				var h: float = area.size.y * float(tall[i]) / most
				ci.draw_rect(Rect2(area.position.x + wide * (i + 0.18), area.end.y - h, wide * 0.64, h), [AQUA, CITRINE, RUBY, SAPPHIRE][i % 4])
				say(ci, str(names[i]), Vector2(area.position.x + wide * (i + 0.5), box.end.y - foot * 0.42), box.size.y * 0.115, PEARL)
		"pie":
			var some := int(_n(pic, 1, 1))
			var all := int(_n(pic, 2, 4))
			for i in all:
				var points := PackedVector2Array([c])
				points.append_array(_ring(c, r * 0.95, 12, TAU * i / all - PI / 2, TAU * (i + 1) / all - PI / 2))
				_fill(ci, points, CITRINE if i < some else Color("4a4272"))
			for i in all:
				ci.draw_line(c, c + Vector2.from_angle(TAU * i / all - PI / 2) * r * 0.95, PEARL, line, true)
			ci.draw_arc(c, r * 0.95, 0, TAU, 64, PEARL, line, true)
		"shape":
			ci.draw_circle(c, r * 0.98, Color("ffe9b0"), true, -1.0, true)
			thing(ci, str(pic[1]), c, r * 0.66, INK, Color("ffe9b0"))
		"mirror":
			var y := -r * 0.95
			while y < r * 0.95:
				ci.draw_line(c + Vector2(0, y), c + Vector2(0, y + r * 0.1), PEARL, line * 1.3)
				y += r * 0.19
			_arrow(ci, c + Vector2(-r * 1.0, r * 0.55), c + Vector2(-r * 0.24, -r * 0.55), CITRINE, r * 0.11)
			say(ci, "?", c + Vector2(r * 0.62, 0), r * 0.8, AQUA)
		"fold":
			var half := r * 0.86
			ci.draw_rect(Rect2(c - Vector2(half, half), Vector2(half, half) * 2), AQUA)
			ci.draw_rect(Rect2(c - Vector2(half, half), Vector2(half, half) * 2), PEARL, false, line * 1.3)
		"triangles":
			var cuts := int(_n(pic, 1, 1))
			var top := c + Vector2(0, -r * 0.92)
			var a := c + Vector2(-minf(r * 1.3, box.size.x * 0.48), r * 0.88)
			var b := c + Vector2(minf(r * 1.3, box.size.x * 0.48), r * 0.88)
			_fill(ci, PackedVector2Array([top, b, a]), Color("3d6fe0"))
			for i in cuts + 2:
				ci.draw_line(top, a.lerp(b, float(i) / (cuts + 1)), PEARL, line * 1.3, true)
			ci.draw_line(a, b, PEARL, line * 1.3, true)
		"balance":
			var tip := r * 0.26
			var wide := minf(r * 1.05, box.size.x * 0.36)
			var hub := c + Vector2(0, -r * 0.55)
			ci.draw_line(hub, c + Vector2(0, r * 0.88), PEARL, line * 1.8, true)
			ci.draw_line(c + Vector2(-r * 0.4, r * 0.88), c + Vector2(r * 0.4, r * 0.88), PEARL, line * 2.4, true)
			ci.draw_line(hub + Vector2(-wide, tip), hub + Vector2(wide, -tip), CITRINE, line * 1.8, true)
			ci.draw_circle(hub, line * 1.8, CITRINE, true, -1.0, true)
			for side: float in [-1.0, 1.0]:
				var hook := hub + Vector2(wide * side, -tip * side)
				var pan := hook + Vector2(0, r * 0.72)
				ci.draw_line(hook, pan + Vector2(-r * 0.36, 0), Color(PEARL, 0.8), line * 0.7, true)
				ci.draw_line(hook, pan + Vector2(r * 0.36, 0), Color(PEARL, 0.8), line * 0.7, true)
				ci.draw_line(pan + Vector2(-r * 0.42, 0), pan + Vector2(r * 0.42, 0), PEARL, line * 1.6, true)
				if side < 0:
					ci.draw_circle(pan + Vector2(0, -r * 0.23), r * 0.21, RUBY, true, -1.0, true)
				else:
					ci.draw_rect(Rect2(pan + Vector2(-r * 0.18, -r * 0.4), Vector2(r, r) * 0.36), AQUA)
		"gears":
			var big := minf(r * 0.7, box.size.x * 0.22)
			var left := c + Vector2(-big * 0.96, r * 0.16)
			_gear(ci, left, big, 12, 0.0, CITRINE)
			_gear(ci, c + Vector2(big * 0.96, r * 0.16), big, 12, PI / 12.0, SAPPHIRE)
			ci.draw_arc(left, big * 1.22, PI * 1.12, PI * 1.62, 20, PEARL, line * 1.3, true)
			var end := left + Vector2.from_angle(PI * 1.62) * big * 1.22
			var way := Vector2.from_angle(PI * 1.62 + PI / 2)
			_fill(ci, PackedVector2Array([end + way * r * 0.17, end + way.orthogonal() * r * 0.1, end - way.orthogonal() * r * 0.1]), PEARL)
			say(ci, "?", c + Vector2(big * 0.96, -r * 0.78), r * 0.4, PEARL)
		"ruler":
			var from := _n(pic, 1, 0)
			var to := _n(pic, 2, 5)
			var cm := box.size.x * 0.94 / 11.0
			var x0 := c.x - cm * 5.0
			var y := c.y + minf(r * 0.12, cm * 0.6)
			var tall := minf(r * 0.8, cm * 2.2)
			ci.draw_rect(Rect2(x0 - cm * 0.4, y, cm * 10.8, tall), Color("ffe08a"))
			for i in 21:
				var x := x0 + cm * i / 2.0
				ci.draw_line(Vector2(x, y), Vector2(x, y + tall * (0.36 if i % 2 == 0 else 0.2)), INK, 2.0)
				if i % 2 == 0:
					say(ci, str(i / 2), Vector2(x, y + tall * 0.68), minf(cm * 0.72, tall * 0.42), INK)
			var h := minf(cm * 0.8, r * 0.3)
			var mid := y - h * 0.9
			var a := x0 + cm * from
			var b := x0 + cm * to
			ci.draw_rect(Rect2(a, mid - h / 2, b - a - cm * 0.9, h), RUBY)
			ci.draw_rect(Rect2(a, mid - h / 2, cm * 0.4, h), PEARL)
			_fill(ci, PackedVector2Array([Vector2(b - cm * 0.9, mid - h / 2), Vector2(b, mid), Vector2(b - cm * 0.9, mid + h / 2)]), Color("ffe9c4"))
			for x: float in [a, b]:
				ci.draw_line(Vector2(x, mid - h * 0.9), Vector2(x, y), Color(PEARL, 0.75), 2.0)
		"compass":
			ci.draw_circle(c, r * 0.95, Color("2b2550"), true, -1.0, true)
			ci.draw_arc(c, r * 0.92, 0, TAU, 64, CITRINE, r * 0.05, true)
			for i in 4:
				var way := Vector2.from_angle(TAU * i / 4.0 - PI / 2)
				_fill(ci, PackedVector2Array([c + way * r * 0.5, c + way.orthogonal() * r * 0.11, c - way.orthogonal() * r * 0.11]), RUBY if i == 0 else PEARL)
				say(ci, str(pic[1 + i]) if pic.size() > 4 else "", c + way * r * 0.7, r * 0.26, PEARL)
		"paint":
			var big := minf(r * 0.66, box.size.x * 0.24)
			var a := c + Vector2(-big * 0.6, 0)
			var b := c + Vector2(big * 0.6, 0)
			ci.draw_circle(a, big, Color("e8324f"), true, -1.0, true)
			ci.draw_circle(b, big, Color("ffd83a"), true, -1.0, true)
			var lens := PackedVector2Array()
			var angle := acos(0.6)
			for i in 17:
				lens.append(a + Vector2.from_angle(lerpf(-angle, angle, i / 16.0)) * big)
			for i in range(1, 16):
				lens.append(b + Vector2.from_angle(lerpf(PI - angle, PI + angle, i / 16.0)) * big)
			_fill(ci, lens, PEARL)
			say(ci, "?", c, big * 0.6, INK)
		"cube":
			var s := r * 0.82
			var up := Vector2(0, -s)
			var east := Vector2(s * 0.87, s * 0.5) * 1.0
			var west := Vector2(-s * 0.87, s * 0.5) * 1.0
			_fill(ci, PackedVector2Array([c, c - west, c + up, c - east]), Color("8ff3e2"))
			_fill(ci, PackedVector2Array([c, c - east, c + west, c - up]), AQUA)
			_fill(ci, PackedVector2Array([c, c - up, c + east, c - west]), Color("159e8b"))
		"planet":
			_ringed(ci, c, minf(r * 0.62, box.size.x * 0.24), Color("f2c879"), Color("ffe9b8"))
		"eclipse":
			var wide := box.size.x * 0.46
			var sun := c + Vector2(-wide * 0.72, 0)
			var moon := c + Vector2(wide * 0.3, 0)
			var earth := c + Vector2(wide * 0.8, 0)
			var big := minf(r * 0.72, wide * 0.36)
			_fill(ci, PackedVector2Array([moon + Vector2(0, -big * 0.2), earth + Vector2(0, -big * 0.09), earth + Vector2(0, big * 0.09), moon + Vector2(0, big * 0.2)]), Color(0, 0, 0, 0.55))
			for i in 16:
				var way := Vector2.from_angle(TAU * i / 16.0)
				ci.draw_line(sun + way * big * 1.08, sun + way * big * 1.26, CITRINE, line, true)
			ci.draw_circle(sun, big, CITRINE, true, -1.0, true)
			ci.draw_circle(moon, big * 0.2, Color("c9c4dc"), true, -1.0, true)
			ci.draw_circle(earth, big * 0.42, SAPPHIRE, true, -1.0, true)
			_fill(ci, _shape(earth, big * 0.42, [-0.5, -0.6, 0.1, -0.7, 0.2, -0.2, -0.1, 0.1, 0.1, 0.6, -0.3, 0.7, -0.5, 0.1]), Color("3fd08a"))
		_:
			ci.draw_circle(c, r * 0.6, AQUA)


## Whether `picture` knows this name.
static func knows(pic: Array) -> bool:
	return pic[0] in ["clock", "dice", "count", "polygon", "moon", "bars", "pie", "shape", "mirror", "fold", "triangles", "balance", "gears", "ruler", "compass", "paint", "cube", "planet", "eclipse"]


static func _ringed(ci: CanvasItem, c: Vector2, r: float, body: Color, ring: Color) -> void:
	var back := PackedVector2Array()
	var front := PackedVector2Array()
	for i in 25:
		back.append(c + (Vector2(cos(PI + PI * i / 24.0) * 1.85, sin(PI + PI * i / 24.0) * 0.5) * r).rotated(-0.3))
		front.append(c + (Vector2(cos(PI * i / 24.0) * 1.85, sin(PI * i / 24.0) * 0.5) * r).rotated(-0.3))
	ci.draw_polyline(back, ring.darkened(0.25), r * 0.22, true)
	ci.draw_circle(c, r, body, true, -1.0, true)
	ci.draw_polyline(front, ring, r * 0.22, true)


# ----------------------------------------------------------------- emblems

## The emblem of a subject, about `r` wide each way.
static func subject(ci: CanvasItem, id: String, c: Vector2, r: float, colour: Color, back: Color) -> void:
	var w := maxf(1.5, r * 0.16)
	match id:
		"nature":
			thing(ci, "leaf", c, r * 0.9, colour)
		"space":
			_ringed(ci, c, r * 0.5, colour, colour.lightened(0.35))
		"numbers":
			var s := r * 0.42
			ci.draw_line(c + Vector2(-r * 0.9, -s), c + Vector2(-r * 0.1, -s), colour, w)
			ci.draw_line(c + Vector2(-r * 0.5, -s - r * 0.4), c + Vector2(-r * 0.5, -s + r * 0.4), colour, w)
			ci.draw_line(c + Vector2(r * 0.15, -s), c + Vector2(r * 0.9, -s), colour, w)
			ci.draw_line(c + Vector2(-r * 0.8, s - r * 0.3), c + Vector2(-r * 0.2, s + r * 0.3), colour, w, true)
			ci.draw_line(c + Vector2(-r * 0.2, s - r * 0.3), c + Vector2(-r * 0.8, s + r * 0.3), colour, w, true)
			ci.draw_line(c + Vector2(r * 0.15, s - r * 0.18), c + Vector2(r * 0.9, s - r * 0.18), colour, w)
			ci.draw_line(c + Vector2(r * 0.15, s + r * 0.18), c + Vector2(r * 0.9, s + r * 0.18), colour, w)
		"words":
			var box := StyleBoxFlat.new()
			box.bg_color = colour
			box.set_corner_radius_all(int(r * 0.35))
			ci.draw_style_box(box, Rect2(c + Vector2(-r * 0.95, -r * 0.8), Vector2(r * 1.9, r * 1.25)))
			_fill(ci, _shape(c, r, [-0.5, 0.35, 0.1, 0.35, -0.55, 0.95]), colour)
			for i in 3:
				ci.draw_line(c + Vector2(-r * 0.6, r * (-0.5 + i * 0.3)), c + Vector2(r * [0.6, 0.35, 0.5][i], r * (-0.5 + i * 0.3)), back, w * 0.75)
		"places":
			ci.draw_arc(c, r * 0.85, 0, TAU, 40, colour, w, true)
			ci.draw_line(c + Vector2(-r * 0.85, 0), c + Vector2(r * 0.85, 0), colour, w * 0.8)
			ci.draw_line(c + Vector2(0, -r * 0.85), c + Vector2(0, r * 0.85), colour, w * 0.8)
			var oval := PackedVector2Array()
			for i in 33:
				oval.append(c + Vector2(cos(TAU * i / 32.0) * 0.45, sin(TAU * i / 32.0) * 0.85) * r)
			ci.draw_polyline(oval, colour, w * 0.8, true)
		"history":
			_fill(ci, _shape(c, r, [-0.95, -0.4, 0.0, -0.95, 0.95, -0.4]), colour)
			for x: float in [-0.68, -0.23, 0.23, 0.68]:
				ci.draw_rect(Rect2(c + Vector2(x - 0.11, -0.28) * r, Vector2(0.22, 0.85) * r), colour)
			ci.draw_rect(Rect2(c + Vector2(-0.95, 0.66) * r, Vector2(1.9, 0.22) * r), colour)
		"science":
			ci.draw_polyline(_shape(c, r, [-0.28, -0.9, -0.28, -0.2, -0.8, 0.75, -0.65, 0.92, 0.65, 0.92, 0.8, 0.75, 0.28, -0.2, 0.28, -0.9]), colour, w, true)
			ci.draw_line(c + Vector2(-0.45, -0.9) * r, c + Vector2(0.45, -0.9) * r, colour, w)
			_fill(ci, _shape(c, r, [-0.45, 0.3, 0.45, 0.3, 0.68, 0.8, -0.68, 0.8]), colour)
			ci.draw_circle(c + Vector2(0.05, 0.05) * r, r * 0.09, colour)
		"arts":
			ci.draw_line(c + Vector2(-0.3, 0.6) * r, c + Vector2(-0.3, -0.75) * r, colour, w)
			ci.draw_line(c + Vector2(0.72, 0.35) * r, c + Vector2(0.72, -0.95) * r, colour, w)
			_fill(ci, _shape(c, r, [-0.38, -0.8, 0.8, -1.0, 0.8, -0.62, -0.38, -0.42]), colour)
			ci.draw_circle(c + Vector2(-0.52, 0.62) * r, r * 0.3, colour, true, -1.0, true)
			ci.draw_circle(c + Vector2(0.5, 0.38) * r, r * 0.3, colour, true, -1.0, true)
		"inventions":
			var hub := c + Vector2(0, -r * 0.2)
			ci.draw_circle(hub, r * 0.66, colour, true, -1.0, true)
			ci.draw_rect(Rect2(c + Vector2(-0.3, 0.3) * r, Vector2(0.6, 0.3) * r), colour)
			ci.draw_line(c + Vector2(-0.28, 0.72) * r, c + Vector2(0.28, 0.72) * r, colour, w)
			ci.draw_line(c + Vector2(-0.18, 0.93) * r, c + Vector2(0.18, 0.93) * r, colour, w)
			ci.draw_polyline(_shape(hub, r, [-0.28, -0.05, -0.12, 0.2, 0.0, -0.1, 0.12, 0.2, 0.28, -0.05]), back, w * 0.7, true)
		"logic":
			_fill(ci, _shape(c, r, [-0.8, -0.45, 0.45, -0.45, 0.45, 0.8, -0.8, 0.8]), colour)
			ci.draw_circle(c + Vector2(-0.17, -0.55) * r, r * 0.27, colour, true, -1.0, true)
			ci.draw_circle(c + Vector2(0.58, 0.17) * r, r * 0.27, colour, true, -1.0, true)
			ci.draw_circle(c + Vector2(-0.72, 0.17) * r, r * 0.24, back, true, -1.0, true)
		"france":
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 6.0) * r * 0.92)
			_fill(ci, pts, colour)
			ci.draw_line(c + Vector2(-0.42, -0.35) * r, c + Vector2(-0.42, 0.35) * r, Color("2740c0"), r * 0.3)
			ci.draw_line(c + Vector2(0, -0.35) * r, c + Vector2(0, 0.35) * r, Color.WHITE, r * 0.42)
			ci.draw_line(c + Vector2(0.42, -0.35) * r, c + Vector2(0.42, 0.35) * r, Color("d8253f"), r * 0.3)
		_:
			gem(ci, c, r * 0.9, colour)


static func gem(ci: CanvasItem, c: Vector2, r: float, colour: Color) -> void:
	_fill(ci, _shape(c, r, [-0.55, -0.7, 0.55, -0.7, 1.0, -0.15, 0.0, 0.95, -1.0, -0.15]), colour)
	_fill(ci, _shape(c, r, [-0.55, -0.7, 0.0, -0.15, -1.0, -0.15]), colour.lightened(0.3))
	_fill(ci, _shape(c, r, [0.55, -0.7, 0.0, -0.15, 1.0, -0.15]), colour.lightened(0.15))
	_fill(ci, _shape(c, r, [0.0, -0.15, 1.0, -0.15, 0.0, 0.95]), colour.darkened(0.2))


# ------------------------------------------------------------------- signs

## A sign for a button or a mark, in one colour, about `r` each way.
static func sign_(ci: CanvasItem, what: String, c: Vector2, r: float, colour: Color) -> void:
	var w := maxf(2.0, r * 0.24)
	match what:
		"play":
			_fill(ci, _shape(c, r, [-0.6, -0.85, 0.9, 0.0, -0.6, 0.85]), colour)
		"next":
			ci.draw_line(c + Vector2(-0.85, 0) * r, c + Vector2(0.6, 0) * r, colour, w, true)
			ci.draw_polyline(_shape(c, r, [0.1, -0.65, 0.8, 0.0, 0.1, 0.65]), colour, w, true)
		"back":
			ci.draw_line(c + Vector2(0.85, 0) * r, c + Vector2(-0.6, 0) * r, colour, w, true)
			ci.draw_polyline(_shape(c, r, [-0.1, -0.65, -0.8, 0.0, -0.1, 0.65]), colour, w, true)
		"pause":
			ci.draw_rect(Rect2(c + Vector2(-0.65, -0.8) * r, Vector2(0.45, 1.6) * r), colour)
			ci.draw_rect(Rect2(c + Vector2(0.2, -0.8) * r, Vector2(0.45, 1.6) * r), colour)
		"again":
			ci.draw_arc(c, r * 0.7, -PI * 0.35, PI * 1.3, 28, colour, w, true)
			var end := c + Vector2.from_angle(-PI * 0.35) * r * 0.7
			_fill(ci, PackedVector2Array([end + Vector2(-0.5, -0.1) * r, end + Vector2(0.25, -0.55) * r, end + Vector2(0.25, 0.3) * r]), colour)
		"tick":
			ci.draw_polyline(_shape(c, r, [-0.8, 0.05, -0.25, 0.62, 0.85, -0.62]), colour, w * 1.15, true)
		"cross":
			ci.draw_line(c + Vector2(-0.68, -0.68) * r, c + Vector2(0.68, 0.68) * r, colour, w * 1.15, true)
			ci.draw_line(c + Vector2(0.68, -0.68) * r, c + Vector2(-0.68, 0.68) * r, colour, w * 1.15, true)
		"clock", "time":
			ci.draw_arc(c, r * 0.82, 0, TAU, 32, colour, w * 0.8, true)
			ci.draw_line(c, c + Vector2(0, -0.55) * r, colour, w * 0.8, true)
			ci.draw_line(c, c + Vector2(0.4, 0.15) * r, colour, w * 0.8, true)
		"star":
			_fill(ci, star_points(c, r), colour)
		"star_off":
			var points := star_points(c, r * 0.9)
			points.append(points[0])
			ci.draw_polyline(points, colour, w * 0.6, true)
		"lock":
			ci.draw_rect(Rect2(c + Vector2(-0.65, -0.1) * r, Vector2(1.3, 0.95) * r), colour)
			ci.draw_arc(c + Vector2(0, -0.15) * r, r * 0.42, PI, TAU, 16, colour, w * 0.85, true)
		"sound":
			_fill(ci, _shape(c, r, [-0.9, -0.3, -0.5, -0.3, 0.0, -0.75, 0.0, 0.75, -0.5, 0.3, -0.9, 0.3]), colour)
			ci.draw_arc(c, r * 0.42, -0.8, 0.8, 12, colour, w * 0.7, true)
			ci.draw_arc(c, r * 0.8, -0.8, 0.8, 16, colour, w * 0.7, true)
		"calm":
			for i in 3:
				ci.draw_line(c + Vector2(-0.8 + i * 0.25, -0.5 + i * 0.5) * r, c + Vector2(0.8 - i * 0.1, -0.5 + i * 0.5) * r, colour, w * 0.75, true)
		"auto":
			_fill(ci, _shape(c, r, [-0.9, -0.65, 0.0, 0.0, -0.9, 0.65]), colour)
			_fill(ci, _shape(c, r, [0.0, -0.65, 0.9, 0.0, 0.0, 0.65]), colour)
		"settings":
			_gear(ci, c, r * 0.9, 8, 0.2, colour)
		"shows":
			for i in 9:
				ci.draw_rect(Rect2(c + Vector2(-0.85 + (i % 3) * 0.62, -0.85 + (i / 3) * 0.62) * r, Vector2(0.46, 0.46) * r), colour)
		"second":
			ci.draw_arc(c + Vector2(-0.15, -0.15) * r, r * 0.55, 0, TAU, 28, colour, w * 0.9, true)
			ci.draw_line(c + Vector2(0.28, 0.28) * r, c + Vector2(0.88, 0.88) * r, colour, w * 1.3, true)
		"know":
			for i in 3:
				ci.draw_rect(Rect2(c + Vector2(-0.85 + i * 0.62, 0.8 - [0.7, 1.6, 1.15][i]) * r, Vector2(0.45, [0.7, 1.6, 1.15][i]) * r), colour)
		"home":
			_fill(ci, _shape(c, r, [-0.95, 0.0, 0.0, -0.9, 0.95, 0.0]), colour)
			ci.draw_rect(Rect2(c + Vector2(-0.62, -0.05) * r, Vector2(1.24, 0.9) * r), colour)
		"half", "one", "first", "narrow":
			for i in 4:
				var faded := i in ([1, 3] if what == "half" else [3] if what == "one" else [1, 2, 3] if what == "first" else [0, 3])
				ci.draw_line(c + Vector2(-0.8, -0.72 + i * 0.48) * r, c + Vector2(0.8, -0.72 + i * 0.48) * r, Color(colour, 0.35) if faded else colour, w * 0.9)
		"look":
			var eye := PackedVector2Array()
			for i in 33:
				var a := TAU * i / 32.0
				eye.append(c + Vector2(cos(a), sin(a) * absf(sin(a)) * 0.62) * r * 0.95)
			ci.draw_polyline(eye, colour, w * 0.7, true)
			ci.draw_circle(c, r * 0.26, colour, true, -1.0, true)
		"swap":
			ci.draw_line(c + Vector2(-0.8, -0.38) * r, c + Vector2(0.5, -0.38) * r, colour, w * 0.85)
			_fill(ci, _shape(c, r, [0.35, -0.8, 0.95, -0.38, 0.35, 0.04]), colour)
			ci.draw_line(c + Vector2(0.8, 0.42) * r, c + Vector2(-0.5, 0.42) * r, colour, w * 0.85)
			_fill(ci, _shape(c, r, [-0.35, 0.0, -0.95, 0.42, -0.35, 0.84]), colour)
		"minus":
			ci.draw_line(c + Vector2(-0.7, 0) * r, c + Vector2(0.7, 0) * r, colour, w * 1.1)
		"plus":
			ci.draw_line(c + Vector2(-0.7, 0) * r, c + Vector2(0.7, 0) * r, colour, w * 1.1)
			ci.draw_line(c + Vector2(0, -0.7) * r, c + Vector2(0, 0.7) * r, colour, w * 1.1)
		"spark":
			_fill(ci, _shape(c, r, [0.0, -1.0, 0.24, -0.24, 1.0, 0.0, 0.24, 0.24, 0.0, 1.0, -0.24, 0.24, -1.0, 0.0, -0.24, -0.24]), colour)
		# One sign for each way of playing a show.
		"quiz", "quick":
			say(ci, "?", c, r * 2.1, colour)
		"truth", "gender":
			sign_(ci, "tick", c + Vector2(-0.45, -0.15) * r, r * 0.45, colour)
			sign_(ci, "cross", c + Vector2(0.52, 0.2) * r, r * 0.42, colour)
		"picture":
			ci.draw_rect(Rect2(c + Vector2(-0.88, -0.7) * r, Vector2(1.76, 1.4) * r), colour, false, w * 0.75)
			_fill(ci, _shape(c, r, [-0.7, 0.55, -0.2, -0.15, 0.1, 0.25, 0.3, 0.0, 0.7, 0.55]), colour)
			ci.draw_circle(c + Vector2(0.4, -0.3) * r, r * 0.14, colour)
		"order":
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-0.9 + i * 0.48, 0.8 - 0.4 * (i + 1)) * r, Vector2(0.36, 0.4 * (i + 1)) * r), colour)
		"odd":
			for i in 3:
				ci.draw_circle(c + Vector2([-0.5, 0.5, -0.5][i], [-0.5, -0.5, 0.5][i]) * r, r * 0.34, colour, true, -1.0, true)
			ci.draw_rect(Rect2(c + Vector2(0.18, 0.18) * r, Vector2(0.64, 0.64) * r), colour)
		"near":
			ci.draw_arc(c, r * 0.85, 0, TAU, 32, colour, w * 0.7, true)
			ci.draw_arc(c, r * 0.48, 0, TAU, 24, colour, w * 0.7, true)
			ci.draw_circle(c, r * 0.16, colour)
		"doors":
			ci.draw_rect(Rect2(c + Vector2(-0.6, -0.9) * r, Vector2(1.2, 1.8) * r), colour, false, w * 0.75)
			ci.draw_circle(c + Vector2(0.28, 0.05) * r, r * 0.13, colour)
		"two":
			sign_(ci, "tick", c + Vector2(-0.45, 0) * r, r * 0.45, colour)
			sign_(ci, "tick", c + Vector2(0.5, 0) * r, r * 0.45, colour)
		"clues":
			sign_(ci, "second", c, r, colour)
		"chain":
			ci.draw_arc(c + Vector2(-0.4, 0) * r, r * 0.42, 0, TAU, 24, colour, w * 0.8, true)
			ci.draw_arc(c + Vector2(0.4, 0) * r, r * 0.42, 0, TAU, 24, colour, w * 0.8, true)
		"missing", "spelling":
			ci.draw_line(c + Vector2(-0.9, 0.6) * r, c + Vector2(-0.4, 0.6) * r, Color(colour, 0.6), w)
			ci.draw_line(c + Vector2(-0.2, 0.6) * r, c + Vector2(0.9, 0.6) * r, colour, w)
			say(ci, "?" if what == "missing" else "é", c + Vector2(0.35, -0.2) * r, r * 1.3, colour)
		"sure":
			sign_(ci, "spark", c + Vector2(-0.4, 0.3) * r, r * 0.5, colour)
			sign_(ci, "spark", c + Vector2(0.4, -0.3) * r, r * 0.6, colour)
		"memory":
			sign_(ci, "look", c, r, colour)
		"slip":
			ci.draw_line(c + Vector2(-0.9, -0.35) * r, c + Vector2(0.9, -0.35) * r, Color(colour, 0.6), w)
			var wave := PackedVector2Array()
			for i in 25:
				wave.append(c + Vector2(-0.9 + 1.8 * i / 24.0, 0.4 + 0.18 * sin(i * PI / 3.0)) * r)
			ci.draw_polyline(wave, colour, w * 0.8, true)
		"mix":
			_fill(ci, _shape(c, r, [-0.9, 0.6, -0.95, -0.55, -0.4, 0.0, 0.0, -0.8, 0.4, 0.0, 0.95, -0.55, 0.9, 0.6]), colour)
			ci.draw_rect(Rect2(c + Vector2(-0.9, 0.7) * r, Vector2(1.8, 0.2) * r), colour)


# ------------------------------------------------------------------- Quill

## Quill, a cut gem with a face. `mood` is "ask", "glad" or "oops"; `t` is
## seconds, for blinking; a still picture is t = 0.
static func quill(ci: CanvasItem, c: Vector2, r: float, mood: String, t: float) -> void:
	var tone := Color("8d63f2")
	_fill(ci, _shape(c, r, [-0.5, -0.92, 0.5, -0.92, 0.98, -0.28, 0.0, 1.0, -0.98, -0.28]), tone)
	_fill(ci, _shape(c, r, [-0.5, -0.92, 0.5, -0.92, 0.36, -0.56, -0.36, -0.56]), Color("d8c6ff"))
	_fill(ci, _shape(c, r, [-0.5, -0.92, -0.36, -0.56, -0.62, -0.22, -0.98, -0.28]), Color("b697ff"))
	_fill(ci, _shape(c, r, [0.5, -0.92, 0.98, -0.28, 0.62, -0.22, 0.36, -0.56]), Color("a27cff"))
	_fill(ci, _shape(c, r, [0.62, -0.22, 0.98, -0.28, 0.0, 1.0, 0.0, 0.66]), Color("6a3fd0"))
	_fill(ci, _shape(c, r, [-0.62, -0.22, -0.98, -0.28, 0.0, 1.0, 0.0, 0.66]), Color("7a4fe0"))
	# A quill behind the ear.
	var tip := c + Vector2(0.5, -0.72) * r
	ci.draw_line(tip, tip + Vector2(0.42, -0.62) * r, PEARL, r * 0.05, true)
	_fill(ci, _shape(tip, r, [0.1, -0.12, 0.5, -0.92, 0.72, -0.86, 0.66, -0.4, 0.3, -0.12]), AQUA)
	_fill(ci, _shape(tip, r, [0.1, -0.12, 0.5, -0.92, 0.36, -0.42]), Color("a6fff0"))
	var blink := fposmod(t, 4.2) > 4.05
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(0.27 * side, -0.12) * r
		if mood == "glad":
			ci.draw_arc(eye + Vector2(0, 0.05) * r, r * 0.12, PI * 1.05, PI * 1.95, 12, INK, r * 0.075, true)
		elif blink:
			ci.draw_line(eye + Vector2(-0.11, 0) * r, eye + Vector2(0.11, 0) * r, INK, r * 0.06, true)
		else:
			ci.draw_circle(eye, r * 0.13, INK, true, -1.0, true)
			ci.draw_circle(eye + Vector2(0.04, -0.05) * r, r * 0.045, Color.WHITE, true, -1.0, true)
	if mood == "glad":
		var mouth := PackedVector2Array()
		for i in 13:
			mouth.append(c + Vector2(0, 0.14) * r + Vector2.from_angle(PI * i / 12.0) * r * 0.2)
		_fill(ci, mouth, INK)
	elif mood == "oops":
		ci.draw_arc(c + Vector2(0, 0.36) * r, r * 0.13, PI * 1.15, PI * 1.85, 12, INK, r * 0.06, true)
	else:
		ci.draw_arc(c + Vector2(0, 0.12) * r, r * 0.16, PI * 0.15, PI * 0.85, 12, INK, r * 0.06, true)
