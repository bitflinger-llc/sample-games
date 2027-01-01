extends Control
## Draws the ward: the moor and the road once, and what moves each frame.
## Upright, the map is turned on its side so the road runs down the screen and
## the stones stay big enough for a finger.

const Ward := preload("ward.gd")

var ward: Ward
var tint := {}
var point := 1.0
var area := Rect2()               # where the map may go
var calm := false                 # less motion
var picked := Vector2i(-9, -9)    # the stone that is touched
var ghost := ""                   # the lantern to be built there
var cursor := false               # keys are in use: show what is picked
var show_ways := true             # arrows where the next wave comes in

var _ground: Control
var _live: Control
var _glow: GradientTexture2D
var _time := 0.0
var _tall := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.85))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.4, Color(1, 1, 1, 0.28))
	_glow = GradientTexture2D.new()
	_glow.gradient = fade
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 96
	_glow.height = 96
	_ground = _sheet(_draw_ground)
	_live = _sheet(_draw_live)
	ward.changed.connect(_ground.queue_redraw)


func _sheet(how: Callable) -> Control:
	var sheet := Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.draw.connect(how)
	add_child(sheet)
	return sheet


func lay_out(room: Rect2, size_of_point: float) -> void:
	area = room
	point = size_of_point
	_tall = room.size.y > room.size.x
	_ground.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_live.queue_redraw()


func _span() -> Vector2:
	var wide := 1
	for row in ward.rows:
		wide = maxi(wide, str(row).length())
	return Vector2(wide, maxi(1, ward.rows.size()))


func turned() -> bool:
	return _tall and _span().x > _span().y


func cell() -> float:
	var span := _span()
	if turned():
		span = Vector2(span.y, span.x)
	return minf(area.size.x / span.x, area.size.y / span.y)


## From squares to the screen.
func seen(at: Vector2) -> Vector2:
	var span := _span()
	if turned():
		at = Vector2(at.y, at.x)
		span = Vector2(span.y, span.x)
	return area.get_center() + (at - span / 2.0) * cell()


## The stone a finger means: the nearest, if it is near enough.
func stone_at(where: Vector2) -> Vector2i:
	var best := Vector2i(-9, -9)
	var near := maxf(cell() * 0.75, 26.0 * point)
	for square in ward.stones:
		var far := seen(Vector2(square) + Vector2(0.5, 0.5)).distance_to(where)
		if far < near:
			near = far
			best = square
	return best


# --- The moor and the road ----------------------------------------------------

func _draw_ground() -> void:
	var on := _ground
	var one := cell()
	var moor: Color = tint.moor
	on.draw_rect(Rect2(Vector2.ZERO, size), moor)
	# A little moonlight behind the map.
	var moon := maxf(area.size.x, area.size.y) * 1.5
	on.draw_texture_rect(_glow, Rect2(area.get_center() - Vector2(moon, moon) / 2, Vector2(moon, moon)), false, Color(moor.lightened(0.35), 0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var span := _span()
	for y in int(span.y):
		for x in int(span.x):
			var here := Vector2(x, y) + Vector2(0.5, 0.5)
			var mark := ward.mark(Vector2i(x, y))
			var middle := seen(here)
			var jitter := Vector2(rng.randf_range(-0.28, 0.28), rng.randf_range(-0.28, 0.28)) * one
			var pick := rng.randf()
			if mark == "~":
				on.draw_circle(middle, one * 0.62, Color("16303f", 0.75))
				on.draw_arc(middle + jitter * 0.5, one * 0.2, PI * 1.1, PI * 1.9, 10, Color("6fb7ff", 0.28), 1.4 * point, true)
			elif mark == "t":
				_draw_tree(on, middle, one, rng.randf_range(0.85, 1.1))
			elif mark == "#" and pick < 0.7:
				for blade in 3:
					var foot := middle + jitter + Vector2((blade - 1) * one * 0.07, 0)
					on.draw_line(foot, foot + Vector2((blade - 1) * one * 0.05, -one * (0.12 + 0.05 * (blade % 2))), moor.lightened(0.13), 1.6 * point, true)
	# The road: a dark edge, the paving, and stones set in it.
	var road: Color = tint.road
	for pass_ in 2:
		for path in ward.roads:
			var line := PackedVector2Array()
			for at in path:
				line.append(seen(at))
			var wide := one * (0.86 if pass_ == 0 else 0.72)
			var paint := road.darkened(0.4) if pass_ == 0 else road
			if line.size() > 1:
				on.draw_polyline(line, paint, wide)
			for at in line:
				on.draw_circle(at, wide / 2, paint)
	rng.seed = 5
	for path in ward.roads:
		for at in path:
			for i in 3:
				var off := Vector2(rng.randf_range(-0.26, 0.26), rng.randf_range(-0.26, 0.26)) * one
				on.draw_circle(seen(at) + off, one * rng.randf_range(0.04, 0.075), road.lightened(0.1 if i % 2 == 0 else 0.05))
	# Light on the ground from every lantern.
	for square in ward.stones:
		var lantern: Variant = ward.stones[square]
		if lantern != null:
			var far: float = one * (1.25 + 0.2 * lantern.level)
			on.draw_texture_rect(_glow, Rect2(seen(lantern.at) - Vector2(far, far), Vector2(far, far) * 2), false, Color(lantern.colour(), 0.42))
	for square in ward.stones:
		_draw_stone(on, square)
	for path in ward.roads:
		_draw_gate(on, seen(path[-1]), one)
	for square in ward.stones:
		if ward.stones[square] != null:
			draw_lantern(on, seen(ward.stones[square].at) + Vector2(0, -one * 0.06), one, ward.stones[square].kind, ward.stones[square].level, ward.stones[square].branch != "")


func _draw_tree(on: Control, at: Vector2, one: float, tall: float) -> void:
	var leaf: Color = Color(tint.moor).lerp(Color("2c5a56"), 0.42)
	on.draw_rect(Rect2(at + Vector2(-one * 0.05, one * 0.12), Vector2(one * 0.1, one * 0.26)), Color("3a2a2e"))
	for i in 3:
		var wide := one * (0.36 - 0.08 * i) * tall
		var base := at + Vector2(0, one * (0.2 - 0.2 * i))
		on.draw_colored_polygon(PackedVector2Array([base + Vector2(-wide, 0), base + Vector2(wide, 0), base + Vector2(0, -one * 0.34 * tall)]), leaf.lightened(0.05 * i))


func _draw_stone(on: Control, square: Vector2i) -> void:
	var one := cell()
	var at := seen(Vector2(square) + Vector2(0.5, 0.5))
	var stone: Color = tint.stone
	if ward.high.has(square):
		on.draw_circle(at + Vector2(0, one * 0.1), one * 0.47, stone.darkened(0.55))
		on.draw_circle(at + Vector2(0, one * 0.03), one * 0.44, stone.darkened(0.25))
		on.draw_circle(at + Vector2(0, -one * 0.05), one * 0.38, stone.lightened(0.16))
		on.draw_arc(at + Vector2(0, -one * 0.05), one * 0.31, 0, TAU, 24, stone.lightened(0.45), 1.3 * point, true)
	else:
		on.draw_circle(at + Vector2(0, one * 0.06), one * 0.38, stone.darkened(0.5))
		on.draw_circle(at, one * 0.36, stone)
		on.draw_arc(at, one * 0.29, 0, TAU, 24, stone.lightened(0.2), 1.2 * point, true)


func _draw_gate(on: Control, at: Vector2, one: float) -> void:
	var wall: Color = Color(tint.gate).darkened(0.35)
	var warm := Color("ffcf7a")
	on.draw_texture_rect(_glow, Rect2(at - Vector2(one, one) * 1.3, Vector2(one, one) * 2.6), false, Color(warm, 0.6))
	for side in [-1, 1]:
		on.draw_rect(Rect2(at + Vector2(side * one * 0.36 - one * 0.1, -one * 0.36), Vector2(one * 0.2, one * 0.78)), wall)
		on.draw_rect(Rect2(at + Vector2(side * one * 0.36 - one * 0.14, -one * 0.44), Vector2(one * 0.28, one * 0.12)), Color(tint.gate))
	on.draw_arc(at + Vector2(0, -one * 0.1), one * 0.32, PI, TAU, 18, wall, one * 0.14, true)
	on.draw_circle(at + Vector2(0, one * 0.04), one * 0.2, warm)
	on.draw_rect(Rect2(at + Vector2(-one * 0.2, one * 0.04), Vector2(one * 0.4, one * 0.34)), warm)


## A lantern, each kind with a shape of its own so colour is never all there
## is. A kind this game doesn't know gets a plain round lamp.
func draw_lantern(on: Control, at: Vector2, one: float, kind: String, level := 1, branched := false) -> void:
	var facts := ward.facts_of(kind)
	var colour := Color(str(facts.get("colour", "f0ecfa")))
	var iron := Color("2a2030")
	var copper := Color("a86a4a")
	var core := colour.lerp(Color.WHITE, 0.55)
	var line := maxf(1.5, one * 0.045)
	match str(facts.get("look", "")):
		"spark":
			on.draw_line(at + Vector2(0, one * 0.34), at + Vector2(0, one * 0.12), copper, line * 1.8)
			on.draw_rect(Rect2(at + Vector2(-0.17, -0.2) * one, Vector2(0.34, 0.34) * one), iron)
			on.draw_rect(Rect2(at + Vector2(-0.12, -0.15) * one, Vector2(0.24, 0.24) * one), colour)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.23, -0.18) * one, at + Vector2(0.23, -0.18) * one, at + Vector2(0, -0.38) * one]), copper)
			on.draw_circle(at + Vector2(0, -0.03) * one, one * 0.07, core)
		"frost":
			for i in 3:
				var way := Vector2.from_angle(PI / 2 + i * PI / 3)
				on.draw_line(at - way * one * 0.33, at + way * one * 0.33, colour, line * 1.3, true)
				for end in [-1, 1]:
					var tip: Vector2 = at + way * one * 0.22 * end
					on.draw_line(tip, tip + (way * end).rotated(0.8) * one * 0.12, colour, line, true)
					on.draw_line(tip, tip + (way * end).rotated(-0.8) * one * 0.12, colour, line, true)
			on.draw_circle(at, one * 0.12, core)
		"flare":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.3, 0.02) * one, at + Vector2(0.3, 0.02) * one, at + Vector2(0.15, 0.3) * one, at + Vector2(-0.15, 0.3) * one]), copper)
			on.draw_rect(Rect2(at + Vector2(-0.32, -0.02) * one, Vector2(0.64, 0.08) * one), iron)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.23, -0.02) * one, at + Vector2(-0.17, -0.24) * one, at + Vector2(-0.07, -0.13) * one, at + Vector2(0.02, -0.42) * one, at + Vector2(0.1, -0.16) * one, at + Vector2(0.19, -0.26) * one, at + Vector2(0.23, -0.02) * one]), colour)
			on.draw_circle(at + Vector2(0.01, -0.08) * one, one * 0.09, core)
		"beacon":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.18, 0.34) * one, at + Vector2(0.18, 0.34) * one, at + Vector2(0.1, -0.12) * one, at + Vector2(-0.1, -0.12) * one]), Color(tint.gate).darkened(0.3))
			on.draw_circle(at + Vector2(0, -0.18) * one, one * 0.13, colour)
			on.draw_arc(at + Vector2(0, -0.18) * one, one * 0.23, 0, TAU, 20, colour, line, true)
			on.draw_circle(at + Vector2(0, -0.18) * one, one * 0.06, Color.WHITE)
		"arc":
			on.draw_line(at + Vector2(0, 0.34) * one, at + Vector2(0, 0.04) * one, copper, line * 2)
			on.draw_arc(at + Vector2(0, -0.1) * one, one * 0.2, 0, PI, 14, copper, line * 1.6, true)
			for side in [-1, 1]:
				on.draw_circle(at + Vector2(side * 0.2, -0.14) * one, one * 0.075, colour)
			on.draw_polyline(PackedVector2Array([at + Vector2(-0.2, -0.14) * one, at + Vector2(-0.07, -0.28) * one, at + Vector2(0.05, -0.12) * one, at + Vector2(0.2, -0.14) * one]), core, line, true)
		_:
			on.draw_circle(at, one * 0.28, iron)
			on.draw_circle(at, one * 0.22, colour)
			on.draw_circle(at, one * 0.09, core)
	if level > 1:
		for i in level:
			var pip := at + Vector2((i - (level - 1) / 2.0) * 0.17, 0.42) * one
			on.draw_circle(pip, one * 0.07, iron)
			if branched and i == level - 1:
				on.draw_colored_polygon(PackedVector2Array([pip + Vector2(0, -0.085) * one, pip + Vector2(0.085, 0) * one, pip + Vector2(0, 0.085) * one, pip + Vector2(-0.085, 0) * one]), Color.WHITE)
			else:
				on.draw_circle(pip, one * 0.048, colour)


# --- What moves -----------------------------------------------------------------

func _draw_live() -> void:
	var on := _live
	var one := cell()
	var ink: Color = tint.ink
	if show_ways and not ward.running and not ward.over:
		_draw_ways(on, one)
	if ward.stones.has(picked):
		var at := seen(Vector2(picked) + Vector2(0.5, 0.5))
		var lantern: Variant = ward.stones[picked]
		var far := 0.0
		var colour := ink
		if lantern != null:
			far = lantern.reach()
			colour = lantern.colour()
		elif ghost != "":
			far = float(ward.facts_of(ghost).get("reach", 2.0)) + (0.7 if ward.high.has(picked) else 0.0)
			colour = Color(str(ward.facts_of(ghost).get("colour", "f0ecfa")))
		if far > 0.0:
			on.draw_circle(at, far * one, Color(colour, 0.13))
			on.draw_arc(at, far * one, 0, TAU, 64, Color(colour, 0.85), 2.0 * point, true)
		on.draw_arc(at, one * 0.47, 0, TAU, 32, ink, 2.6 * point, true)
		if lantern == null and ghost != "":
			on.draw_set_transform(Vector2.ZERO)
			draw_lantern(on, at + Vector2(0, -one * 0.06), one * (0.92 if calm else 0.92 + 0.05 * sin(_time * 5.0)), ghost)
	elif ghost != "" and not ward.over:
		for square in ward.stones:
			if ward.stones[square] == null:
				on.draw_arc(seen(Vector2(square) + Vector2(0.5, 0.5)), one * 0.43, 0, TAU, 28, Color(ink, 0.5 if calm else 0.38 + 0.2 * sin(_time * 3.0)), 1.6 * point, true)
	# Little flames over the lanterns.
	if not calm:
		for square in ward.stones:
			var lantern: Variant = ward.stones[square]
			if lantern != null:
				var beat := 0.5 + 0.5 * sin(_time * 3.1 + square.x * 1.7 + square.y)
				var far := one * (0.5 + 0.08 * beat)
				on.draw_texture_rect(_glow, Rect2(seen(lantern.at) - Vector2(far, far * 1.2), Vector2(far, far) * 2), false, Color(lantern.colour(), 0.3 + 0.14 * beat))
	for gloom in ward.glooms():
		_draw_gloom(on, gloom, one)
	for flash in ward.flashes:
		var left: float = clampf(flash.left / 0.16, 0.0, 1.0)
		var a := seen(flash.from)
		var b := seen(flash.to)
		on.draw_line(a, b, Color(flash.colour, 0.35 * left), 9.0 * point, true)
		on.draw_line(a, b, Color(Color(flash.colour).lerp(Color.WHITE, 0.6), left), 2.6 * point, true)
		if flash.splash > 0.0:
			on.draw_circle(b, flash.splash * one * (1.2 - 0.3 * left), Color(flash.colour, 0.28 * left))
			on.draw_arc(b, flash.splash * one * (1.2 - 0.3 * left), 0, TAU, 32, Color(flash.colour, left), 2.0 * point, true)
	var font := ThemeDB.fallback_font
	for puff in ward.puffs:
		var gone: float = 1.0 - puff.left / 0.6
		var at := seen(puff.at)
		if not calm:
			for i in 5:
				on.draw_circle(at + Vector2.from_angle(i * TAU / 5 + 0.4) * one * (0.1 + 0.3 * gone), one * 0.07 * (1.0 - gone), Color(tint.gloom).lightened(0.4))
		if puff.coins > 0:
			on.draw_string(font, at + Vector2(-20 * point, -one * (0.3 + 0.3 * gone)), "+%d" % puff.coins, HORIZONTAL_ALIGNMENT_CENTER, 40 * point, int(12 * point), Color("ffdf8a", 1.0 - gone * 0.7))


## Arrows at the mouth of each road the next wave will use.
func _draw_ways(on: Control, one: float) -> void:
	var used := {}
	for group in ward.groups(ward.wave + 1):
		used[clampi(group.road, 0, maxi(0, ward.roads.size() - 1))] = true
	for index in used:
		if index >= ward.roads.size():
			continue
		var path: Array = ward.roads[index]
		var slide := 0.0 if calm else fmod(_time * 0.8, 1.0)
		for i in 3:
			var along := minf(0.25 + i * 0.55 + slide * 0.55, path.size() - 1.01)
			var here: Vector2 = path[int(along)].lerp(path[int(along) + 1], along - int(along))
			var way := (seen(path[int(along) + 1]) - seen(path[int(along)])).normalized()
			var at := seen(here)
			var side := way.orthogonal()
			on.draw_polyline(PackedVector2Array([at - way * one * 0.1 + side * one * 0.17, at + way * one * 0.08, at - way * one * 0.1 - side * one * 0.17]), Color(Color("ff9fbd"), 0.9 - 0.2 * i), 3.0 * point, true)


func _draw_gloom(on: Control, gloom: Dictionary, one: float) -> void:
	var facts := ward.gloom_facts(gloom.kind)
	var wide := one * 0.27 * float(facts.get("size", 1.0))
	var bob := 0.0 if calm else sin(_time * 4.0 + gloom.along * 3.0) * one * 0.04
	var at := seen(gloom.spot) + Vector2(0, bob - one * 0.03)
	draw_shape(on, at, wide, gloom.kind, gloom.slow > 0.0, gloom.shown > 0.0, gloom.brittle_left > 0.0)
	if gloom.health < gloom.full:
		var bar := Rect2(at + Vector2(-wide, -wide * 1.35 - 4 * point), Vector2(wide * 2, 3.2 * point))
		on.draw_rect(bar.grow(1.0 * point), Color(0, 0, 0, 0.6))
		on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(gloom.health / gloom.full, 0.0, 1.0), bar.size.y)), Color("ffdf8a"))


## One gloom. The cards in the panel use it too.
func draw_shape(on: Control, at: Vector2, wide: float, kind: String, cold := false, lit := false, brittle := false) -> void:
	var body: Color = tint.gloom
	var eye := Color("f7f2ff")
	match kind:
		"wisp": body = body.lerp(Color("5fd0ff"), 0.45)
		"husk": body = body.darkened(0.25)
		"motes": body = body.lerp(Color("ff8ad0"), 0.4)
		"rime": body = body.lerp(Color("c9f3ff"), 0.6)
		"blot": body = body.lerp(Color("b0338a"), 0.6)
		"mender": body = body.lerp(Color("5fe08a"), 0.55)
		"hulk": body = body.darkened(0.12)
		"hush": body = Color("171026")
	if lit:
		body = body.lerp(Color.WHITE, 0.45)
	if kind == "hush":
		on.draw_circle(at, wide * 1.12, Color(tint.gloom, 0.6))
	if kind == "wisp":
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -wide * 1.5), at + Vector2(wide * 0.8, 0), at + Vector2(0, wide), at + Vector2(-wide * 0.8, 0)]), body)
		on.draw_circle(at + Vector2(0, wide * 0.15), wide * 0.72, body)
	else:
		# A hood of gloom with a ragged hem.
		var shape := PackedVector2Array()
		for i in 13:
			shape.append(at + Vector2.from_angle(PI + PI * i / 12.0) * wide)
		for i in 5:
			shape.append(at + Vector2(wide - wide * 0.5 * i, wide * (0.95 if i % 2 == 0 else 0.6)))
		on.draw_colored_polygon(shape, body)
	if kind == "husk":
		on.draw_arc(at, wide * 0.98, PI * 1.02, PI * 1.98, 14, Color("d9b98a"), wide * 0.34, true)
		on.draw_line(at + Vector2(0, -wide * 1.1), at + Vector2(0, -wide * 0.7), Color("7a5a3c"), wide * 0.12)
	elif kind == "mender":
		on.draw_rect(Rect2(at + Vector2(-wide * 0.1, -wide * 0.8), Vector2(wide * 0.2, wide * 0.6)), eye)
		on.draw_rect(Rect2(at + Vector2(-wide * 0.3, -wide * 0.6), Vector2(wide * 0.6, wide * 0.2)), eye)
	elif kind == "hulk" or kind == "hush":
		for side in [-1, 1]:
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(side * wide * 0.35, -wide * 0.85), at + Vector2(side * wide * 0.8, -wide * 0.55), at + Vector2(side * wide * 0.95, -wide * 1.35)]), body)
	elif kind == "rime":
		for i in 3:
			on.draw_line(at + Vector2((i - 1) * wide * 0.5, -wide * 0.75), at + Vector2((i - 1) * wide * 0.65, -wide * 1.3), Color("e8fbff"), wide * 0.16, true)
	elif kind == "blot":
		for i in 3:
			on.draw_circle(at + Vector2((i - 1) * wide * 0.5, wide * (0.45 if i == 1 else 0.3)), wide * 0.17, Color("ff8ad0"))
	if kind != "motes" or wide > 9.0 * point:
		for side in [-1, 1]:
			on.draw_circle(at + Vector2(side * wide * 0.34, -wide * 0.05), wide * 0.17, eye if kind != "hush" else Color("ffcf7a"))
	if cold:
		on.draw_arc(at, wide * 1.18, 0, TAU, 20, Color("9ff5ea", 0.95), 2.0 * point, true)
	if brittle:
		on.draw_polyline(PackedVector2Array([at + Vector2(-wide * 0.5, -wide * 0.6), at + Vector2(0, -wide * 0.1), at + Vector2(-wide * 0.2, wide * 0.2), at + Vector2(wide * 0.4, wide * 0.7)]), Color("e8fbff"), 1.8 * point, true)


## A small picture of a ward for the journey page.
func draw_small(on: Control, about: Dictionary, room: Rect2, lit: bool) -> void:
	var rows: Array = about.get("map", [])
	if rows.is_empty():
		return
	var span := Vector2(str(rows[0]).length(), rows.size())
	var one := minf(room.size.x / span.x, room.size.y / span.y)
	var from := room.get_center() - span * one / 2.0
	var road := Color(tint.road).lightened(0.35)
	on.draw_rect(Rect2(from, span * one).grow(one * 0.4), Color(tint.moor).darkened(0.15))
	for y in rows.size():
		for x in str(rows[y]).length():
			var mark := str(rows[y])[x]
			var spot := Rect2(from + Vector2(x, y) * one, Vector2(one, one))
			if mark == "~":
				on.draw_rect(spot, Color("1d4257", 0.8))
			elif mark in [".", "S", "G"]:
				on.draw_rect(spot, road if mark != "G" else Color("ffcf7a"))
			elif mark in ["o", "O"]:
				on.draw_circle(spot.get_center(), one * 0.32, Color("f6b93b") if lit else Color(tint.stone).lightened(0.15))
