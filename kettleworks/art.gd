extends RefCounted
## Everything drawn in the works: kettles, leaves, people, trains and the
## places outside the window. Shapes only, so a palette rule recolours it all.

const SKINS := ["f3c9a5", "d99a6c", "9c6644", "6b4431", "f0d5bd", "c68863"]
const COATS := ["3f88c5", "d1495b", "66a182", "edae49", "8d6fd1", "e07a5f", "457b9d", "b56576"]


## A round enamel kettle with brass fittings, about 2 wide and 2 tall before
## `big`. `full` tints the window that shows what is in it.
static func kettle(on: Node, spot: Vector2, big: float, colour: Color, tea := Color.TRANSPARENT, full := 0.0, tilt := 0.0) -> void:
	on.at(spot, big, tilt)
	var brass: Color = on.tint.brass
	var dark := colour.darkened(0.35)
	# The spout and the handle are behind the body.
	on.draw_colored_polygon(PackedVector2Array([Vector2(0.55, 0.35), Vector2(0.95, -0.05), Vector2(1.12, -0.5), Vector2(1.36, -0.5), Vector2(1.22, 0.1), Vector2(0.8, 0.62)]), dark)
	on.draw_line(Vector2(1.08, -0.5), Vector2(1.42, -0.5), brass, 0.1)
	on.draw_arc(Vector2(0, -0.55), 0.62, PI * 1.02, PI * 1.98, 16, brass.darkened(0.25), 0.16)
	on.draw_arc(Vector2(0, -0.57), 0.62, PI * 1.05, PI * 1.6, 12, brass, 0.09)
	on.draw_colored_polygon(_body(1.0), colour)
	on.draw_colored_polygon(_body(0.72, Vector2(-0.12, -0.02)), colour.lightened(0.09))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-0.82, 0.62), Vector2(0.82, 0.62), Vector2(0.72, 0.78), Vector2(-0.72, 0.78)]), brass.darkened(0.15))
	# The lid.
	on.draw_colored_polygon(PackedVector2Array([Vector2(-0.46, -0.52), Vector2(-0.3, -0.68), Vector2(0.3, -0.68), Vector2(0.46, -0.52)]), dark)
	on.draw_circle(Vector2(0, -0.76), 0.1, brass)
	# Light on the enamel.
	on.draw_arc(Vector2(0, 0.05), 0.76, PI * 1.08, PI * 1.38, 10, Color(1, 1, 1, 0.45), 0.09)
	if full > 0.0:
		on.draw_circle(Vector2(0.05, 0.16), 0.36, brass)
		on.draw_circle(Vector2(0.05, 0.16), 0.3, Color(0.1, 0.07, 0.12))
		var level := PackedVector2Array()
		var top := lerpf(0.3, -0.3, clampf(full, 0.0, 1.0))
		for i in 25:
			var point := Vector2.from_angle(i * TAU / 24.0) * 0.29
			level.append(Vector2(0.05, 0.16) + Vector2(point.x, maxf(point.y, top)))
		if full > 0.12:
			on.draw_colored_polygon(_clean(level), tea)
	on.plain()


static func _body(by: float, move := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 24:
		var turn := i * TAU / 24.0
		var point := Vector2(cos(turn) * 0.92, sin(turn) * 0.7 + 0.08)
		if point.y > 0.1:
			point.x *= 1.0 - (point.y - 0.1) * 0.12
		out.append(point * by + move)
	return out


## Points that sit on each other can't be filled in.
static func _clean(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		if out.is_empty() or out[-1].distance_to(point) > 0.01:
			out.append(point)
	if out.size() > 1 and out[0].distance_to(out[-1]) < 0.01:
		out.remove_at(out.size() - 1)
	return out


static func steam(on: Node, spot: Vector2, big: float, strong: float) -> void:
	var puff: Color = on.tint.ink if on.tint.ink.get_luminance() > 0.4 else Color("9fb0ba")
	for i in 3:
		var age := fposmod(on.clock * 0.7 + i / 3.0, 1.0)
		var drift := sin((age + i) * 5.0) * 0.18
		on.draw_circle(spot + Vector2(drift + age * 0.25, -age * 1.1) * big, (0.1 + age * 0.17) * big, Color(puff, minf(0.8, (1.0 - age) * 0.35 * strong)))


static func flame(on: Node, spot: Vector2, wide: float) -> void:
	for i in 5:
		var x := (i - 2) * wide * 0.2
		var tall := wide * (0.2 + 0.06 * sin(on.clock * 13.0 + i * 2.1))
		for part in [[1.0, Color("4f8fe8")], [0.55, Color("ffd27a")]]:
			on.draw_colored_polygon(PackedVector2Array([spot + Vector2(x - wide * 0.09 * part[0], 0), spot + Vector2(x, -tall * part[0]), spot + Vector2(x + wide * 0.09 * part[0], 0)]), part[1])


## A leaf's picture: each has its own shape as well as its own colour.
static func leaf(on: Node, kind: String, spot: Vector2, big: float, colour: Color) -> void:
	on.at(spot, big)
	match kind:
		"mint":
			for side in [-1.0, 1.0]:
				_blade(on, Vector2(0, 0.55), Vector2(side * 0.6, -0.45), 0.36, colour)
			_blade(on, Vector2(0, 0.6), Vector2(0, -0.8), 0.34, colour.lightened(0.15))
		"berry":
			on.draw_line(Vector2(-0.35, 0.1), Vector2(0.1, -0.75), Color("5a8f4e"), 0.1)
			on.draw_line(Vector2(0.4, 0.2), Vector2(0.1, -0.75), Color("5a8f4e"), 0.1)
			for part in [Vector2(-0.38, 0.28), Vector2(0.42, 0.34), Vector2(0.03, -0.05)]:
				on.draw_circle(part, 0.36, colour)
				on.draw_circle(part + Vector2(-0.12, -0.12), 0.09, Color(1, 1, 1, 0.6))
		"ginger":
			for part in [[Vector2(0, 0.12), 0.42], [Vector2(-0.5, 0.0), 0.28], [Vector2(0.5, 0.22), 0.27], [Vector2(0.2, -0.45), 0.26]]:
				on.draw_circle(part[0], part[1], colour)
			for part in [Vector2(-0.3, 0.1), Vector2(0.18, -0.15), Vector2(0.3, 0.3)]:
				on.draw_line(part + Vector2(-0.1, -0.05), part + Vector2(0.1, 0.05), colour.darkened(0.4), 0.06)
		"flower":
			for i in 6:
				on.draw_circle(Vector2.from_angle(i * TAU / 6.0) * 0.45, 0.3, colour)
			on.draw_circle(Vector2.ZERO, 0.26, Color("ffe08a"))
		"green":
			_blade(on, Vector2(-0.55, 0.6), Vector2(0.55, -0.7), 0.6, colour)
			on.draw_line(Vector2(-0.6, 0.66), Vector2(0.4, -0.52), colour.darkened(0.4), 0.07)
		_:
			for i in 3:
				var away := Vector2.from_angle(-0.9 + i * 0.75) * 0.75
				_blade(on, -away + Vector2(0, 0.1 * i), away, 0.42, colour.lightened(0.14 * i))
	on.plain()


static func _blade(on: Node, from: Vector2, to: Vector2, wide: float, colour: Color) -> void:
	var side := (to - from).orthogonal().normalized() * wide * 0.5
	on.draw_colored_polygon(PackedVector2Array([from, from.lerp(to, 0.3) + side, from.lerp(to, 0.65) + side * 0.8, to, from.lerp(to, 0.65) - side * 0.8, from.lerp(to, 0.3) - side]), colour)


## A guest: the seed says who. `mood` runs from 1 for glad to 0 for cross.
static func guest(on: Node, spot: Vector2, big: float, seed_of: int, mood: float, furry := false) -> void:
	on.at(spot, big)
	var skin := Color(SKINS[seed_of % SKINS.size()])
	var coat := Color(COATS[(seed_of / 3) % COATS.size()])
	if furry:
		skin = Color(["b5835a", "e8d3b0", "8a8f98", "e09f5a"][seed_of % 4])
		for side in [-0.5, 0.5]:
			on.draw_circle(Vector2(side, -0.62), 0.24, skin)
			on.draw_circle(Vector2(side, -0.62), 0.13, skin.lightened(0.35))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-0.85, 1.05), Vector2(-0.6, 0.55), Vector2(0.6, 0.55), Vector2(0.85, 1.05)]), coat)
	on.draw_circle(Vector2.ZERO, 0.68, skin)
	if furry:
		on.draw_circle(Vector2(0, 0.22), 0.3, skin.lightened(0.35))
		on.draw_circle(Vector2(0, 0.1), 0.1, Color("3a2a2a"))
	else:
		_hair(on, seed_of, coat)
	for side in [-0.25, 0.25]:
		on.draw_circle(Vector2(side, -0.02), 0.085, Color("2a2030"))
	var bend := lerpf(-0.16, 0.16, clampf(mood * 1.3, 0.0, 1.0))
	on.draw_polyline(PackedVector2Array([Vector2(-0.22, 0.34 - bend * 0.5), Vector2(0, 0.34 + bend * 0.6), Vector2(0.22, 0.34 - bend * 0.5)]), Color("7a3b3b"), 0.08)
	on.plain()


static func _hair(on: Node, seed_of: int, coat: Color) -> void:
	var hair := Color(["3b2a20", "8a5a2b", "c9c4bd", "1f1a24", "b5482f"][(seed_of / 5) % 5])
	var cap := PackedVector2Array()
	for i in 11:
		cap.append(Vector2.from_angle(PI + i * PI / 10.0) * 0.72 + Vector2(0, -0.12))
	on.draw_colored_polygon(cap, hair)
	match seed_of % 5:
		0: # a flat cap
			on.draw_colored_polygon(PackedVector2Array([Vector2(-0.8, -0.3), Vector2(-0.6, -0.78), Vector2(0.5, -0.82), Vector2(0.95, -0.3)]), coat.darkened(0.2))
		1: # a bun
			on.draw_circle(Vector2(0, -0.88), 0.27, hair)
		2: # a top hat
			on.draw_rect(Rect2(-0.42, -1.25, 0.84, 0.75), coat.darkened(0.45))
			on.draw_rect(Rect2(-0.78, -0.58, 1.56, 0.14), coat.darkened(0.45))
		3: # a scarf over the hair
			on.draw_arc(Vector2(0, -0.05), 0.72, PI * 0.95, PI * 2.05, 16, coat, 0.2)
		_:
			for side in [-0.66, 0.66]:
				on.draw_circle(Vector2(side, 0.1), 0.2, hair)


static func star(on: Node, spot: Vector2, big: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(spot + Vector2.from_angle(-PI / 2 + i * PI / 5.0) * big * (1.0 if i % 2 == 0 else 0.45))
	on.draw_colored_polygon(points, colour)


static func coin(on: Node, spot: Vector2, big: float) -> void:
	on.draw_circle(spot, big, Color("d9962e"))
	on.draw_circle(spot, big * 0.78, Color("ffd36e"))
	on.draw_line(spot + Vector2(0, -big * 0.4), spot + Vector2(0, big * 0.4), Color("b87a1e"), big * 0.26)


static func cup(on: Node, spot: Vector2, big: float, tea: Color) -> void:
	on.at(spot, big)
	on.draw_arc(Vector2(0.6, 0.0), 0.3, -PI * 0.5, PI * 0.5, 10, Color("e9e2d6"), 0.14)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-0.65, -0.4), Vector2(0.65, -0.4), Vector2(0.45, 0.45), Vector2(-0.45, 0.45)]), Color("f6f0e4"))
	on.draw_rect(Rect2(-0.6, -0.4, 1.2, 0.2), tea)
	on.draw_rect(Rect2(-0.8, 0.45, 1.6, 0.13), Color("e9e2d6"))
	on.plain()


static func train(on: Node, rect: Rect2, colour: Color, steaming: bool) -> void:
	var floor_y := rect.end.y
	var tall := rect.size.y
	var left := rect.position.x
	on.box(Rect2(left, floor_y - tall * 0.62, rect.size.x * 0.62, tall * 0.42), colour, Color.TRANSPARENT, 1.0, 8)
	on.draw_rect(Rect2(left + rect.size.x * 0.6, floor_y - tall * 0.92, rect.size.x * 0.3, tall * 0.72), colour.darkened(0.2))
	on.draw_rect(Rect2(left + rect.size.x * 0.66, floor_y - tall * 0.82, rect.size.x * 0.16, tall * 0.25), Color("ffe2a0"))
	on.draw_rect(Rect2(left + rect.size.x * 0.1, floor_y - tall * 0.86, rect.size.x * 0.09, tall * 0.26), on.tint.brass)
	for i in 4:
		var hub := Vector2(left + rect.size.x * (0.12 + i * 0.22), floor_y - tall * 0.12)
		on.draw_circle(hub, tall * 0.13, Color("241c28"))
		on.draw_circle(hub, tall * 0.06, on.tint.brass)
	if steaming:
		steam(on, Vector2(left + rect.size.x * 0.145, floor_y - tall * 0.88), tall * 0.5, 1.6)


## The view outside, drawn once by a node of its own.
static func place(on: Node, rect: Rect2, where: String, day: bool) -> void:
	var skies := {"lane": ["3a2b5c", "a65a6e"], "market": ["35507a", "e09a6a"], "rail": ["26304f", "68628f"],
		"festival": ["1c1840", "5a3a7e"], "harbour": ["1d3b53", "7aa5a8"], "palace": ["2a1f4a", "c78a5a"], "meadow": ["7ec8e8", "fbe3b0"], "works": ["221a38", "4c3566"]}
	var sky: Array = skies.get(where, skies.works)
	var high := Color(sky[0])
	var low := Color(sky[1])
	if day:
		high = high.lerp(Color("8fd0ee"), 0.75)
		low = low.lerp(Color("fff0cf"), 0.75)
	on.draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), PackedColorArray([high, high, low, low]))
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(where)
	if not day:
		for i in 26:
			on.draw_circle(rect.position + Vector2(dice.randf() * rect.size.x, dice.randf() * rect.size.y * 0.5), dice.randf_range(0.5, 1.2), Color(1, 1, 1, dice.randf_range(0.2, 0.7)))
	var far := high.lerp(Color("201830"), 0.45) if not day else Color("9cbfa8")
	var near := high.lerp(Color("150f20"), 0.7) if not day else Color("6f9d84")
	var lamp := Color("ffcf7a")
	var ground := rect.end.y
	var tall := rect.size.y
	for row in 2:
		var x := rect.position.x - 10.0
		var colour := far if row == 0 else near
		while x < rect.end.x:
			var wide := dice.randf_range(34, 62)
			var high_by := tall * dice.randf_range(0.36, 0.66) * (1.0 if row == 0 else 0.62)
			match where:
				"harbour":
					if row == 1:
						on.draw_rect(Rect2(x, ground - tall * 0.2, wide + 1, tall * 0.2), Color("2f6f86") if day else Color("173448"))
						on.draw_line(Vector2(x + 6, ground - tall * 0.12), Vector2(x + wide * 0.6, ground - tall * 0.12), Color(1, 1, 1, 0.25), 1.5)
						x += wide
						continue
					on.draw_line(Vector2(x + 10, ground), Vector2(x + 10, ground - high_by * 1.3), colour, 4)
					on.draw_line(Vector2(x + 10, ground - high_by * 1.3), Vector2(x + wide + 8, ground - high_by * 1.1), colour, 3)
					on.draw_line(Vector2(x + wide, ground - high_by * 1.12), Vector2(x + wide, ground - high_by * 0.7), colour, 1.5)
				"meadow":
					var hill := PackedVector2Array()
					for i in 9:
						hill.append(Vector2(x + wide * 1.6 * i / 8.0 - 20, ground - sin(i * PI / 8.0) * high_by * 0.7))
					on.draw_colored_polygon(hill, Color("8cc474") if row == 0 else Color("64a85a"))
				_:
					on.draw_rect(Rect2(x, ground - high_by, wide, high_by), colour)
					if where == "palace" and row == 0:
						on.draw_circle(Vector2(x + wide / 2, ground - high_by), wide * 0.36, colour)
						on.draw_line(Vector2(x + wide / 2, ground - high_by - wide * 0.3), Vector2(x + wide / 2, ground - high_by - wide * 0.7), lamp, 2)
					else:
						on.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, ground - high_by), Vector2(x + wide / 2, ground - high_by - wide * 0.38), Vector2(x + wide + 4, ground - high_by)]), colour.darkened(0.12))
					for i in 3:
						if dice.randf() < 0.7:
							var pane := Vector2(x + 6 + i * wide / 3.4, ground - high_by * dice.randf_range(0.5, 0.85))
							on.draw_rect(Rect2(pane, Vector2(6, 8)), Color(lamp, 0.85 if not day else 0.35))
			x += wide + (2.0 if where != "harbour" else 40.0)
	if where in ["festival", "market", "meadow"]:
		# Bunting, or lanterns at night.
		var last := rect.position + Vector2(0, tall * 0.12)
		var steps := maxi(4, int(rect.size.x / 34.0))
		for i in range(1, steps + 1):
			var next := Vector2(rect.position.x + rect.size.x * i / steps, rect.position.y + tall * (0.12 + 0.1 * sin(i * PI / 3.0)))
			on.draw_line(last, next, Color("f3e3c3", 0.7), 1.2)
			var paint := Color(COATS[i % COATS.size()]).lightened(0.15)
			if where == "festival" and not day:
				on.draw_circle(next + Vector2(0, 7), 11, Color(paint, 0.22))
				on.draw_circle(next + Vector2(0, 7), 6, paint)
			else:
				on.draw_colored_polygon(PackedVector2Array([next + Vector2(-7, 0), next + Vector2(7, 0), next + Vector2(0, 13)]), paint)
			last = next
	if where == "rail":
		on.draw_rect(Rect2(rect.position.x, ground - tall * 0.1, rect.size.x, 3), Color("9a8fa8"))
		var x := rect.position.x
		while x < rect.end.x:
			on.draw_rect(Rect2(x, ground - tall * 0.08, 6, tall * 0.08), Color("5d4a52"))
			x += 14
