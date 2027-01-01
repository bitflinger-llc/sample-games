extends RefCounted
## How the kiln looks: bricks, the arch, clay tiles, gems and the marks on
## them. Every colour has a mark or an outline of its own, so nothing is told
## by colour alone. Everything draws on the CanvasItem it is given.

const LOOKS := {
	"clay": {"wall": Color("2b1a17"), "brick": Color("8a4a30"), "mortar": Color("40231b"), "inside": Color("1a110f"), "line": Color(1, 0.8, 0.6, 0.13), "accent": Color("ffb86b"), "text": Color("fbeede"), "soft": Color("d9b99c"), "panel": Color("3a241d"), "fire": Color("ff7a2f")},
	"gems": {"wall": Color("171330"), "brick": Color("4a3f8c"), "mortar": Color("221c47"), "inside": Color("0e0b1c"), "line": Color(0.8, 0.8, 1, 0.13), "accent": Color("7ce0c3"), "text": Color("f0ecfa"), "soft": Color("b9b0e0"), "panel": Color("262049"), "fire": Color("7b4fe0")},
}


static func look(name: String) -> Dictionary:
	return LOOKS.get(name, LOOKS.clay)


static func rounded(ci: CanvasItem, box: Rect2, colour: Color, corner: float) -> void:
	corner = minf(corner, minf(box.size.x, box.size.y) / 2.0)
	var points := PackedVector2Array()
	for i in 4:
		var centre := Vector2(box.position.x + corner if i in [0, 3] else box.end.x - corner, box.position.y + corner if i < 2 else box.end.y - corner)
		for step in 4:
			points.append(centre + Vector2.from_angle(PI + i * PI / 2.0 + step * PI / 6.0) * corner)
	ci.draw_colored_polygon(points, colour)


## The wall behind everything, and a brick arch with a fire under the well.
static func kiln(ci: CanvasItem, size: Vector2, well: Rect2, theme: Dictionary, unit: float) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, size), theme.wall)
	var high := 26.0 * unit
	var wide := 62.0 * unit
	var y := 0.0
	var line := 0
	while y < size.y:
		var x := -wide / 2.0 if line % 2 == 1 else 0.0
		while x < size.x:
			var shade: float = 0.012 * float((line * 7 + int(x / wide) * 5) % 4)
			ci.draw_rect(Rect2(x + unit, y + unit, wide - 2.0 * unit, high - 2.0 * unit), theme.wall.lightened(0.02 + shade))
			x += wide
		y += high
		line += 1
	if well.size.x <= 0.0:
		return
	# A soft light from the fire, in rings, under the floor of the kiln.
	for i in 6:
		var glow: Color = theme.fire
		glow.a = 0.045
		ci.draw_circle(Vector2(well.get_center().x, well.end.y), well.size.x * (0.35 + i * 0.09), glow)
	var thick := 9.0 * unit
	rounded(ci, well.grow(thick), theme.mortar, thick)
	var length := 24.0 * unit
	for side in 4:
		var along := well.size.x + thick if side < 2 else well.size.y
		var count := maxi(1, int(along / length))
		for i in count:
			var from := along * i / count
			var brick := Rect2(from, 0, along / count - 1.5 * unit, thick - 2.5 * unit)
			var tone: Color = theme.brick.lightened(0.05 * ((i * 3 + side) % 3)).lerp(theme.fire, 0.35 if side == 1 else 0.0)
			match side:
				0: brick.position += well.position - Vector2(thick / 2.0, thick - unit)
				1: brick.position += Vector2(well.position.x - thick / 2.0, well.end.y + 1.5 * unit)
				2: brick = Rect2(well.position.x - thick + unit, well.position.y + from, thick - 2.5 * unit, along / count - 1.5 * unit)
				3: brick = Rect2(well.end.x + 1.5 * unit, well.position.y + from, thick - 2.5 * unit, along / count - 1.5 * unit)
			ci.draw_rect(brick, tone)
	ci.draw_rect(well, theme.inside)


static func grid_lines(ci: CanvasItem, well: Rect2, cols: int, rows: int, theme: Dictionary, unit: float) -> void:
	var cell := well.size.x / cols
	for x in range(1, cols):
		ci.draw_line(well.position + Vector2(x * cell, 0), well.position + Vector2(x * cell, well.size.y), theme.line, unit)
	for y in range(1, rows):
		ci.draw_line(well.position + Vector2(0, y * cell), well.position + Vector2(well.size.x, y * cell), theme.line, unit)


## One cell: `value` is as the kiln keeps it. `gems` picks jewels over clay.
static func cell(ci: CanvasItem, box: Rect2, value: int, palette: Array, gems: bool, wet := false, alpha := 1.0) -> void:
	var kind := value / 100
	var tint := value % 100
	var side := box.size.x
	var colour: Color = palette[tint % palette.size()]
	colour.a = alpha
	if kind == 3:
		_slag(ci, box, alpha)
		return
	if gems:
		_gem(ci, box, colour, tint)
		if kind == 1:
			ci.draw_arc(box.get_center(), side * 0.45, 0, TAU, 24, Color(1, 1, 1, alpha), side * 0.06)
			for i in 4:
				ci.draw_circle(box.get_center() + Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * side * 0.45, side * 0.06, Color(1, 1, 1, alpha))
		return
	var tile := box.grow(-side * 0.035)
	if kind == 2:
		_brick(ci, tile, alpha)
		return
	rounded(ci, tile, colour.darkened(0.35), side * 0.16)
	rounded(ci, Rect2(tile.position, tile.size - Vector2(0, side * 0.09)), colour, side * 0.16)
	ci.draw_rect(Rect2(tile.position + Vector2(side * 0.14, side * 0.05), Vector2(tile.size.x - side * 0.28, side * 0.06)), colour.lightened(0.35))
	_stamp(ci, box.get_center() + Vector2(0, -side * 0.01), side * 0.2, tint, colour.darkened(0.33))
	if kind == 1:
		var white := Color(1, 0.97, 0.9, alpha)
		var crack := PackedVector2Array()
		for spot in [[0.12, 0.2], [0.36, 0.34], [0.3, 0.52], [0.58, 0.55], [0.6, 0.74], [0.88, 0.84]]:
			crack.append(box.position + Vector2(spot[0], spot[1]) * side)
		ci.draw_polyline(crack, white, side * 0.07)
		ci.draw_line(crack[3], box.position + Vector2(0.82, 0.3) * side, white, side * 0.06)
		ci.draw_rect(tile, white, false, side * 0.05)
	if wet:
		var water := Color(0.6, 0.88, 1.0, 0.9 * alpha)
		ci.draw_rect(tile.grow(-side * 0.03), water, false, side * 0.05)
		var at := box.get_center()
		ci.draw_circle(at + Vector2(0, side * 0.07), side * 0.15, water)
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-side * 0.13, side * 0.01), at + Vector2(0, -side * 0.25), at + Vector2(side * 0.13, side * 0.01)]), water)


static func _brick(ci: CanvasItem, tile: Rect2, alpha: float) -> void:
	var side := tile.size.x
	ci.draw_rect(tile, Color(0.93, 0.8, 0.66, alpha))
	for i in 3:
		var y := tile.position.y + side * (0.06 + i * 0.31)
		var split := 0.35 if i % 2 == 0 else 0.62
		var red := Color(0.68, 0.22, 0.13, alpha)
		ci.draw_rect(Rect2(tile.position.x + side * 0.05, y, side * (split - 0.08), side * 0.26), red)
		ci.draw_rect(Rect2(tile.position.x + side * (split + 0.03), y, side * (0.92 - split), side * 0.26), red.lightened(0.08))


static func _slag(ci: CanvasItem, box: Rect2, alpha: float) -> void:
	var side := box.size.x
	var points := PackedVector2Array()
	for spot in [[0.14, 0.3], [0.4, 0.08], [0.76, 0.14], [0.94, 0.44], [0.86, 0.82], [0.52, 0.95], [0.16, 0.84], [0.05, 0.56]]:
		points.append(box.position + Vector2(spot[0], spot[1]) * side)
	ci.draw_colored_polygon(points, Color(0.36, 0.35, 0.4, alpha))
	ci.draw_colored_polygon(PackedVector2Array([points[0], points[1], points[2], box.get_center()]), Color(0.52, 0.51, 0.57, alpha))
	ci.draw_colored_polygon(PackedVector2Array([box.get_center(), points[4], points[5], points[6]]), Color(0.24, 0.23, 0.28, alpha))
	ci.draw_circle(box.position + Vector2(0.66, 0.4) * side, side * 0.07, Color(0.2, 0.19, 0.24, alpha))
	ci.draw_circle(box.position + Vector2(0.34, 0.62) * side, side * 0.05, Color(0.2, 0.19, 0.24, alpha))


## A mark pressed into the clay, one for each colour.
static func _stamp(ci: CanvasItem, at: Vector2, reach: float, which: int, ink: Color) -> void:
	var thick := reach * 0.42
	match which % 8:
		0: ci.draw_circle(at, reach * 0.75, ink)
		1: ci.draw_rect(Rect2(at - Vector2.ONE * reach * 0.8, Vector2.ONE * reach * 1.6), ink, false, thick)
		2:
			ci.draw_line(at - Vector2(reach, 0), at + Vector2(reach, 0), ink, thick)
			ci.draw_line(at - Vector2(0, reach), at + Vector2(0, reach), ink, thick)
		3: ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -reach), at + Vector2(reach, reach * 0.8), at + Vector2(-reach, reach * 0.8)]), ink)
		4: ci.draw_arc(at, reach * 0.8, 0, TAU, 16, ink, thick)
		5:
			for i in [-1, 1]:
				ci.draw_line(at + Vector2(-reach, i * reach * 0.5), at + Vector2(reach, i * reach * 0.5), ink, thick)
		6: ci.draw_polyline(PackedVector2Array([at + Vector2(-reach, reach * 0.5), at + Vector2(0, -reach * 0.6), at + Vector2(reach, reach * 0.5)]), ink, thick)
		7: ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)]), ink)


## A cut gem. Each colour has its own cut: round, square, triangle, kite,
## hexagon, star.
static func _gem(ci: CanvasItem, box: Rect2, colour: Color, which: int) -> void:
	var at := box.get_center()
	var reach := box.size.x * 0.43
	var rim := PackedVector2Array()
	match which % 6:
		0:
			for i in 10: rim.append(Vector2.from_angle(i * TAU / 10.0) * reach * 0.95)
		1:
			for spot in [[-0.55, -0.9], [0.55, -0.9], [0.9, -0.55], [0.9, 0.55], [0.55, 0.9], [-0.55, 0.9], [-0.9, 0.55], [-0.9, -0.55]]: rim.append(Vector2(spot[0], spot[1]) * reach)
		2:
			for spot in [[-0.14, -1.0], [0.14, -1.0], [1.02, 0.68], [0.88, 0.88], [-0.88, 0.88], [-1.02, 0.68]]: rim.append(Vector2(spot[0], spot[1]) * reach)
		3:
			for spot in [[0, -1.1], [0.82, -0.1], [0, 1.1], [-0.82, -0.1]]: rim.append(Vector2(spot[0], spot[1]) * reach)
		4:
			for i in 6: rim.append(Vector2.from_angle(PI / 6.0 + i * TAU / 6.0) * reach)
		5:
			for i in 10: rim.append(Vector2.from_angle(-PI / 2.0 + i * TAU / 10.0) * reach * (1.08 if i % 2 == 0 else 0.6))
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var lit := (a + b).normalized().dot(Vector2(-0.5, -0.86))
		var tone := colour.lightened(0.4 * lit) if lit > 0.0 else colour.darkened(-0.45 * lit)
		tone.a = colour.a
		ci.draw_colored_polygon(PackedVector2Array([at + a, at + b, at + b * 0.55, at + a * 0.55]), tone)
	var table := PackedVector2Array()
	for spot in rim:
		table.append(at + spot * 0.57)
	ci.draw_colored_polygon(table, colour.lightened(0.16))
	ci.draw_circle(at + Vector2(-0.24, -0.26) * reach, reach * 0.11, Color(1, 1, 1, 0.8 * colour.a))


## The signs on buttons.
static func icon(ci: CanvasItem, name: String, at: Vector2, reach: float, ink: Color) -> void:
	var thick := reach * 0.28
	match name:
		"left", "right":
			var way := -1.0 if name == "left" else 1.0
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(way * reach * 0.8, 0), at + Vector2(-way * reach * 0.55, -reach * 0.85), at + Vector2(-way * reach * 0.55, reach * 0.85)]), ink)
		"down": ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, reach * 0.8), at + Vector2(-reach * 0.85, -reach * 0.5), at + Vector2(reach * 0.85, -reach * 0.5)]), ink)
		"drop":
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, reach * 0.5), at + Vector2(-reach * 0.8, -reach * 0.35), at + Vector2(reach * 0.8, -reach * 0.35)]), ink)
			ci.draw_rect(Rect2(at + Vector2(-reach * 0.22, -reach), Vector2(reach * 0.44, reach * 0.7)), ink)
			ci.draw_rect(Rect2(at + Vector2(-reach * 0.85, reach * 0.65), Vector2(reach * 1.7, reach * 0.26)), ink)
		"turn":
			ci.draw_arc(at, reach * 0.7, -PI * 0.35, PI * 1.2, 20, ink, thick)
			var tip := at + Vector2.from_angle(-PI * 0.35) * reach * 0.7
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-reach * 0.62, -reach * 0.1), tip + Vector2(reach * 0.12, -reach * 0.5), tip + Vector2(reach * 0.12, reach * 0.42)]), ink)
		"pause":
			for way in [-1, 1]:
				ci.draw_rect(Rect2(at + Vector2(way * reach * 0.42 - reach * 0.2, -reach * 0.75), Vector2(reach * 0.4, reach * 1.5)), ink)
		"star":
			var points := PackedVector2Array()
			for i in 10:
				points.append(at + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * reach * (1.0 if i % 2 == 0 else 0.45))
			ci.draw_colored_polygon(points, ink)
		"tick": ci.draw_polyline(PackedVector2Array([at + Vector2(-reach * 0.7, 0), at + Vector2(-reach * 0.15, reach * 0.55), at + Vector2(reach * 0.75, -reach * 0.6)]), ink, thick * 1.2)
		"lock":
			ci.draw_arc(at + Vector2(0, -reach * 0.1), reach * 0.45, PI, TAU, 12, ink, thick)
			ci.draw_rect(Rect2(at + Vector2(-reach * 0.7, -reach * 0.1), Vector2(reach * 1.4, reach)), ink)
