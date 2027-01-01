extends Control
## Draws a flight. Shots, sparks and stars go out as three batches, and every
## raider is one mesh, so a full sky is still only some tens of draw calls.

const Art := preload("art.gd")
const Flight := preload("flight.gd")
const DARK := preload("dark.gdshader")
const VEIL := preload("veil.gdshader")
const PEARL := Color("f0ecfa")
const RED := Color("ff5c86")
const SAFE := Color("6ff2dc")

var sim: RefCounted
var tint := {}
var art := Art.new()
var u := 1.0                   # canvas pixels to a unit of the field
var px := 1.0                  # canvas pixels to a real one, roughly
var origin := Vector2.ZERO
var area := Vector2(1280, 720)
var calm := false
var idle := false              # behind a menu: only the sky and the kite
var ground := "roofs"
var clock := 0.0
var leave := 0.0               # the kite flying off after a win

var _veil: Control
var _dark: ColorRect
var _top: Control
var _shots: MultiMesh
var _mine: MultiMesh
var _bits: MultiMesh
var _stars: MultiMesh
var _full := PackedFloat32Array()
var _bit_at := PackedVector2Array()
var _bit_way := PackedVector2Array()
var _bit_life := PackedFloat32Array()
var _bit_colour := PackedColorArray()
var _bit_size := PackedFloat32Array()
var _rings: Array[Dictionary] = []
var _words: Array[Dictionary] = []
var _flash: Array[Dictionary] = []
var _land: ArrayMesh
var _lamp_on: ArrayMesh
var _lamp_off: ArrayMesh
var _shake := 0.0
var _made_for := ""


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_veil = _child(Control.new(), _draw_veil)
	var veil := ShaderMaterial.new()
	veil.shader = VEIL
	_veil.material = veil
	_dark = ColorRect.new()
	_dark.material = ShaderMaterial.new()
	(_dark.material as ShaderMaterial).shader = DARK
	_child(_dark)
	_top = _child(Control.new(), _draw_top)
	var red: Color = tint.their_shot
	_shots = _batch(Art.build([["17102b", Art.disc(1.22)], ["fff6fb", Art.disc(1.0)], [red.to_html(false), Art.disc(0.76)], [red.lightened(0.35).to_html(false), Art.disc(0.4)]], red), 260)
	_mine = _batch(Art.build([["fff6fb", [0, -1.15, 1, -0.2, 0, 1.15, -1, -0.2]], ["f0ecfa", [0, -0.7, 0.5, -0.1, 0, 0.7, -0.5, -0.1]]], PEARL), 200)
	_bits = _batch(Art.build([["fff6fb", [0, -1, 0.7, 0, 0, 1, -0.7, 0]]], PEARL), 220)
	_stars = _batch(Art.build([["fff6fb", [0, -1, 0.35, -0.35, 1, 0, 0.35, 0.35, 0, 1, -0.35, 0.35, -1, 0, -0.35, -0.35]]], PEARL), 40)
	_lamp_on = Art.build([["3b2f73", [-0.5, -1, 0.5, -1, 0.35, -0.72, -0.35, -0.72]], ["ffb52e", [-0.72, -0.55, 0.72, -0.55, 0.58, 0.72, -0.58, 0.72]], ["ffe9b0", [-0.34, -0.42, 0.34, -0.42, 0.24, 0.5, -0.24, 0.5]], ["3b2f73", [-0.5, 0.72, 0.5, 0.72, 0.3, 1, -0.3, 1]]], PEARL, Color("ffe0a0"))
	_lamp_off = Art.build([["3b2f73", [-0.5, -1, 0.5, -1, 0.35, -0.72, -0.35, -0.72]], ["231b45", [-0.72, -0.55, 0.72, -0.55, 0.58, 0.72, -0.58, 0.72]], ["3b2f73", [-0.5, 0.72, 0.5, 0.72, 0.3, 1, -0.3, 1]]], PEARL, Color("8a7fc0"))


func _child(made: Control, paint := Callable()) -> Control:
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(made)
	if paint.is_valid():
		made.draw.connect(paint)
	return made


func _batch(mesh: Mesh, most: int) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_2D
	made.use_colors = true
	made.mesh = mesh
	made.instance_count = most
	made.visible_instance_count = 0
	return made


func use(flight: RefCounted) -> void:
	sim = flight
	leave = 0.0
	_bit_at.resize(0)
	_bit_way.resize(0)
	_bit_life.resize(0)
	_bit_colour.resize(0)
	_bit_size.resize(0)
	_rings.clear()
	_words.clear()
	_flash.clear()
	fit()


func fit() -> void:
	if sim == null or area.x < 2.0:
		return
	sim.fit(area)
	u = minf(area.x / sim.W, area.y / sim.H)
	origin = (area - Vector2(sim.W, sim.H) * u) * 0.5
	var key := "%s %d %d" % [ground, sim.W, sim.H]
	if key != _made_for:
		_made_for = key
		_land = _make_land()


func pos(at: Vector2) -> Vector2:
	return origin + at * u


# ------------------------------------------------------------------ each frame

func tick(delta: float) -> void:
	clock += delta
	if sim == null:
		return
	if sim.over and sim.won:
		leave += delta
	_shake = maxf(0.0, _shake - delta * 2.6)
	for one: Dictionary in sim.notes:
		_take(one)
	sim.notes.clear()
	for i in range(_bit_at.size() - 1, -1, -1):
		_bit_life[i] -= delta
		if _bit_life[i] <= 0.0:
			var last := _bit_at.size() - 1
			_bit_at[i] = _bit_at[last]
			_bit_way[i] = _bit_way[last]
			_bit_life[i] = _bit_life[last]
			_bit_colour[i] = _bit_colour[last]
			_bit_size[i] = _bit_size[last]
			_bit_at.resize(last)
			_bit_way.resize(last)
			_bit_life.resize(last)
			_bit_colour.resize(last)
			_bit_size.resize(last)
		else:
			_bit_at[i] += _bit_way[i] * delta
			_bit_way[i] *= 1.0 - minf(1.0, delta * 2.5)
	for list: Array in [_rings, _words, _flash]:
		for i in range(list.size() - 1, -1, -1):
			list[i].age += delta
			if list[i].age > list[i].lasts:
				list.remove_at(i)
	_dark.visible = sim.glow > 0.0 and not idle
	_veil.visible = not sim.clouds.is_empty()
	if _dark.visible:
		_light()
	if _veil.visible:
		var veil := _veil.material as ShaderMaterial
		veil.set_shader_parameter("kite", pos(sim.kite))
		veil.set_shader_parameter("reach", 230.0 * u)
		_veil.queue_redraw()
	queue_redraw()
	_top.queue_redraw()


func _take(one: Dictionary) -> void:
	var at: Vector2 = one.at
	match str(one.what):
		"burst":
			var colour := Color(str(one.colour))
			var many := clampi(int(one.size * 0.5), 8, 40)
			_burst(at, many, colour, 90.0 + float(one.size) * 4.0, float(one.size) * 0.26)
			_rings.append({"at": at, "from": float(one.size) * 0.5, "to": float(one.size) * 2.0, "colour": colour.lightened(0.4), "age": 0.0, "lasts": 0.32})
			_flash.append({"at": at, "reach": float(one.size) * 6.0, "age": 0.0, "lasts": 0.5})
			if one.get("by", "") == "big" and not calm:
				_shake = 0.6
		"puff":
			_burst(at, 3, RED, 60.0, 4.0)
		"hit":
			_burst(at, 18, tint.kite, 260.0, 7.0)
			_rings.append({"at": at, "from": 16.0, "to": 170.0, "colour": RED, "age": 0.0, "lasts": 0.4})
			if not calm:
				_shake = 1.0
		"bell":
			_rings.append({"at": at, "from": 20.0, "to": float(one.reach), "colour": SAFE, "age": 0.0, "lasts": 0.45})
		"lamp":
			_burst(at, 10, Color("ffb52e"), 120.0, 5.0)
		"points":
			if _words.size() < 8:
				_words.append({"at": at, "text": str(one.text), "age": 0.0, "lasts": 0.9})


func _burst(at: Vector2, many: int, colour: Color, speed: float, big: float) -> void:
	if calm:
		@warning_ignore("integer_division")
		many = many / 2
	for i in mini(many, 220 - _bit_at.size()):
		_bit_at.append(at)
		_bit_way.append(Vector2.from_angle(randf() * TAU) * speed * randf_range(0.4, 1.3))
		_bit_life.append(randf_range(0.3, 0.7))
		_bit_colour.append(colour.lightened(randf() * 0.5))
		_bit_size.append(big * randf_range(0.6, 1.2))


func _light() -> void:
	var list := PackedVector3Array()
	var k := pos(sim.kite)
	list.append(Vector3(k.x, k.y, sim.glow * u * (1.0 if calm else 1.0 + 0.015 * sin(clock * 9.0))))
	for i in sim.LAMPS:
		if sim.lamps[i]:
			var at := pos(Vector2(sim.lamp_x(i), sim.H - 40.0))
			list.append(Vector3(at.x, at.y, 95.0 * u))
	for one in sim.catches:
		var at := pos(one.at)
		list.append(Vector3(at.x, at.y, 80.0 * u))
	for gate in sim.gates:
		for side: float in [-1.0, 1.0]:
			var at := pos(Vector2(sim.wall_x(gate) + side * gate.half, gate.y))
			list.append(Vector3(at.x, at.y, 90.0 * u))
	for one in _flash:
		var at := pos(one.at)
		list.append(Vector3(at.x, at.y, one.reach * u * (1.0 - one.age / one.lasts)))
	if not sim.guardian.is_empty():
		var at := pos(sim.guardian.at)
		list.append(Vector3(at.x, at.y, 170.0 * u))
	var many := mini(list.size(), 24)
	list.resize(24)
	var dark := _dark.material as ShaderMaterial
	dark.set_shader_parameter("lights", list)
	dark.set_shader_parameter("count", many)


# ----------------------------------------------------------------- the pictures

func _send(c: CanvasItem, batch: MultiMesh, at: PackedVector2Array, ways: PackedVector2Array, wide: PackedFloat32Array, tall: PackedFloat32Array, colours: PackedColorArray, ahead: float) -> void:
	var many := mini(at.size(), batch.instance_count)
	batch.visible_instance_count = many
	if many == 0:
		return
	_full.resize(batch.instance_count * 12)
	for i in many:
		var way := ways[i]
		var turn := way.normalized() if way != Vector2.ZERO else Vector2.UP
		var n := i * 12
		var a := wide[i]
		var b := tall[i]
		# x goes across the way it flies, y back along it.
		_full[n] = -turn.y * a
		_full[n + 1] = -turn.x * b
		_full[n + 2] = 0.0
		_full[n + 3] = at[i].x + way.x * ahead
		_full[n + 4] = turn.x * a
		_full[n + 5] = -turn.y * b
		_full[n + 6] = 0.0
		_full[n + 7] = at[i].y + way.y * ahead
		var colour := colours[i]
		_full[n + 8] = colour.r
		_full[n + 9] = colour.g
		_full[n + 10] = colour.b
		_full[n + 11] = colour.a
	batch.buffer = _full
	c.draw_multimesh(batch, null)


func _filled(many: int, value: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(many)
	out.fill(value)
	return out


func _world(c: CanvasItem) -> void:
	var off := Vector2(sin(clock * 61.0), cos(clock * 53.0)) * _shake * _shake * 7.0 * u
	c.draw_set_transform(origin + off, 0.0, Vector2(u, u))


func _draw() -> void:
	if sim == null:
		return
	_world(self)
	_draw_stars()
	if _land != null:
		draw_mesh(_land, null, Transform2D(0.0, Vector2.ZERO))
	if not sim.classic:
		_draw_lamps()
	if idle:
		return
	for gust in sim.winds:
		_draw_wind(gust)
	for gate in sim.gates:
		_draw_gate(gate)
	if not sim.balloon.is_empty():
		_draw_balloon()
	for r in sim.raiders:
		_draw_raider(self, r)
	if sim.glow <= 0.0:
		_draw_shots(self)
	_send(self, _bits, _bit_at, _bit_way, _bit_size, _bit_size, _bit_colour, 0.0)


func _draw_stars() -> void:
	var at := PackedVector2Array()
	var ways := PackedVector2Array()
	var big := PackedFloat32Array()
	var colours := PackedColorArray()
	var drift: float = 0.35 if calm else 1.0
	for i in 40:
		at.append(Vector2(fmod(i * 197.3, 1280.0) / 1280.0 * sim.W + sim.wind * 0.02 * (i % 3), fmod(i * 91.7 / 720.0 * sim.H + clock * (26.0 + i % 5 * 16.0) * drift * sim.fy, sim.H)))
		ways.append(Vector2.ZERO)
		big.append(2.2 + i % 3 * 1.3)
		colours.append(Color(tint.star, 0.35 + 0.15 * (i % 4)))
	_send(self, _stars, at, ways, big, big, colours, 0.0)


func _draw_lamps() -> void:
	var y: float = sim.H - 40.0
	var cord := PackedVector2Array()
	for i in sim.LAMPS * 2 + 1:
		cord.append(Vector2(sim.W * i / (sim.LAMPS * 2.0), y - 20.0 - (0.0 if i % 2 == 1 else 9.0)))
	draw_polyline(cord, Color("7d6bd6", 0.8), 2.5)
	for i in sim.LAMPS:
		var on: bool = sim.lamps[i]
		var at := Vector2(sim.lamp_x(i), y)
		if on:
			draw_circle(at, 30.0 + (0.0 if calm else 2.0 * sin(clock * 3.0 + i)), Color(1.0, 0.7, 0.2, 0.16))
		draw_mesh(_lamp_on if on else _lamp_off, null, Transform2D(0.0 if calm else sin(clock * 1.6 + i) * 0.07, Vector2(15, 17), 0.0, at))


func _draw_wind(gust: Dictionary) -> void:
	var blowing: bool = gust.age > 1.3
	var way: float = gust.way
	for i in 14:
		var y := fmod(i * 157.0 + 60.0, sim.H - 140.0) + 60.0
		if blowing:
			if calm and i % 3 > 0:
				continue
			var x := fposmod(i * 211.0 + way * gust.age * (700.0 + i % 4 * 120.0), sim.W + 300.0) - 150.0
			draw_line(Vector2(x, y), Vector2(x + way * (90.0 + i % 3 * 40.0), y), Color(0.75, 0.9, 1.0, 0.34), 3.0)
		elif i < 6:
			# Before it blows: big arrows from the side it comes from.
			var x: float = (0.0 if way > 0.0 else sim.W) + way * (40.0 + fposmod(gust.age * 260.0 + i * 47.0, sim.W * 0.4))
			_chevron(self, Vector2(x, sim.H * (0.2 + i * 0.12)), Vector2(way, 0), 20.0, Color(0.62, 0.86, 1.0, 0.9), 5.0)


func _chevron(c: CanvasItem, at: Vector2, way: Vector2, reach: float, colour: Color, wide := 4.0) -> void:
	var side := way.orthogonal() * reach
	c.draw_polyline(PackedVector2Array([at - way * reach * 0.6 + side, at + way * reach * 0.5, at - way * reach * 0.6 - side]), colour, wide)


func _draw_gate(gate: Dictionary) -> void:
	var middle: float = sim.wall_x(gate)
	var y: float = gate.y
	for side: float in [-1.0, 1.0]:
		var inner: float = middle + side * gate.half
		var outer: float = -20.0 if side < 0.0 else sim.W + 20.0
		var from := minf(inner, outer)
		var wide := absf(outer - inner)
		draw_rect(Rect2(from, y - 13.0, wide, 26.0), Color("4a3c96"))
		draw_rect(Rect2(from, y - 13.0, wide, 8.0), Color("7d6bd6"))
		var x := inner
		var points := PackedVector2Array()
		while absf(x - inner) < wide:
			points.append(Vector2(x, y + 13.0))
			points.append(Vector2(x + side * 14.0, y + 25.0))
			x += side * 28.0
		if points.size() > 1:
			draw_polyline(points, Color("ff7d9c"), 3.5)
		var lamp := Color("ffd98a") if not gate.get("good", false) else SAFE
		draw_circle(Vector2(inner, y), 15.0, Color(lamp, 0.3))
		draw_circle(Vector2(inner, y), 9.0, lamp)


func _draw_balloon() -> void:
	var b: Dictionary = sim.balloon
	var at: Vector2 = b.at
	var hurt: bool = b.hurt > 0.0
	draw_circle(at, 62.0, Color(1.0, 0.7, 0.25, 0.12))
	var skin := Color("ffe0a0") if hurt else Color("12a87e")
	draw_circle(at + Vector2(0, -8), 39.0, Color("d8fff2"))
	draw_circle(at + Vector2(0, -8), 36.0, skin)
	draw_rect(Rect2(at.x - 9.0, at.y - 43.0, 18.0, 70.0), skin.lightened(0.3))
	draw_line(at + Vector2(-20, 22), at + Vector2(-9, 42), Color("d8fff2"), 2.5)
	draw_line(at + Vector2(20, 22), at + Vector2(9, 42), Color("d8fff2"), 2.5)
	draw_mesh(_lamp_on, null, Transform2D(0.0, Vector2(12, 13), 0.0, at + Vector2(0, 50)))
	for i in int(b.full):
		draw_circle(at + Vector2((i - (b.full - 1) * 0.5) * 11.0, -8.0), 4.0, Color("fff6fb") if i < b.hearts else Color("17102b"))


func _facing(r: Dictionary) -> float:
	match str(r.way):
		"left": return -PI * 0.5
		"right": return PI * 0.5
		"rise": return PI
		"dive":
			if r.stage == 2:
				return (r.dash as Vector2).angle() - PI * 0.5
			if r.stage == 1:
				return (r.aim_at - r.at).angle() - PI * 0.5
	return float(r.get("turn_to", 0.0))


func _draw_raider(c: CanvasItem, r: Dictionary) -> void:
	var facts: Dictionary = r.facts
	var name := str(facts.get("art", r.kind))
	if not art.has(name):
		name = "queen" if r.size > 50.0 else ("barge" if r.size > 34.0 else "gnat")
	var at: Vector2 = r.at + (r.at - r.was) / Flight.STEP * (0.0 if sim.over else sim.rest())
	var big: float = r.size * 1.2
	var turn := _facing(r)
	var stretch := Vector2(big * (1.0 + (0.12 * sin(r.age * 17.0) if name in ["moth", "duskmoth", "wasp", "hornet"] and not calm else 0.0)), big)
	if r.way == "dive" and r.stage == 1:
		var lane: Vector2 = r.at + (r.aim_at - r.at).normalized() * sim.H
		c.draw_dashed_line(r.at, lane, Color(RED, 0.75), 4.0, 16.0)
		at += Vector2(sin(r.age * 50.0) * 2.0, 0)
	if r.get("soft", false):
		c.draw_circle(at, big * 1.5, Color(SAFE, 0.12))
	c.draw_mesh(art.shape(name, Color(str(facts.colour))), null, Transform2D(turn, stretch, 0.0, at), Color(2.2, 2.2, 2.2) if r.hurt > 0.05 else (Color(0.75, 0.75, 0.85) if r.get("shut", false) else Color.WHITE))
	# About to shoot: its muzzle gathers light.
	if facts.shots > 0.0 and r.wait < 0.4 and r.at.y < sim.H * 0.7 and r.at.y > 0.0:
		c.draw_circle(at + Vector2(0, r.size * 0.9), 4.0 + (0.4 - r.wait) * 16.0, Color("ffd6e0", 0.85))
	# How much a tough one has left, once it has been touched.
	if not r.has("boss") and r.full >= 5.0 and r.health < r.full:
		var wide: float = r.size * 1.8
		var y: float = at.y - r.size - 12.0
		c.draw_rect(Rect2(at.x - wide * 0.5 - 2.0, y - 2.0, wide + 4.0, 9.0), Color("17102b"))
		c.draw_rect(Rect2(at.x - wide * 0.5, y, wide * clampf(r.health / r.full, 0.0, 1.0), 5.0), Color("ff9db0"))


func _draw_shots(c: CanvasItem) -> void:
	var ahead: float = 0.0 if sim.over else sim.rest()
	var colours := PackedColorArray()
	var wide := PackedFloat32Array()
	var tall := PackedFloat32Array()
	var mine: Color = tint.shot
	for i in sim.mine_at.size():
		var kind: int = sim.mine_kind[i]
		colours.append(mine if kind == 0 else (Color("d8fff2") if kind == 1 else Color("ffffff")))
		wide.append(3.6 if kind == 0 else (5.0 if kind == 1 else 6.0))
		tall.append(12.0 if kind == 0 else (24.0 if kind == 1 else 9.0))
	_send(c, _mine, sim.mine_at, sim.mine_way, wide, tall, colours, ahead)
	var many: int = sim.shot_at.size()
	colours.resize(many)
	colours.fill(Color.WHITE)
	var big := _filled(many, 9.5)
	_send(c, _shots, sim.shot_at, sim.shot_way, big, big, colours, ahead)


# ------------------------------------------------------- over the clouds and dark

func _draw_veil() -> void:
	for cloud in sim.clouds:
		var half: Vector2 = cloud.half
		for pass_number in 2:
			for i in 9:
				var part := (i - 4) / 4.0
				var bump := 0.75 + 0.25 * sin(float(cloud.seed) + i * 2.1)
				var at: Vector2 = cloud.at + Vector2(part * half.x * 0.84, (0.12 if i % 2 == 0 else -0.16) * half.y)
				var reach: float = half.y * bump * (1.0 - absf(part) * 0.35)
				if pass_number == 0:
					_veil.draw_circle(pos(at), (reach + 5.0) * u, Color("8f82d8"))
				else:
					_veil.draw_circle(pos(at), reach * u, Color("4b3f8c").lerp(Color("5d50a6"), 0.5 + 0.5 * sin(i * 1.7)))


func _draw_top() -> void:
	if sim == null:
		return
	_world(_top)
	if idle:
		return
	if sim.glow > 0.0:
		for r in sim.raiders:
			if not r.has("boss") and r.at.distance_to(sim.kite) > sim.glow * 0.62:
				for side: float in [-1.0, 1.0]:
					_top.draw_circle(r.at + Vector2(side * r.size * 0.32, 0), 4.0, Color("ffd98a") if fmod(r.age + r.id * 0.7, 2.6) > 0.14 else Color("5a4a80"))
		_draw_shots(_top)
	_draw_bolts()
	_draw_attack()
	for mark in sim.marks:
		if mark.until > sim.clock:
			_draw_mark(mark)
	sim.marks = sim.marks.filter(func(mark: Dictionary) -> bool: return mark.until > sim.clock)
	for one: String in sim.spots.keys():
		if sim.spots[one].until > sim.clock:
			var spot: Dictionary = sim.spots[one]
			_top.draw_circle(spot.at, 13.0, Color(str(spot.get("colour", "ffd98a"))))
			_top.draw_arc(spot.at, minf(float(spot.get("reach", 40.0)), 74.0) * (0.8 + 0.2 * fmod(clock * 1.5, 1.0)), 0.0, TAU, 40, Color(str(spot.get("colour", "ffd98a")), 0.7), 3.0)
		else:
			sim.spots.erase(one)
	for one in sim.catches:
		_draw_catch(one)
	_draw_kite()
	for one in sim.arrows:
		if one.until > sim.clock:
			var at: Vector2 = one.at + one.way * (34.0 + (0.0 if calm else 6.0 * sin(clock * 12.0)))
			_top.draw_circle(at, 25.0, Color(RED, 0.3))
			_chevron(_top, at, one.way, 17.0, Color("ffd6e0"), 6.0)
	sim.arrows = sim.arrows.filter(func(one: Dictionary) -> bool: return one.until > sim.clock)
	for ring in _rings:
		var part: float = ring.age / ring.lasts
		_top.draw_arc(ring.at, lerpf(ring.from, ring.to, sqrt(part)), 0.0, TAU, 40, Color(ring.colour, 1.0 - part), 5.0 * (1.0 - part) + 1.0)
	var font := ThemeDB.fallback_font
	var points := int(15.0 * px / u)
	for word in _words:
		var part: float = word.age / word.lasts
		var wide := font.get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		var at := Vector2(clampf(word.at.x - wide * 0.5, 6.0, maxf(sim.W - wide - 6.0, 6.0)), word.at.y - 26.0 - part * 34.0)
		_top.draw_string_outline(font, at, word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, int(points * 0.3), Color("17102b", 1.0 - part * part))
		_top.draw_string(font, at, word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color("ffe9b0", 1.0 - part * part))


func _draw_mark(mark: Dictionary) -> void:
	var points: PackedVector2Array = mark.points
	if mark.closed and points.size() > 2:
		points = points.duplicate()
		points.append(points[0])
	var colour := Color(RED if mark.danger else SAFE, 0.55 + 0.35 * sin(clock * 14.0) * (0.0 if calm else 1.0))
	if points.size() > 1:
		for i in range(0, points.size() - 1):
			_top.draw_dashed_line(points[i], points[i + 1], colour, 4.0, 14.0)


func _draw_bolts() -> void:
	for bolt in sim.bolts:
		var x: float = bolt.x * sim.W
		var half: float = bolt.half
		if bolt.age < bolt.tell:
			var part: float = bolt.age / bolt.tell
			_top.draw_rect(Rect2(x - half, 0, half * 2.0, sim.H), Color(1.0, 0.85, 0.4, 0.07 + 0.13 * part))
			for side: float in [-1.0, 1.0]:
				_top.draw_dashed_line(Vector2(x + side * half, 0), Vector2(x + side * half, sim.H), Color("ffd98a", 0.9), 3.5, 18.0)
			_zigzag(x, 130.0, 210.0, 13.0, Color("ffd98a"), 5.0)
		else:
			_top.draw_rect(Rect2(x - half, 0, half * 2.0, sim.H), Color(1.0, 0.95, 0.75, 0.3))
			_zigzag(x, 0.0, sim.H, half * 0.6, Color("fff6d8"), 11.0)


func _zigzag(x: float, from: float, to: float, wide: float, colour: Color, thick: float) -> void:
	var points := PackedVector2Array()
	var many := maxi(4, int((to - from) / 60.0))
	for i in many + 1:
		points.append(Vector2(x + wide * (0.0 if i == 0 else (1.0 if i % 2 == 0 else -1.0)), lerpf(from, to, float(i) / many)))
	_top.draw_polyline(points, colour, thick)


## What a guardian is about to do, drawn before it does it.
func _draw_attack() -> void:
	if not sim.beam.is_empty() and sim.beam.live:
		var from: Vector2 = sim.beam.at
		var to: Vector2 = from + sim.beam.way * 2200.0
		_top.draw_line(from, to, Color(RED, 0.35), 44.0)
		_top.draw_line(from, to, RED, 26.0)
		_top.draw_line(from, to, Color("fff6fb"), 9.0)
	if sim.guardian.is_empty() or sim.guardian.state != "tell":
		return
	var b: Dictionary = sim.guardian
	var a: Dictionary = b.act
	var part := clampf(b.time / maxf(float(a.get("tell", 0.8)), 0.1), 0.0, 1.0)
	var at: Vector2 = b.at
	var hot := Color(RED, 0.35 + 0.5 * part)
	_top.draw_arc(at, b.size * (1.9 - 0.6 * part), 0.0, TAU, 40, hot, 4.0)
	match str(a.get("show", a.do)):
		"fan":
			var n := int(a.get("n", 5))
			var step := deg_to_rad(float(a.get("spread", 60.0))) / maxf(n - 1, 1)
			for i in n:
				var way := Vector2.from_angle(a.aim + (i - (n - 1) * 0.5) * step)
				_top.draw_dashed_line(at + way * b.size, at + way * (b.size + sim.H * 0.34), hot, 3.5, 13.0)
		"ring":
			var gap := deg_to_rad(float(a.get("gap", 40.0))) * 0.5
			_top.draw_arc(at, b.size + 34.0, a.gap_at + gap, a.gap_at + TAU - gap, 40, hot, 7.0)
			for side: float in [-1.0, 1.0]:
				var way := Vector2.from_angle(a.gap_at + side * gap)
				_top.draw_dashed_line(at + way * (b.size + 34.0), at + way * (b.size + sim.H * 0.42), Color(SAFE, 0.9), 4.0, 15.0)
		"spiral":
			for i in int(a.get("arms", 3)):
				_top.draw_arc(at, b.size + 30.0, a.aim + i * TAU / a.arms + clock * 2.0, a.aim + i * TAU / a.arms + clock * 2.0 + 0.9, 10, hot, 7.0)
		"curtain", "rise", "walls":
			var x: float = sim.across(a.door)
			var half := maxf(float(a.get("wide", 200.0)), 150.0) * 0.5
			var y: float = sim.H - 50.0 if str(a.do) == "rise" else (at.y if str(a.do) == "curtain" else 40.0)
			_top.draw_dashed_line(Vector2(0, y), Vector2(x - half, y), hot, 7.0, 16.0)
			_top.draw_dashed_line(Vector2(x + half, y), Vector2(sim.W, y), hot, 7.0, 16.0)
			_top.draw_rect(Rect2(x - half, 0.0, half * 2.0, sim.H), Color(SAFE, 0.05 + 0.07 * part))
			for side: float in [-1.0, 1.0]:
				_top.draw_dashed_line(Vector2(x + side * half, 60.0), Vector2(x + side * half, sim.H - 60.0), Color(SAFE, 0.55), 3.0, 15.0)
		"beam":
			var from: Vector2 = Vector2.from_angle(a.from)
			var fan := PackedVector2Array([at])
			for i in 9:
				fan.append(at + Vector2.from_angle(lerp_angle(a.from, a.to, i / 8.0)) * 2000.0)
			_top.draw_colored_polygon(fan, Color(RED, 0.08 + 0.1 * part))
			_top.draw_dashed_line(at, at + from * 2000.0, hot, 6.0, 20.0)
			for i in 3:
				var x: float = lerpf(0.0 if a.side < 0.0 else sim.W, a.stop_x, (i + 0.5) / 3.0)
				_chevron(_top, Vector2(x, sim.H * 0.66), Vector2(-a.side, 0), 24.0, Color(RED, 0.9), 6.0)
			_top.draw_line(Vector2(a.stop_x, sim.H * 0.5), Vector2(a.stop_x, sim.H - 70.0), Color(SAFE, 0.9), 4.0)
		"charge":
			var half: float = b.size + 12.0
			_top.draw_rect(Rect2(at.x - half, at.y, half * 2.0, sim.H - at.y), Color(RED, 0.08 + 0.14 * part))
			for i in 4:
				_chevron(_top, Vector2(at.x, at.y + b.size + 60.0 + i * sim.H * 0.15), Vector2.DOWN, 26.0, hot, 6.0)
			for side: float in [-1.0, 1.0]:
				_top.draw_line(Vector2(at.x + side * half, at.y), Vector2(at.x + side * half, sim.H), hot, 3.5)


func _draw_catch(one: Dictionary) -> void:
	var at: Vector2 = one.at
	var beat := 0.0 if calm else sin(one.age * 5.0) * 2.0
	var green := Color("3fe0a4")
	match str(one.what):
		"seed":
			var points := PackedVector2Array()
			for i in 8:
				points.append(at + Vector2.from_angle(one.age * 1.5 + i * TAU / 8.0) * (17.0 if i % 2 == 0 else 6.5))
			_top.draw_circle(at, 21.0 + beat, Color(green, 0.22))
			_top.draw_arc(at, 21.0 + beat, 0.0, TAU, 24, green, 2.5)
			_top.draw_colored_polygon(points, Color("fff2c4"))
			return
		"charm":
			_top.draw_circle(at, 24.0 + beat, Color(0.03, 0.16, 0.13, 0.85))
			_top.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -16), at + Vector2(13, 0), at + Vector2(0, 16), at + Vector2(-13, 0)]), Color(tint.charm).lightened(0.1))
			_top.draw_line(at + Vector2(-6, 0), at + Vector2(6, 0), Color.WHITE, 3.5)
			_top.draw_line(at + Vector2(0, -6), at + Vector2(0, 6), Color.WHITE, 3.5)
		"heart":
			_top.draw_circle(at, 24.0 + beat, Color(0.03, 0.16, 0.13, 0.85))
			heart(_top, at, 12.0, true)
		"glow":
			_top.draw_circle(at, 24.0 + beat, Color(0.03, 0.16, 0.13, 0.85))
			_top.draw_mesh(_lamp_on, null, Transform2D(0.0, Vector2(12, 13), 0.0, at))
	_top.draw_arc(at, 24.0 + beat, 0.0, TAU, 28, green, 4.0)


static func heart(c: CanvasItem, at: Vector2, r: float, full: bool) -> void:
	var points := PackedVector2Array([at + Vector2(0, 0.95) * r, at + Vector2(-1, -0.1) * r, at + Vector2(-0.95, -0.65) * r, at + Vector2(-0.5, -0.9) * r, at + Vector2(0, -0.5) * r, at + Vector2(0.5, -0.9) * r, at + Vector2(0.95, -0.65) * r, at + Vector2(1, -0.1) * r])
	if full:
		c.draw_colored_polygon(points, Color("ff7d9c"))
	points.append(points[0])
	c.draw_polyline(points, Color("ffd6e0") if full else Color("8a7fc0"), maxf(r * 0.16, 1.0))


func _draw_kite() -> void:
	if sim.over and not sim.won:
		return
	var at: Vector2 = sim.kite
	var gone := Vector2(0, -leave * leave * 900.0)
	at += gone
	var colour: Color = tint.kite
	var burning := false
	for tail: Dictionary in sim.tails:
		burning = burning or tail.has("ribbon")
	var line := PackedVector2Array([at + Vector2(0, 20)])
	for point in sim.trail:
		line.append(point + gone)
	if burning:
		_top.draw_polyline(line, Color(1.0, 0.5, 0.2, 0.35), 20.0)
	_top.draw_polyline(line, Color("ff9d5c") if burning else Color("ffd98a"), 6.0 if burning else 3.0)
	for i in range(3, line.size(), 4):
		var way := (line[i] - line[i - 1]).normalized()
		var side := way.orthogonal() * 8.0
		if way != Vector2.ZERO and not burning:
			var bow: Color = Jewel.AQUA if i % 8 == 3 else Color("ff7d9c")
			for turn: float in [-1.0, 1.0]:
				_top.draw_colored_polygon(PackedVector2Array([line[i], line[i] + side * turn - way * 6.0, line[i] + side * turn + way * 6.0]), bow)
	var tilt := clampf((sim.kite.x - sim._step_before.x) * 0.05, -0.35, 0.35)
	var form := Vector2(23, 24)
	match str(sim.opts.get("kite", "")):
		"swift": form = Vector2(17.5, 26)
		"stout": form = Vector2(28, 26)
	var fade := 1.0
	if sim.safe > 0.0 and not sim.over:
		# Safe for a moment: a bubble that shrinks as it runs out.
		fade = 0.75
		_top.draw_circle(at, 34.0, Color(SAFE, 0.14))
		_top.draw_arc(at, 34.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(sim.safe / 2.0, 0.0, 1.0), 32, SAFE, 4.0)
	for tail: Dictionary in sim.tails:
		if tail.has("shield") and sim.shield <= 0.0 and not idle:
			_top.draw_arc(at, 31.0, 0.0, TAU, 32, Color("b9a5ff", 0.9), 3.0)
	_top.draw_mesh(art.shape("kite", colour, Color("fff6e0")), null, Transform2D(tilt, form, 0.0, at), Color(1, 1, 1, fade))
	# The dot is all of it that can be hit.
	_top.draw_circle(at, 6.0, Color("17102b"))
	_top.draw_circle(at, 4.0, Color("ffffff"))


# -------------------------------------------------------------------- the ground

func _make_land() -> ArrayMesh:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var far := Color("2a1f5c", 0.85)
	var near := Color("1c1540")
	var base: float = sim.H
	if sim.classic:
		return Art.mesh(points, colours)
	for row in 2:
		var colour := far if row == 0 else near
		var many := 9 + row * 3
		for i in many:
			var x: float = sim.W * (i + 0.5) / many
			var wide: float = sim.W / many
			var tall := (74.0 if row == 0 else 44.0) + 26.0 * sin(i * 2.4 + row)
			var form := []
			match ground:
				"roofs": form = [Vector2(-0.52, 0), Vector2(-0.52, -tall * 0.62), Vector2(0, -tall), Vector2(0.52, -tall * 0.62), Vector2(0.52, 0)]
				"peaks": form = [Vector2(-0.9, 0), Vector2(-0.2, -tall * 1.15), Vector2(0.1, -tall * 0.9), Vector2(0.9, 0)]
				"spires": form = [Vector2(-0.36, 0), Vector2(-0.24, -tall * 1.1), Vector2(0, -tall * 1.5), Vector2(0.2, -tall * 1.05), Vector2(0.36, 0)]
				_: form = [Vector2(-0.8, 0), Vector2(-0.62, -tall * 0.6), Vector2(-0.2, -tall * 0.95), Vector2(0.3, -tall * 0.9), Vector2(0.66, -tall * 0.5), Vector2(0.8, 0)]
			var shape := PackedVector2Array()
			for point: Vector2 in form:
				shape.append(Vector2(x + point.x * wide, base + point.y))
			Art._fill(shape, colour, points, colours)
			if ground == "roofs" and row == 1:
				Art._fill(PackedVector2Array([Vector2(x - 6, base - 20), Vector2(x + 6, base - 20), Vector2(x + 6, base - 6), Vector2(x - 6, base - 6)]), Color("f6b93b", 0.55), points, colours)
			elif ground == "spires":
				Art._fill(PackedVector2Array([Vector2(x, base - tall * 1.5), Vector2(x + 0.2 * wide, base - tall * 1.05), Vector2(x + 0.36 * wide, base), Vector2(x, base)]), colour.lightened(0.08), points, colours)
	return Art.mesh(points, colours)
