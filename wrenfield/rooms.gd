extends RefCounted
## The rooms of arrival day: the courtyard, the atrium and the east corridor.
## The engine house under them is in works.gd.
## Each builder returns a Room. Wrenfield builds the places and makes them
## work, and never speaks: the words belong to the layer built on top.
## Sizes are metres.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Figure := preload("res://layers/kinesis-kit/figure.gd")
const Floors := preload("res://layers/wrenfield/floors.gd")


# ---------------------------------------------------------------- courtyard

static func courtyard() -> Node3D:
	var room := Room.new()
	room.id = "courtyard"
	Build.shell(room, Vector3(-20, 0, -9), Vector3(20, 14, 9), Color("44464f"), Color("2b2c38"), false)
	room.entrance = Vector3(-14, 0, 0)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("5a6472"), Color("8e99aa"), 2.1, 0.016)
	Build.sun(room, Vector3(-58, -30, 0), Color("c3cedd"), 1.1)
	# The school across the yard: a dark mass with a few lit windows.
	for i in 6:
		var lit := i in [1, 4]
		Look.quad(room, Vector2(1.4, 2.6), Vector3(-15 + i * 5.2, 5.5, -8.48), Look.glow(Color("e0b872") if lit else Color("191a23")))
		Look.box(room, Vector3(1.8, 0.2, 0.3), Vector3(-15 + i * 5.2, 4.1, -8.4), Look.paint(Color("3d3a48")))
	# The porch, the lamp over the big door, and the door.
	Look.block(room, Vector3(5.5, 0.4, 14), Vector3(17.2, 4.4, 0), Color("3d3a48"))
	for z in [-6.5, -2.4, 2.4, 6.5]:
		Look.block(room, Vector3(0.6, 4.2, 0.6), Vector3(14.8, 2.1, z), Color("4a4654"))
	Look.box(room, Vector3(0.2, 3.2, 2.6), Vector3(19.92, 1.6, 0), Look.paint(Color("3a2a20")))
	Look.box(room, Vector3(0.22, 3.2, 0.06), Vector3(19.9, 1.6, 0), Look.paint(Look.INK, false, 0.0))
	Look.ball(room, Vector3.ONE * 0.16, Vector3(19.5, 3.7, 0), Look.glow(Look.LAMP))
	Build.lamp(room, Vector3(18.6, 3.5, 0), Look.LAMP, 2.4, 9.0)
	# A notice board on a porch pillar, with today's paper pinned to it.
	Look.box(room, Vector3(0.12, 1.1, 1.8), Vector3(15.15, 2.0, -2.4), Look.paint(Color("3a2a20")))
	Look.quad(room, Vector2(0.9, 0.75), Vector3(15.08, 2.08, -2.6), Look.paint(Color("b9b2a2"), false, 0.6), Vector3(0, -90, 0))
	Look.quad(room, Vector2(0.8, 0.1), Vector3(15.075, 2.36, -2.6), Look.paint(Look.INK, false, 0.0), Vector3(0, -90, 0))
	Look.quad(room, Vector2(0.34, 0.4), Vector3(15.075, 2.02, -2.82), Look.paint(Color("6f7078"), false, 0.4), Vector3(0, -90, 0))
	Look.quad(room, Vector2(0.4, 0.5), Vector3(15.08, 1.95, -1.95), Look.paint(Color("a89a78"), false, 0.6), Vector3(0, -90, 4))
	Build.lamp(room, Vector3(14.2, 2.4, -2.4), Look.LAMP, 0.8, 3.5)
	# Luggage across the path: the first thing to hop over.
	var trunks := [Color("6b4a2c"), Color("3a4a5a"), Color("7a3b2c"), Color("55604a")]
	for i in 12:
		Look.trunk(room, Vector3(0.9, 0.62 + (i % 3) * 0.04, 1.45), Vector3(-4.0 + (i % 2) * 0.12, 0.33, -8.2 + i * 1.5), trunks[i % 4])
	Look.trunk(room, Vector3(1.0, 0.5, 1.6), Vector3(3.4, 0.25, -2.0), trunks[1])
	Look.crate(room, Vector3(1.2, 1.1, 1.0), Vector3(4.6, 0.55, -2.0), trunks[0])
	# Cellar steps against the school wall, under a lamp of their own: the
	# way down to the engine house.
	Look.block(room, Vector3(0.3, 1.0, 2.4), Vector3(6.6, 0.5, -7.7), Color("4a4654"))
	Look.block(room, Vector3(0.3, 1.0, 2.4), Vector3(9.4, 0.5, -7.7), Color("4a4654"))
	Look.box(room, Vector3(2.5, 0.1, 2.6), Vector3(8.0, 0.04, -7.6), Look.paint(Look.INK, false, 0.2))
	for i in 4:
		Look.box(room, Vector3(2.4, 0.16, 0.5), Vector3(8.0, 0.0 - i * 0.05, -6.6 - i * 0.5), Look.paint(Color("3d3a48").darkened(0.12 * i)))
	Look.box(room, Vector3(1.6, 2.5, 0.12), Vector3(8.0, 1.1, -8.44), Look.paint(Color("23212b")))
	Look.box(room, Vector3(1.2, 2.2, 0.1), Vector3(8.0, 1.0, -8.38), Look.paint(Color("3a2a20")), Vector3(0, 0, 1.0))
	for bar in [0.5, 1.5]:
		Look.box(room, Vector3(1.24, 0.1, 0.04), Vector3(8.0, bar, -8.31), Look.paint(Look.INK, false, 0.0), Vector3(0, 0, 1.0))
	Look.box(room, Vector3(0.9, 0.24, 0.04), Vector3(8.0, 2.5, -8.4), Look.paint(Look.BRASS, false, 0.3), Vector3(0, 0, -2.0))
	Look.ball(room, Vector3.ONE * 0.12, Vector3(8.0, 3.2, -8.3), Look.glow(Look.LAMP))
	Build.lamp(room, Vector3(8.0, 2.8, -7.4), Look.LAMP, 1.4, 6.0)
	# The gate behind you.
	for i in 9:
		Look.box(room, Vector3(0.1, 4.0, 0.1), Vector3(-19.9, 2.0, -3.2 + i * 0.8), Look.paint(Look.INK, false, 0.0))
	# Rain.
	var rain := CPUParticles3D.new()
	rain.amount = 500
	rain.lifetime = 0.9
	rain.position = Vector3(-3, 12, 0)
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(17, 0.2, 9)
	rain.direction = Vector3(-0.15, -1, 0)
	rain.spread = 2.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 14.0
	rain.initial_velocity_max = 16.0
	var streak := QuadMesh.new()
	streak.size = Vector2(0.02, 0.5)
	var wet := Look.glow(Color(0.8, 0.86, 0.92, 0.35))
	wet.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	# A drop right in front of the lens would fill the screen.
	wet.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	wet.distance_fade_min_distance = 1.0
	wet.distance_fade_max_distance = 3.0
	streak.material = wet
	rain.mesh = streak
	room.add_child(rain)
	room.spots = [
		{"id": "paper", "at": Vector3(14.0, 0, -2.4), "radius": 1.8, "prompt": "Read the paper"},
		{"id": "door", "at": Vector3(19.0, 0, 0), "radius": 1.6, "prompt": "Go in"},
		{"id": "cellar", "at": Vector3(8.0, 0, -7.0), "radius": 1.5, "prompt": "Go down"},
		{"id": "grounds", "at": Vector3(3.0, 0, 7.8), "radius": 1.6, "prompt": "Walk round to the grounds", "when": func() -> bool: return bool(Variations.rule("wrenfield.grounds_open", true))},
	]
	# The trunks are the first thing to jump, so it says how until someone has.
	var seen := {"over": false}
	room.keep = func() -> Dictionary: return {"over": seen.over}
	room.restore = func(was: Dictionary) -> void: seen.over = bool(was.get("over", false))
	room.status = func() -> Dictionary:
		var you: Node3D = room.get_tree().get_first_node_in_group("student")
		if you == null or seen.over:
			return {}
		var x := room.to_local(you.global_position).x
		seen.over = x > -2.8
		return {"tip": "Jump over the trunks.", "tip_key": "jump"} if x > -8.0 and not seen.over else {}
	return room


# ------------------------------------------------------------------- atrium

static func atrium() -> Node3D:
	var room := Room.new()
	room.id = "atrium"
	Build.shell(room, Vector3(-18, 0, -6), Vector3(18, 9, 6), Look.FLOOR, Look.WALL)
	room.entrance = Vector3(-12.5, 0, 0)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("16151e"), Color("70728c"), 2.0, 0.008)
	Build.sun(room, Vector3(-46, 172, 0), Look.DAYLIGHT, 1.5)
	Build.lamp(room, Vector3(-8, 6, 2), Color("8a96b8"), 1.4, 14.0)
	Build.lamp(room, Vector3(8, 6, 2), Color("8a96b8"), 1.4, 14.0)
	for i in 7:
		var x := -15.0 + i * 5.0
		Build.window(room, Vector3(x, 4.2, -5.98), Vector2(2.3, 5.0))
		Look.box(room, Vector3(0.8, 9, 0.7), Vector3(x + 2.5, 4.5, -5.7), Look.paint(Color("403d4b")))
		Look.box(room, Vector3(1.0, 0.5, 0.9), Vector3(x + 2.5, 0.25, -5.6), Look.paint(Look.STONE))
	# Crates up to the mezzanine: three steps of 0.8 m.
	Look.crate(room, Vector3(1.2, 0.8, 1.8), Vector3(5.0, 0.4, -3.5), Look.WOOD)
	Look.crate(room, Vector3(1.2, 1.6, 1.8), Vector3(6.2, 0.8, -3.5), Color("3a4a5a"))
	Look.crate(room, Vector3(1.2, 2.4, 1.8), Vector3(7.4, 1.2, -3.5), Color("6b3b2c"))
	Look.block(room, Vector3(10, 0.3, 5), Vector3(13, 3.05, -3.5), Color("4a3a34"))
	Look.block(room, Vector3(0.35, 3.0, 0.35), Vector3(8.3, 1.45, -1.2), Color("3a2e2c"))
	Look.solid(room, Vector3(8.4, 1.0, 0.12), Vector3(13.8, 3.7, -1.05))
	Look.box(room, Vector3(8.4, 0.08, 0.1), Vector3(13.8, 4.2, -1.05), Look.paint(Look.BRASS, false, 0.3))
	for i in 12:
		Look.box(room, Vector3(0.05, 1.0, 0.05), Vector3(9.7 + i * 0.74, 3.7, -1.05), Look.paint(Look.INK, false, 0.0))
	# The gallery beam: thick stone. Kinesis does not pass through it.
	Look.block(room, Vector3(8, 0.4, 4), Vector3(0, 4.4, -4), Color("5b5663"), 1 | 16)
	for x in [-3.6, 3.6]:
		Look.box(room, Vector3(0.5, 0.9, 3.4), Vector3(x, 3.85, -4.2), Look.paint(Color("4a4654")))
	# The pipe along the back wall, and the joint that leaks.
	Look.drum(room, 0.12, 0.12, 30.0, Vector3(0, 6.4, -5.5), Look.paint(Color("5b4a3a")), Vector3(0, 0, 90))
	var leak := Things.Leak.new()
	leak.position = Vector3(0, 6.4, -5.5)
	leak.drop = 6.1
	room.add_child(leak)
	var spots := [[Vector3(-9, 0, 1), null], [Vector3(13, 3.2, -3.5), null], [Vector3(0, 0, -5.0), leak]]
	var puddles: Array = []
	for spot in spots:
		var puddle := Things.Puddle.new()
		puddle.position = spot[0]
		puddle.source = spot[1]
		room.add_child(puddle)
		puddles.append(puddle)
	(puddles[2] as Node3D).set("radius", 1.0)
	var usher := Things.Usher.new()
	usher.position = Vector3(-4, 0, 2.2)
	usher.from = Vector3(-13, 0, 2.2)
	usher.to = Vector3(4, 0, 2.2)
	room.add_child(usher)
	var west := Build.door(room, Vector3(-17.9, 0, 0), 1.0, false)
	var east := Build.door(room, Vector3(17.9, 0, 0), -1.0, false)
	var flask := Node3D.new()
	flask.position = Vector3(16.6, 3.2, -4.6)
	room.add_child(flask)
	Look.drum(flask, 0.07, 0.09, 0.34, Vector3(0, 0.17, 0), Look.paint(Color("9a6a3a"), true))
	Look.drum(flask, 0.05, 0.05, 0.08, Vector3(0, 0.38, 0), Look.paint(Look.BRASS, true, 0.3))
	Look.ball(flask, Vector3.ONE * 0.35, Vector3(0, 0.2, 0), Look.glow(Color(Jewel.CITRINE, 0.12), true))

	# The west door goes to the drill hall. A game can keep it shut, with
	# the rule `wrenfield.west_open`, until its story has got that far.
	var doors := {"west": false}
	var west_may := func() -> bool: return bool(Variations.rule("wrenfield.west_open", true))
	var watch := Floors.watch("atrium", puddles, func() -> void:
		Build.open_door(east)
		# Whatever stopped the leak, it stays stopped once the floor is done.
		leak.seal(), true)
	(puddles[0] as Node3D).set("title", "puddle by the door")
	(puddles[1] as Node3D).set("title", "puddle on the gallery")
	(puddles[2] as Node3D).set("title", "puddle under the pipe")
	var seen: Dictionary = watch.seen
	room.tick = func(delta: float) -> void:
		watch.tick.call(delta)
		if seen.open and not doors.west and west_may.call():
			doors.west = true
			Build.open_door(west)

	# The flask on the gallery is this one flask: once taken it is gone,
	# whether or not it has been drunk since.
	room.keep = func() -> Dictionary:
		var state: Dictionary = watch.keep.call()
		state["flask"] = not flask.visible
		return state
	room.restore = func(was: Dictionary) -> void:
		watch.restore.call(was)
		flask.visible = not bool(was.get("flask", false))
		if seen.open:
			Build.open_door(east, true)
			if west_may.call():
				doors.west = true
				Build.open_door(west, true)
	room.set_meta("open", func() -> bool: return seen.open)
	room.set_meta("why", func() -> String: return "leak" if seen.dripping and seen.wet + seen.ice <= 1 else "wet")
	room.status = func() -> Dictionary:
		if seen.open:
			return {}
		var left: int = seen.wet + seen.ice
		var fed: bool = (puddles[2] as Node3D).get("amount") > 0.02
		var says := "%d/%d puddles dry. Leak: %s." % [puddles.size() - left, puddles.size(), "running" if leak.dripping else "stopped"]
		# The other two are done, and this one can't be until the pipe is.
		if leak.dripping and left - int(fed) == 0:
			says += " Stop the leak to keep the floor dry."
		return {"detail": says}
	room.set_meta("west_open", func() -> bool: return seen.open and west_may.call())
	room.set_meta("flask", flask)
	room.spots = [
		{"id": "flask", "at": Vector3(16.6, 3.2, -4.6), "radius": 1.4, "prompt": "Take",
			"when": func() -> bool: return flask.visible},
		{"id": "east", "at": Vector3(17.0, 0, 0), "radius": 1.6, "prompt": "East door"},
		{"id": "west", "at": Vector3(-17.0, 0, 0), "radius": 1.4, "prompt": "West door"},
	]
	return room


# ----------------------------------------------------------------- corridor

static func corridor() -> Node3D:
	var room := Room.new()
	room.id = "corridor"
	Build.shell(room, Vector3(-15, 0, -1.5), Vector3(15, 3.0, 1.5), Color("3b3440"), Color("2e2b38"))
	room.entrance = Vector3(-9.5, 0, 0)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("121118"), Color("6c6880"), 1.9, 0.012)
	for i in 5:
		var x := -12.0 + i * 6.0
		Build.window(room, Vector3(x, 1.7, -1.48), Vector2(1.5, 1.5), false)
		Look.ball(room, Vector3.ONE * 0.09, Vector3(x + 3.0, 2.85, 0), Look.glow(Look.LAMP))
		Build.lamp(room, Vector3(x + 3.0, 2.5, 0), Look.LAMP, 1.5, 6.0)
	Look.box(room, Vector3(30, 0.9, 0.05), Vector3(0, 0.45, -1.47), Look.paint(Color("2e3b3a")))
	Look.drum(room, 0.07, 0.07, 30.0, Vector3(0, 2.8, -1.3), Look.paint(Color("5b4a3a")), Vector3(0, 0, 90))
	var porter := Things.Usher.new()
	porter.porter = true
	porter.position = Vector3(0, 0, 0)
	room.add_child(porter)
	Build.door(room, Vector3(14.9, 0, 0), -1.0, true)
	# Someone who has been over the porter starts beyond it next time.
	var seen := {"past": false}
	room.tick = func(_delta: float) -> void:
		if seen.past or not room.is_inside_tree():
			return
		var you: Node3D = room.get_tree().get_first_node_in_group("student")
		if you != null and room.to_local(you.global_position).x > 3.0 and room.to_local(you.global_position).y < 0.5:
			seen.past = true
			Variations.emit_event("checkpoint", {})
	room.keep = func() -> Dictionary: return {"past": seen.past}
	room.restore = func(was: Dictionary) -> void:
		seen.past = bool(was.get("past", false))
		if seen.past:
			room.entrance = Vector3(4.2, 0, 0)
			room.moved_in = true
	room.spots = [
		{"id": "porter", "at": Vector3(-1.6, 0, 0), "radius": 2.4, "prompt": "Talk to the porter",
			"when": func() -> bool: return not porter.seized},
		{"id": "boathouse", "at": Vector3(14.0, 0, 0), "radius": 1.5, "prompt": "Go in"},
	]
	return room


# ----------------------------------------------------------------- map room

## The old map room at the top of the east stair: small, warm, on no plan
## of the school, and the only room in it with two doors.
static func maproom() -> Node3D:
	var room := Room.new()
	room.id = "maproom"
	Build.shell(room, Vector3(-5, 0, -3.5), Vector3(5, 3.6, 3.5), Color("4a3f38"), Color("4f4a58"))
	room.entrance = Vector3(-3.8, 0, 0.4)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("17151c"), Color("8a8494"), 2.0, 0.006)
	Build.sun(room, Vector3(-40, 150, 0), Look.DAYLIGHT, 1.2)
	var wood := Look.surface(Look.paint(Color("5c452f")), "timber")
	# A storybook room is given its boards with its walls.
	if not Look.story():
		Look.box(room, Vector3(10, 0.03, 7), Vector3(0, 0.0, 0), Look.built(Look.paint(Color("3f2f24"), false, 0.5), "planks"))
	# One deep window with a seat in it.
	Build.window(room, Vector3(1.2, 2.0, -3.48), Vector2(2.4, 2.2))
	var seat := Look.solid(room, Vector3(2.6, 0.5, 0.7), Vector3(1.2, 0.25, -3.1))
	Look.box(seat, Vector3(2.6, 0.08, 0.7), Vector3(0, 0.25, 0), wood, Vector3(0, 0, 0.5))
	Look.box(seat, Vector3(2.5, 0.42, 0.62), Vector3(0, 0, 0), Look.surface(Look.paint(Color("3f2f24")), "timber"))
	Look.box(seat, Vector3(1.0, 0.1, 0.5), Vector3(-0.6, 0.33, 0), Look.surface(Look.paint(Color("6b2a3a")), "cloth"), Vector3(0, 3, 0))
	# Racks of rolled maps down the south wall, and one left out on a table.
	for shelf in 4:
		Look.box(room, Vector3(6.4, 0.05, 0.5), Vector3(-0.6, 0.5 + shelf * 0.62, 3.2), wood, Vector3(0, 0, 0.3 - 0.2 * shelf))
		for i in 15:
			var off := Look._chance(i, shelf, 3, 8)
			if off > -0.6:
				Look.drum(room, 0.05 + 0.015 * absf(off), 0.05, 0.44, Vector3(-3.6 + i * 0.42, 0.6 + shelf * 0.62, 3.2 + 0.03 * off), Look.paint([Color("b9b2a2"), Color("a89a78"), Color("8f9aa0")][(i + shelf) % 3], false, 0.5), Vector3(90, 8.0 * off, 0))
	for x in [-3.9, -0.6, 2.7]:
		Look.box(room, Vector3(0.07, 2.6, 0.5), Vector3(x, 1.3, 3.2), wood, Vector3(0, 0, 0.6))
	var table := Look.solid(room, Vector3(1.8, 0.76, 1.1), Vector3(-1.6, 0.38, 0.9))
	Look.box(table, Vector3(1.8, 0.06, 1.1), Vector3(0, 0.36, 0), wood, Vector3(0, 2, 0.3))
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		Look.box(table, Vector3(0.07, 0.72, 0.07), Vector3(corner.x * 0.8, -0.02, corner.y * 0.45), wood, Vector3(corner.y * 2.0, 0, corner.x * -2.0))
	Look.box(table, Vector3(1.3, 0.01, 0.8), Vector3(0.05, 0.4, 0), Look.paint(Color("b9b2a2"), false, 0.6), Vector3(0, 7, 0))
	Look.drum(table, 0.045, 0.045, 0.8, Vector3(0.6, 0.44, 0.05), Look.paint(Color("a89a78"), false, 0.5), Vector3(90, 7, 0))
	# The radiator under the window. It works, which is half the appeal.
	for i in 9:
		Look.box(room, Vector3(0.09, 0.7, 0.16), Vector3(-2.9 + i * 0.13, 0.45, -3.3), Look.surface(Look.paint(Color("8a8f98")), "iron"), Vector3(0, 0, 0.8 * (i % 3 - 1)))
	Build.lamp(room, Vector3(-2.4, 1.0, -2.6), Color("e8a060"), 0.8, 3.0)
	Build.lamp(room, Vector3(0, 3.0, 0.5), Look.LAMP, 1.3, 7.0)
	Look.ball(room, Vector3.ONE * 0.1, Vector3(0, 3.3, 0.5), Look.glow(Look.LAMP))
	Build.door(room, Vector3(-4.9, 0, 0.4), 1.0, true)
	Build.door(room, Vector3(4.9, 0, 0.4), -1.0, true)
	room.spots = [
		{"id": "out", "at": Vector3(4.0, 0, 0.4), "radius": 1.3, "prompt": "Go on"},
	]
	return room
