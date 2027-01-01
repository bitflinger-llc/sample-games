extends RefCounted
## Draws what grows, in flat shapes. Every crop names a `look`, and each look
## has its own outline from sprout to harvest, so a plot can be told apart
## without its colour. A crop with no look gets a plain round one.

const WOOD := Color("b0763a")
const WHITE := Jewel.PEARL
const WATER := Color("5ab4ff")
const GOLD := Jewel.CITRINE

## One jewel for each season, for the edge of its card and the trees on the lane.
const SEASONS := {"spring": Jewel.AQUA, "summer": Jewel.CITRINE, "autumn": Jewel.RUBY, "winter": Color("8fb4ff")}


static func season(name_: String) -> Color:
	return SEASONS.get(name_, Jewel.AQUA)


static func oval(c: CanvasItem, at: Vector2, wide: float, high: float, colour: Color, turn := 0.0) -> void:
	var points := PackedVector2Array()
	var round_ := 14 if wide < 30.0 else 48
	for i in round_:
		var on := Vector2.from_angle(TAU * i / round_)
		points.append(at + Vector2(on.x * wide, on.y * high).rotated(turn))
	if wide > 0.2 and high > 0.2:
		c.draw_colored_polygon(points, colour)


static func leaf(c: CanvasItem, from: Vector2, to: Vector2, fat: float, colour: Color) -> void:
	var along := to - from
	oval(c, from + along / 2.0, along.length() / 2.0, fat, colour, along.angle())


static func star(c: CanvasItem, at: Vector2, big: float, on: bool, edge: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI / 2 + i * PI / 5.0) * big * (1.0 if i % 2 == 0 else 0.45))
	if on:
		c.draw_colored_polygon(points, GOLD)
	points.append(points[0])
	c.draw_polyline(points, edge, maxf(1.5, big * 0.12), true)


static func drop(c: CanvasItem, at: Vector2, big: float, colour: Color) -> void:
	c.draw_circle(at + Vector2(0, big * 0.3), big * 0.68, colour)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-big * 0.6, big * 0.05), at + Vector2(0, -big), at + Vector2(big * 0.6, big * 0.05)]), colour)


static func weather(c: CanvasItem, what: String, at: Vector2, big: float) -> void:
	match what:
		"rain":
			oval(c, at + Vector2(0, -big * 0.35), big * 0.85, big * 0.42, Color("a9b2d6"))
			c.draw_circle(at + Vector2(-big * 0.1, -big * 0.6), big * 0.42, Color("a9b2d6"))
			for x in [-0.45, 0.0, 0.45]:
				c.draw_line(at + Vector2(x, 0.25) * big, at + Vector2(x - 0.15, 0.8) * big, WATER, big * 0.18)
		"hot":
			for i in 8:
				var way := Vector2.from_angle(TAU * i / 8.0)
				c.draw_line(at + way * big * 0.65, at + way * big, Color("ff6a4a"), big * 0.18)
			c.draw_circle(at, big * 0.52, Color("ff6a4a"))
		"frost":
			for i in 3:
				var way := Vector2.from_angle(PI * i / 3.0 + PI / 6.0)
				c.draw_line(at - way * big * 0.9, at + way * big * 0.9, Color("8fe0ff"), big * 0.2)
				for side in [-1.0, 1.0]:
					var tip: Vector2 = at + way * big * 0.6 * side
					for turn in [-0.9, 0.9]:
						c.draw_line(tip, tip + way.rotated(turn) * big * 0.32 * side, Color("8fe0ff"), big * 0.14)
		"sun":
			c.draw_circle(at, big * 0.5, Jewel.CITRINE)
		_:
			c.draw_circle(at, big * 0.16, Color(Jewel.PEARL, 0.4))


## A plant standing in a plot. `at` is the middle of the plot, `s` its side,
## `grown` runs from 0 to 1, and at 1 it is ripe.
static func crop(c: CanvasItem, kind: Dictionary, at: Vector2, s: float, grown: float, leaf_colour: Color, sway := 0.0, big := 1.0) -> void:
	var colour := Color(str(kind.get("colour", "e3386b")))
	var ripe := grown >= 1.0
	var foot := at + Vector2(0, s * 0.26)
	var dark := leaf_colour.lightened(0.22)
	if grown <= 0.0:
		oval(c, foot, s * 0.17, s * 0.07, Color(0, 0, 0, 0.22))
		leaf(c, foot, foot + Vector2(-s * 0.09, -s * 0.11), s * 0.035, leaf_colour.lightened(0.3))
		leaf(c, foot, foot + Vector2(s * 0.09, -s * 0.13), s * 0.035, leaf_colour.lightened(0.3))
		return
	var g := lerpf(0.45, 1.0, grown)
	oval(c, foot + Vector2(0, s * 0.02), s * 0.27 * g, s * 0.07 * g, Color(0, 0, 0, 0.18))
	match str(kind.get("look", "")):
		"squash":
			for spot in [[-0.24, -0.02, 0.13], [0.22, -0.05, 0.14], [0.0, -0.2, 0.15], [-0.1, 0.02, 0.1]]:
				oval(c, foot + Vector2(spot[0], spot[1]) * s * g, spot[2] * s * g, spot[2] * s * g * 0.8, leaf_colour if spot[0] < 0.1 else dark)
			if grown > 0.45:
				var body := s * (0.19 if ripe else 0.09) * big
				var on := foot + Vector2(0.02, -0.08) * s
				for side in [-1.0, 1.0]:
					oval(c, on + Vector2(side * body * 0.5, 0), body * 0.7, body * 0.78, colour.darkened(0.12) if ripe else dark.lightened(0.2))
				oval(c, on, body * 0.62, body * 0.84, colour if ripe else dark.lightened(0.3))
				c.draw_line(on - Vector2(0, body * 0.75), on - Vector2(-body * 0.2, body * 1.15), dark, s * 0.04)
		"tree":
			var top := foot + Vector2(sway * s * 0.02, -s * 0.42 * g)
			c.draw_line(foot, top, WOOD, s * 0.075 * g)
			for spot in [[-0.17, 0.04, 0.16], [0.17, 0.05, 0.16], [0.0, -0.09, 0.2]]:
				c.draw_circle(top + Vector2(spot[0], spot[1]) * s * g, spot[2] * s * g, dark if spot[0] != 0.0 else leaf_colour)
			if ripe:
				for spot in [[-0.2, 0.06], [0.2, 0.08], [-0.05, -0.14], [0.08, 0.02], [-0.08, 0.1]]:
					c.draw_circle(top + Vector2(spot[0], spot[1]) * s, s * 0.062, colour)
					c.draw_circle(top + Vector2(spot[0] - 0.02, spot[1] - 0.02) * s, s * 0.018, WHITE)
		"leaf":
			for i in 7:
				var way := Vector2.from_angle(PI + PI * i / 6.0)
				leaf(c, foot, foot + Vector2(way.x * 0.33, way.y * 0.36) * s * g + Vector2(sway * s * 0.015, 0), s * 0.085 * g, colour.darkened(0.2) if i % 2 else colour)
			if ripe:
				for i in 3:
					leaf(c, foot, foot + Vector2((i - 1) * 0.13, -0.27) * s, s * 0.06, colour.lightened(0.28))
		"vine":
			for x in [-0.13, 0.13]:
				c.draw_line(foot + Vector2(x * s, 0), foot + Vector2(x * s * 0.6, -s * 0.6), WOOD, s * 0.035)
			var climbs := int(roundf(5 * g))
			for i in climbs:
				var side := -1.0 if i % 2 else 1.0
				var on := foot + Vector2(side * 0.05, -0.07 - i * 0.105) * s
				leaf(c, on, on + Vector2(side * 0.19, -0.05) * s, s * 0.055, leaf_colour if i % 2 else dark)
			if ripe:
				for spot in [[-0.17, -0.2], [0.16, -0.3], [-0.12, -0.42], [0.13, -0.12]]:
					var on := foot + Vector2(spot[0], spot[1]) * s
					leaf(c, on, on + Vector2(0.03, 0.17) * s, s * 0.042, colour)
		"flower":
			var top := foot + Vector2(sway * s * 0.03, -s * 0.5 * g)
			c.draw_line(foot, top, dark, s * 0.05)
			leaf(c, foot.lerp(top, 0.35), foot.lerp(top, 0.35) + Vector2(-0.17, -0.06) * s * g, s * 0.05, leaf_colour)
			leaf(c, foot.lerp(top, 0.5), foot.lerp(top, 0.5) + Vector2(0.17, -0.06) * s * g, s * 0.05, leaf_colour)
			if grown >= 0.4:
				var wide := s * (0.2 if ripe else 0.12)
				for i in 10:
					var way := Vector2.from_angle(TAU * i / 10.0)
					leaf(c, top + way * wide * 0.4, top + way * wide, wide * 0.24, colour)
				c.draw_circle(top, wide * 0.5, Color("6b3f22"))
			else:
				c.draw_circle(top, s * 0.06, leaf_colour)
		"spike":
			for i in 5:
				var tip := foot + Vector2((i - 2) * 0.1 + sway * 0.015, (-0.5 + absf(i - 2) * 0.05)) * s * g
				c.draw_line(foot + Vector2((i - 2) * s * 0.03, 0), tip, dark, s * 0.032)
				if grown > 0.4:
					leaf(c, tip + Vector2(0, s * 0.2 * g), tip, s * (0.045 if ripe else 0.025), colour if ripe else colour.lerp(leaf_colour, 0.6))
		"berry":
			for spot in [[-0.2, -0.08], [0.2, -0.08], [-0.1, -0.2], [0.1, -0.2], [0.0, -0.06]]:
				oval(c, foot + Vector2(spot[0], spot[1]) * s * g, s * 0.12 * g, s * 0.085 * g, leaf_colour if spot[0] <= 0.0 else dark)
			if ripe:
				for spot in [[-0.19, -0.02], [0.18, -0.03], [0.0, 0.0], [-0.06, -0.2]]:
					var on := foot + Vector2(spot[0], spot[1]) * s
					c.draw_circle(on, s * 0.07, colour)
					c.draw_colored_polygon(PackedVector2Array([on + Vector2(-0.066, 0.025) * s, on + Vector2(0.066, 0.025) * s, on + Vector2(0, 0.12) * s]), colour)
					leaf(c, on + Vector2(-0.05, -0.06) * s, on + Vector2(0.05, -0.06) * s, s * 0.022, dark.darkened(0.2))
			elif grown > 0.5:
				for spot in [[-0.16, -0.14], [0.12, -0.18]]:
					c.draw_circle(foot + Vector2(spot[0], spot[1]) * s, s * 0.045, WHITE)
					c.draw_circle(foot + Vector2(spot[0], spot[1]) * s, s * 0.018, GOLD)
		"cane":
			for side in [-1.0, 1.0]:
				var last := foot + Vector2(side * 0.04, 0) * s
				for i in range(1, 7):
					var t := i / 6.0
					var on := foot + Vector2(side * (0.04 + 0.2 * t * t), -0.62 * t + 0.18 * t * t * t) * s * g
					c.draw_line(last, on, WOOD.lightened(0.1), s * 0.03)
					if i > 1:
						leaf(c, on, on + Vector2(side * (0.1 if i % 2 else -0.1), -0.05) * s * g, s * 0.04, leaf_colour if i % 2 else dark)
					last = on
				if ripe:
					for spot in [[0.24, -0.38], [0.17, -0.25], [0.08, -0.45]]:
						var on := foot + Vector2(side * spot[0], spot[1]) * s
						for bit in [[-0.025, 0.0], [0.025, 0.0], [0.0, 0.04], [0.0, -0.03]]:
							c.draw_circle(on + Vector2(bit[0], bit[1]) * s, s * 0.036, colour if bit[1] >= 0.0 else colour.lightened(0.25))
		"bush":
			for spot in [[-0.17, -0.13, 0.16], [0.17, -0.13, 0.16], [0.0, -0.26, 0.19]]:
				c.draw_circle(foot + Vector2(spot[0], spot[1]) * s * g, spot[2] * s * g, dark if spot[0] != 0.0 else leaf_colour)
			if ripe:
				for spot in [[-0.2, -0.12], [-0.08, -0.05], [0.08, -0.14], [0.2, -0.1], [-0.08, -0.28], [0.08, -0.33]]:
					c.draw_circle(foot + Vector2(spot[0], spot[1]) * s, s * 0.052, colour)
					c.draw_circle(foot + Vector2(spot[0] - 0.015, spot[1] - 0.018) * s, s * 0.016, WHITE)
		_:
			# A root crop, or one nobody has drawn yet.
			var crown := foot + Vector2(0, -0.1 * s)
			for i in 5:
				var way := Vector2.from_angle(-PI / 2 + (i - 2) * 0.42)
				leaf(c, crown, crown + way * s * 0.36 * g + Vector2(sway * s * 0.02, 0), s * 0.055 * g, leaf_colour if i % 2 else dark)
			if grown > 0.45:
				var wide := s * (0.15 if ripe else 0.08)
				c.draw_colored_polygon(PackedVector2Array([crown + Vector2(-wide * 0.75, wide * 0.5), crown + Vector2(wide * 0.75, wide * 0.5), crown + Vector2(0, wide * 1.7)]), colour.lightened(0.55))
				c.draw_circle(crown + Vector2(0, wide * 0.3), wide, colour)
				c.draw_circle(crown + Vector2(-wide * 0.35, 0), wide * 0.22, colour.lightened(0.5))


static func tool(c: CanvasItem, name_: String, at: Vector2, s: float, time := 0.0) -> void:
	match name_:
		"trowel":
			c.draw_line(at + Vector2(0.26, -0.26) * s, at + Vector2(0.06, -0.06) * s, WOOD, s * 0.12)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(0.12, -0.02) * s, at + Vector2(0.02, -0.12) * s, at + Vector2(-0.22, 0.02) * s, at + Vector2(-0.3, 0.3) * s, at + Vector2(-0.02, 0.22) * s]), Color("b9c2dc"))
		"sprinkler":
			c.draw_line(at + Vector2(0, 0.3) * s, at + Vector2(0, -0.05) * s, Color("8f9cc0"), s * 0.09)
			oval(c, at + Vector2(0, 0.3) * s, s * 0.18, s * 0.06, Color("a9b6d8"))
			c.draw_line(at + Vector2(-0.16, -0.08) * s, at + Vector2(0.16, -0.08) * s, Color("a9b6d8"), s * 0.08)
			for i in 6:
				var t := fposmod(time * 0.7 + i / 6.0, 1.0)
				var side := -1.0 if i % 2 else 1.0
				drop(c, at + Vector2(side * (0.14 + 0.26 * t), -0.1 - 0.5 * t + 0.62 * t * t) * s, s * 0.05, WATER)
		"scarecrow":
			c.draw_line(at + Vector2(0, 0.36) * s, at + Vector2(0, -0.2) * s, WOOD, s * 0.06)
			c.draw_line(at + Vector2(-0.3, -0.06) * s, at + Vector2(0.3, -0.06) * s, WOOD, s * 0.05)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.24, -0.12) * s, at + Vector2(0.24, -0.12) * s, at + Vector2(0.15, 0.22) * s, at + Vector2(-0.15, 0.22) * s]), Jewel.RUBY)
			c.draw_circle(at + Vector2(0, -0.24) * s, s * 0.12, Color("f0d9a0"))
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.2, -0.29) * s, at + Vector2(0.2, -0.29) * s, at + Vector2(0.0, -0.5) * s]), Color("7a5a2c"))
			for x in [-0.04, 0.04]:
				c.draw_circle(at + Vector2(x, -0.24) * s, s * 0.018, Jewel.INK)
		"frame":
			var box := Rect2(at - Vector2(0.3, 0.26) * s, Vector2(0.6, 0.52) * s)
			c.draw_rect(box, Color(0.75, 0.92, 1.0, 0.45))
			c.draw_rect(box, WHITE, false, s * 0.05)
			c.draw_line(box.position + Vector2(box.size.x / 2.0, 0), box.position + Vector2(box.size.x / 2.0, box.size.y), WHITE, s * 0.04)
		"compost":
			oval(c, at + Vector2(0, 0.16) * s, s * 0.32, s * 0.12, Color("7a4a2c"))
			oval(c, at + Vector2(0, 0.04) * s, s * 0.2, s * 0.14, Color("94603a"))
			leaf(c, at + Vector2(0, -0.04) * s, at + Vector2(0.18, -0.26) * s, s * 0.05, Jewel.EMERALD.lightened(0.2))
			leaf(c, at + Vector2(0, -0.04) * s, at + Vector2(-0.12, -0.24) * s, s * 0.045, Jewel.EMERALD)
		"boots":
			for x in [-0.17, 0.12]:
				c.draw_rect(Rect2(at + Vector2(x - 0.08, -0.28) * s, Vector2(0.17, 0.42) * s), Jewel.EMERALD)
				oval(c, at + Vector2(x + 0.05, 0.17) * s, s * 0.15, s * 0.09, Jewel.EMERALD)
				c.draw_line(at + Vector2(x - 0.09, 0.25) * s, at + Vector2(x + 0.2, 0.25) * s, Jewel.INK, s * 0.045)


## The lane at night: hills under the jewel sky, a house and gate, and a garden
## that fills as the year goes on. `lit` is how many gardens are done, of `of`.
## Nothing that matters is drawn below `rest`, where the buttons are.
static func lane(c: CanvasItem, area: Rect2, rest: float, lit: int, of: int, time: float, kinds: Array, tint: Dictionary) -> void:
	var name_: String = ["spring", "summer", "autumn", "winter"][clampi(lit * 4 / maxi(of, 1), 0, 3)] if lit < of else "spring"
	var h := minf(rest - area.position.y, area.size.x)
	var ground := rest - h * 0.42
	c.draw_circle(Vector2(area.position.x + area.size.x * 0.84, ground - h * 0.36), h * 0.075, Jewel.CITRINE)
	for hill in [[0.15, 0.32], [0.95, 0.36], [0.55, 0.24]]:
		oval(c, Vector2(area.position.x + area.size.x * hill[0], ground + h * 0.12), area.size.x * 0.38, h * hill[1], Color("3b2a86") if hill[0] != 0.55 else Color("243c94"))
	c.draw_rect(Rect2(area.position.x, ground, area.size.x, area.end.y - ground + 1), tint.leaf.lerp(tint.back, 0.62))
	c.draw_rect(Rect2(area.position.x, ground, area.size.x, h * 0.012), tint.leaf)
	for tree in [0.06, 0.3, 0.72, 0.94]:
		var foot := Vector2(area.position.x + area.size.x * tree, ground + h * 0.015)
		c.draw_line(foot, foot - Vector2(0, h * 0.13), WOOD, h * 0.016)
		for spot in [[-0.035, -0.13], [0.035, -0.13], [0.0, -0.17]]:
			c.draw_circle(foot + Vector2(spot[0], spot[1]) * h, h * 0.05, season(name_).darkened(0.12 if spot[0] != 0.0 else 0.0))
	var home := Vector2(area.position.x + area.size.x * 0.5, ground)
	c.draw_rect(Rect2(home + Vector2(-0.1, -0.12) * h, Vector2(0.2, 0.13) * h), Jewel.AMETHYST)
	c.draw_colored_polygon(PackedVector2Array([home + Vector2(-0.125, -0.115) * h, home + Vector2(0, -0.215) * h, home + Vector2(0.125, -0.115) * h]), Jewel.RUBY)
	c.draw_rect(Rect2(home + Vector2(-0.018, -0.07) * h, Vector2(0.036, 0.08) * h), tint.back)
	for x in [-0.065, 0.04]:
		c.draw_rect(Rect2(home + Vector2(x, -0.085) * h, Vector2(0.03, 0.03) * h), GOLD if lit > 0 else tint.back)
	# One bed for each garden, planted once that garden is done.
	var rows := 2 if of > 4 else 1
	var each := ceili(of / float(rows))
	var wide := minf(area.size.x * 0.92 / each, h * 0.24)
	for i in of:
		var spot := Vector2(area.position.x + area.size.x / 2.0 + (i % each - (each - 1) / 2.0) * wide, ground + h * (0.12 + 0.19 * (i / each)))
		oval(c, spot, wide * 0.42, h * 0.05, tint.soil)
		if i < lit and not kinds.is_empty():
			for x in [-0.22, 0.22]:
				crop(c, kinds[i % kinds.size()], spot + Vector2(x * wide, -h * 0.045), h * 0.13, 1.0, tint.leaf, sin(time * 1.5 + i + x))
