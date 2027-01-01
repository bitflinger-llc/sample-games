extends RefCounted
## The dining hall: long tables under a roof like an upturned boat, and at
## the far end the kitchen hatch, behind two walls of tray racks. Each wall
## has one gap, each gap has a trolley parked in it, and each trolley has a
## kitchen arm whose whole job is to put it back. A Push or a Pull moves a
## trolley out of its gap. A few seconds later the arm returns it, unless
## its elbow has been chilled until it seizes.
##
## Sent: dining.tidied {arm}, dining.seized {arm}, dining.served.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Thermal := preload("res://layers/kinesis-kit/thermal.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")

const PLASTER := Color("5a5560")
const OAK := Color("5c452f")
const STEEL := Color("7c828c")


## A kitchen arm on a post. It folds up out of the way until its trolley
## is somewhere other than `home`, waits `patience` seconds to be sure,
## and then reaches over and slides it back. Chill its elbow until it
## freezes and it stops where it is until it thaws.
class Arm extends Thermal:
	var trolley: Node3D
	var home := Vector3.ZERO
	var patience := 5.0
	var number := 1
	var _wait := 0.0
	var _reach := 0.0
	var _skeleton: Skeleton3D
	var _halo: MeshInstance3D

	func _ready() -> void:
		title = ["near", "far"][clampi(number - 1, 0, 1)] + " kitchen arm"
		mass = 1.4
		drift = 0.045
		anchor = Vector3(0, 1.75, 0)
		_skeleton = Skeleton3D.new()
		add_child(_skeleton)
		_skeleton.add_bone("base")
		_skeleton.add_bone("upper")
		_skeleton.set_bone_parent(1, 0)
		_skeleton.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0, 1.7, 0)))
		_skeleton.add_bone("fore")
		_skeleton.set_bone_parent(2, 1)
		_skeleton.set_bone_rest(2, Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)))
		_skeleton.reset_bone_poses()
		var steel := Look.tone(STEEL, true)
		var made := Body.new()
		# The post, bolted to the floor a little off square.
		made.box(Vector3(0.5, 0.08, 0.46), Vector3(0, 0.04, 0), steel.darkened(0.3), {0: 1.0}, Vector3(0, 7, 0))
		made.facets([[0.08, 0.13, 0.13, steel.darkened(0.15), {0: 1.0}], [0.9, 0.1, 0.11, steel, {0: 1.0}, 0.01, 0.0], [1.6, 0.11, 0.1, steel, {0: 1.0}], [1.7, 0.15, 0.15, Color("b9832a"), {0: 1.0}]], Body.ring(6))
		# Upper arm, elbow, forearm, and a flat hand for pushing trolleys.
		made.facets([[1.7, 0.09, 0.08, steel, {1: 1.0}], [2.4, 0.075, 0.08, steel, {1: 1.0}, 0.0, 0.012], [2.92, 0.07, 0.07, steel.darkened(0.1), {1: 1.0}], [3.0, 0.12, 0.12, Color("b9832a"), {1: 0.5, 2: 0.5}]], Body.ring(5, 0.3))
		made.facets([[3.0, 0.07, 0.065, steel, {2: 1.0}], [3.6, 0.055, 0.06, steel, {2: 1.0}, -0.01, 0.0], [3.95, 0.05, 0.05, steel.darkened(0.1), {2: 1.0}]], Body.ring(5))
		made.box(Vector3(0.34, 0.07, 0.3), Vector3(0.02, 3.98, 0), Color("d8d2e6"), {2: 1.0}, Vector3(0, 0, 4))
		made.rough(0.005, 11 + number)
		made.skinned(_skeleton, Look.surface(Look.paint(Color.WHITE, true, 0.5, 0.008), "iron"))
		Look.solid(self, Vector3(0.4, 1.7, 0.4), Vector3(0, 0.85, 0))
		_halo = Look.ball(self, Vector3.ONE * 0.5, Vector3(0, 1.75, 0), Look.glow(Color(Jewel.AQUA, 0.0), true))

	func seized() -> bool:
		return state == "frozen"

	func _crossed(now: String) -> void:
		if now == "frozen":
			Variations.emit_event("dining.seized", {"arm": number})

	func _tick(delta: float) -> void:
		var away := trolley != null and trolley.position.distance_to(home) > 0.1
		if seized():
			return
		if not away:
			_wait = 0.0
			_reach = move_toward(_reach, 0.0, delta * 1.2)
			return
		_wait += delta
		if _wait > patience - 1.0:
			_reach = move_toward(_reach, 1.0, delta * 1.5)
		if _wait >= patience and _reach >= 1.0:
			if trolley.slide_to(home):
				Variations.emit_event("dining.tidied", {"arm": number})
			_wait = patience - 1.5

	func _process(_delta: float) -> void:
		# Folded: upper arm leaning back, forearm doubled over. Reaching:
		# both swung down toward where the trolley belongs.
		var to := to_local((get_parent() as Node3D).to_global(home) if get_parent() != null else home)
		var yaw := atan2(to.x, to.z)
		_skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.UP, yaw * _reach))
		_skeleton.set_bone_pose_rotation(1, Quaternion(Vector3.RIGHT, lerpf(-0.35, 0.95, _reach)))
		_skeleton.set_bone_pose_rotation(2, Quaternion(Vector3.RIGHT, lerpf(2.2, 0.9, _reach)))
		(_halo.material_override as StandardMaterial3D).albedo_color = Color(Jewel.AQUA, clampf(-heat, 0.0, 1.0) * 0.45)


## A long table and its two benches, none of them quite straight.
static func _table(room: Node3D, at: Vector3, long: float) -> void:
	var wood := Look.surface(Look.paint(OAK), "timber")
	var top := Look.solid(room, Vector3(long, 0.78, 0.9), at + Vector3(0, 0.39, 0))
	Look.box(top, Vector3(long, 0.07, 0.9), Vector3(0, 0.36, 0), wood, Vector3(0, 0.4, 0.3))
	for i in 3:
		Look.box(top, Vector3(0.12, 0.72, 0.7), Vector3((i - 1) * (long / 2.0 - 0.4), -0.02, 0), Look.surface(Look.paint(OAK.darkened(0.25)), "timber"), Vector3(0, 0, 1.0 - i))
	for side in [-1.0, 1.0]:
		var bench := Look.solid(room, Vector3(long - 0.3, 0.44, 0.32), at + Vector3(0, 0.22, side * 0.85))
		Look.box(bench, Vector3(long - 0.3, 0.05, 0.32), Vector3(0, 0.2, 0), Look.surface(Look.paint(OAK.lightened(0.04)), "timber"), Vector3(0, 0.5 * side, 0))
		for i in 2:
			Look.box(bench, Vector3(0.08, 0.4, 0.28), Vector3((i - 0.5) * (long - 1.2), 0.0, 0), Look.surface(Look.paint(OAK.darkened(0.25)), "timber"))
	# What lunch leaves behind.
	for i in int(long):
		var off := Look._chance(i, int(at.z * 3.0), 4, 1)
		if off > -0.2:
			Look.drum(room, 0.13, 0.1, 0.03, at + Vector3(-long / 2.0 + 0.6 + i * 0.95, 0.81, 0.18 * off), Look.paint(Color("d8d2c0"), false, 0.3))
		if off > 0.3:
			Look.drum(room, 0.035, 0.03, 0.1, at + Vector3(-long / 2.0 + 0.9 + i * 0.95, 0.84, -0.2), Look.paint(Jewel.AQUA.darkened(0.3), true))


## A wall of tray racks across the hall with one gap in it, at `gap` and
## `wide` across.
static func _racks(room: Node3D, x: float, gap: float, wide: float) -> void:
	var iron := Look.surface(Look.paint(Color("3f3d49")), "iron")
	var tall := 2.3
	for part in [[-7.0, gap - wide / 2.0], [gap + wide / 2.0, 7.0]]:
		var from: float = part[0]
		var to: float = part[1]
		var length := to - from
		if length <= 0.1:
			continue
		Look.solid(room, Vector3(0.7, tall, length), Vector3(x, tall / 2.0, from + length / 2.0), 1 | 16)
		for post in int(length / 1.3) + 2:
			var z := from + length * float(post) / float(int(length / 1.3) + 1)
			for side in [-0.3, 0.3]:
				Look.box(room, Vector3(0.05, tall, 0.05), Vector3(x + side, tall / 2.0, z), iron, Vector3(0.6 * side, 0, 0.8 * side))
		for shelf in 6:
			Look.box(room, Vector3(0.66, 0.025, length), Vector3(x, 0.25 + shelf * 0.38, from + length / 2.0), Look.surface(Look.paint(STEEL.darkened(0.2)), "iron"), Vector3(0.3 - 0.1 * shelf, 0, 0))
			for i in int(length / 0.62):
				var off := Look._chance(i, shelf, int(x), 3)
				if off > -0.35:
					Look.box(room, Vector3(0.5, 0.03, 0.4), Vector3(x + 0.03 * off, 0.28 + shelf * 0.38, from + 0.4 + i * 0.62), Look.paint([Color("7d2746"), Color("1f4390"), Color("125c48"), Color("b9832a")][(i + shelf) % 4].darkened(0.2), false, 0.4), Vector3(0, 6.0 * off, 0))


static func dininghall() -> Node3D:
	var room := Room.new()
	room.id = "dininghall"
	Build.shell(room, Vector3(-14, 0, -7), Vector3(14, 8.5, 7), Color("4a4440"), PLASTER)
	room.entrance = Vector3(-12.4, 0, 0)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("1c1a22"), Color("807a8c"), 2.1, 0.005)
	Build.sun(room, Vector3(-48, 160, 0), Look.DAYLIGHT, 1.4)
	# A storybook room is given its boards with its walls.
	if not Look.story():
		Look.box(room, Vector3(28, 0.03, 14), Vector3(0, 0.0, 0), Look.built(Look.paint(OAK.darkened(0.35), false, 0.5), "planks"))
	# The roof: ribs like the inside of a boat turned over.
	var beam := Look.surface(Look.paint(Color("3b2c22")), "timber")
	for i in 7:
		var x := -12.0 + i * 4.0
		for side in [-1.0, 1.0]:
			Look.box(room, Vector3(0.28, 0.3, 7.6), Vector3(x, 7.0, side * 3.4), beam, Vector3(side * 20.0, 0, 0.5 * side))
		Look.box(room, Vector3(0.22, 0.24, 6.0), Vector3(x, 6.3, 0), beam, Vector3(0.4, 0, 0))
		if i % 2 == 0:
			Look.drum(room, 0.012, 0.012, 1.6, Vector3(x + 0.03, 5.4, 0), Look.paint(Look.INK, false, 0.0))
			Look.ring(room, 0.5, 0.03, Vector3(x + 0.03, 4.6, 0), Look.surface(Look.paint(Color("3f3d49")), "iron"))
			for lamp in 5:
				Look.ball(room, Vector3.ONE * 0.07, Vector3(x + 0.03 + cos(lamp * 1.26) * 0.5, 4.68, sin(lamp * 1.26) * 0.5), Look.glow(Look.LAMP))
			Build.lamp(room, Vector3(x, 4.2, 0), Look.LAMP, 1.6, 12.0)
	for i in 5:
		Build.window(room, Vector3(-11.0 + i * 4.2, 4.6, -6.98), Vector2(1.9, 3.6), i % 2 == 1)
	# Four long tables. The first-years get the one nearest the door.
	for z in [-4.4, -1.5, 1.5, 4.4]:
		_table(room, Vector3(-5.2, 0, z), 9.0)
	# Two walls of racks, a trolley in each gap and an arm to mind it.
	var homes := [Vector3(2.6, 0, -3.0), Vector3(7.4, 0, 3.2)]
	var arms: Array = []
	for i in 2:
		var home: Vector3 = homes[i]
		_racks(room, home.x, home.z, 1.7)
		var trolley := Things.Block.new()
		trolley.size = Vector3(1.3, 1.25, 1.5)
		trolley.step = 2.4
		trolley.colour = Color("5d6470")
		trolley.position = home
		room.add_child(trolley)
		trolley.title = ["near", "far"][i] + " tray trolley"
		var arm := Arm.new()
		arm.number = i + 1
		arm.trolley = trolley
		arm.home = home
		arm.patience = 6.0 - 2.0 * i
		arm.position = home + Vector3(0, 0, -1.9 if i == 0 else 1.9)
		room.add_child(arm)
		arms.append(arm)
	# The hatch in the far wall: a counter, a shutter half up, steam.
	Look.box(room, Vector3(0.2, 1.5, 3.4), Vector3(13.9, 1.9, 0), Look.paint(Look.INK, false, 0.2))
	var counter := Look.solid(room, Vector3(0.8, 1.05, 3.8), Vector3(13.5, 0.52, 0))
	Look.box(counter, Vector3(0.8, 0.08, 3.8), Vector3(0, 0.5, 0), Look.surface(Look.paint(STEEL), "iron"), Vector3(0, 0, 0.4))
	Look.box(counter, Vector3(0.7, 0.96, 3.6), Vector3(0, 0, 0), Look.surface(Look.paint(OAK.darkened(0.2)), "timber"))
	for i in 5:
		Look.box(room, Vector3(0.06, 0.22, 3.5), Vector3(13.82, 2.95 - i * 0.2, 0), Look.surface(Look.paint(STEEL.darkened(0.25 + 0.03 * i)), "iron"), Vector3(0.5 - 0.3 * i, 0, 0))
	Look.drum(room, 0.3, 0.26, 0.4, Vector3(13.5, 1.3, -1.1), Look.surface(Look.paint(Color("8a8f98")), "iron"))
	Look.drum(room, 0.22, 0.2, 0.3, Vector3(13.45, 1.24, 0.9), Look.surface(Look.paint(Color("9a6a3a")), "iron"))
	Build.lamp(room, Vector3(12.6, 2.6, 0), Color("e0b872"), 1.6, 6.0)
	var out := Build.door(room, Vector3(-13.9, 0, 4.2), 1.0, false)

	var seen := {"served": false}
	room.set_meta("serve", func() -> bool:
		if seen.served:
			return false
		seen.served = true
		Build.open_door(out)
		return true)
	# The hatch fills one flask a day, however often the room is built.
	room.keep = func() -> Dictionary: return {"served": seen.served}
	room.restore = func(was: Dictionary) -> void:
		seen.served = bool(was.get("served", false))
		if seen.served:
			Build.open_door(out, true)
	room.set_meta("open", func() -> bool: return seen.served)
	room.spots = [
		{"id": "hatch", "at": Vector3(12.4, 0, 0), "radius": 1.8, "prompt": "Ask at the hatch",
			"when": func() -> bool: return not seen.served},
		{"id": "out", "at": Vector3(-13.0, 0, 4.2), "radius": 1.5, "prompt": "Go on",
			"when": func() -> bool: return seen.served},
	]
	return room
