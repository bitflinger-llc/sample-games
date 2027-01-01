extends RefCounted
## Hushwick's storybook brush: every picture in the house is drawn here, from
## squares and curves, on whichever Control is passed in. `s` is the size of
## one square on screen.

const INK := Color("120d1f")
const PEARL := Color("f0ecfa")
## The signs that tie a lever, plate or crystal to its door. Shape and colour
## both tell them apart.
const SIGN_COLOURS := [Color("f6b93b"), Color("5fd0ff"), Color("ff7fa8"), Color("8be36b"), Color("c9a2ff"), Color("ff9d4d")]
const SPINES := [Color("8c3b4a"), Color("3f6b7d"), Color("b0803a"), Color("5a4a8c"), Color("4b7a56"), Color("a45a3c")]


static func dots(on: Control, points: Array, colour: Color, radius: float) -> void:
	for at in points:
		on.draw_circle(at, radius, colour)


static func shape(on: Control, points: PackedVector2Array, colour: Color, edge := Color.TRANSPARENT, thick := 0.0) -> void:
	on.draw_colored_polygon(points, colour)
	if thick > 0.0:
		var ring := points.duplicate()
		ring.append(points[0])
		on.draw_polyline(ring, edge, thick, true)


static func ring(at: Vector2, sides: int, radius: float, turn := -PI / 2.0, inner := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := sides * (2 if inner > 0.0 else 1)
	for i in n:
		var far := radius if inner == 0.0 or i % 2 == 0 else radius * inner
		out.append(at + Vector2.from_angle(turn + TAU * i / n) * far)
	return out


## One of six signs. Lit ones are filled, the others only an outline. `not_`
## puts a bar across it: this one has to be off.
static func badge(on: Control, which: int, at: Vector2, r: float, lit: bool, not_ := false) -> void:
	var colour: Color = SIGN_COLOURS[which % 6]
	var points: PackedVector2Array
	match which % 6:
		0: points = ring(at, 14, r)
		1: points = ring(at, 3, r * 1.2)
		2: points = ring(at, 4, r * 1.2, PI / 4.0)
		3: points = ring(at, 5, r * 1.25, -PI / 2.0, 0.45)
		4: points = ring(at, 4, r * 1.25)
		_: points = ring(at, 6, r * 1.1)
	on.draw_circle(at, r * 1.5, Color(INK, 0.85))
	if lit:
		on.draw_colored_polygon(points, colour)
	points.append(points[0])
	on.draw_polyline(points, colour, maxf(1.5, r * 0.28), true)
	if not_:
		on.draw_line(at + Vector2(-r, r) * 1.15, at + Vector2(r, -r) * 1.15, PEARL, maxf(2.0, r * 0.36), true)


## The picture on a glyph stand. Each has its own outline.
static func glyph(on: Control, what: String, at: Vector2, r: float, colour: Color) -> void:
	var w := maxf(1.5, r * 0.16)
	match what:
		"moon":
			var points := PackedVector2Array()
			for i in 13: points.append(at + Vector2.from_angle(-PI * 0.6 + PI * 1.4 * i / 12.0 + 0.6) * r)
			for i in 13: points.append(at + Vector2(r * -0.42, r * -0.2) + Vector2.from_angle(PI * 0.8 + 0.55 - PI * 1.32 * i / 12.0) * r * 0.78)
			on.draw_polyline(points, colour, w, true)
		"star": on.draw_colored_polygon(ring(at, 5, r, -PI / 2.0, 0.42), colour)
		"owl":
			on.draw_arc(at + Vector2(0, r * 0.1), r * 0.85, 0, TAU, 24, colour, w, true)
			on.draw_circle(at + Vector2(-r * 0.36, -r * 0.1), r * 0.24, colour)
			on.draw_circle(at + Vector2(r * 0.36, -r * 0.1), r * 0.24, colour)
			on.draw_line(at + Vector2(-r * 0.7, -r * 0.5), at + Vector2(-r * 0.75, -r), colour, w, true)
			on.draw_line(at + Vector2(r * 0.7, -r * 0.5), at + Vector2(r * 0.75, -r), colour, w, true)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.14, r * 0.15), at + Vector2(r * 0.14, r * 0.15), at + Vector2(0, r * 0.45)]), colour)
		"key":
			on.draw_arc(at + Vector2(0, -r * 0.5), r * 0.4, 0, TAU, 18, colour, w, true)
			on.draw_line(at + Vector2(0, -r * 0.1), at + Vector2(0, r), colour, w, true)
			on.draw_line(at + Vector2(0, r * 0.9), at + Vector2(r * 0.42, r * 0.9), colour, w, true)
			on.draw_line(at + Vector2(0, r * 0.5), at + Vector2(r * 0.34, r * 0.5), colour, w, true)
		"bell":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.8, r * 0.55), at + Vector2(-r * 0.48, r * 0.2), at + Vector2(-r * 0.42, -r * 0.4), at + Vector2(0, -r * 0.85), at + Vector2(r * 0.42, -r * 0.4), at + Vector2(r * 0.48, r * 0.2), at + Vector2(r * 0.8, r * 0.55)]), colour)
			on.draw_circle(at + Vector2(0, r * 0.74), r * 0.19, colour)
		"fish":
			var body := PackedVector2Array()
			for i in 16: body.append(at + Vector2(cos(TAU * i / 16.0) * r * 0.72 - r * 0.18, sin(TAU * i / 16.0) * r * 0.42))
			on.draw_colored_polygon(body, colour)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(r * 0.4, 0), at + Vector2(r, -r * 0.48), at + Vector2(r, r * 0.48)]), colour)
		"candle":
			on.draw_rect(Rect2(at + Vector2(-r * 0.24, -r * 0.2), Vector2(r * 0.48, r * 1.1)), colour)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 0.22, -r * 0.48), at + Vector2(0, -r * 0.28), at + Vector2(-r * 0.22, -r * 0.48)]), colour)
		"crown":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.85, r * 0.6), at + Vector2(-r * 0.85, -r * 0.55), at + Vector2(-r * 0.4, 0), at + Vector2(0, -r * 0.8), at + Vector2(r * 0.4, 0), at + Vector2(r * 0.85, -r * 0.55), at + Vector2(r * 0.85, r * 0.6)]), colour)
		_: # a leaf
			var leaf := PackedVector2Array()
			for i in 9: leaf.append(at + Vector2(sin(PI * i / 8.0) * r * 0.55, -r + 2.0 * r * i / 8.0))
			for i in range(7, 0, -1): leaf.append(at + Vector2(-sin(PI * i / 8.0) * r * 0.55, -r + 2.0 * r * i / 8.0))
			on.draw_polyline(leaf + PackedVector2Array([leaf[0]]), colour, w, true)
			on.draw_line(at + Vector2(0, -r * 0.8), at + Vector2(0, r * 1.1), colour, w, true)


static func bookcase(on: Control, at: Vector2, s: float) -> void:
	var box := Rect2(at - Vector2(s, s) * 0.46, Vector2(s, s) * 0.92)
	on.draw_rect(Rect2(box.position + Vector2(s * 0.05, s * 0.08), box.size), Color(INK, 0.45))
	on.draw_rect(box, Color("6b4427"))
	on.draw_rect(Rect2(box.position, Vector2(box.size.x, s * 0.14)), Color("94633a"))
	for row in 2:
		var y := box.position.y + s * (0.2 + 0.36 * row)
		on.draw_rect(Rect2(box.position.x + s * 0.07, y, s * 0.78, s * 0.29), Color("2c1b12"))
		for i in 6:
			var tall := s * (0.2 + 0.06 * ((i * 5 + row * 3) % 3) / 2.0)
			on.draw_rect(Rect2(box.position.x + s * (0.09 + 0.125 * i), y + s * 0.29 - tall, s * 0.1, tall), SPINES[(i + row * 2) % 6])
	on.draw_rect(box, INK, false, maxf(1.5, s * 0.03))


static func lever(on: Control, at: Vector2, s: float, pulled: bool, which: int) -> void:
	on.draw_circle(at + Vector2(0, s * 0.2), s * 0.3, Color("4a3f5e"))
	on.draw_arc(at + Vector2(0, s * 0.2), s * 0.3, 0, TAU, 24, INK, s * 0.04, true)
	var tip := at + Vector2(s * (0.26 if pulled else -0.26), -s * 0.24)
	on.draw_line(at + Vector2(0, s * 0.2), tip, Color("c7b28a"), s * 0.1, true)
	badge(on, which, tip, s * 0.13, pulled)


static func plate(on: Control, at: Vector2, s: float, down: bool, which: int) -> void:
	var box := Rect2(at - Vector2(s, s) * 0.4, Vector2(s, s) * 0.8)
	on.draw_rect(box, Color("8d84a8") if not down else Color("5f5778"))
	on.draw_rect(box, INK, false, maxf(1.5, s * 0.05))
	on.draw_rect(box.grow(-s * 0.1), Color(PEARL, 0.35), false, maxf(1.0, s * 0.025))
	badge(on, which, at, s * 0.15, down)


static func mirror(on: Control, a: Vector2, b: Vector2, at: Vector2, s: float) -> void:
	on.draw_circle(at + Vector2(0, s * 0.06), s * 0.4, Color(INK, 0.5))
	on.draw_circle(at, s * 0.38, Color("5d4a35"))
	on.draw_arc(at, s * 0.38, 0, TAU, 28, Color("d8b46a"), s * 0.05, true)
	on.draw_line(a, b, Color("d8b46a"), s * 0.18, true)
	on.draw_line(a, b, Color("dff4ff"), s * 0.09, true)


static func lantern(on: Control, at: Vector2, s: float) -> void:
	on.draw_circle(at, s * 0.42, Color("33506b"))
	on.draw_circle(at, s * 0.3, Color("dff4ff"))
	glyph(on, "moon", at, s * 0.2, Color("33506b"))
	on.draw_arc(at, s * 0.42, 0, TAU, 28, Color("d8b46a"), s * 0.06, true)


static func crystal(on: Control, at: Vector2, s: float, lit: bool, which: int) -> void:
	if lit:
		on.draw_circle(at, s * 0.48, Color("bfeaff", 0.35))
	var gem := PackedVector2Array([at + Vector2(0, -s * 0.44), at + Vector2(s * 0.27, -s * 0.12), at + Vector2(s * 0.18, s * 0.36), at + Vector2(-s * 0.18, s * 0.36), at + Vector2(-s * 0.27, -s * 0.12)])
	shape(on, gem, Color("dff4ff") if lit else Color("56657e"), INK, s * 0.04)
	on.draw_line(gem[0], at + Vector2(0, s * 0.36), Color(INK, 0.3), s * 0.03)
	badge(on, which, at + Vector2(0, s * 0.05), s * 0.13, lit)


static func prism(on: Control, a: Vector2, b: Vector2, at: Vector2, s: float) -> void:
	shape(on, ring(at, 4, s * 0.44), Color("9fd8ff", 0.55), Color("dff4ff"), s * 0.05)
	on.draw_line(a, b, Color("ffffff"), s * 0.06, true)


static func stand(on: Control, what: String, at: Vector2, s: float, lit: bool) -> void:
	shape(on, PackedVector2Array([at + Vector2(-s * 0.32, s * 0.44), at + Vector2(-s * 0.4, -s * 0.4), at + Vector2(s * 0.4, -s * 0.4), at + Vector2(s * 0.32, s * 0.44)]), Color("6d5bb0") if lit else Color("3d3458"), Color("d8b46a") if lit else INK, s * 0.045)
	glyph(on, what, at, s * 0.26, Color("fff3c4") if lit else Color("b9aee0"))


static func book(on: Control, at: Vector2, s: float) -> void:
	on.draw_rect(Rect2(at + Vector2(-s * 0.08, 0), Vector2(s * 0.16, s * 0.44)), Color("6b4427"))
	shape(on, PackedVector2Array([at + Vector2(0, -s * 0.12), at + Vector2(-s * 0.4, -s * 0.26), at + Vector2(-s * 0.4, s * 0.12), at + Vector2(0, s * 0.24)]), Color("f3e6c4"), INK, s * 0.035)
	shape(on, PackedVector2Array([at + Vector2(0, -s * 0.12), at + Vector2(s * 0.4, -s * 0.26), at + Vector2(s * 0.4, s * 0.12), at + Vector2(0, s * 0.24)]), Color("e4d3a6"), INK, s * 0.035)
	for i in 3:
		on.draw_line(at + Vector2(-s * 0.32, -s * (0.12 - 0.09 * i)), at + Vector2(-s * 0.09, -s * (0.03 - 0.09 * i)), Color(INK, 0.5), s * 0.025)


static func chime(on: Control, at: Vector2, s: float, ringing: float) -> void:
	on.draw_line(at + Vector2(-s * 0.34, -s * 0.36), at + Vector2(s * 0.34, -s * 0.36), Color("c7b28a"), s * 0.08, true)
	glyph(on, "bell", at + Vector2(sin(ringing * 24.0) * s * 0.08 * minf(1.0, ringing), s * 0.04), s * 0.36, Color("f6b93b"))


static func hourglass(on: Control, at: Vector2, s: float, full: float, which: int) -> void:
	var glass := PackedVector2Array([at + Vector2(-s * 0.28, -s * 0.4), at + Vector2(s * 0.28, -s * 0.4), at + Vector2(-s * 0.28, s * 0.4), at + Vector2(s * 0.28, s * 0.4)])
	on.draw_colored_polygon(PackedVector2Array([glass[0], glass[1], at]), Color("dff4ff", 0.25))
	on.draw_colored_polygon(PackedVector2Array([at, glass[3], glass[2]]), Color("dff4ff", 0.25))
	if full > 0.0:
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(-s * 0.26 * full, -s * 0.36 * full), at + Vector2(s * 0.26 * full, -s * 0.36 * full), at]), Color("f6b93b"))
	on.draw_polyline(PackedVector2Array([glass[0], glass[1], glass[2], glass[3], glass[0]]), Color("d8b46a"), s * 0.06, true)
	badge(on, which, at + Vector2(0, s * 0.3), s * 0.12, full > 0.0)


static func looking_glass(on: Control, at: Vector2, s: float, which: int, clock: float) -> void:
	var tint: Color = SIGN_COLOURS[(which + 1) % 6]
	on.draw_circle(at, s * 0.42, Color(tint, 0.25))
	for i in 3:
		on.draw_arc(at, s * (0.14 + 0.11 * i), clock * (1.0 + i * 0.4) + i, clock * (1.0 + i * 0.4) + i + PI * 1.3, 20, tint, s * 0.05, true)
	for i in which + 1:
		on.draw_circle(at + Vector2((i - which / 2.0) * s * 0.18, s * 0.4), s * 0.06, PEARL)


static func rune(on: Control, at: Vector2, s: float, which: int, clock: float) -> void:
	badge(on, which, at + Vector2(0, sin(clock * 2.0) * s * 0.05), s * 0.2, true)


static func page(on: Control, at: Vector2, s: float, clock: float, colour: Color) -> void:
	on.draw_circle(at, s * (0.44 + 0.05 * sin(clock * 3.0)), Color(colour, 0.22))
	on.draw_set_transform(at, sin(clock * 1.4) * 0.12)
	on.draw_rect(Rect2(-s * 0.23, -s * 0.3, s * 0.46, s * 0.6), colour)
	on.draw_rect(Rect2(-s * 0.23, -s * 0.3, s * 0.46, s * 0.6), INK, false, maxf(1.5, s * 0.03))
	for i in 4:
		on.draw_line(Vector2(-s * 0.15, -s * (0.18 - 0.11 * i)), Vector2(s * (0.15 if i < 3 else 0.03), -s * (0.18 - 0.11 * i)), Color(INK, 0.65), maxf(1.0, s * 0.035))
	on.draw_set_transform(Vector2.ZERO)


static func moth(on: Control, at: Vector2, s: float, clock: float) -> void:
	var flap := 0.55 + 0.45 * absf(sin(clock * 5.0))
	at += Vector2(sin(clock * 1.3), cos(clock * 1.7)) * s * 0.07
	on.draw_circle(at, s * 0.36, Color("dff4ff", 0.16))
	for side: float in [-1.0, 1.0]:
		shape(on, PackedVector2Array([at, at + Vector2(side * s * 0.34 * flap, -s * 0.28), at + Vector2(side * s * 0.3 * flap, s * 0.02)]), Color("dff4ff"), INK, s * 0.02)
		shape(on, PackedVector2Array([at, at + Vector2(side * s * 0.24 * flap, s * 0.06), at + Vector2(side * s * 0.16 * flap, s * 0.26)]), Color("b4c9ef"), INK, s * 0.02)
	on.draw_line(at + Vector2(0, -s * 0.16), at + Vector2(0, s * 0.18), INK, s * 0.07, true)


## A clockwork lamp-keeper: brass belly, tall hat, two round eyes.
static func warden(on: Control, at: Vector2, s: float, facing: Vector2, colour: Color, mood: String, clock: float) -> void:
	var bob := sin(clock * 7.0) * s * 0.02
	on.draw_circle(at + Vector2(0, s * 0.22), s * 0.27, Color(INK, 0.4))
	at.y += bob
	on.draw_circle(at, s * 0.31, colour)
	on.draw_arc(at, s * 0.31, 0, TAU, 28, INK, s * 0.045, true)
	on.draw_circle(at + Vector2(0, s * 0.13), s * 0.13, Color("f6b93b"))
	on.draw_rect(Rect2(at + Vector2(-s * 0.3, -s * 0.24), Vector2(s * 0.6, s * 0.08)), INK)
	on.draw_rect(Rect2(at + Vector2(-s * 0.17, -s * 0.52), Vector2(s * 0.34, s * 0.3)), colour.darkened(0.45))
	on.draw_rect(Rect2(at + Vector2(-s * 0.17, -s * 0.33), Vector2(s * 0.34, s * 0.07)), Color("f6b93b"))
	var look := facing * s * 0.045
	for side: float in [-1.0, 1.0]:
		on.draw_circle(at + Vector2(side * s * 0.12, -s * 0.07), s * 0.085, PEARL)
		on.draw_circle(at + Vector2(side * s * 0.12, -s * 0.07) + look, s * 0.045, INK)
	var lamp := at + facing * s * 0.4
	on.draw_circle(lamp, s * 0.12, Color("fff3c4"))
	on.draw_arc(lamp, s * 0.12, 0, TAU, 16, INK, s * 0.035, true)
	if mood != "":
		var up := at + Vector2(0, -s * 0.82)
		on.draw_circle(up, s * 0.24, INK)
		on.draw_arc(up, s * 0.24, 0, TAU, 20, PEARL, s * 0.03, true)
		var size := int(s * 0.38)
		on.draw_string(ThemeDB.fallback_font, up + Vector2(-s * 0.2, size * 0.36), mood, HORIZONTAL_ALIGNMENT_CENTER, s * 0.4, size, PEARL)


## You: a small hood with two ears and a tail.
static func thief(on: Control, at: Vector2, s: float, facing: Vector2, colour: Color, hidden: bool, stride: float) -> void:
	var cloak := colour.darkened(0.5) if hidden else colour
	on.draw_circle(at + Vector2(0, s * 0.16), s * 0.22, Color(INK, 0.4))
	var back := -facing
	on.draw_polyline(PackedVector2Array([at + back * s * 0.2, at + back * s * 0.36 + back.orthogonal() * sin(stride * 9.0) * s * 0.08, at + back * s * 0.46 + back.orthogonal() * sin(stride * 9.0 + 1.0) * s * 0.14]), Color("e9a7b8"), s * 0.05, true)
	for side: float in [-1.0, 1.0]:
		on.draw_circle(at + Vector2(side * s * 0.19, -s * 0.22), s * 0.12, cloak)
		on.draw_circle(at + Vector2(side * s * 0.19, -s * 0.22), s * 0.06, Color("e9a7b8"))
	on.draw_circle(at, s * 0.27, cloak)
	on.draw_arc(at, s * 0.27, 0, TAU, 26, INK, s * 0.04, true)
	var face := at + facing * s * 0.09
	on.draw_circle(face, s * 0.16, Color("f7e3c8") if not hidden else Color("a8988a"))
	var side_way := facing.orthogonal()
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = face + side_way * side * s * 0.065 + facing * s * 0.03
		if hidden:
			on.draw_line(eye - side_way * s * 0.03, eye + side_way * s * 0.03, INK, s * 0.03, true)
		else:
			on.draw_circle(eye, s * 0.032, INK)


## The little sign over your head while shadow hides you: a closed eye.
static func closed_eye(on: Control, at: Vector2, s: float) -> void:
	on.draw_circle(at, s * 0.2, Color(INK, 0.85))
	on.draw_arc(at + Vector2(0, -s * 0.05), s * 0.12, 0.3, PI - 0.3, 12, PEARL, s * 0.035, true)
	for i in 3:
		var way := Vector2.from_angle(PI * (0.25 + 0.25 * i))
		on.draw_line(at + Vector2(0, -s * 0.05) + way * s * 0.12, at + Vector2(0, -s * 0.05) + way * s * 0.17, PEARL, s * 0.03)


static func star(on: Control, at: Vector2, r: float, got: bool) -> void:
	var points := ring(at, 5, r, -PI / 2.0, 0.45)
	if got:
		on.draw_colored_polygon(points, Color("f6b93b"))
	points.append(points[0])
	on.draw_polyline(points, Color("f6b93b") if got else Color("8d84a8"), maxf(1.5, r * 0.14), true)
