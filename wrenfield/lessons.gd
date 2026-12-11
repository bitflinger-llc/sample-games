extends RefCounted
## Where first years are taught: Dr. Ferrant's classroom. A lecture room
## with three benches, a flask on each, and a board along the far wall.
## Each flask has a warmth it wants to be kept at, and the three are
## different. The door opens once all three have been held where they
## belong, together, for `HOLD` seconds.
##
## Sent: classroom.flasks {held}, classroom.slipped, classroom.done.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")

const PLASTER := Color("57525f")
const OAK := Color("5c452f")
## Seconds all three flasks have to stay in their bands.
const HOLD := 10.0
## Where each bench stands, and the band its flask wants: hot, cold, and
## only just warm, which is the hard one.
const BENCHES := [
	{"at": Vector3(-3.4, 0, -1.6), "low": 0.42, "high": 0.76, "title": "red flask"},
	{"at": Vector3(0.4, 0, 1.4), "low": -0.76, "high": -0.42, "title": "blue flask"},
	{"at": Vector3(4.0, 0, -1.4), "low": 0.12, "high": 0.4, "title": "amber flask"},
]


## A lab bench: a thick top on two trestles, with a sink nobody uses.
static func _bench(room: Node3D, at: Vector3, turn: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	room.add_child(holder)
	var wood := Look.surface(Look.paint(OAK), "timber")
	Look.box(holder, Vector3(2.2, 0.09, 0.9), Vector3(0, 0.9, 0), wood, Vector3(0, 0, 0.4))
	for side in [-1.0, 1.0]:
		Look.box(holder, Vector3(0.1, 0.86, 0.74), Vector3(side * 0.9, 0.43, 0), Look.surface(Look.paint(OAK.darkened(0.2)), "timber"), Vector3(0, 0, 0.8 * side))
	Look.box(holder, Vector3(1.7, 0.08, 0.06), Vector3(0, 0.3, 0.2), Look.surface(Look.paint(OAK.darkened(0.25)), "timber"), Vector3(0, 1.0, 0))
	Look.box(holder, Vector3(0.4, 0.03, 0.3), Vector3(-0.75, 0.95, 0.1), Look.surface(Look.paint(Color("8a8f98")), "iron"), Vector3(0, 4, 0))
	Look.drum(holder, 0.012, 0.012, 0.22, Vector3(-0.75, 1.06, -0.12), Look.paint(Look.BRASS, false, 0.3), Vector3(12, 0, 0))
	Look.solid(holder, Vector3(2.2, 0.94, 0.9), Vector3(0, 0.47, 0))
	return holder


## A row of desks for the ones who are watching: a long top and a bench.
static func _desks(room: Node3D, z: float, rise: float) -> void:
	var wood := Look.surface(Look.paint(OAK.lightened(0.05)), "timber")
	Look.block(room, Vector3(11.0, rise, 1.5), Vector3(-1.0, rise / 2.0, z), PLASTER.darkened(0.25))
	Look.box(room, Vector3(10.4, 0.06, 0.42), Vector3(-1.0, rise + 0.74, z - 0.3), wood, Vector3(-4, 0, 0.2))
	Look.box(room, Vector3(10.4, 0.05, 0.3), Vector3(-1.0, rise + 0.44, z + 0.3), wood, Vector3(0, 0, -0.2))
	for i in 6:
		Look.box(room, Vector3(0.06, 0.74, 0.3), Vector3(-6.0 + i * 2.0, rise + 0.37, z - 0.3), Look.surface(Look.paint(Color("3f3d49")), "iron"), Vector3(0, 0, 1.0 - 0.4 * i))


static func classroom() -> Node3D:
	var room := Room.new()
	room.id = "classroom"
	Build.shell(room, Vector3(-9, 0, -6), Vector3(9, 5.6, 6), Color("4d4540"), PLASTER)
	room.entrance = Vector3(-7.6, 0, -3.6)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("1b1a22"), Color("7d7a8c"), 2.1, 0.005)
	Build.sun(room, Vector3(-44, 150, 0), Look.DAYLIGHT, 1.4)
	Look.box(room, Vector3(18, 0.03, 12), Vector3(0, 0.0, 0), Look.built(Look.paint(OAK.darkened(0.3), false, 0.5), "planks"))
	# Tall windows down the north wall, and the rain still on them.
	for i in 4:
		Build.window(room, Vector3(-6.0 + i * 4.0, 3.0, -5.98), Vector2(1.8, 3.4), i != 2)
	# The board: three panels, the middle one hung a little low, and what
	# is left of last period on it.
	var slate := Look.paint(Color("20262a"), false, 0.3)
	for i in 3:
		Look.box(room, Vector3(0.08, 1.5, 2.3), Vector3(8.9, 2.3 - (0.06 if i == 1 else 0.0), -2.5 + i * 2.5), slate, Vector3(0, 0, 0.5 * (i - 1)))
	Look.box(room, Vector3(0.14, 0.07, 7.6), Vector3(8.84, 1.5, 0), Look.surface(Look.paint(OAK), "timber"), Vector3(0.4, 0, 0))
	var chalk := Look.paint(Color("cfcabc"), false, 0.0)
	for i in 5:
		Look.box(room, Vector3(0.01, 0.025, 1.3 - 0.2 * i), Vector3(8.85, 2.8 - i * 0.22, -2.6 + 0.08 * i), chalk, Vector3(1.5 - 0.7 * i, 0, 0))
	Look.ring(room, 0.34, 0.012, Vector3(8.85, 2.4, 0.1), chalk, Vector3(0, 0, 90))
	Look.box(room, Vector3(0.01, 0.02, 0.5), Vector3(8.85, 2.4, 0.1), chalk, Vector3(38, 0, 0))
	# Ten lamps over the board. They count the seconds the flasks have held.
	var lamps: Array[StandardMaterial3D] = []
	for i in int(HOLD):
		var bulb := Look.glow(Color("3a3944"))
		lamps.append(bulb)
		Look.ball(room, Vector3.ONE * 0.07, Vector3(8.82, 3.5, -2.7 + i * 0.6), bulb)
	# Her desk, a lectern, and shelves of things in jars.
	var desk := Look.solid(room, Vector3(0.9, 0.8, 2.0), Vector3(7.2, 0.4, 3.6))
	Look.box(desk, Vector3(0.9, 0.07, 2.0), Vector3(0, 0.4, 0), Look.surface(Look.paint(OAK.darkened(0.1)), "timber"), Vector3(0, 1.5, 0))
	Look.box(desk, Vector3(0.8, 0.74, 1.8), Vector3(0, 0, 0), Look.surface(Look.paint(OAK.darkened(0.3)), "timber"))
	Look.box(desk, Vector3(0.3, 0.05, 0.42), Vector3(-0.1, 0.46, 0.4), Look.paint(Color("b9b2a2"), false, 0.5), Vector3(0, 14, 0))
	Look.box(desk, Vector3(0.28, 0.04, 0.4), Vector3(0.1, 0.5, -0.5), Look.paint(Color("6b2a3a"), false, 0.5), Vector3(0, -9, 0))
	Look.box(room, Vector3(0.5, 1.1, 0.5), Vector3(6.6, 0.55, -3.9), Look.surface(Look.paint(OAK.darkened(0.15)), "timber"), Vector3(0, 12, 0))
	Look.box(room, Vector3(0.6, 0.05, 0.5), Vector3(6.6, 1.14, -3.9), Look.surface(Look.paint(OAK), "timber"), Vector3(14, 12, 0))
	for shelf in 3:
		Look.box(room, Vector3(5.0, 0.05, 0.34), Vector3(3.0, 1.3 + shelf * 0.7, 5.8), Look.surface(Look.paint(OAK.darkened(0.2)), "timber"), Vector3(0, 0, 0.3 - 0.3 * shelf))
		for i in 8:
			var off := Look._chance(i, shelf, 5, 2)
			var tint: Color = [Jewel.AQUA, Jewel.CITRINE, Jewel.AMETHYST, Jewel.EMERALD][(i + shelf) % 4]
			Look.drum(room, 0.07 + 0.02 * absf(off), 0.08, 0.2 + 0.08 * off, Vector3(0.9 + i * 0.6 + 0.05 * off, 1.45 + shelf * 0.7, 5.8), Look.paint(tint.darkened(0.45), true))
	# Two rows of desks for whoever is watching, the back one stepped up.
	_desks(room, 3.5, 0.0)
	_desks(room, 4.9, 0.3)
	Build.lamp(room, Vector3(-3, 4.6, 0), Look.LAMP, 1.5, 11.0)
	Build.lamp(room, Vector3(4, 4.6, 0), Color("d9c9a8"), 1.5, 11.0)

	var flasks: Array = []
	for i in BENCHES.size():
		var bench: Dictionary = BENCHES[i]
		_bench(room, bench.at, 0.06 * (i - 1))
		var flask := Things.Vessel.new()
		flask.low = bench.low
		flask.high = bench.high
		flask.position = bench.at + Vector3(0.2, 0.95, 0)
		room.add_child(flask)
		flask.title = bench.title
		flasks.append(flask)
	var out := Build.door(room, Vector3(-8.9, 0, 3.6), 1.0, false)

	var seen := {"held": 0, "time": 0.0, "done": false}
	room.tick = func(delta: float) -> void:
		if seen.done:
			return
		var held := 0
		for flask in flasks:
			held += int(flask.held)
		if held != seen.held:
			seen.held = held
			Variations.emit_event("classroom.flasks", {"held": held})
		if held == flasks.size():
			seen.time += delta
		elif seen.time > 0.0:
			if seen.time > 2.0:
				Variations.emit_event("classroom.slipped", {})
			seen.time = 0.0
		for i in lamps.size():
			lamps[i].albedo_color = Jewel.EMERALD if seen.time > float(i) else Color("3a3944")
		if seen.time >= HOLD:
			seen.done = true
			Build.open_door(out)
			Variations.emit_event("classroom.done", {})
	room.set_meta("open", func() -> bool: return seen.done)
	room.spots = [
		{"id": "ferrant", "at": Vector3(6.4, 0, 1.2), "radius": 2.0, "prompt": "Talk"},
		{"id": "out", "at": Vector3(-8.0, 0, 3.6), "radius": 1.5, "prompt": "Go on",
			"when": func() -> bool: return seen.done},
	]
	return room
