extends RefCounted
## The boathouse at the bottom of the lawn: cedar, one stove, eight bunks and
## the harbour behind two big doors. The end by the door is one shared room.
## Past the stove a new pine wall runs down to the water, with four bunks
## each side of it. Nothing here has to be solved. The stove is burning low,
## and anyone who likes can warm it up.
##
## Sent: boathouse.warmed, the first time the stove is brought up.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Thermal := preload("res://layers/kinesis-kit/thermal.gd")

const CEDAR := Color("6d6a68")
const PINE := Color("a88457")
const IRON := Color("35333d")
## The eight bunks, four each side of the wall, nearest the door first.
const BUNKS := [Vector3(1.3, 0, -3.1), Vector3(3.4, 0, -3.1), Vector3(5.5, 0, -3.1), Vector3(7.6, 0, -3.1),
	Vector3(1.3, 0, 3.1), Vector3(3.4, 0, 3.1), Vector3(5.5, 0, 3.1), Vector3(7.6, 0, 3.1)]


## A cast-iron stove. It only ever gets warmer: brought up once, it stays up.
class Stove extends Thermal:
	var lit := false
	var _lamp: OmniLight3D
	var _door: StandardMaterial3D

	func _ready() -> void:
		title = "stove"
		mass = 1.6
		drift = 0.1
		anchor = Vector3(0, 0.75, 0.35)
		var iron := Look.surface(Look.paint(IRON), "iron")
		var body := Look.solid(self, Vector3(0.9, 1.15, 0.8), Vector3(0, 0.6, 0))
		Look.box(body, Vector3(0.86, 0.85, 0.74), Vector3(0, 0.02, 0), iron, Vector3(0, 1.5, 0))
		Look.box(body, Vector3(1.0, 0.08, 0.88), Vector3(0, 0.48, 0), iron, Vector3(0, -1.0, 0.6))
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			Look.box(body, Vector3(0.1, 0.22, 0.1), Vector3(corner.x * 0.34, -0.5, corner.y * 0.28), iron, Vector3(corner.y * 5.0, 0, corner.x * -5.0))
		_door = Look.glow(Color("7a3418"))
		Look.box(body, Vector3(0.5, 0.36, 0.03), Vector3(0, 0.06, 0.38), iron)
		for i in 3:
			Look.box(body, Vector3(0.36, 0.05, 0.02), Vector3(0, -0.04 + i * 0.1, 0.405), _door)
		# The flue, up through the roof, with wire round its collar.
		Look.drum(self, 0.11, 0.12, 4.2, Vector3(0.1, 3.2, -0.12), iron, Vector3(0, 0, 1.0))
		for i in 3:
			Look.ring(self, 0.13, 0.012, Vector3(0.08, 1.45 + i * 0.03, -0.12), Look.paint(Look.BRASS, false, 0.3), Vector3(4.0 * i - 4.0, 0, 3.0))
		_lamp = Build.lamp(self, Vector3(0, 1.0, 0.9), Color("f08a3c"), 0.9, 5.0)

	## Brings it up without anyone having cast on it.
	func put_lit() -> void:
		lit = true
		live = false
		heat = 1.0
		state = "hot"
		drift = 0.0

	func _crossed(now: String) -> void:
		if now == "hot" and not lit:
			put_lit()
			Variations.emit_event("boathouse.warmed", {})

	func _process(_delta: float) -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var up := clampf(heat, 0.0, 1.0)
		_door.albedo_color = Color("7a3418").lerp(Color("ffb04a"), up * (0.92 + 0.08 * sin(t * 7.0)))
		_lamp.light_energy = (0.9 + 1.6 * up) * (0.95 + 0.05 * sin(t * 5.3)) * float(Look.LAMPS.get(Look.look(), 1.0))


static func _bunk(room: Node3D, at: Vector3, number: int) -> void:
	var iron := Look.surface(Look.paint(IRON.lightened(0.1)), "iron")
	var side := signf(at.z)
	var blanket: Color = [Color("6b2a3a"), Color("1f4390"), Color("125c48"), Color("7a5a24")][number % 4]
	var bed := Look.solid(room, Vector3(0.95, 0.55, 1.7), at + Vector3(0, 0.27, 0))
	Look.box(bed, Vector3(0.9, 0.14, 1.64), Vector3(0, 0.12, 0), Look.surface(Look.paint(Color("b9b2a2")), "cloth"))
	Look.box(bed, Vector3(0.96, 0.08, 1.1), Vector3(0, 0.2, -side * 0.24), Look.surface(Look.paint(blanket), "cloth"), Vector3(0, 1.5 - number % 3, 0))
	Look.box(bed, Vector3(0.6, 0.1, 0.34), Vector3(0.03, 0.23, side * 0.6), Look.surface(Look.paint(Color("d8d2c0")), "cloth"), Vector3(0, 6.0 - 3.0 * (number % 4), 0))
	for x in [-0.45, 0.45]:
		Look.box(bed, Vector3(0.05, 0.95, 0.05), Vector3(x, 0.18, side * 0.82), iron)
		Look.box(bed, Vector3(0.05, 0.7, 0.05), Vector3(x, 0.05, -side * 0.82), iron)
	Look.box(bed, Vector3(0.92, 0.05, 0.05), Vector3(0, 0.62, side * 0.82), iron, Vector3(0, 0, 0.8))
	Look.trunk(room, Vector3(0.75, 0.4, 0.42), at + Vector3(0.04, 0.2, -side * 1.2), [Color("55604a"), Color("6b4a2c"), Color("3a4a5a")][number % 3])


## The room. Its meta `bunks` is where each of the eight bunks can be
## reached from, for a game to give out.
static func boathouse() -> Node3D:
	var room := Room.new()
	room.id = "boathouse"
	Build.shell(room, Vector3(-9, 0, -4.2), Vector3(9, 5.2, 4.2), Color("5a4a3c"), CEDAR)
	room.entrance = Vector3(-7.4, 0, 0)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("14131a"), Color("8a7a72"), 1.8, 0.006)
	Build.sun(room, Vector3(-40, 160, 0), Color("a8b4c4"), 0.7)
	# A storybook room is given its boards with its walls.
	if not Look.story():
		Look.box(room, Vector3(18, 0.03, 8.4), Vector3(0, 0, 0), Look.built(Look.paint(Color("5a4a3c"), false, 0.5), "planks"))
	var cedar := Look.surface(Look.paint(CEDAR.darkened(0.25)), "timber")
	for i in 7:
		var x := -8.0 + i * 2.7
		Look.box(room, Vector3(0.16, 0.2, 8.4), Vector3(x, 4.2, 0), cedar, Vector3(0.4, 0, 0.6))
		for side in [-1.0, 1.0]:
			Look.box(room, Vector3(0.18, 4.6, 0.16), Vector3(x, 2.3, side * 4.1), cedar, Vector3(0, 0, 0.5 * side))
	# Two old sash windows at the end where people live.
	for x in [-6.6, -4.2]:
		Build.window(room, Vector3(x, 2.2, -4.18), Vector2(1.2, 1.5), false)
	Build.lamp(room, Vector3(-5.2, 3.2, 0.4), Look.LAMP, 1.5, 7.5)
	Look.drum(room, 0.09, 0.14, 0.2, Vector3(-5.2, 3.5, 0.4), Look.paint(Look.BRASS, false, 0.3))
	for side in [-1.0, 1.0]:
		Build.lamp(room, Vector3(4.4, 3.0, side * 2.0), Look.LAMP, 1.1, 6.5)
		Look.ball(room, Vector3.ONE * 0.09, Vector3(4.4, 3.3, side * 2.0), Look.glow(Look.LAMP))
	var stove := Stove.new()
	stove.position = Vector3(-2.3, 0, -3.3)
	room.add_child(stove)
	# The long table and its benches.
	var wood := Look.surface(Look.paint(Color("5c452f")), "timber")
	var table := Look.solid(room, Vector3(3.2, 0.76, 0.9), Vector3(-3.6, 0.38, 1.6))
	Look.box(table, Vector3(3.2, 0.07, 0.9), Vector3(0, 0.35, 0), wood, Vector3(0, 0.6, 0.4))
	for x in [-1.3, 1.3]:
		Look.box(table, Vector3(0.12, 0.7, 0.7), Vector3(x, -0.03, 0), wood, Vector3(0, 0, x))
	Look.drum(table, 0.05, 0.05, 0.12, Vector3(-0.7, 0.44, 0.1), Look.paint(Color("d8d2c0"), true))
	Look.drum(table, 0.05, 0.05, 0.12, Vector3(0.5, 0.44, -0.2), Look.paint(Jewel.AQUA.darkened(0.3), true))
	for side in [-0.8, 0.8]:
		var bench := Look.solid(room, Vector3(3.0, 0.42, 0.3), Vector3(-3.6, 0.21, 1.6 + side))
		Look.box(bench, Vector3(3.0, 0.06, 0.3), Vector3(0, 0.18, 0), wood)
		for x in [-1.1, 1.1]:
			Look.box(bench, Vector3(0.08, 0.38, 0.26), Vector3(x, 0, 0), wood)
	# The bathroom: a plywood box in the corner. Its door stops short.
	var ply := Look.surface(Look.paint(PINE.lightened(0.12)), "timber")
	var bath := Look.solid(room, Vector3(2.2, 2.4, 1.7), Vector3(-7.9, 1.2, 3.35))
	Look.box(bath, Vector3(2.2, 2.4, 1.7), Vector3.ZERO, ply)
	Look.box(bath, Vector3(0.8, 1.85, 0.05), Vector3(0.3, 0.05, -0.87), Look.surface(Look.paint(PINE.darkened(0.2)), "timber"))
	Look.box(bath, Vector3(0.8, 0.14, 0.03), Vector3(0.3, -0.98, -0.86), Look.paint(Look.INK, false, 0.0))
	# The new wall, down the middle to the water, and a curtain each side.
	var wall := Look.solid(room, Vector3(9.4, 2.5, 0.14), Vector3(4.3, 1.25, 0), 1 | 16)
	for i in 5:
		Look.box(wall, Vector3(9.4, 0.48, 0.12), Vector3(0, -1.0 + i * 0.5, 0.01 * (i % 2)), Look.surface(Look.paint(PINE.darkened(0.03 * (i % 3))), "timber"), Vector3(0, 0, 0.1 * (i % 3 - 1)))
	for side in [-1.0, 1.0]:
		Look.box(room, Vector3(0.02, 0.02, 4.1), Vector3(-0.35, 2.4, side * 2.1), Look.paint(Look.INK, false, 0.0))
		for i in 5:
			Look.box(room, Vector3(0.05, 2.0, 0.2), Vector3(-0.35 + 0.05 * (i % 2), 1.4, side * (4.0 - i * 0.19)), Look.surface(Look.paint(Color("8f8672")), "cloth"), Vector3(0, 18.0 * (i % 2) - 9.0, 0))
	for i in BUNKS.size():
		_bunk(room, BUNKS[i], i)
	# The big doors onto the slipway, chained, with the harbour in the gaps.
	for side in [-1.0, 1.0]:
		for i in 4:
			Look.box(room, Vector3(0.12, 3.4, 0.9), Vector3(8.86, 1.7, side * (0.62 + i * 0.95)), cedar, Vector3(0.3 * (i % 2), 0, 0))
			Look.box(room, Vector3(0.02, 3.3, 0.03), Vector3(8.8, 1.7, side * (1.09 + i * 0.95)), Look.glow(Color("7f98b0")))
	var harbour := Build.lamp(room, Vector3(8.0, 1.2, 0), Color("7f98b0"), 0.7, 4.0)
	harbour.position.y = 1.4
	Build.door(room, Vector3(-8.9, 0, 0), 1.0, true)

	room.keep = func() -> Dictionary: return {"warm": stove.lit}
	room.restore = func(was: Dictionary) -> void:
		if bool(was.get("warm", false)):
			stove.put_lit()
	room.set_meta("warm", func() -> bool: return stove.lit)
	var beside: Array = []
	for bunk: Vector3 in BUNKS:
		# In the clear way along the wall, at the foot of it.
		beside.append(Vector3(bunk.x, 0, signf(bunk.z) * 1.0))
	room.set_meta("bunks", beside)
	room.spots = [
		{"id": "out", "at": Vector3(-8.3, 0, 0), "radius": 0.8, "prompt": "Go out"},
	]
	return room
