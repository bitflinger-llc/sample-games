extends RefCounted
## Rooms for the spring, and for the night of the fourteenth of June: the
## gallery, the Dean's office, the board room, the culvert, the great hall,
## the terrace, the fog in the yard, the bell tower and the clock room. And
## a bus, a server room and a dressing-room mirror. See plan.gd.

const Plan := preload("res://layers/wrenfield/plan.gd")
const Winter := preload("res://layers/wrenfield/winter.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Gear := preload("res://layers/kinesis-kit/gear.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")


## The glass wing's gallery on open day, set as a classroom: one small crate
## to move eighteen inches, and only when somebody says.
static func gallery() -> Node3D:
	var p := Plan.new("gallery", Vector3(-18, 0, -6), Vector3(18, 7, 6), {"floor": Color("6a5a48"), "wall": Color("5f7480"), "light": 2.4, "sky": Color("8fa8c0"), "fill": Color("a8b8c8")})
	p.way_in(Vector3(-17.9, 0, 0))
	for x in [-13.0, -5.0, 3.0, 11.0]:
		Build.window(p.room, Vector3(x, 3.6, -5.9), Vector2(3.4, 4.6))
	p.lamps([-9.0, 9.0])
	for i in 3:
		p.bench(Vector3(-13.0 + i * 2.6, 0, 4.4), 2.2)
	# Somebody has to look good doing it. Three flasks, all held at once.
	var flasks := []
	for i in 3:
		Look.block(p.room, Vector3(1.0, 0.8, 1.0), Vector3(-12.0 + i * 3.0, 0.4, -3.4), Color("4a4252"))
		flasks.append(p.add(Things.Vessel.new(), Vector3(-12.0 + i * 3.0, 0.8, -3.4), {"title": "show flask %d" % (i + 1), "low": 0.35, "high": 0.75}))
	for flask in flasks:
		flask.drift = 0.02
	p.step("show", "Three flasks glowing together, for the front row", func() -> bool: return flasks.all(func(flask: Node3D) -> bool: return flask.held), {"hold": 3.0, "put": func() -> void: flasks.map(Plan.settle), "at": Vector3(-3.4, 0, 0)})
	p.gate(-4.0, "show")
	var cue: Node3D = p.add(Gear.Cue.new(), Vector3(4.0, 0, -4.0))
	var crate: Node3D = p.add(Things.Block.new(), Vector3(1.0, 0, 0), {"title": "small crate", "size": Vector3(0.8, 0.7, 0.8), "step": 0.5})
	Look.box(p.room, Vector3(0.12, 0.02, 2.4), Vector3(3.0, 0.02, 0), Look.glow(Jewel.CITRINE))
	var state := {"moves": 0, "back": 0.0}
	p.on("thing.moved", func(payload: Dictionary) -> void:
		if payload.get("node") != crate or p.done("throw") or state.back > 0.0:
			return
		if cue.go() and payload.to.x > 1.0 + 0.5 * state.moves:
			state.moves += 1
		else:
			state.back = 0.8
			Variations.emit_event("place.early", {"room": p.room.id}))
	p.ticks.append(func(delta: float) -> void:
		if state.back > 0.0:
			state.back -= delta
			if state.back <= 0.0:
				state.moves = 0
				crate._goal = Vector3(1.0, 0, 0))
	p.step("throw", "Four small pushes to the line. Wait for green every time", func() -> bool: return state.moves >= 4, {"put": func() -> void:
		crate.position = Vector3(3.0, 0, 0)
		crate._goal = crate.position, "at": Vector3(6.0, 0, 0)})
	p.gate(8.5, "throw")
	p.talk("abe", "Mr. Falk is waiting by the far window", Vector3(13.0, 0, -1.0), "Talk to Mr. Falk")
	p.way_out(Vector3(17.9, 0, 0))
	return p.finish()


## The Dean's office after dark: an oak cabinet behind five locks, and an
## Usher that comes past the door.
static func office() -> Node3D:
	var p := Plan.new("office", Vector3(-15, 0, -6), Vector3(15, 5, 6), {"floor": Color("4a3428"), "wall": Color("4c3f4a"), "light": 1.3, "lamp": Color("f0c27a"), "sky": Color("0c0b12")})
	p.lamps([-10.0, 0.0, 10.0], -1.0, 1.0)
	p.way_in(Vector3(-14.9, 0, 0))
	for z in [-5.5, 5.5]:
		p.shelf(Vector3(-8.0, 0, z), 7.0)
	# The Usher's round. Anyone in the light of the door as it passes is seen.
	var yard := AABB(Vector3(-13.0, -1, -4.6), Vector3(9.6, 8, 9.2))
	var round: Node3D = p.add(Foes.Droid.new(), Vector3(-8.0, 0, -3.4), {"title": "night proctor", "size": "medium", "temper": "patrol", "yard": yard, "sight": 5.0})
	round.from = Vector3(-8.0, 0, -4.0)
	round.to = Vector3(-8.0, 0, 4.0)
	p.wall(-3.0, 2.8)
	p.step("past", "Wait for the proctor to turn its back, then go", func() -> bool: return p.at().x > -2.2, {"at": Vector3(-1.4, 0, 0)})
	# Five locks, each lit only once the last is done.
	Look.block(p.room, Vector3(1.4, 2.6, 8.4), Vector3(9.4, 1.3, 0), Look.WOOD, 1, "planks")
	var locks := []
	var codes := ["ED", "DEE", "EDED", "DDED", "EEDDE"]
	for i in 5:
		var rolling := i >= 3
		var lock: Node3D = Gear.Rolling.new() if rolling else Things.Keypad.new()
		if rolling:
			lock.every = 3.6
			lock.window = 1.5 if i == 3 else 1.2
		p.add(lock, Vector3(8.0, 0, -3.6 + i * 1.8), {"bits": codes[i]})
		lock.live = i == 0
		locks.append(lock)
	p.ticks.append(func(_delta: float) -> void:
		for i in range(1, 5):
			locks[i].live = locks[i - 1].done and not locks[i].done)
	p.each("locks", "Five locks, one after another. The last two keep changing", locks)
	p.talk("papers", "See what's in the cabinet", Vector3(7.6, 0, 0), "Open the cabinet")
	p.way_out(Vector3(14.9, 0, 0))
	return p.finish()


## The board room: four pieces of evidence on easels and three questions.
static func boardroom() -> Node3D:
	var p := Plan.new("boardroom", Vector3(-14, 0, -7), Vector3(14, 6, 7), {"floor": Color("4a3a34"), "wall": Color("4f4a60"), "light": 2.0, "lamp": Color("f0d8a0")})
	p.lamps([-8.0, 0.0, 8.0])
	p.way_in(Vector3(-13.9, 0, 0))
	Look.block(p.room, Vector3(1.6, 0.9, 9.0), Vector3(9.0, 0.45, 0), Look.WOOD)
	for i in 7:
		var z := -3.9 + i * 1.3
		Build.person(p.room, Vector3(10.6, 0, z), PI / 2.0, 1.55 + 0.05 * (i % 4), {"skin": ["c99a72", "8a5a3c", "e0b896", "5b3a29"][i % 4], "hair": ["8a8790", "2a2420", "b8b4ae"][i % 3], "coat": ["2b2836", "3a4a5a", "5a3d1e", "125c48"][i % 4], "trim": "d8d2e6", "legs": "22212b", "cut": ["bun", "part", "bob", "crop"][i % 4], "wear": "blazer", "manner": "steady"})
	p.talk("read", "Tamsin has the paper. Stand with her while she reads", Vector3(3.6, 0, 0), "Begin")
	# Which exhibit answers which question: the story asks and the room keeps
	# score.
	var exhibits := ["notes", "log", "fault", "pages"]
	var said := {"last": "", "asked": 0}
	for i in 4:
		var at := Vector3(-7.0 + i * 3.4, 0, -5.4)
		for side in [-0.4, 0.4]:
			Look.drum(p.room, 0.03, 0.03, 1.7, at + Vector3(side, 0.85, 0), Look.surface(Look.paint(Look.WOOD), "timber"), Vector3(8, 0, side * -8.0))
		Look.box(p.room, Vector3(1.4, 1.0, 0.04), at + Vector3(0, 1.4, 0.12), Look.paint(Color("e4dcc6"), false, 0.3), Vector3(-6, 0, 1.0 * (i % 2)))
		for row in 4:
			Look.box(p.room, Vector3(1.0 - 0.2 * ((row + i) % 3), 0.05, 0.01), at + Vector3(-0.05, 1.7 - row * 0.18, 0.17), Look.paint([Color("2b2a34"), Color("125c48"), Color("8c2448"), Color("432d82")][i], false, 0.0))
		var id: String = exhibits[i]
		p.spot(id, at + Vector3(0, 0, 1.2), ["Show the nurse's notes", "Show the Ushers' log", "Show the steward's fault record", "Show Jonah's six pages"][i], func() -> bool: return p.done("read") and not p.done("third"), func() -> void: said.last = id)
	var answers := {"first": "notes", "second": "fault", "third": "log"}
	for ask in ["first", "second", "third"]:
		p.step(ask, {"first": "First question: who has it hurt? Show them", "second": "Second question: what did the machine do, by its own account?", "third": "Third question: does it happen when nobody means it to?"}[ask], func() -> bool:
			if said.last == "":
				return false
			var right: bool = said.last == answers[ask]
			if not right:
				Variations.emit_event("place.wrong", {"room": p.room.id, "step": ask, "with": said.last})
			said.last = ""
			return right)
	p.way_out(Vector3(13.9, 0, 5.4))
	return p.finish()


## Under the boathouse floor and out: boards to break on a count, a culvert
## with the sea coming in, and a sunken gate to walk along the top of.
static func culvert() -> Node3D:
	var p := Plan.new("culvert", Vector3(-26, -2.4, -6), Vector3(26, 5.5, 6), {"floor": Color("16282c"), "wall": Color("4a4c50"), "light": 1.4, "sky": Color("0c1218"), "lamp": Color("e8b870")})
	p.ground(-26, -8, Color("5a4a3a"), "planks")
	p.ground(12, 26, Color("4a4c50"), "blocks")
	p.water(-8, 12, -0.4)
	p.lamps([-21.0, -12.0, 0.0, 9.0, 20.0], 4.0, 1.3)
	p.way_in(Vector3(-25.9, 0, 0))
	var cue: Node3D = p.add(Gear.Cue.new(), Vector3(-17.6, 0, -3.4))
	var boards := []
	for i in 3:
		var board: Node3D = p.add(Gear.Lever.new(), Vector3(-20.6 + i * 1.9, 0, 2.6), {"title": "loose board %d" % (i + 1), "colour": Look.WOOD})
		board.cue = cue.go
		boards.append(board)
	p.each("boards", "Three boards, straight down. Only on the count", boards, {"at": Vector3(-14.2, 0, 0)})
	p.gate(-15.0, "boards")
	p.talk("sluice", "See how far across it is", Vector3(-10.4, 0, 0), "Look at the water")
	Winter.crossing(p, [[-7.0, 0.0], [-5.2, 0.0], [-5.2, -1.8], [-3.4, -1.8], [-1.6, -1.8], [-1.6, 0.0], [-1.6, 1.8], [0.2, 1.8], [2.0, 1.8], [3.8, 1.8], [3.8, 0.0], [5.6, 0.0], [5.6, -1.8], [7.4, -1.8], [9.2, -1.8], [11.0, -1.8]],
		[[-3.4, 0.0], [-3.4, 1.8], [0.2, 0.0], [0.2, -1.8], [2.0, 0.0], [2.0, -1.8], [3.8, -1.8], [5.6, 1.8], [7.4, 0.0], [7.4, 1.8], [9.2, 0.0]], 18.0, Vector3(-9.8, 0, 0))
	p.step("over", "Ice only holds above the sunken gate. Trace it, Rime it, cross it", func() -> bool: return p.at().x > 14.2, {"at": Vector3(14.8, 0, 0)})
	var damp: Node3D = p.add(Gear.Seam.new(), Vector3(12.6, 1.2, -5.2), {"title": "cracked sluice", "wall": Vector3(0.7, 3.4, 11.0)})
	p.each("shut", "Shut the way behind you: Brace the cracked sluice", [damp], {"at": Vector3(15.0, 0, 0)})
	p.gate(17.0, "shut")
	Winter._this_side(p, "shut", 12.6, Vector3(14.6, 0, 0))
	p.way_out(Vector3(25.9, 0, 0))
	return p.finish()


## The great hall, with everyone in it sitting down because they were told
## to. Four Ushers keep them there, and know who is on the list.
static func greathall() -> Node3D:
	var p := Plan.new("greathall", Vector3(-24, 0, -9), Vector3(24, 9, 9), {"floor": Color("5a4030"), "wall": Color("54485e"), "light": 2.0, "lamp": Color("f6cf90")})
	p.lamps([-18.0, -9.0, 0.0, 9.0, 18.0], 6.2, 2.0, 15.0)
	p.way_in(Vector3(-23.9, 0, 0))
	var hues := ["1f4390", "7d2746", "242038", "125c48", "b9832a", "3a4a5a"]
	for row in 4:
		for side in [-1.0, 1.0]:
			var at := Vector3(-13.0 + row * 7.0, 0, side * 5.6)
			p.bench(at, 4.6)
			for i in 3:
				Build.person(p.room, at + Vector3(-1.5 + i * 1.5, 0, side * 0.9), 0.0 if side > 0.0 else PI, 1.5 + 0.08 * ((row + i) % 5), {"skin": ["c99a72", "8a5a3c", "e0b896", "5b3a29"][(row + i) % 4], "hair": ["2a2420", "8a8790", "8a4b2a"][(row * 2 + i) % 3], "coat": hues[(row * 3 + i + int(side)) % 6], "trim": "d8d2e6", "legs": "26242e", "cut": ["bob", "crop", "part", "tail", "bun"][(row + i * 2) % 5], "wear": ["coat", "blazer", "cardigan"][i], "manner": "steady"})
	for i in 4:
		var x := -14.0 + i * 8.5
		var usher: Node3D = p.add(Foes.Droid.new(), Vector3(x, 0, 0), {"title": "hall usher", "size": "medium", "temper": "patrol", "by_face": true, "yard": AABB(Vector3(x - 3.4, -1, -3.6), Vector3(6.8, 8, 7.2)), "sight": 5.4, "colour": Color("4f8a74")})
		usher.from = Vector3(x, 0, -3.0 if i % 2 == 0 else 3.0)
		usher.to = Vector3(x, 0, 3.0 if i % 2 == 0 else -3.0)
	# Three people who will listen, and one who needs something fetched.
	p.talk("ashby", "Someone in the second row needs their tablets. Go and ask", Vector3(-6.0, 0, 3.9), "Kneel by the second row")
	var spoke := {}
	for one in [["brandt", Vector3(1.0, 0, -3.9), "Whisper to Nurse Brandt"], ["hollis", Vector3(8.0, 0, 3.9), "Whisper to Mr. Hollis"], ["ade", Vector3(8.0, 0, -3.9), "Whisper to Ade"]]:
		p.spot(one[0], one[1], one[2], func() -> bool: return p.done("ashby") and not spoke.has(one[0]) and not p.done("sitting"), func() -> void:
			spoke[one[0]] = true
			Variations.emit_event("place.sat", {"room": p.room.id, "spot": one[0]}))
	p.step("sitting", func() -> String: return "Three people who can keep a room calm. Tell each of them  %d/3" % spoke.size(), func() -> bool: return spoke.size() >= 3)
	p.talk("wren", "Mr. Wren is standing by the far door", Vector3(18.6, 0, 0), "Ask him")
	p.way_out(Vector3(23.9, 0, 0), -1.0, "*", "out", "Slip out")
	return p.finish()


## The terrace outside: two stone benches, two hunters and a key pushed out
## through a vent.
static func terrace() -> Node3D:
	var p := Plan.new("terrace", Vector3(-20, 0, -8), Vector3(20, 9, 8), {"floor": Color("6a6872"), "wall": Color("3f4a58"), "sky": Color("4a4060"), "fill": Color("8a7a9a"), "light": 1.8, "roof": false, "fog": 0.012})
	Build.sun(p.room, Vector3(-20, 70, 0), Color("ffb88a"), 0.9)
	p.way_in(Vector3(-19.9, 0, 0))
	for i in 4:
		Look.block(p.room, Vector3(3.0, 1.1, 0.6), Vector3(-12.0 + i * 8.0, 0.55, -1.8 if i % 2 == 0 else 1.6), Color("5a5866"), 1, "blocks")
		p.tree(Vector3(-15.0 + i * 9.0, 0, 6.8), 3.0)
	var benches := []
	for at in [Vector3(-9.0, 0, -6.2), Vector3(5.0, 0, 6.0)]:
		benches.append(p.add(Gear.Lure.new(), at, {"title": "terrace bench", "size": Vector3(2.4, 0.5, 0.8)}))
	var hunters := []
	for i in 2:
		var yard := AABB(Vector3(-15.0 + i * 13.5, -1, -7.4), Vector3(13.0, 8, 14.4))
		hunters.append(p.add(Foes.Droid.new(), Vector3(-6.0 + i * 12.0, 0, 0), {"title": "grounds hunter", "size": "small", "temper": "hunter", "by_heat": true, "yard": yard, "sight": 9.0}))
	p.step("benches", "Give the hunters something warmer. Both benches, both at once", func() -> bool: return benches.all(func(bench: Node3D) -> bool: return bench.warm), {"hold": 5.0})
	var vent: Node3D = p.add(Gear.Gap.new(), Vector3(15.0, 1.2, -7.6), {"title": "vent catch"})
	var stuck: Node3D = p.add(Things.Thermal.new(), Vector3(16.4, 1.2, -7.5), {"title": "painted-shut vent", "mass": 2.6, "drift": 0.05})
	Look.box(stuck, Vector3(0.9, 0.6, 0.08), Vector3.ZERO, p.iron(Color("7a7480")))
	p.step("vent", "The north vent is painted shut. Warm it loose", func() -> bool: return stuck.state == "hot", {"put": func() -> void: stuck.live = false})
	p.each("catch", "Its catch has snapped. Bridge it", [vent])
	p.talk("key", "Take the key", Vector3(15.6, 0, -6.2), "Reach into the vent")
	p.way_out(Vector3(19.9, 0, 0))
	return p.finish()


## The yard full of warm fog, with the machines in it as blind as anyone. It
## starts under the orange trees with one that will help.
static func fogyard() -> Node3D:
	var p := Plan.new("fogyard", Vector3(-30, 0, -8), Vector3(30, 8, 8), {"floor": Color("6a6e74"), "wall": Color("5a6a70"), "sky": Color("a8b4b8"), "fill": Color("c0c8c8"), "light": 1.9, "roof": false, "fog": 0.09})
	p.way_in(Vector3(-29.9, 0, 0))
	for z in [-6.0, 6.0]:
		p.tree(Vector3(-26.0, 0, z), 3.2)
		p.tree(Vector3(-22.6, 0, z), 2.8, Color("4a7a3c"))
	p.add(Things.Usher.new(), Vector3(-21.6, 0, -2.4), {"porter": true}, PI / 2.0)
	var card: Node3D = p.add(Gear.Order.new(), Vector3(-22.4, 1.5, -1.2), {"id": "fog", "title": "gardener's order"}, -PI / 2.0)
	p.each("ask", "Ask the gardener for fog, and say what it's for", [card], {"at": Vector3(-18.0, 0, 0)})
	p.gate(-19.0, "ask")
	# A way through that only a Trace shows, with wrong turns off it.
	var way := [Vector2(-17, 0), Vector2(-13, 0), Vector2(-13, 4.5), Vector2(-7, 4.5), Vector2(-7, -3.5), Vector2(0, -3.5), Vector2(0, 2.0), Vector2(6, 2.0), Vector2(6, -5.0), Vector2(13, -5.0), Vector2(13, 0.5), Vector2(20, 0.5), Vector2(24, 0.5)]
	for i in way.size() - 1:
		var from: Vector2 = way[i]
		var to: Vector2 = way[i + 1]
		var hint := Gear.Hint.new()
		hint.size = Vector3(0.3, 0.04, from.distance_to(to))
		hint.colour = Jewel.AQUA
		hint.position = Vector3((from.x + to.x) / 2.0, 0.06, (from.y + to.y) / 2.0)
		hint.rotation.y = atan2(to.x - from.x, to.y - from.y)
		p.room.add_child(hint)
	var safe := {"at": Vector3(-17, 0, 0)}
	p.ticks.append(func(_delta: float) -> void:
		if not p.done("ask") or p.done("through"):
			return
		var who: Vector3 = p.at()
		if who.x < -17.0 or who.x > 23.0:
			return
		var flat := Vector2(who.x, who.z)
		var near := INF
		for i in way.size() - 1:
			near = minf(near, flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, way[i], way[i + 1])))
			if flat.distance_to(way[i]) < 1.0 and way[i].x >= safe.at.x:
				safe.at = Vector3(way[i].x, 0, way[i].y)
		if near > 2.3:
			Variations.emit_event("place.lost", {"room": p.room.id})
			p.back_to(safe.at, 7.0))
	for at in [Vector3(-13, 0, -4.5), Vector3(-3, 0, 5.0), Vector3(3, 0, -1.0), Vector3(9.5, 0, 4.0), Vector3(17, 0, -5.5)]:
		var lost: Node3D = p.add(Things.Usher.new(), at, {"porter": true}, at.x)
		lost.set_meta("lost", true)
	p.step("through", "Sixty yards of fog. Trace the warm line and stay on it", func() -> bool: return p.at().x > 23.4, {"at": Vector3(25.0, 0, 0)})
	p.way_out(Vector3(29.9, 0, 0))
	return p.finish()


## The bell tower: the organ's panel, the stair, a red door with no power, a
## gutter in the wind and a brass latch.
static func belltower() -> Node3D:
	var p := Plan.new("belltower", Vector3(-30, 0, -5), Vector3(30, 7, 5), {"floor": Color("56505a"), "wall": Color("524c5e"), "light": 1.5, "lamp": Color("f0b878")})
	p.lamps([-26.0, -17.0, -8.0, 1.0, 10.0, 26.0])
	p.way_in(Vector3(-29.9, 0, 0))
	var pipe: Node3D = p.add(Things.Vessel.new(), Vector3(-24.6, 0.4, -3.0), {"title": "lowest organ pipe", "low": 0.5, "high": 0.7, "big": 2.0})
	p.settling([pipe], 2.0)
	p.each("panel", "The lowest pipe, warm, and no warmer. You've done this one", [pipe], {"at": Vector3(-20.6, 0, 0)})
	p.gate(-21.6, "panel")
	# The stair, as three landings with weights that drive the clock.
	for i in 3:
		p.add(Gear.Swing.new(), Vector3(-18.4 + i * 2.6, 0, 0), {"wide": 2.6, "beat": 2.7 + 0.3 * i, "from": 0.9 * i, "cost": 8.0})
	p.step("stair", "A hundred and ten steps, and the clock's weights in the way", func() -> bool: return p.at().x > -11.0, {"at": Vector3(-10.2, 0, 0)})
	# The red door: a primer to warm, and one spark's worth of power.
	var primer: Node3D = p.add(Things.Thermal.new(), Vector3(-5.6, 1.2, 3.6), {"title": "Papaw's flask", "mass": 2.4, "drift": 0.09})
	Look.drum(primer, 0.16, 0.2, 0.7, Vector3.ZERO, p.iron(Color("8a4b2a")))
	Look.block(p.room, Vector3(0.9, 0.85, 0.9), Vector3(-5.6, 0.42, 3.7), Look.WOOD)
	var bolt: Node3D = p.add(Gear.Gap.new(), Vector3(-4.4, 1.3, -2.4), {"title": "door bolt"}, -PI / 2.0)
	bolt.live = false
	p.ticks.append(func(_delta: float) -> void: bolt.live = primer.state == "hot" and not bolt.done)
	p.each("bolt", "No power to the red door. Heat the flask, then bridge the bolt before it cools", [bolt], {"at": Vector3(-2.6, 0, 0)})
	p.gate(-3.6, "bolt")
	# The gutter: wind on a count, and frost underfoot.
	for i in 3:
		var x := 0.6 + i * 3.4
		p.wall(x, 2.6)
		p.add(Gear.Gust.new(), Vector3(x, 0, 0), {"every": 4.6 + 0.7 * i, "blow": 2.6 + 0.3 * i, "from": 1.7 * i})
	p.step("gutter", "Along the roof gutter. Move between the gusts", func() -> bool: return p.at().x > 9.0, {"at": Vector3(9.8, 0, 0)})
	# The latch, with everything in the building trying to warm it.
	p.wall(20.0, 2.8)
	var latch: Node3D = p.add(Gear.Gauge.new(), Vector3(18.6, 1.4, -2.6), {"title": "brass latch", "low": -0.14, "high": 0.14, "rough": 0.5, "beat": 2.4, "rest": 0.35}, 0.0)
	p.step("latch", "Hold the brass latch level while the building pushes back", func() -> bool: return latch.held, {"hold": 22.0, "put": latch.settle, "at": Vector3(21.2, 0, 0)})
	var bars := Things.Gate.new()
	bars.size = Vector3(0.16, 2.6, 2.8)
	bars.position = Vector3(20.0, 0, 0)
	p.room.add_child(bars)
	p._gates.append([bars, "latch"])
	p.way_out(Vector3(29.9, 0, 0))
	return p.finish()


## The clock room, and the lever.
static func clockroom() -> Node3D:
	var p := Plan.new("clockroom", Vector3(-13, 0, -7), Vector3(13, 9, 7), {"floor": Color("4a3a30"), "wall": Color("4a4658"), "light": 1.8, "lamp": Color("f6cf90")})
	p.lamps([-8.0, 0.0, 8.0], 6.0, 1.7, 14.0)
	p.way_in(Vector3(-12.9, 0, 0))
	# The clock's face, from behind, and its works.
	Look.drum(p.room, 2.8, 2.8, 0.1, Vector3(4.0, 5.2, -6.8), Look.glow(Color("f6e3b8", 0.9)), Vector3(90, 0, 0))
	Look.ring(p.room, 2.9, 0.16, Vector3(4.0, 5.2, -6.7), p.iron(), Vector3(90, 0, 0))
	Look.box(p.room, Vector3(0.14, 2.0, 0.08), Vector3(4.0, 6.0, -6.65), p.iron(), Vector3(0, 0, 8))
	Look.box(p.room, Vector3(0.14, 1.5, 0.08), Vector3(4.6, 5.3, -6.65), p.iron(), Vector3(0, 0, -82))
	for i in 3:
		Look.drum(p.room, 0.9 - 0.2 * i, 0.9 - 0.2 * i, 0.16, Vector3(-3.0 + i * 1.5, 3.2 + 0.4 * i, -5.6), p.iron(Look.BRASS.darkened(0.2)), Vector3(90, 0, 0))
	var door: Node3D = p.add(Gear.Seam.new(), Vector3(-11.6, 1.4, -1.9), {"title": "clock room door", "wall": Vector3(0.5, 3.0, 4.0)})
	p.each("door", "They're on the stairs. Brace the door shut", [door], {"at": Vector3(-8.0, 0, 0)})
	p.talk("key", "The key goes in the old brass plate", Vector3(3.4, 0, -4.4), "Turn the key")
	# The yoke. Warm it, and only it. Cast iron doesn't forgive.
	var yoke: Node3D = p.add(Things.Vessel.new(), Vector3(4.6, 0.8, 0), {"title": "lever yoke", "low": 0.55, "high": 0.8, "big": 1.7})
	Look.block(p.room, Vector3(0.9, 0.8, 0.9), Vector3(4.6, 0.4, 0), Color("3a3944"))
	yoke.drift = 0.02
	p.settling([yoke], 5.0)
	yoke.live = false
	p.ticks.append(func(_delta: float) -> void: yoke.live = p.done("key") and not Plan.is_done(yoke))
	p.each("yoke", "The lever's rusted solid. Warm only the yoke, slowly, and hold it there", [yoke])
	var cue: Node3D = p.add(Gear.Cue.new(), Vector3(8.6, 0, -3.0), {"wait": 3.4, "nearly": 1.2, "now": 1.3})
	var lever: Node3D = p.add(Gear.Lever.new(), Vector3(6.4, 0, 0), {"title": "main breaker"})
	lever.scale = Vector3.ONE * 1.5
	lever.live = false
	lever.cue = cue.go
	p.ticks.append(func(_delta: float) -> void: lever.live = p.done("yoke") and not lever.thrown)
	p.each("throw", "Wait. And. Then throw it: an ordinary Push, on green", [lever])
	p.talk("after", "It's quiet", Vector3(2.0, 0, 1.6), "Listen")
	p.way_out(Vector3(12.9, 0, 0), -1.0, "*", "out", "Go down")
	return p.finish()


## The bus garage in Ness: a heater with half its parts gone and a cold
## engine.
static func garage() -> Node3D:
	var p := Plan.new("garage", Vector3(-14, 0, -6.5), Vector3(14, 5.5, 6.5), {"floor": Color("4a4a50"), "wall": Color("5a5048"), "light": 1.7})
	p.lamps([-9.0, 0.0, 9.0])
	p.way_in(Vector3(-13.9, 0, 0))
	# The bus.
	Look.block(p.room, Vector3(11.0, 1.9, 2.6), Vector3(0.5, 1.5, -4.2), Color("a5452f"), 1)
	for x in [-3.6, 4.4]:
		for z in [-5.4, -3.0]:
			Look.drum(p.room, 0.5, 0.5, 0.3, Vector3(x, 0.5, z), Look.paint(Look.INK), Vector3(90, 0, 0))
	for i in 5:
		Look.box(p.room, Vector3(1.5, 0.8, 0.04), Vector3(-3.8 + i * 1.95, 1.95, -2.88), Look.glow(Color("cfe0e8", 0.7)))
	var leads := []
	for i in 3:
		leads.append(p.add(Gear.Gap.new(), Vector3(-3.0 + i * 3.0, 0.9, -2.7), {"title": ["heater lead", "fan lead", "stop bell"][i]}))
	p.each("leads", "Mend the bus: heater, fan and stop bell", leads)
	var block: Node3D = p.add(Gear.Lure.new(), Vector3(7.4, 0, -4.2), {"title": "engine block", "size": Vector3(1.4, 1.1, 1.6), "colour": Color("4a4856")})
	block.mass = 4.0
	p.step("engine", "Warm the engine block through, and keep it warm", func() -> bool: return block.warm, {"hold": 5.0})
	var valves := []
	for i in 2:
		valves.append(p.add(Things.Valve.new(), Vector3(-8.0 + i * 3.0, 0, 3.4), {"title": "heater valve %d" % (i + 1)}))
	p.step("valves", "Your collars, on his valves. Heat both open", func() -> bool: return valves.all(func(valve: Node3D) -> bool: return valve.open), {"put": func() -> void:
		for valve in valves:
			valve.put(true)})
	p.talk("tell", "Say it to him", Vector3(6.4, 0, 2.0), "Talk to Mr. Hollis")
	p.way_out(Vector3(13.9, 0, 0))
	return p.finish()


## The server room: warm, loud, and the only place in the school where
## nobody eats lunch.
static func serverroom() -> Node3D:
	var p := Plan.new("serverroom", Vector3(-13, 0, -6), Vector3(13, 5, 6), {"floor": Color("3a3c48"), "wall": Color("3a4458"), "light": 1.6, "lamp": Color("a8b8f0")})
	p.lamps([-8.0, 0.0, 8.0])
	p.way_in(Vector3(-12.9, 0, 0))
	var racks := []
	for i in 4:
		var at := Vector3(-7.0 + i * 4.6, 0, -3.8 if i % 2 == 0 else 3.8)
		racks.append(p.add(Things.Vessel.new(), at, {"title": "rack %d" % (i + 1), "low": -1.0, "high": -0.35, "big": 2.4}))
		p.shelf(at + Vector3(0, 0, signf(at.z) * 1.5), 3.4, 2.4, false)
		racks[i].drift = 0.03
	p.step("racks", "Four racks, all cool at once. Leave some running and walk away", func() -> bool: return racks.all(func(rack: Node3D) -> bool: return rack.held), {"hold": 4.0, "put": func() -> void: racks.map(Plan.settle)})
	p.talk("lunch", "There's room on the floor by the warm rack", Vector3(3.0, 0, 0), "Sit down")
	p.way_out(Vector3(12.9, 0, 0))
	return p.finish()


## Backstage, with a mirror that shows heat: four faces to match.
static func mirrors() -> Node3D:
	var p := Plan.new("mirrors", Vector3(-13, 0, -6), Vector3(13, 5.5, 6), {"floor": Color("4a3440"), "wall": Color("5a3f56"), "light": 1.8, "lamp": Color("f6c8a0")})
	p.lamps([-8.0, 0.0, 8.0])
	p.way_in(Vector3(-12.9, 0, 0))
	var faces := []
	var bands := [[0.2, 0.45], [-0.4, -0.15], [0.5, 0.75], [-0.1, 0.1]]
	for i in 4:
		var x := -7.0 + i * 3.6
		Look.box(p.room, Vector3(2.2, 2.6, 0.08), Vector3(x, 1.9, -5.85), Look.glow(Color("c8d8e8", 0.5)))
		for k in 5:
			Look.ball(p.room, Vector3.ONE * 0.07, Vector3(x - 1.0 + k * 0.5, 3.3, -5.7), Look.glow(Look.LAMP))
		faces.append(p.add(Gear.Gauge.new(), Vector3(x, 1.4, -5.3), {"title": ["brow", "cheek", "mouth", "hands"][i], "low": bands[i][0], "high": bands[i][1]}))
		faces[i].drift = 0.012
	p.step("face", "Brow, cheek, mouth and hands: all four right at the same moment", func() -> bool: return faces.all(func(face: Node3D) -> bool: return face.held), {"hold": 3.0, "put": func() -> void: faces.map(Plan.settle)})
	var yard := AABB(Vector3(4.6, -1, -4.0), Vector3(5.6, 8, 8.0))
	var judge: Node3D = p.add(Foes.Droid.new(), Vector3(7.4, 0, 0), {"title": "stage door usher", "size": "medium", "temper": "guard", "by_face": true, "yard": yard, "sight": 6.0, "leash": 4.0})
	p.ticks.append(func(_delta: float) -> void: judge.active = p.done("face"))
	p.step("past", "Walk past the stage door usher as somebody else", func() -> bool: return p.at().x > 10.6, {"at": Vector3(11.4, 0, 0)})
	p.talk("mirror", "Look in the last mirror", Vector3(11.4, 0, -3.6), "Look")
	Look.box(p.room, Vector3(1.6, 2.4, 0.08), Vector3(11.4, 1.8, -5.85), Look.glow(Color("c8d8e8", 0.6)))
	p.way_out(Vector3(12.9, 0, 0))
	return p.finish()


## A way across the school that is on no plan: jets, boards and one machine
## that listens.
static func thirteenth() -> Node3D:
	var p := Plan.new("thirteenth", Vector3(-24, 0, -4), Vector3(24, 4.4, 4), {"floor": Color("3a3438"), "wall": Color("46404a"), "light": 1.1, "lamp": Color("e8b070"), "sky": Color("08070c")})
	p.lamps([-20.0, -10.0, 0.0, 10.0, 20.0], -1.0, 1.0, 9.0)
	p.way_in(Vector3(-23.9, 0, 0))
	var loud := []
	for tile in [[-19.0, 0.0], [-19.0, 1.8], [-17.0, -1.8], [-17.0, 0.0], [-15.0, 1.8], [-15.0, 0.0], [-13.0, -1.8], [-13.0, 0.0]]:
		loud.append(Vector3(tile[0], 0, tile[1]))
	Winter._boards(p, loud, func() -> Vector3: return Vector3(-21.6, 0, 0))
	p.step("boards", "Old boards, and someone asleep below. Hush, and go", func() -> bool: return p.at().x > -11.0, {"at": Vector3(-10.2, 0, 0)})
	for i in 2:
		p.wall(-7.0 + i * 3.6, 2.4)
		p.add(Gear.Gust.new(), Vector3(-7.0 + i * 3.6, 0, 0), {"every": 4.4 + 0.8 * i, "blow": 2.8, "from": 1.1 * i, "wide": 2.4})
	p.step("jets", "Two jets. You can hear them breathe in", func() -> bool: return p.at().x > -2.0, {"at": Vector3(-1.2, 0, 0)})
	var yard := AABB(Vector3(-0.5, -1, -3.4), Vector3(11.0, 6, 6.8))
	var ear: Node3D = p.add(Foes.Droid.new(), Vector3(5.0, 0, 0), {"title": "night walker", "size": "medium", "temper": "patrol", "yard": yard, "sight": 7.0})
	ear.from = Vector3(1.6, 0, 2.2)
	ear.to = Vector3(9.4, 0, -2.2)
	var damp: Node3D = p.add(Gear.Seam.new(), Vector3(10.4, 1.3, -3.4), {"title": "split pipe", "wall": Vector3(0.6, 3.4, 7.4)})
	p.step("walker", "One walker. It hears better than it sees", func() -> bool: return p.at().x > 11.4, {"at": Vector3(12.4, 0, 0)})
	p.each("shut", "Brace the pipe behind you, so nobody follows", [damp])
	p.gate(14.0, "shut", 2.4)
	p.talk("box", "There's a box here with your number on it", Vector3(19.0, 0, 0), "Open the box")
	Look.block(p.room, Vector3(0.7, 0.4, 0.5), Vector3(20.2, 0.2, 0), Look.WOOD)
	p.way_out(Vector3(23.9, 0, 0))
	return p.finish()
