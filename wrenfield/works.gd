extends RefCounted
## The engine house under the school: three boilers, two steam engines that
## never stop, belts to the shafts overhead, a gallery, and Ushers keeping
## all of it running. It is the busiest room on the campus: the most to
## look at, the most that moves and the most to do. Sizes are metres.
##
## Every machine that moves is one mesh on a skeleton, built here from
## numbers, so the whole hall adds no pictures or models to the layer.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")
const Floors := preload("res://layers/wrenfield/floors.gd")

const IRON := Color("423f4d")
const BRICK := Color("5e3d36")
const COPPER := Color("9a5a3a")
const FIRE := Color("ff8a3a")
## Where the roof trusses and the columns under them stand, along the hall.
const BAYS := [-20.0, -12.0, -4.0, 4.0, 12.0, 20.0]


static func enginehouse() -> Node3D:
	var room := Room.new()
	room.id = "enginehouse"
	Build.shell(room, Vector3(-26, 0, -10), Vector3(26, 13, 10), Color("3b3742"), Color("3c3139"))
	room.entrance = Vector3(-22.5, 0, 3)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("15121a"), Color("7c7088"), 2.0, 0.006)
	Build.sun(room, Vector3(-50, 170, 0), Look.DAYLIGHT, 1.2)
	var ticks: Array[Callable] = []

	# The frame of the hall: iron columns, roof trusses, and high windows.
	for x in BAYS:
		_column(room, Vector3(x, 0, -5.5), 9.6)
		_column(room, Vector3(x, 0, 6.5), 9.6)
		_truss(room, x)
	for z in [-6.0, -2.0, 2.0, 6.0]:
		Look.box(room, Vector3(50, 0.16, 0.2), Vector3(0, 12.9 - absf(z) * 0.28, z), Look.surface(Look.paint(Look.WOOD.darkened(0.2)), "timber"))
	for x in [-20.0, -12.0, -4.0, 6.0, 14.0, 22.0]:
		Build.window(room, Vector3(x, 10.0, -9.98), Vector2(2.2, 3.4), x < 8.0)
	for i in 7:
		Look.box(room, Vector3(0.7, 13, 0.4), Vector3(-24.0 + i * 8.0, 6.5, 9.8), Look.paint(Color("453944")))
	Look.box(room, Vector3(52, 1.1, 0.08), Vector3(0, 0.55, 9.94), Look.paint(Color("2e3b3a")))

	# Three boilers along the back wall. Two are lit.
	for i in 3:
		_boiler(room, -16.0 + i * 8.0, i != 1)
	# The steam main over them, and the pipes that hang across the hall.
	_pipe(room, Vector3(-20, 7.4, -7.5), Vector3(24, 7.4, -7.5), 0.2, COPPER)
	_pipe(room, Vector3(-24, 6.2, -9.4), Vector3(24, 6.2, -9.4), 0.13, Color("5b4a3a"))
	_pipe(room, Vector3(-25, 4.2, 9.5), Vector3(25, 4.2, 9.5), 0.11, Color("4a5a66"))
	_pipe(room, Vector3(-25, 4.8, 9.6), Vector3(25, 4.8, 9.6), 0.08, Color("5b4a3a"))
	for x in [-19.0, 4.0]:
		_pipe(room, Vector3(x, 5.6, -9.4), Vector3(x, 5.6, 9.5), 0.1, Color("5b4a3a"))
		for z in [-3.0, 2.0, 7.0]:
			Look.box(room, Vector3(0.03, 4.0, 0.03), Vector3(x, 7.6, z), Look.paint(Look.INK, false, 0.0))
	_pipe(room, Vector3(9.5, 7.0, -7.9), Vector3(25, 7.0, -7.9), 0.1, Color("5b4a3a"))
	for at in [Vector3(-12, 7.4, -7.5), Vector3(-4, 7.4, -7.5), Vector3(-19, 5.6, 8.2), Vector3(4, 5.6, -2.0), Vector3(-8, 4.2, 9.5), Vector3(14, 4.2, 9.5)]:
		_valve(room, at)

	# Two engines, each belted to a shaft that runs wall to wall overhead.
	var engines := [Vector3(-13, 0, -1.5), Vector3(-1, 0, -1.5)]
	for i in 2:
		var at: Vector3 = engines[i]
		ticks.append(_engine(room, at, i * 2.1, 1.5 + i * 0.25))
		ticks.append(_shaft(room, Vector3(at.x - 2.2, 8.6, 0), [-1.5, 3.2, 8.4, -8.0], 3.75 + i * 0.6))
		for side in [-1.0, 1.0]:
			Look.box(room, Vector3(0.02, 6.66, 0.26), Vector3(at.x - 2.2 + side * 1.05, 5.3, -1.5), Look.paint(Color("2a2420"), false, 0.3), Vector3(0, 0, side * 7.8)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pump(room, Vector3(at.x - 2.2, 0, 8.6))
	_gauges(room, Vector3(-7.4, 0, -0.3))

	# Coal: a bunker in the corner, and a tub of it on rails down the hall.
	Look.block(room, Vector3(0.3, 1.3, 5.0), Vector3(-21.4, 0.65, -7.5), BRICK.darkened(0.15), 1, "blocks")
	var coal := Look.surface(Look.paint(Color("1c1a22")), "stone")
	var cinder := Look.surface(Look.paint(Color("2b2731")), "stone")
	for i in 64:
		var out := Vector2(Look._chance(i, 11, 0, 0), Look._chance(i, 12, 0, 0))
		var high := 0.2 + (1.0 - out.length() * 0.6) * 1.1 * absf(Look._chance(i, 13, 0, 0))
		Look.chunk(room, Vector3(0.24, 0.2, 0.22) * (1.0 + 0.5 * Look._chance(i, 14, 0, 0)), Vector3(-23.7 + out.x * 2.0, high, -7.5 + out.y * 2.2), coal if i % 3 > 0 else cinder, 5, Vector3(i * 37.0, i * 53.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.solid(room, Vector3(4.4, 1.0, 4.8), Vector3(-23.7, 0.5, -7.5))
	for z in [0.9, 1.9]:
		Look.box(room, Vector3(33, 0.05, 0.07), Vector3(-7.5, 0.025, z), Look.surface(Look.paint(Look.STEEL.darkened(0.3), false, 0.3), "iron"))
	for i in 28:
		Look.box(room, Vector3(0.18, 0.03, 1.5), Vector3(-23.5 + i * 1.18, 0.015, 1.4), Look.surface(Look.paint(Look.WOOD.darkened(0.35)), "timber")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tub(room, Vector3(-19.5, 0, 1.4))

	# Stores: barrels, crates, a bench with its tools, shelves of tins.
	for at in [Vector3(-10.5, 0, 8.9), Vector3(-9.6, 0, 9.1), Vector3(-10.0, 0, 8.1), Vector3(22.5, 0, 8.8), Vector3(23.4, 0, 8.4), Vector3(24.2, 0, 9.0),
			Vector3(10.4, 0, -8.8), Vector3(11.3, 0, -9.0), Vector3(16.0, 0, -9.1), Vector3(16.9, 0, -8.7), Vector3(17.6, 0, -9.2), Vector3(23.6, 0, -8.6)]:
		_barrel(room, at)
	Look.crate(room, Vector3(1.3, 1.0, 1.1), Vector3(20.6, 0.5, -8.9), Look.WOOD)
	Look.crate(room, Vector3(1.0, 0.8, 1.0), Vector3(20.5, 1.4, -8.9), Color("3a4a5a"))
	Look.crate(room, Vector3(1.2, 1.1, 1.2), Vector3(-15.0, 0.55, 9.1), Color("6b3b2c"))
	Look.crate(room, Vector3(1.0, 0.9, 1.0), Vector3(-16.3, 0.45, 9.2), Look.WOOD)
	_bench(room, Vector3(8.0, 0, 9.2))
	_shelves(room, Vector3(0.5, 0, 9.55))
	_shelves(room, Vector3(16.5, 0, 9.55))

	# The gallery: up three crates, past a water tank, to the upper door.
	Look.block(room, Vector3(17, 0.3, 7.5), Vector3(17.5, 3.05, -6.25), Color("4a3a34"), 1, "planks")
	for x in [9.3, 14.0, 18.0, 22.0, 25.6]:
		Look.block(room, Vector3(0.3, 2.9, 0.3), Vector3(x, 1.45, -2.75), Color("3a2e2c"))
		Look.box(room, Vector3(0.14, 1.2, 0.14), Vector3(x, 2.5, -3.2), Look.paint(Color("3a2e2c")), Vector3(42, 0, 0))
	Look.crate(room, Vector3(1.2, 0.8, 1.8), Vector3(6.0, 0.4, -4.2), Look.WOOD)
	Look.crate(room, Vector3(1.2, 1.6, 1.8), Vector3(7.2, 0.8, -4.2), Color("3a4a5a"))
	Look.crate(room, Vector3(1.2, 2.4, 1.8), Vector3(8.4, 1.2, -4.2), Color("6b3b2c"))
	_rail(room, Vector3(9.0, 3.2, -2.6), Vector3(26.0, 3.2, -2.6))
	_rail(room, Vector3(9.06, 3.2, -10.0), Vector3(9.06, 3.2, -5.2))
	_rail(room, Vector3(9.06, 3.2, -3.2), Vector3(9.06, 3.2, -2.6))
	# The tank leaves the walkway exactly one porter wide.
	Look.solid(room, Vector3(4.2, 3.4, 4.4), Vector3(16.5, 4.9, -7.8))
	Look.turned(room, [Vector2(2.0, 0.0), Vector2(2.12, 0.3), Vector2(2.1, 1.6), Vector2(2.14, 2.9), Vector2(2.0, 3.2), Vector2(0.9, 3.5)], Vector3(16.5, 3.2, -7.8), Look.surface(Look.paint(Color("3f5a55")), "iron"))
	for y in [3.9, 5.0, 6.1]:
		Look.ring(room, 2.14, 0.05, Vector3(16.5, y, -7.8), Look.surface(Look.paint(IRON), "iron"))
	_pipe(room, Vector3(16.5, 6.7, -7.8), Vector3(16.5, 7.0, -7.8), 0.1, Color("5b4a3a"))
	var porter := Things.Usher.new()
	porter.porter = true
	porter.position = Vector3(16.5, 3.2, -4.13)
	room.add_child(porter)

	# Water: three joints that drip, and six wet places on the floor.
	var leaks: Array = []
	for at in [Vector3(-19, 5.6, 5), Vector3(4, 5.6, 2.5), Vector3(11.5, 7.0, -7.9)]:
		var leak := Things.Leak.new()
		leak.position = at
		leak.drop = at.y - (3.3 if at.x > 9.0 else 0.1)
		room.add_child(leak)
		leaks.append(leak)
	var wet := [[Vector3(-19, 0, 5), leaks[0]], [Vector3(-8, 0, 4), null], [Vector3(4, 0, 2.5), leaks[1]],
		[Vector3(13, 0, -6.5), null], [Vector3(11.5, 3.2, -7.9), leaks[2]], [Vector3(21, 0, 6.5), null]]
	var puddles: Array = []
	for spot in wet:
		var puddle := Things.Puddle.new()
		puddle.position = spot[0]
		puddle.source = spot[1]
		puddle.radius = 1.0 if spot[1] != null else 1.3
		room.add_child(puddle)
		puddles.append(puddle)

	# Three Ushers mop, each on its own beat.
	for beat in [[Vector3(-21, 0, 7.6), Vector3(-7, 0, 7.6), 1.1], [Vector3(-18, 0, -3.6), Vector3(2, 0, -3.6), 1.4], [Vector3(9, 0, 4.6), Vector3(24, 0, 4.6), 0.9]]:
		var usher := Things.Usher.new()
		usher.from = beat[0]
		usher.to = beat[1]
		usher.speed = beat[2]
		usher.position = (beat[0] as Vector3).lerp(beat[1], 0.4)
		room.add_child(usher)

	# Light: lamps on chains down the hall, and hooks on the crane rail.
	for i in 6:
		_hanging_lamp(room, Vector3(-20.0 + i * 8.0, 6.2, 3.4 - (i % 2) * 0.5))
	Build.lamp(room, Vector3(14, 2.3, -6.5), Look.LAMP, 1.0, 7.0)
	Build.lamp(room, Vector3(21, 5.6, -6.0), Look.LAMP, 1.2, 8.0)
	Look.box(room, Vector3(40, 0.3, 0.18), Vector3(-2, 9.3, 4.9), Look.surface(Look.paint(IRON), "iron"))
	for i in 5:
		_chain(room, Vector3(-17.0 + i * 7.3, 9.15, 4.9), 9 + (i * 5) % 7)
	for at in [Vector3(-16, 5.5, -6.4), Vector3(0, 5.5, -6.4), Vector3(1.4, 2.9, -0.9), Vector3(-10.6, 2.9, -0.9)]:
		_steam(room, at)

	var west := Build.door(room, Vector3(-25.9, 0, 3), 1.0, true)
	var east := Build.door(room, Vector3(25.9, 3.2, -4.2), -1.0, false)
	var watch := Floors.watch("enginehouse", puddles, func() -> void: Build.open_door(east))
	room.tick = func(delta: float) -> void:
		for tick in ticks:
			tick.call(delta)
		watch.tick.call(delta)
	room.keep = watch.keep
	room.restore = func(was: Dictionary) -> void:
		watch.restore.call(was)
		if watch.seen.open:
			Build.open_door(east, true)
	room.set_meta("open", func() -> bool: return watch.seen.open)
	room.status = func() -> Dictionary:
		return {} if watch.seen.open else {"detail": "%d/%d wet places dry." % [puddles.size() - watch.seen.wet - watch.seen.ice, puddles.size()]}
	room.set_meta("west", west)
	room.spots = [
		{"id": "out", "at": Vector3(-25.0, 0, 3), "radius": 1.5, "prompt": "Go back up"},
		{"id": "up", "at": Vector3(25.0, 3.2, -4.2), "radius": 1.6, "prompt": "Go on"},
	]
	return room


# -------------------------------------------------------------- the frame

## A cast iron column on a stone foot, with a brass band and two brackets.
static func _column(room: Node3D, at: Vector3, tall: float) -> void:
	var iron := Look.surface(Look.paint(IRON), "iron")
	Look.block(room, Vector3(0.9, 0.5, 0.9), at + Vector3(0, 0.25, 0), Look.STONE)
	Look.turned(room, [Vector2(0.3, 0.5), Vector2(0.22, 0.8), Vector2(0.2, tall * 0.5), Vector2(0.18, tall - 0.6), Vector2(0.26, tall - 0.3), Vector2(0.36, tall)], at, iron)
	Look.solid(room, Vector3(0.42, tall, 0.42), at + Vector3(0, tall / 2.0, 0))
	Look.ring(room, 0.235, 0.035, at + Vector3(0, 1.15, 0), Look.surface(Look.paint(Look.BRASS, false, 0.3), "iron"))
	for side in [-1.0, 1.0]:
		Look.box(room, Vector3(0.12, 1.3, 0.12), at + Vector3(0, tall - 0.7, side * 0.5), iron, Vector3(side * 40.0, 0, 0))


## A timber roof truss across the hall: a tie beam, two rafters, a king
## post and two struts.
static func _truss(room: Node3D, x: float) -> void:
	var wood := Look.surface(Look.paint(Look.WOOD.darkened(0.25)), "timber")
	Look.box(room, Vector3(0.26, 0.3, 20), Vector3(x, 9.75, 0), wood)
	Look.box(room, Vector3(0.18, 2.9, 0.18), Vector3(x, 11.2, 0), wood)
	for side in [-1.0, 1.0]:
		Look.box(room, Vector3(0.22, 0.26, 10.4), Vector3(x, 11.2, side * 5.0), wood, Vector3(side * 16.0, 0, 0))
		Look.box(room, Vector3(0.16, 0.18, 5.2), Vector3(x, 10.5, side * 2.5), wood, Vector3(side * -16.0, 0, 0))
		Look.box(room, Vector3(0.3, 0.5, 0.06), Vector3(x, 9.75, side * 5.0), Look.surface(Look.paint(IRON), "iron"))


## A pipe between two points on one axis, with a flange every few metres.
static func _pipe(room: Node3D, from: Vector3, to: Vector3, radius: float, colour: Color) -> void:
	var along := to - from
	var axis := along.abs().max_axis_index()
	var turn := [Vector3(0, 0, 90), Vector3.ZERO, Vector3(90, 0, 0)][axis] as Vector3
	var length := along.length()
	Look.drum(room, radius, radius, length, (from + to) / 2.0, Look.surface(Look.paint(colour), "iron"), turn)
	var flanges := int(length / 3.4)
	for i in flanges:
		var at := from.lerp(to, (float(i) + 0.5) / float(flanges))
		Look.ring(room, radius + 0.03, 0.03, at, Look.surface(Look.paint(colour.darkened(0.3)), "iron"), turn)


## A handwheel on a stem.
static func _valve(room: Node3D, at: Vector3) -> void:
	var red := Look.paint(Color("8c2f2a"))
	Look.drum(room, 0.03, 0.03, 0.5, at + Vector3(0, 0, 0.25), Look.surface(Look.paint(Look.STEEL), "iron"), Vector3(90, 0, 0))
	Look.ring(room, 0.2, 0.025, at + Vector3(0, 0, 0.5), red, Vector3(90, 0, 0))
	for spin in [0.0, 60.0, 120.0]:
		Look.box(room, Vector3(0.38, 0.03, 0.03), at + Vector3(0, 0, 0.5), red, Vector3(0, 0, spin))


## A boiler: a riveted drum in a brick setting, two furnace doors, a
## gauge, a steam dome with its riser, and a flue up through the roof.
static func _boiler(room: Node3D, x: float, lit: bool) -> void:
	Look.block(room, Vector3(4.6, 3.4, 5.0), Vector3(x, 1.7, -7.5), BRICK, 1 | 16, "blocks")
	var plate := Look.surface(Look.paint(IRON.lightened(0.05)), "iron")
	var dark := Look.surface(Look.paint(IRON.darkened(0.3)), "iron")
	var brass := Look.surface(Look.paint(Look.BRASS, false, 0.3), "iron")
	Look.drum(room, 1.75, 1.75, 5.2, Vector3(x, 3.3, -7.2), plate, Vector3(90, 0, 0))
	Look.solid(room, Vector3(3.5, 1.7, 5.2), Vector3(x, 4.2, -7.2), 1 | 16)
	Look.ball(room, Vector3(1.72, 1.72, 0.4), Vector3(x, 3.3, -4.6), plate)
	for z in [-5.2, -6.8, -8.4]:
		Look.ring(room, 1.77, 0.05, Vector3(x, 3.3, z), dark, Vector3(90, 0, 0))
	for i in 14:
		var angle := TAU * float(i) / 14.0
		Look.ball(room, Vector3.ONE * 0.045, Vector3(x + cos(angle) * 1.5, 3.3 + sin(angle) * 1.5, -4.47), dark)
	# The furnace doors, the ash pits under them, and the fire behind.
	for side in [-1.0, 1.0]:
		var door := Vector3(x + side * 0.95, 1.25, -4.96)
		Look.box(room, Vector3(1.0, 0.85, 0.1), door, dark)
		Look.box(room, Vector3(1.14, 0.1, 0.14), door + Vector3(0, 0.47, 0), plate)
		Look.box(room, Vector3(0.08, 0.5, 0.06), door + Vector3(side * 0.42, 0, 0.07), brass)
		Look.quad(room, Vector2(0.62, 0.1), door + Vector3(0, 0.12, 0.06), Look.glow(FIRE if lit else Color("1a171d")))
		Look.quad(room, Vector2(0.62, 0.1), door + Vector3(0, -0.12, 0.06), Look.glow(FIRE.darkened(0.2) if lit else Color("1a171d")))
		Look.quad(room, Vector2(0.9, 0.34), Vector3(door.x, 0.3, -4.99), Look.glow(Color("3a1c14") if lit else Color("131116")))
	if lit:
		Build.lamp(room, Vector3(x, 1.2, -3.8), FIRE, 1.1, 6.0)
	# A pressure gauge, a water glass, and a plate with the maker's name worn off.
	Look.ring(room, 0.24, 0.03, Vector3(x, 4.1, -4.24), brass, Vector3(90, 0, 0))
	Look.quad(room, Vector2(0.4, 0.4), Vector3(x, 4.1, -4.23), Look.glow(Color("b9b2a2")))
	Look.box(room, Vector3(0.02, 0.2, 0.01), Vector3(x + 0.03, 4.14, -4.215), Look.paint(Look.INK, false, 0.0), Vector3(0, 0, -35.0 if lit else 80.0))
	Look.drum(room, 0.035, 0.035, 0.7, Vector3(x + 1.05, 3.5, -4.42), Look.glow(Color(Jewel.AQUA, 0.6)))
	Look.box(room, Vector3(0.7, 0.3, 0.03), Vector3(x - 0.2, 2.6, -4.3), brass, Vector3(0, 0, 2.0))
	# The dome, its safety valve, the riser to the main, and the flue.
	Look.turned(room, [Vector2(0.55, 0.0), Vector2(0.6, 0.35), Vector2(0.52, 0.7), Vector2(0.22, 0.95)], Vector3(x, 4.95, -7.5), plate)
	Look.drum(room, 0.16, 0.16, 1.6, Vector3(x, 6.6, -7.5), Look.surface(Look.paint(COPPER), "iron"))
	Look.drum(room, 0.06, 0.08, 0.5, Vector3(x + 0.9, 5.25, -6.4), brass)
	Look.ball(room, Vector3.ONE * 0.09, Vector3(x + 0.9, 5.55, -6.4), brass)
	Look.drum(room, 0.55, 0.62, 8.2, Vector3(x, 8.9, -9.2), dark)
	Look.ring(room, 0.62, 0.05, Vector3(x, 7.0, -9.2), plate)


# ------------------------------------------------------------ the machines

## The segments of a wheel's rim and its spokes, standing in the X-Y plane
## about `centre`, added to `body` for the bone in `on`.
static func _wheel(body: Body, centre: Vector3, radius: float, wide: float, thick: float, spokes: int, on: Dictionary, rim: Color, arm: Color) -> void:
	var count := clampi(int(radius * 12.0), 8, 20)
	for i in count:
		var angle := TAU * float(i) / float(count)
		var colour := rim.darkened(0.12) if i % 2 == 0 else rim
		if i == 0:
			# One worn stripe of paint, so the eye can see it turn.
			colour = Look.tone(Jewel.CITRINE, true).darkened(0.2)
		body.box(Vector3(2.0 * radius * sin(PI / count) * 1.06, thick, wide), centre + Vector3(cos(angle), sin(angle), 0) * radius, colour, on, Vector3(0, 0, rad_to_deg(angle) + 90.0))
	for i in spokes:
		var angle := TAU * (float(i) + 0.3) / float(spokes)
		body.box(Vector3(radius, thick * 0.7, wide * 0.35), centre + Vector3(cos(angle), sin(angle), 0) * radius * 0.5, arm, on, Vector3(0, 0, rad_to_deg(angle)))
	body.facets([[-wide * 0.7, thick, thick, arm, on], [-wide * 0.5, thick * 2.2, thick * 2.2, arm, on], [wide * 0.5, thick * 2.2, thick * 2.2, arm, on], [wide * 0.7, thick, thick, arm, on]],
		Body.ring(8), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), centre))


static func _bones(skeleton: Skeleton3D, at: Array) -> void:
	for i in at.size():
		skeleton.add_bone("bone%d" % i)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, at[i]))
	skeleton.reset_bone_poses()


static func _machine_paint() -> ShaderMaterial:
	var material := Look.surface(Look.paint(Color.WHITE, true, 0.5, 0.01), "iron")
	material.set_shader_parameter("marks", 1.0)
	return material


## A horizontal steam engine on a brick bed. The flywheel, the connecting
## rod, the crosshead and the governor are one mesh on four bones. Returns
## what turns it: call that every step.
static func _engine(room: Node3D, at: Vector3, phase: float, speed: float) -> Callable:
	var axle := Vector3(-2.2, 2.0, 0)
	var crank := 0.45
	var rod := 2.2
	var plane := 0.7
	var iron := Look.surface(Look.paint(IRON), "iron")
	var green := Look.surface(Look.paint(Color("2f5a4a")), "iron")
	var brass := Look.surface(Look.paint(Look.BRASS, false, 0.3), "iron")
	Look.block(room, Vector3(7.0, 0.6, 2.6), at + Vector3(0, 0.3, 0.1), BRICK.darkened(0.2), 1, "blocks")
	# Nobody walks through a flywheel.
	Look.solid(room, Vector3(3.3, 3.2, 0.9), at + Vector3(axle.x, 2.2, 0))
	Look.solid(room, Vector3(4.2, 2.4, 1.3), at + Vector3(1.4, 1.8, plane))
	for side in [-1.0, 1.0]:
		Look.hewn(room, [[0.0, 0.55, 0.14], [1.15, 0.22, 0.12], [1.55, 0.24, 0.15]], at + Vector3(axle.x, 0.6, side * 0.42), iron, 4, PI / 4.0)
	# The cylinder, its valve chest, and the slide bars the crosshead rides.
	var bore := at + Vector3(axle.x + crank + rod + 1.9, axle.y, plane)
	Look.block(room, Vector3(2.0, 0.92, 1.0), Vector3(bore.x, 1.06, bore.z), IRON.darkened(0.2))
	Look.drum(room, 0.5, 0.5, 1.7, bore, green, Vector3(0, 0, 90))
	for end in [-1.0, 1.0]:
		Look.drum(room, 0.56, 0.56, 0.1, bore + Vector3(end * 0.85, 0, 0), iron, Vector3(0, 0, 90))
		for i in 6:
			var angle := TAU * float(i) / 6.0
			Look.ball(room, Vector3.ONE * 0.04, bore + Vector3(end * 0.91, cos(angle) * 0.44, sin(angle) * 0.44), brass)
	Look.box(room, Vector3(1.2, 0.34, 0.5), bore + Vector3(0, 0.62, 0), green)
	Look.drum(room, 0.09, 0.09, 4.9, Vector3(bore.x, 5.0, bore.z), Look.surface(Look.paint(COPPER), "iron"))
	for high in [-0.24, 0.24]:
		Look.box(room, Vector3(1.9, 0.06, 0.14), at + Vector3(axle.x + rod + 0.1, axle.y + high, plane), Look.surface(Look.paint(Look.STEEL), "iron"))
	for along in [-0.75, 0.95]:
		Look.box(room, Vector3(0.12, 1.2, 0.2), at + Vector3(axle.x + rod + along, 1.2, plane), iron)
	Look.drum(room, 0.04, 0.05, 0.9, bore + Vector3(-0.3, 1.2, 0), Look.surface(Look.paint(Look.STEEL), "iron"))
	# A brass rail keeps the pod off it.
	for i in 6:
		Look.box(room, Vector3(0.05, 0.9, 0.05), at + Vector3(-3.3 + i * 1.32, 1.05, 1.36), brass)
	Look.box(room, Vector3(6.8, 0.05, 0.05), at + Vector3(0, 1.5, 1.36), brass)

	var skeleton := Skeleton3D.new()
	skeleton.position = at
	room.add_child(skeleton)
	var spin := bore - at + Vector3(-0.3, 1.7, 0)
	_bones(skeleton, [axle, axle + Vector3(crank, 0, plane), axle + Vector3(crank + rod, 0, plane), spin])
	var steel := Look.tone(Look.STEEL, true)
	var dark := Look.tone(IRON, true)
	var red := Look.tone(Color("7a2f2a"), true)
	var body := Body.new()
	body.split = 0.1
	_wheel(body, axle, 1.5, 0.34, 0.16, 6, {0: 1.0}, red, dark)
	# The crank disc and its pin turn with the wheel.
	body.facets([[-0.05, 0.62, 0.62, dark, {0: 1.0}], [0.05, 0.6, 0.6, dark, {0: 1.0}]], Body.ring(10), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), axle + Vector3(0, 0, plane - 0.14)))
	body.facets([[-0.3, 0.09, 0.09, steel, {0: 1.0}], [plane - 0.1, 0.09, 0.09, steel, {0: 1.0}]], Body.ring(6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), axle))
	body.knob(Vector3(0.09, 0.09, 0.12), axle + Vector3(crank, 0, plane), steel, {0: 1.0}, 6)
	# The rod swings, the crosshead only slides, and the piston rod follows it.
	body.box(Vector3(rod, 0.13, 0.07), axle + Vector3(crank + rod / 2.0, 0, plane), steel, {1: 1.0})
	body.knob(Vector3(0.14, 0.14, 0.06), axle + Vector3(crank, 0, plane + 0.02), dark, {1: 1.0}, 6, Vector3(90, 0, 0))
	body.knob(Vector3(0.11, 0.11, 0.06), axle + Vector3(crank + rod, 0, plane + 0.02), dark, {1: 1.0}, 6, Vector3(90, 0, 0))
	body.box(Vector3(0.3, 0.4, 0.2), axle + Vector3(crank + rod, 0, plane), dark, {2: 1.0})
	body.box(Vector3(1.9, 0.07, 0.07), axle + Vector3(crank + rod + 0.95, 0, plane), steel, {2: 1.0})
	# The governor: two weights that fly out as it spins.
	body.box(Vector3(0.05, 0.4, 0.05), spin + Vector3(0, 0.1, 0), steel, {3: 1.0})
	for side in [-1.0, 1.0]:
		body.box(Vector3(0.03, 0.36, 0.03), spin + Vector3(side * 0.13, 0.12, 0), steel, {3: 1.0}, Vector3(0, 0, side * 44.0))
		body.knob(Vector3.ONE * 0.075, spin + Vector3(side * 0.26, 0.0, 0), Look.tone(Look.BRASS, true), {3: 1.0}, 6)
	body.rough(0.005, int(at.x * 7.0))
	body.skinned(skeleton, _machine_paint())

	var turn := [phase]
	return func(delta: float) -> void:
		turn[0] = fmod(turn[0] + delta * speed, TAU)
		var angle: float = turn[0]
		var lift := crank * sin(angle)
		skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.BACK, angle))
		skeleton.set_bone_pose_position(1, axle + Vector3(crank * cos(angle), lift, plane))
		skeleton.set_bone_pose_rotation(1, Quaternion(Vector3.BACK, -asin(lift / rod)))
		skeleton.set_bone_pose_position(2, axle + Vector3(crank * cos(angle) + sqrt(rod * rod - lift * lift), 0, plane))
		skeleton.set_bone_pose_rotation(3, Quaternion(Vector3.UP, angle * 4.0))


## A shaft across the hall with a pulley at each of `pulleys` (how far
## along it, in metres from the middle): one mesh on one bone. Returns
## what turns it.
static func _shaft(room: Node3D, at: Vector3, pulleys: Array, speed: float) -> Callable:
	var skeleton := Skeleton3D.new()
	skeleton.position = at
	room.add_child(skeleton)
	_bones(skeleton, [Vector3.ZERO])
	var steel := Look.tone(Look.STEEL, true).darkened(0.2)
	var body := Body.new()
	body.split = 0.1
	var cuts := []
	for i in 11:
		cuts.append([-9.8 + i * 1.96, 0.07, 0.07, steel if i % 2 == 0 else steel.darkened(0.15), {0: 1.0}, 0.006 * Look._chance(i, 21, 0, 0), 0.006 * Look._chance(i, 22, 0, 0)])
	body.facets(cuts, Body.ring(6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	for i in pulleys.size():
		_wheel(body, Vector3(0, 0, pulleys[i]), 0.6 if i == 0 else 0.42 + 0.06 * (i % 3), 0.3, 0.07, 4, {0: 1.0}, Look.tone(Look.WOOD, true), Look.tone(IRON, true))
	body.rough(0.004, int(at.x * 5.0))
	body.skinned(skeleton, _machine_paint())
	# It hangs from the wall at both ends and from the roof in the middle.
	for z in [-9.7, 9.7]:
		Look.box(room, Vector3(0.5, 0.5, 0.5), at + Vector3(0, -0.1, z), Look.surface(Look.paint(IRON), "iron"))
	Look.box(room, Vector3(0.08, 3.6, 0.3), at + Vector3(0, 1.75, 5.6), Look.surface(Look.paint(IRON), "iron"))
	Look.box(room, Vector3(0.08, 3.6, 0.3), at + Vector3(0, 1.75, -4.4), Look.surface(Look.paint(IRON), "iron"))
	var turn := [0.0]
	return func(delta: float) -> void:
		turn[0] = fmod(turn[0] + delta * speed, TAU)
		skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.BACK, turn[0]))


## A feed pump against the wall, with the belt that drives it.
static func _pump(room: Node3D, at: Vector3) -> void:
	var green := Look.surface(Look.paint(Color("2f5a4a")), "iron")
	Look.block(room, Vector3(1.3, 0.5, 1.2), at + Vector3(0, 0.25, 0), BRICK.darkened(0.2), 1, "blocks")
	Look.solid(room, Vector3(1.1, 1.4, 1.0), at + Vector3(0, 1.2, 0))
	Look.turned(room, [Vector2(0.3, 0.0), Vector2(0.34, 0.25), Vector2(0.26, 0.7), Vector2(0.3, 0.95), Vector2(0.12, 1.15)], at + Vector3(0.2, 0.5, 0.2), green)
	Look.drum(room, 0.3, 0.3, 0.2, at + Vector3(-0.1, 1.2, -0.2), Look.surface(Look.paint(Look.WOOD), "timber"), Vector3(90, 0, 0))
	Look.drum(room, 0.07, 0.07, 3.0, at + Vector3(0.2, 2.9, 0.75), Look.surface(Look.paint(Color("4a5a66")), "iron"))
	for side in [-1.0, 1.0]:
		Look.box(room, Vector3(0.02, 7.4, 0.2), Vector3(at.x - 0.1 + side * 0.37, 4.9, at.z - 0.2), Look.paint(Color("2a2420"), false, 0.3), Vector3(0, 0, side * 1.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A board of dials beside the engines.
static func _gauges(room: Node3D, at: Vector3) -> void:
	var brass := Look.surface(Look.paint(Look.BRASS, false, 0.3), "iron")
	Look.block(room, Vector3(0.3, 2.4, 0.3), at + Vector3(0, 1.2, 0), IRON)
	Look.box(room, Vector3(1.9, 1.2, 0.1), at + Vector3(0, 2.0, 0.2), Look.surface(Look.paint(Look.WOOD.darkened(0.3)), "timber"), Vector3(0, 0, 1.5))
	for i in 5:
		var dial := at + Vector3(-0.65 + (i % 3) * 0.65 + (0.3 if i > 2 else 0.0), 2.25 - (i / 3) * 0.5, 0.26)
		Look.ring(room, 0.19, 0.025, dial, brass, Vector3(90, 0, 0))
		Look.quad(room, Vector2(0.32, 0.32), dial + Vector3(0, 0, 0.005), Look.glow(Color("b9b2a2")))
		Look.box(room, Vector3(0.015, 0.16, 0.01), dial + Vector3(0, 0.02, 0.02), Look.paint(Look.INK, false, 0.0), Vector3(0, 0, -60.0 + i * 37.0))


## A coal tub on the rails.
static func _tub(room: Node3D, at: Vector3) -> void:
	var iron := Look.surface(Look.paint(IRON.darkened(0.15)), "iron")
	Look.solid(room, Vector3(1.7, 1.2, 1.3), at + Vector3(0, 0.6, 0))
	Look.hewn(room, [[0.0, 0.75, 0.6], [0.8, 1.15, 0.85]], at + Vector3(0, 0.3, 0), iron, 4, PI / 4.0)
	Look.box(room, Vector3(1.5, 0.1, 1.0), at + Vector3(0, 0.26, 0), iron)
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			Look.drum(room, 0.2, 0.2, 0.07, at + Vector3(x, 0.2, z), Look.surface(Look.paint(Look.STEEL.darkened(0.3)), "iron"), Vector3(90, 0, 0))
	for i in 9:
		Look.chunk(room, Vector3(0.22, 0.16, 0.2), at + Vector3(Look._chance(i, 31, 0, 0) * 0.5, 1.12, Look._chance(i, 32, 0, 0) * 0.35), Look.paint(Color("1c1a22")), 5, Vector3(i * 41.0, i * 67.0, 0))


static func _barrel(room: Node3D, at: Vector3) -> void:
	var key := int(at.x * 13.0 + at.z * 7.0)
	var wood := Look.surface(Look.paint(Look.WOOD.lightened(0.08 * Look._chance(key, 41, 0, 0))), "timber")
	Look.turned(room, [Vector2(0.27, 0.0), Vector2(0.33, 0.25), Vector2(0.35, 0.5), Vector2(0.33, 0.75), Vector2(0.27, 1.0)], at, wood)
	Look.solid(room, Vector3(0.6, 1.0, 0.6), at + Vector3(0, 0.5, 0))
	for y in [0.2, 0.8]:
		Look.ring(room, 0.325, 0.02, at + Vector3(0, y, 0), Look.surface(Look.paint(IRON), "iron"))


## A workbench: a vice, a row of tools on the wall and a few left out.
static func _bench(room: Node3D, at: Vector3) -> void:
	var wood := Look.surface(Look.paint(Look.WOOD), "timber")
	var steel := Look.surface(Look.paint(Look.STEEL), "iron")
	Look.solid(room, Vector3(3.4, 0.95, 0.9), at + Vector3(0, 0.475, 0))
	Look.box(room, Vector3(3.4, 0.1, 0.9), at + Vector3(0, 0.9, 0), wood)
	for x in [-1.55, 1.55]:
		for z in [-0.35, 0.35]:
			Look.box(room, Vector3(0.12, 0.86, 0.12), at + Vector3(x, 0.43, z), wood)
	Look.box(room, Vector3(3.1, 0.06, 0.7), at + Vector3(0, 0.3, 0), wood)
	Look.box(room, Vector3(0.3, 0.22, 0.2), at + Vector3(-1.2, 1.06, -0.3), Look.surface(Look.paint(IRON), "iron"))
	Look.drum(room, 0.02, 0.02, 0.4, at + Vector3(-1.2, 1.06, -0.5), steel, Vector3(0, 0, 90))
	Look.box(room, Vector3(3.2, 1.0, 0.04), at + Vector3(0, 1.9, 0.32), Look.surface(Look.paint(Look.WOOD.darkened(0.3)), "timber"))
	for i in 9:
		var hang := at + Vector3(-1.35 + i * 0.34, 1.9 + 0.05 * Look._chance(i, 51, 0, 0), 0.28)
		Look.box(room, Vector3(0.04, 0.36 + 0.1 * (i % 3), 0.03), hang, steel if i % 2 == 0 else wood, Vector3(0, 0, 4.0 * Look._chance(i, 52, 0, 0)))
		Look.box(room, Vector3(0.12, 0.07, 0.04), hang + Vector3(0, 0.2 + 0.05 * (i % 3), 0), steel)
	Look.drum(room, 0.08, 0.1, 0.22, at + Vector3(0.9, 1.06, 0.1), Look.paint(Color("8c2f2a")))
	Look.box(room, Vector3(0.5, 0.03, 0.06), at + Vector3(0.2, 0.97, -0.1), steel, Vector3(0, 24, 0))
	Look.box(room, Vector3(0.4, 0.05, 0.3), at + Vector3(-0.3, 0.98, 0.15), Look.paint(Color("b9b2a2"), false, 0.6), Vector3(0, -8, 0))


## Shelves on the wall, with tins, jars and oil cans.
static func _shelves(room: Node3D, at: Vector3) -> void:
	var wood := Look.surface(Look.paint(Look.WOOD.darkened(0.15)), "timber")
	var tins := [Color("8c2f2a"), Color("2f5a4a"), Color("a8843c"), Color("4a5a66"), Color("5b4a3a")]
	for side in [-1.0, 1.0]:
		Look.box(room, Vector3(0.08, 2.6, 0.4), at + Vector3(side * 1.8, 1.3, 0), wood)
	for row in 4:
		var y := 0.5 + row * 0.62
		Look.box(room, Vector3(3.6, 0.05, 0.4), at + Vector3(0, y, 0), wood)
		for i in 7:
			var key := row * 7 + i + int(at.x * 3.0)
			if Look._chance(key, 61, 0, 0) > 0.55:
				continue
			var wide := 0.07 + 0.03 * absf(Look._chance(key, 62, 0, 0))
			var tall := 0.16 + 0.14 * absf(Look._chance(key, 63, 0, 0))
			Look.drum(room, wide * (0.8 if key % 4 == 0 else 1.0), wide, tall, at + Vector3(-1.5 + i * 0.5 + 0.08 * Look._chance(key, 64, 0, 0), y + 0.03 + tall / 2.0, -0.02), Look.paint(tins[posmod(key, 5)])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.solid(room, Vector3(3.7, 2.6, 0.4), at + Vector3(0, 1.3, 0))


## A handrail with a baluster every stride, between two points on one axis.
static func _rail(room: Node3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var length := along.length()
	var across := absf(along.x) < absf(along.z)
	var size := Vector3(0.1, 1.0, length) if across else Vector3(length, 1.0, 0.1)
	var mid := (from + to) / 2.0
	Look.solid(room, size, mid + Vector3(0, 0.5, 0))
	var brass := Look.surface(Look.paint(Look.BRASS, false, 0.3), "iron")
	Look.box(room, Vector3(0.08, 0.07, length) if across else Vector3(length, 0.07, 0.08), mid + Vector3(0, 1.0, 0), brass)
	Look.box(room, Vector3(0.04, 0.04, length) if across else Vector3(length, 0.04, 0.04), mid + Vector3(0, 0.5, 0), Look.surface(Look.paint(IRON), "iron"))
	var posts := maxi(int(length / 0.75), 1)
	for i in posts + 1:
		Look.box(room, Vector3(0.05, 1.0, 0.05), from.lerp(to, float(i) / float(posts)) + Vector3(0, 0.5, 0), Look.paint(Look.INK, false, 0.0))


## A lamp on a rod: a tin shade, a bulb and the light it gives.
static func _hanging_lamp(room: Node3D, at: Vector3) -> void:
	Look.box(room, Vector3(0.03, 9.6 - at.y, 0.03), Vector3(at.x, (9.6 + at.y) / 2.0, at.z), Look.paint(Look.INK, false, 0.0))
	Look.turned(room, [Vector2(0.06, 0.3), Vector2(0.12, 0.22), Vector2(0.42, 0.0)], at, Look.surface(Look.paint(Color("2f5a4a")), "iron"))
	Look.ball(room, Vector3.ONE * 0.1, at + Vector3(0, 0.02, 0), Look.glow(Look.LAMP))
	Build.lamp(room, at + Vector3(0, -0.5, 0), Look.LAMP, 1.5, 12.0)


## A chain of `links` hanging from `top`, with a hook on the end.
static func _chain(room: Node3D, top: Vector3, links: int) -> void:
	var iron := Look.surface(Look.paint(IRON.darkened(0.2)), "iron")
	for i in links:
		var link := Look.ring(room, 0.06, 0.016, top + Vector3(0, -0.06 - i * 0.1, 0), iron, Vector3(90, 90.0 * (i % 2), 0))
		link.scale = Vector3(1.0, 1.0, 1.4)
		link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var end := top + Vector3(0, -0.1 - links * 0.1, 0)
	Look.hewn(room, [[0.0, 0.035, 0.035], [-0.2, 0.04, 0.04, 0.0, 0.02], [-0.32, 0.035, 0.035, 0.0, 0.12], [-0.3, 0.03, 0.03, 0.0, 0.22], [-0.18, 0.008, 0.008, 0.0, 0.25]], end, iron, 5)


## Steam escaping from a joint.
static func _steam(room: Node3D, at: Vector3) -> void:
	var steam := CPUParticles3D.new()
	steam.position = at
	steam.amount = 14
	steam.lifetime = 2.2
	steam.direction = Vector3.UP
	steam.spread = 16.0
	steam.gravity = Vector3.ZERO
	steam.initial_velocity_min = 0.5
	steam.initial_velocity_max = 1.0
	steam.scale_amount_min = 0.7
	steam.scale_amount_max = 1.8
	var puff := QuadMesh.new()
	puff.size = Vector2(0.6, 0.6)
	var mist := Look.glow(Color(0.94, 0.92, 0.98, 0.12))
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var soft := GradientTexture2D.new()
	soft.gradient = fade
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64
	mist.albedo_texture = soft
	mist.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mist.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mist.distance_fade_min_distance = 0.8
	mist.distance_fade_max_distance = 2.5
	puff.material = mist
	steam.mesh = puff
	room.add_child(steam)
