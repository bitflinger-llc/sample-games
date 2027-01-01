extends RefCounted
## Rooms for the winter: the library and what is behind it, the coal cellar,
## the chapel, and then the ice storm: the lawn, the infirmary, the tunnels
## under the school and the hall where the machine is. See plan.gd.

const Plan := preload("res://layers/wrenfield/plan.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Gear := preload("res://layers/kinesis-kit/gear.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")


## Boards that creak. A Trace shows which, and a Hush crosses them in
## silence. Anyone heard is walked back to `home`.
static func _boards(p: Node, tiles: Array, home: Callable) -> void:
	for at in tiles:
		var hint := Gear.Hint.new()
		hint.size = Vector3(1.7, 0.04, 1.7)
		hint.colour = Jewel.RUBY
		hint.position = at + Vector3(0, 0.05, 0)
		p.room.add_child(hint)
		Look.box(p.room, Vector3(1.8, 0.02, 1.8), at + Vector3(0, 0.012, 0), Look.surface(Look.paint((p.paint.floor as Color).darkened(0.12)), "timber"), Vector3(0, 1.4, 0))
	p.ticks.append(func(_delta: float) -> void:
		var who: Node3D = p.you()
		if who == null or who.hushed > 0.0 or who.locked:
			return
		for at in tiles:
			var gap: Vector3 = who.position - at
			if absf(gap.x) < 0.85 and absf(gap.z) < 0.85 and gap.y < 0.3:
				Variations.emit_event("place.heard", {"room": p.room.id})
				p.back_to(home.call(), 6.0)
				return)


## The library, second floor east: a room that must be quiet, a cold last
## aisle, a catch rusted shut and a stair to an office nobody has used for
## years.
static func library() -> Node3D:
	var p := Plan.new("library", Vector3(-24, 0, -7), Vector3(24, 6, 7), {"floor": Color("4d3a2a"), "wall": Color("463c44"), "light": 1.7, "lamp": Color("f0c27a")})
	p.lamps([-20.0, -12.0, -4.0, 4.0, 12.0, 20.0])
	p.way_in(Vector3(-23.9, 0, 0))
	for x in [-19.0, -11.0, -3.0]:
		p.shelf(Vector3(x, 0, -5.6), 5.0)
		p.shelf(Vector3(x, 0, 5.6), 5.0)
	p.shelf(Vector3(-15.0, 0, 0.0), 1.6, 1.3)
	p.shelf(Vector3(-7.0, 0, 1.8), 1.6, 1.3)
	var loud := []
	for tile in [[-17.5, 1.8], [-17.5, 0.0], [-17.5, -3.6], [-15.0, -1.8], [-15.0, 3.6], [-12.5, 3.6], [-12.5, 1.8], [-12.5, -1.8], [-10.0, -3.6], [-10.0, 0.0], [-10.0, 1.8], [-7.5, 3.6], [-7.5, -1.8], [-7.5, 0.0], [-5.0, 0.0], [-5.0, -3.6], [-5.0, 1.8]]:
		loud.append(Vector3(tile[0], 0, tile[1]))
	_boards(p, loud, func() -> Vector3: return Vector3(-21.0, 0, 0))
	p.add(Things.Usher.new(), Vector3(-19.6, 0, -4.0), {"porter": true}, -PI / 2.0)
	p.step("quiet", "Cross the reading room without a sound", func() -> bool: return p.at().x > -2.2, {"at": Vector3(-1.4, 0, 0)})
	p.wall(-2.6, 3.0)
	# The last aisles. One is colder than it should be.
	for i in 4:
		p.shelf(Vector3(1.0 + i * 3.4, 0, -4.4), 4.6, 2.6, true, false)
		p.shelf(Vector3(1.0 + i * 3.4, 0, 4.4), 4.6, 2.6, true, false)
	var catch: Node3D = p.add(Things.Thermal.new(), Vector3(12.6, 1.5, -5.0), {"title": "rusted catch", "mass": 3.2, "drift": 0.03})
	Look.box(catch, Vector3(0.22, 0.3, 0.12), Vector3.ZERO, p.iron(Color("7a4a34")))
	for i in 5:
		var hint := Gear.Hint.new()
		hint.size = Vector3(1.5, 0.04, 0.16)
		hint.colour = Jewel.AQUA
		hint.position = Vector3(2.0 + i * 2.4, 0.06, -0.4 - 0.7 * i)
		hint.rotation.y = 0.28
		p.room.add_child(hint)
	var found := {"yes": false}
	catch.live = false
	p.ticks.append(func(_delta: float) -> void:
		if not found.yes and p.done("quiet"):
			var hints: Array = p.room.get_tree().get_nodes_in_group("hint")
			if hints.any(func(hint: Node3D) -> bool: return hint.colour == Jewel.AQUA and hint.seen()):
				found.yes = true)
	p.step("trace", "One of these aisles is colder than it ought to be. Trace it", func() -> bool: return found.yes, {"at": Vector3(1.0, 0, 0)})
	p.ticks.append(func(_delta: float) -> void: catch.live = p.done("trace") and not p.done("catch"))
	p.step("catch", "There's a catch behind the last shelf. Warm it until it gives", func() -> bool: return catch.state == "hot", {"at": Vector3(12.6, 0, 0)})
	p.gate(14.6, "catch")
	# The old headmaster's office.
	Look.box(p.room, Vector3(3.0, 0.06, 3.4), Vector3(19.0, 0.03, 0), Look.surface(Look.paint(Color("5a2a34")), "cloth"))
	Look.block(p.room, Vector3(1.2, 0.9, 2.6), Vector3(20.6, 0.45, 0), Look.WOOD)
	for z in [-3.5, 3.5]:
		p.shelf(Vector3(18.5, 0, z * 1.7), 6.0)
	Look.box(p.room, Vector3(0.9, 0.02, 1.5), Vector3(20.5, 0.92, 0.1), Look.paint(Color("e4dcc6")), Vector3(0, 6, 0))
	p.talk("map", "Look at what's on the desk", Vector3(19.4, 0, 0), "Look at the plan")
	p.way_out(Vector3(23.9, 0, -2.6), -1.0, "*", "out", "Go back down")
	return p.finish()


## The coal cellar: a hatch on a ram, tubs to shift, and two old warmers
## that only run together.
static func cellars() -> Node3D:
	var p := Plan.new("cellars", Vector3(-24, 0, -6), Vector3(24, 5, 6), {"floor": Color("3c3a40"), "wall": Color("4a4446"), "light": 1.5, "lamp": Color("f0b060")})
	p.lamps([-20.0, -11.0, -2.0, 7.0, 16.0])
	p.way_in(Vector3(-23.9, 0, 0))
	for x in [-21.0, -9.0, 5.0, 18.0]:
		p.pipe(Vector3(x, 3.9, -5.4), 9.0, "x", 0.18)
	for at in [Vector3(-21, 0.2, 4.6), Vector3(-18.4, 0.2, -4.7), Vector3(-6, 0.2, 4.9)]:
		Look.chunk(p.room, Vector3(1.4, 0.7, 1.0), at, Look.paint(Color("1c1a20"), true), 6)
	# Bay 1: tubs on the way to the hatch.
	var tubs := []
	var plates := []
	for i in 2:
		var z := -2.2 if i == 0 else 2.2
		var tub: Node3D = p.add(Things.Block.new(), Vector3(-18.0, 0, z), {"title": "coal tub", "colour": Color("3f3d49")})
		tub.fences = [AABB(Vector3(-13.2, -1, -2), Vector3(4, 5, 4))]
		tubs.append(tub)
		plates.append(p.add(Things.Plate.new(), Vector3(-15.0, 0, z), {"title": "weighbridge"}))
	p.step("tubs", "Both coal tubs onto the weighbridges", func() -> bool: return plates.all(func(plate: Node3D) -> bool: return plate.down),
		{"put": func() -> void:
			for i in 2:
				tubs[i].position = plates[i].position
				tubs[i]._goal = plates[i].position, "at": Vector3(-11.2, 0, 0)})
	p.gate(-12.0, "tubs")
	# Bay 2: the hatch. It shuts at a walk. Something has to hold it.
	p.wall(-4.0, 3.0)
	var ram: Node3D = p.add(Gear.Ram.new(), Vector3(-4.0, 0, 0), {"pace": 0.5, "open": 0.0})
	p.ticks.append(func(_delta: float) -> void: ram.on = p.done("tubs") and not p.done("hatch"))
	var held := {"yes": false}
	p.on("ram.held", func(_payload: Dictionary) -> void: held.yes = true)
	p.ticks.append(func(delta: float) -> void:
		# A Lean opens it as well as holding it: slowly, and all the way.
		if ram.on and ram.held > 1.6:
			ram.open = minf(1.0, ram.open + 0.5 * delta))
	p.step("hatch", "The coal hatch keeps closing. Lean on it, then go through", func() -> bool: return held.yes and p.at().x > -2.8, {"at": Vector3(-1.6, 0, 0)})
	# Bay 3: two warmers, a long way apart.
	var warmers := []
	for i in 2:
		var at := Vector3(2.0 + i * 10.0, 0, -3.6 if i == 0 else 3.6)
		warmers.append(p.add(Gear.Lure.new(), at, {"title": "old warmer %d" % (i + 1), "size": Vector3(1.6, 1.2, 1.2), "colour": Color("6a4a34")}))
		warmers[i].drift = 0.09
	p.step("warmers", "Two warmers, one line. Keep both hot at once", func() -> bool: return warmers.all(func(one: Node3D) -> bool: return one.warm), {"hold": 6.0, "at": Vector3(15.6, 0, 0)})
	p.gate(14.6, "warmers")
	p.talk("outfall", "Listen at the big pipe", Vector3(19.0, 0, -3.8), "Put a hand on the pipe")
	p.pipe(Vector3(19.0, 1.0, -5.0), 8.0, "x", 0.55, Color("5a6a70"))
	p.way_out(Vector3(23.9, 0, 0), -1.0, "*", "out", "Go back up")
	return p.finish()


## The chapel: five organ pipes to bring into tune, a proctor who knows
## everyone's face, and a stair behind the panel.
static func chapel() -> Node3D:
	var p := Plan.new("chapel", Vector3(-20, 0, -7), Vector3(20, 8, 7), {"floor": Color("5a5660"), "wall": Color("4a4a60"), "light": 1.6, "lamp": Color("e8c890")})
	p.lamps([-15.0, -5.0, 5.0, 15.0], 5.0)
	p.way_in(Vector3(-19.9, 0, 0))
	for x in [-14.0, -8.0, -2.0]:
		Build.window(p.room, Vector3(x, 4.4, -6.9), Vector2(1.4, 3.4))
	for i in 5:
		for z in [-3.8, 3.8]:
			p.bench(Vector3(-15.0 + i * 2.6, 0, z), 3.4, false)
	# A proctor in the aisle who has to know who is in here after hours.
	var yard := AABB(Vector3(-16.0, -1, -1.9), Vector3(13.6, 8, 3.8))
	var proctor: Node3D = p.add(Foes.Droid.new(), Vector3(-8.0, 0, 0), {"title": "proctor", "size": "medium", "temper": "patrol", "yard": yard, "by_face": true, "sight": 6.5})
	proctor.from = Vector3(-15.0, 0, 0)
	proctor.to = Vector3(-3.4, 0, 0)
	proctor.colour = Color("6a5a7a")
	p.wall(-2.0, 3.0)
	p.step("proctor", "The proctor knows every face. Be somebody else, or be quick", func() -> bool: return p.at().x > -1.2, {"at": Vector3(-0.6, 0, 0), "put": proctor.put_down})
	# The pipes, tallest to the left. Each has its own warmth, and it is in
	# tune when the needle sits in the brass.
	var pipes := []
	var bands := [[-0.7, -0.4], [0.35, 0.6], [-0.45, -0.2], [0.55, 0.8], [0.15, 0.4]]
	for i in 5:
		var x := 2.0 + i * 2.6
		var tall := 5.6 - i * 0.7
		Look.hewn(p.room, [[0.0, 0.16, 0.16], [0.7, 0.34, 0.34], [tall, 0.36, 0.36], [tall + 0.02, 0.3, 0.3]], Vector3(x, 0, -5.8), p.iron(Color("a08a5a")), 9)
		pipes.append(p.add(Gear.Gauge.new(), Vector3(x, 1.5, -5.2), {"title": "organ pipe %d" % (i + 1), "low": bands[i][0], "high": bands[i][1]}))
	p.settling(pipes, 1.6)
	p.each("pipes", "Bring all five organ pipes into tune", pipes, {"at": Vector3(10.0, 0, 0)})
	p.gate(15.0, "pipes")
	p.talk("stair", "See what was behind the panel", Vector3(17.6, 0, 0), "Look up the stair")
	p.way_out(Vector3(19.9, 0, 3.0), -1.0, "*", "out", "Go back out")
	return p.finish()


## The iced lawn, at night, in the wind. The warm places are a long way
## apart, two porters are out looking, and the coal chute is frozen.
static func lawn() -> Node3D:
	var p := Plan.new("lawn", Vector3(-40, 0, -9), Vector3(40, 9, 9), {"floor": Color("b8cad8"), "wall": Color("26323f"), "sky": Color("0a0f1c"), "fill": Color("51668f"), "light": 1.6, "fog": 0.022, "roof": false})
	Build.sun(p.room, Vector3(-52, 30, 0), Color("8fa8d8"), 0.5)
	p.snow(520)
	for i in 9:
		p.tree(Vector3(-34.0 + i * 8.5, 0, -7.6 if i % 2 == 0 else 7.4), 3.6, Color.WHITE, true)
	# Shelter: low walls with a stone bench behind each. Warm the stone and
	# it warms you.
	var stops := [-24.0, -8.0, 8.0, 23.0]
	var stones := []
	for i in stops.size():
		var x: float = stops[i]
		var z := -2.0 if i % 2 == 0 else 2.0
		Look.block(p.room, Vector3(0.6, 1.5, 4.4), Vector3(x - 1.6, 0.75, z), Color("5a6474"), 1, "blocks")
		stones.append(p.add(Gear.Lure.new(), Vector3(x, 0, z), {"title": "stone bench %d" % (i + 1)}))
	# The cold. It builds whenever nobody is near anything warm.
	p.ticks.append(func(delta: float) -> void:
		var who: Node3D = p.you()
		if who == null or who.locked or p.all_done():
			return
		for stone in stones:
			if stone.heat > 0.15 and who.position.distance_to(stone.position) < 3.4:
				who.strain = maxf(0.0, who.strain - 9.0 * delta)
				return
		# It wears people down, and never finishes them off by itself.
		if who.strain < 58.0:
			who.add_strain(2.4 * delta))
	var yards := [AABB(Vector3(-20, -1, -6), Vector3(10, 8, 12)), AABB(Vector3(11, -1, -6), Vector3(10, 8, 12))]
	for i in 2:
		var middle: Vector3 = yards[i].get_center()
		var porter: Node3D = p.add(Foes.Droid.new(), Vector3(middle.x, 0, 0), {"title": "night porter", "size": "medium", "temper": "patrol", "yard": yards[i], "by_heat": true, "by_face": true, "sight": 6.0})
		porter.from = Vector3(middle.x, 0, -5.0)
		porter.to = Vector3(middle.x, 0, 5.0)
	for i in stops.size():
		var x: float = stops[i]
		var stone: Node3D = stones[i]
		p.step("stop%d" % (i + 1), "Get to the %s stone bench and warm it" % ["first", "second", "third", "last"][i], func() -> bool: return stone.warm and absf(p.at().x - x) < 4.0, {"at": Vector3(x + 1.6, 0, 0), "put": func() -> void: stone.heat = 0.9})
	p.wall(31.0, 2.6, 0.0, 4.0)
	var chute: Node3D = p.add(Things.Thermal.new(), Vector3(30.5, 1.2, -1.8), {"title": "frozen chute latch", "mass": 2.0, "drift": 0.06, "heat": -0.9})
	Look.box(chute, Vector3(0.3, 0.4, 0.5), Vector3.ZERO, p.iron())
	p.ticks.append(func(delta: float) -> void:
		if not p.done("chute") and chute.heat > -0.9 and chute._touched <= 0.0:
			chute.heat = maxf(-0.9, chute.heat - 0.08 * delta))
	var lid := Things.Gate.new()
	lid.size = Vector3(0.16, 2.6, 2.6)
	lid.position = Vector3(31.0, 0, 0)
	p.room.add_child(lid)
	p._gates.append([lid, "chute"])
	p.step("chute", "The coal chute's latch is ice. Bring it right up to hot", func() -> bool: return chute.state == "hot", {"at": Vector3(33.0, 0, 0)})
	p.way_out(Vector3(39.9, 0, 0), -1.0, "*", "out", "Down the chute")
	return p.finish()


## The infirmary corridor: fourteen people on the wrong side of a door, and
## an Usher whose hands have seized across it.
static func infirmary() -> Node3D:
	var p := Plan.new("infirmary", Vector3(-20, 0, -5.5), Vector3(20, 5, 5.5), {"floor": Color("66706e"), "wall": Color("59706c"), "light": 1.3, "lamp": Color("f0b878"), "sky": Color("0c1018")})
	p.lamps([-15.0, -6.0], -1.0, 0.7)
	p.lamps([6.0, 15.0], -1.0, 1.6)
	p.way_in(Vector3(-19.9, 0, 0))
	for i in 7:
		p.bench(Vector3(-15.0 + i * 1.9, 0, -4.6 if i % 2 == 0 else 4.6), 1.5)
	p.talk("ask", "Find out who is out here", Vector3(-12.0, 0, 0), "Ask who's cold")
	# The Usher in the doorway. Both wrists have to come up together, or the
	# grip closes.
	p.add(Things.Usher.new(), Vector3(-1.9, 0, 0), {"porter": true}, PI / 2.0)
	var wrists := []
	for i in 2:
		var wrist: Node3D = p.add(Gear.Gauge.new(), Vector3(-2.5, 1.3, -1.7 if i == 0 else 1.7), {"title": "left wrist" if i == 0 else "right wrist", "low": 0.5, "high": 0.8, "rest": -0.3}, -PI / 2.0)
		wrist.heat = -0.5
		wrist.drift = 0.01
		wrists.append(wrist)
	var gripped := {"left": 0.0}
	p.ticks.append(func(delta: float) -> void:
		gripped.left = maxf(0.0, gripped.left - delta)
		if p.done("wrists") or not p.done("ask"):
			return
		if absf(wrists[0].heat - wrists[1].heat) > 0.55 and gripped.left <= 0.0:
			gripped.left = 3.0
			for wrist in wrists:
				wrist.heat = -0.5
			Variations.emit_event("place.uneven", {"room": p.room.id}))
	p.step("wrists", "Warm both wrists a little at a time, and keep them level", func() -> bool: return wrists.all(func(wrist: Node3D) -> bool: return wrist.held), {"hold": 3.0,
		"put": func() -> void: wrists.map(Plan.settle), "at": Vector3(0.6, 0, 0)})
	p.gate(-1.0, "wrists")
	# Inside: four beds and one good stove's worth of heat between them.
	var beds := []
	for i in 4:
		var at := Vector3(4.0 + i * 3.6, 0, -3.8 if i % 2 == 0 else 3.8)
		Look.box(p.room, Vector3(1.0, 0.3, 2.0), at + Vector3(0, 0.75, 0), Look.surface(Look.paint(Color("d8d2c4")), "cloth"))
		beds.append(p.add(Gear.Lure.new(), at, {"title": "bed brick %d" % (i + 1), "size": Vector3(1.1, 0.55, 2.1), "colour": Color("7a4a34")}))
		beds[i].drift = 0.022
	p.step("beds", "Warm the bricks under all four beds, so nobody waits", func() -> bool: return beds.all(func(bed: Node3D) -> bool: return bed.warm), {"hold": 3.0, "put": func() -> void:
		for bed in beds:
			bed.heat = 0.9
			bed.drift = 0.0})
	p.talk("turns", "Work out the turns with Nurse Brandt", Vector3(16.6, 0, 0), "Talk to Nurse Brandt", {"at": Vector3(14.0, 0, 0)})
	p.way_out(Vector3(19.9, 0, 0))
	return p.finish()


## The steam tunnels: jets on a rhythm, a fork where only the draft knows
## the way, small quick machines that follow warmth, and a locked door.
static func tunnels() -> Node3D:
	var p := Plan.new("tunnels", Vector3(-38, 0, -5), Vector3(38, 4.4, 5), {"floor": Color("3a3840"), "wall": Color("4c4244"), "light": 1.25, "lamp": Color("f0a860"), "sky": Color("0a090e"), "fog": 0.02})
	p.lamps([-33.0, -22.0, -11.0, 0.0, 11.0, 22.0, 33.0], -1.0, 1.2, 10.0)
	p.way_in(Vector3(-37.9, 0, 0))
	for x in [-30.0, -14.0, 2.0, 18.0, 32.0]:
		p.pipe(Vector3(x, 3.6, -4.4), 14.0, "x", 0.2)
		p.pipe(Vector3(x, 3.2, 4.5), 14.0, "x", 0.14, Color("5a6a70"))
	# Bay 1: four jets, none of them on the same count.
	for i in 4:
		var x := -33.0 + i * 3.6
		p.wall(x, 2.6, 0.0)
		p.add(Gear.Gust.new(), Vector3(x, 0, 0), {"every": 5.0 + 0.9 * i, "blow": 2.9 + 0.4 * i, "from": 1.3 * i})
	p.step("jets", "Go between the jets. Each blows on its own count", func() -> bool: return p.at().x > -21.0, {"at": Vector3(-20.2, 0, 0)})
	# Bay 2: the fork. Three ways on; two of them come back here.
	p.wall(-14.0, 2.0, -3.4)
	for z in [-3.4, 0.0, 3.4]:
		if z != -3.4:
			# The other two arches are cut through the wall that is there.
			Look.box(p.room, Vector3(0.7, 2.6, 1.8), Vector3(-14.0, 1.3, z), Look.paint(Color("0c0b10")))
	for i in 4:
		var hint := Gear.Hint.new()
		hint.size = Vector3(1.4, 0.04, 0.14)
		hint.colour = Jewel.AQUA
		hint.position = Vector3(-19.4 + i * 1.6, 0.07, -0.8 - 0.8 * i)
		hint.rotation.y = 0.45
		p.room.add_child(hint)
	p.step("fork", "Three ways on. The draft knows which: Trace it", func() -> bool: return p.at().x > -13.2, {"at": Vector3(-12.4, 0, 0)})
	p.ticks.append(func(_delta: float) -> void:
		if not p.done("fork") and p.at().x > -15.2 and p.at().x < -14.0 and p.at().z > -2.3:
			Variations.emit_event("place.lost", {"room": p.room.id})
			p.back_to(Vector3(-19.8, 0, 0), 8.0))
	# Bay 3: they follow warmth. The split mains will make a wall, or a warm
	# pipe will keep them busy.
	var yard := AABB(Vector3(-10.5, -1, -4.4), Vector3(20.0, 6, 8.8))
	for i in 3:
		p.add(Foes.Droid.new(), Vector3(-1.0 + i * 3.4, 0, 2.6 - 2.6 * i), {"title": "tunnel hunter", "size": "small", "temper": "hunter", "by_heat": true, "yard": yard, "sight": 7.0})
	p.add(Gear.Lure.new(), Vector3(-6.4, 0, 3.6), {"title": "warm pipe", "size": Vector3(2.4, 0.6, 0.6), "colour": Color("9a5a3a")})
	var mains := []
	for i in 2:
		var main: Node3D = p.add(Gear.Seam.new(), Vector3(3.0 + i * 4.6, 1.4, -4.5), {"title": "split main %d" % (i + 1)})
		mains.append(main)
	p.step("hunters", "They follow warmth. Leave them some, and get past", func() -> bool: return p.at().x > 10.8, {"at": Vector3(12.0, 0, 0)})
	mains[1].wall = Vector3(0.7, 3.6, 9.6)
	p.each("wall", "Brace the split main behind you: make a wall of it", [mains[1]], {"at": Vector3(12.6, 0, 0)})
	p.gate(15.0, "wall")
	_this_side(p, "wall", 7.6, Vector3(9.4, 0, 0))
	# Bay 4: the crawl, and a door that wants a card.
	for i in 3:
		p.crate(Vector3(18.0 + i * 3.0, 0, -2.6 if i % 2 == 0 else 2.6), Vector3(1.6, 1.6, 3.6), Color("4a4448"))
	p.talk("card", "The last door has a card reader on it", Vector3(29.0, 0, 0), "Look at the lock")
	p.way_out(Vector3(37.9, 0, 0))
	p.wall(30.5, 2.8)
	var last := Things.Gate.new()
	last.size = Vector3(0.16, 2.6, 2.8)
	last.position = Vector3(30.5, 0, 0)
	p.room.add_child(last)
	p._gates.append([last, "card"])
	return p.finish()


## The machine hall: a door on a ram, a steward that wants warm things
## about it, two sensors to hold alike, a knee, and two wheels.
static func machinehall() -> Node3D:
	var p := Plan.new("machinehall", Vector3(-26, 0, -9), Vector3(26, 9, 9), {"floor": Color("3f3d46"), "wall": Color("4a4a58"), "light": 1.6, "lamp": Color("f0a860"), "sky": Color("0c0a10")})
	p.lamps([-20.0, -10.0, 0.0, 10.0, 20.0], 6.0, 1.8, 15.0)
	p.way_in(Vector3(-25.9, 0, 0))
	for x in [-6.0, 4.0, 14.0]:
		Look.drum(p.room, 1.5, 1.7, 5.5, Vector3(x, 2.75, -7.4), p.iron(Color("55535f")))
		p.pipe(Vector3(x, 5.8, -5.0), 6.0, "z", 0.3)
	# The door.
	p.wall(-17.0, 3.0)
	var ram: Node3D = p.add(Gear.Ram.new(), Vector3(-17.0, 0, 0), {"pace": 0.35, "open": 0.2})
	p.ticks.append(func(delta: float) -> void:
		ram.on = not p.done("door")
		if ram.on and ram.held > 1.6:
			ram.open = minf(1.0, ram.open + 0.5 * delta))
	p.step("door", "The door is on a ram. Lean on it and get everyone through", func() -> bool: return p.at().x > -15.6, {"at": Vector3(-14.4, 0, 0)})
	# The steward, and three racks it might like better than you.
	var yard := AABB(Vector3(-15.0, -1, -5.6), Vector3(28.0, 10, 13.6))
	var steward: Node3D = p.add(Gear.Steward.new(), Vector3(2.0, 0, 0), {"title": "heat steward", "yard": yard})
	var racks := []
	for at in [Vector3(-10.0, 0, 6.0), Vector3(0.0, 0, 6.6), Vector3(10.0, 0, 6.0)]:
		racks.append(p.add(Gear.Lure.new(), at, {"title": "cabinet rack", "size": Vector3(2.6, 1.7, 1.0), "colour": Color("2b2a34")}))
	p.step("lure", "It goes to whatever is warmest. Make that a rack, not a person", func() -> bool:
		return racks.any(func(rack: Node3D) -> bool: return rack.warm and steward.position.distance_to(rack.position) < 3.4), {"hold": 1.5})
	# Two sensors on the far wall, held alike.
	var sensors := []
	for i in 2:
		sensors.append(p.add(Gear.Gauge.new(), Vector3(-3.0 + i * 6.0, 1.7, -5.3), {"title": "heat sensor %d" % (i + 1), "low": 0.25, "high": 0.6, "rough": 0.0}))
		Look.box(p.room, Vector3(0.2, 1.4, 0.2), Vector3(-3.0 + i * 6.0, 0.7, -5.45), p.iron())
	p.ticks.append(func(_delta: float) -> void:
		for sensor in sensors:
			sensor.rough = 0.14 if p.done("lure") and not p.done("match") else 0.0)
	p.step("match", "Hold both sensors in the brass, together", func() -> bool: return sensors.all(func(sensor: Node3D) -> bool: return sensor.held), {"hold": 15.0, "put": func() -> void: sensors.map(Plan.settle)})
	p.ticks.append(func(_delta: float) -> void: steward.open = p.done("match"))
	p.each("knee", "Its left knee is out of the light now. Freeze it", [steward])
	# The tie-in and the outfall.
	var wheels := []
	for i in 2:
		wheels.append(p.add(Gear.Lever.new(), Vector3(16.0, 0, -4.0 + i * 8.0), {"title": "tie-in wheel" if i == 0 else "outfall wheel", "stuck": true, "colour": Jewel.EMERALD.darkened(0.2) if i == 0 else Jewel.RUBY.darkened(0.2)}))
	wheels[1].cue = func() -> bool: return wheels[0].thrown
	p.each("wheels", "Free the wheels with heat. Open the tie-in, then shut the outfall", wheels, {"at": Vector3(18.0, 0, 0)})
	p.gate(20.0, "wheels")
	p.way_out(Vector3(25.9, 0, 0), -1.0, "*", "out", "Sit down for a minute")
	return p.finish()


## The pond behind the glasshouse in January. The ice goes where it is told
## as long as there is something for it to stand on.
static func pond() -> Node3D:
	var p := Plan.new("pond", Vector3(-16, -2.4, -8), Vector3(16, 8, 8), {"floor": Color("18303c"), "wall": Color("2a3a4a"), "sky": Color("22304a"), "fill": Color("7f94b8"), "light": 1.8, "roof": false})
	Build.sun(p.room, Vector3(-28, 60, 0), Color("ffd9a8"), 0.9)
	p.ground(-16, -9, Color("c8d6e0"), "")
	p.ground(10, 16, Color("c8d6e0"), "")
	p.water(-9, 10)
	crossing(p, [[-8.0, 0.0], [-6.2, 0.0], [-6.2, 1.8], [-4.4, 1.8], [-2.6, 1.8], [-2.6, 0.0], [-2.6, -1.8], [-0.8, -1.8], [1.0, -1.8], [1.0, 0.0], [2.8, 0.0], [4.6, 0.0], [4.6, 1.8], [6.4, 1.8], [8.2, 1.8], [9.4, 1.8]], [[-4.4, 0.0], [-4.4, -1.8], [-0.8, 0.0], [-0.8, 1.8], [2.8, -1.8], [2.8, 1.8], [6.4, 0.0], [6.4, -1.8]], 24.0, Vector3(-11.0, 0, 0))
	for i in 5:
		p.tree(Vector3(-14.6 + i * 0.8, 0, [-7.0, -5.2, -3.6, 4.2, 6.4][i]), 3.2, Color.WHITE, true)
	p.talk("listen", "Stand still and listen to it", Vector3(-11.4, 0, 0), "Listen to the ice")
	p.step("over", "Lay the ice where it wants to be, and walk over", func() -> bool: return p.at().x > 10.6, {"at": Vector3(12.0, 0, 0)})
	p.way_out(Vector3(15.9, 0, 0))
	return p.finish()


## Nobody is ever left on the wrong side of a wall of ice that has just been
## made at `x`: they are brought to `to`.
static func _this_side(p: Node, step: String, x: float, to: Vector3) -> void:
	p.ticks.append(func(_delta: float) -> void:
		if p.done(step) and p.at().x < x + 0.6:
			p.back_to(to, 0.0)
			Variations.emit_event("gather", {}))


## Water to cross: `firm` tiles hold ice and `fast` ones tear. Anyone who
## goes in is fished out at `home`.
static func crossing(p: Node, firm: Array, fast: Array, hold: float, home: Vector3) -> void:
	for at in firm:
		p.add(Gear.Floe.new(), Vector3(at[0], 0, at[1]), {"hold": hold, "size": Vector2(1.95, 1.95)})
	for at in fast:
		p.add(Gear.Floe.new(), Vector3(at[0], 0, at[1]), {"firm": false, "size": Vector2(1.95, 1.95)})
	p.ticks.append(func(_delta: float) -> void:
		var who: Node3D = p.you()
		if who != null and who.position.y < -0.9:
			Variations.emit_event("place.wet", {"room": p.room.id})
			p.back_to(home, 14.0))
