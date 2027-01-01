extends RefCounted
## Rooms for the autumn: the Winter Trials course, the greenhouse and the
## lab. Each takes one of the routines a student already has and asks for it
## with something else going on. See plan.gd for how a room is put together.

const Plan := preload("res://layers/wrenfield/plan.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Gear := preload("res://layers/kinesis-kit/gear.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")


## The trials course: weights on chains, three crates for three plates, four
## frost-glass targets and two droids.
static func trials() -> Node3D:
	return course("trials", 3)


## The same hall after everyone has gone, set for one person to do cleanly:
## the plates, on a count.
static func cleanrun() -> Node3D:
	var p := Plan.new("cleanrun", Vector3(-15, 0, -6), Vector3(15, 6, 6), {"floor": Color("4a3a30"), "wall": Color("3d4654"), "light": 1.7})
	p.lamps([-10.0, 0.0, 10.0])
	p.way_in(Vector3(-14.9, 0, 0))
	var cue: Node3D = p.add(Gear.Cue.new(), Vector3(-1.0, 0, -4.4))
	var marks := []
	for i in 3:
		var z := -3.0 + i * 3.0
		var block: Node3D = p.add(Things.Block.new(), Vector3(-5.0, 0, z), {"title": "baseline crate"})
		block.fences = [AABB(Vector3(-20, -1, -8), Vector3(12.6, 5, 16))]
		var plate: Node3D = p.add(Things.Plate.new(), Vector3(1.0 + 1.5 * i, 0, z), {"title": "baseline mark"})
		marks.append([block, plate, block.position])
	# Anything that moves off the count goes back to where it began.
	var hush := {"left": 0.0}
	p.on("thing.moved", func(payload: Dictionary) -> void:
		if not p.done("marks") and hush.left <= 0.0:
			for mark in marks:
				if payload.get("node") == mark[0] and not cue.go():
					hush.left = 1.2
					Variations.emit_event("place.early", {"room": p.room.id}))
	p.ticks.append(func(delta: float) -> void:
		if hush.left > 0.0:
			hush.left -= delta
			if hush.left <= 0.5:
				for mark in marks:
					if not mark[1].down:
						mark[0].slide_to(mark[2]))
	p.step("marks", "Push each crate to its mark, only on green", func() -> bool: return marks.all(func(mark: Array) -> bool: return mark[1].down),
		{"put": func() -> void:
			for mark in marks:
				mark[0].position = mark[1].position
				mark[0]._goal = mark[1].position})
	p.gate(7.5, "marks")
	var pane: Node3D = p.add(Things.Brittle.new(), Vector3(11.0, 0, 0), {"size": Vector3(0.1, 2.6, 11.4)})
	pane.title = "last pane"
	p.each("pane", "Last one. Chill it through, then one clean Shatter", [pane])
	p.way_out(Vector3(14.9, 0, 0))
	return p.finish()


static func course(id: String, crates: int) -> Node3D:
	var p := Plan.new(id, Vector3(-30, 0, -6), Vector3(30, 6.5, 6), {"floor": Color("5a4432"), "wall": Color("3d4654"), "light": 1.9})
	p.lamps([-25.0, -17.0, -9.0, 0.0, 9.0, 17.0, 25.0])
	p.way_in(Vector3(-29.9, 0, 0))
	for x in [-26.0, -14.0, 4.0, 20.0]:
		Build.window(p.room, Vector3(x, 4.2, -5.9), Vector2(1.6, 2.0))
	# Bay 1: three weights. A Ward takes one knock for you.
	for i in 3:
		p.add(Gear.Swing.new(), Vector3(-25.0 + i * 3.2, 0, 0), {"wide": 3.0, "beat": 3.0 - 0.35 * i, "from": 0.8 * i})
	for z in [-5.0, 5.0]:
		p.bench(Vector3(-22.0, 0, z), 6.0)
	p.step("lane", "Walk the lane between the swinging weights", func() -> bool: return p.at().x > -16.6, {"at": Vector3(-15.8, 0, 0)})
	p.wall(-17.0, 3.0)
	# Bay 2: a crate for each plate.
	var plates := []
	var blocks := []
	for i in crates:
		var z := -3.0 + i * 3.0
		var block: Node3D = p.add(Things.Block.new(), Vector3(-13.0 + 1.5 * (i % 2), 0, z), {"title": "trial crate"})
		block.fences = [AABB(Vector3(-19, -1, -8), Vector3(3.6, 5, 16)), AABB(Vector3(-5.4, -1, -2), Vector3(3, 5, 4))]
		blocks.append(block)
		plates.append(p.add(Things.Plate.new(), Vector3(-7.0 if i != 1 else -8.5, 0, z), {"title": "trial plate"}))
	p.step("plates", "Three crates, three plates", func() -> bool: return plates.all(func(plate: Node3D) -> bool: return plate.down),
		{"put": func() -> void:
			for i in blocks.size():
				blocks[i].position = plates[i].position
				blocks[i]._goal = plates[i].position, "at": Vector3(-3.0, 0, 0)})
	p.gate(-4.0, "plates")
	# Bay 3: four targets of frost glass.
	var glass := []
	for i in 4:
		var pane: Node3D = p.add(Things.Brittle.new(), Vector3(0.5 + i * 2.6, 0, -4.4 if i % 2 == 0 else 4.4), {"size": Vector3(1.5, 1.5, 0.12)})
		pane.title = "frost glass %d" % (i + 1)
		glass.append(pane)
	p.each("glass", "Four panes of frost glass: chill, then Shatter", glass, {"at": Vector3(12.8, 0, 0)})
	p.gate(11.5, "glass")
	# Bay 4: two droids.
	var yard := AABB(Vector3(12.4, -1, -5.6), Vector3(13.0, 8, 11.2))
	var first: Node3D = p.add(Foes.Droid.new(), Vector3(17.0, 0, -2.5), {"title": "trial runner", "size": "small", "temper": "hunter", "yard": yard, "sight": 6.0})
	var second: Node3D = p.add(Foes.Droid.new(), Vector3(22.0, 0, 2.0), {"title": "trial warden", "size": "medium", "temper": "guard", "yard": yard})
	for pad in [Vector3(15.4, 0, 2.6), Vector3(19.5, 0, -0.4)]:
		Look.block(p.room, Vector3(0.45, 1.4, 1.8), pad + Vector3(0, 0.7, 0), Color("7a5a2e"))
	p.each("droids", "Stop both droids", [first, second])
	p.gate(26.0, "droids")
	p.way_out(Vector3(29.9, 0, 0))
	return p.finish()


## The glasshouse on the hill: fuses the gardener has taken out, four vents
## that must open in the right order, and the gardener.
static func greenhouse() -> Node3D:
	return glasshouse("greenhouse")


## The glasshouse on a night of hard frost: no fuses to mend and nobody to
## argue with, only six trees to keep from freezing, a few at a time.
static func frostnight() -> Node3D:
	var p := Plan.new("frostnight", Vector3(-14, 0, -7), Vector3(14, 6, 7), {"floor": Color("4c4636"), "wall": Color("2e4a48"), "sky": Color("0c1220"), "fill": Color("4a5a80"), "light": 1.4, "roof": false})
	p.lamps([-8.0, 0.0, 8.0], 4.4, 1.0)
	p.way_in(Vector3(-13.9, 0, 0))
	p.snow(120)
	var beds := []
	for i in 6:
		var at := Vector3(-8.0 + (i % 3) * 8.0, 0, -4.2 if i < 3 else 4.2)
		p.tree(at + Vector3(0, 0, signf(at.z) * 1.6), 2.6)
		beds.append(p.add(Things.Vessel.new(), at, {"title": "root bed %d" % (i + 1), "low": 0.35, "high": 0.8, "big": 2.0}))
	# Slow to cool, because there are six of them and one of him.
	for bed in beds:
		bed.drift = 0.008
		bed.mass = 1.6
	p.step("beds", "Warm all six root beds, and keep them warm together", func() -> bool: return beds.all(func(bed: Node3D) -> bool: return bed.held), {"hold": 4.0,
		"put": func() -> void: beds.map(Plan.settle)})
	p.add(Things.Usher.new(), Vector3(11.0, 0, -2.0), {"porter": true}, PI / 2.0)
	p.talk("sit", "Sit with the gardener for a bit", Vector3(10.2, 0, -1.2), "Sit with the gardener")
	p.way_out(Vector3(13.9, 0, 0))
	return p.finish()


static func glasshouse(id: String) -> Node3D:
	var p := Plan.new(id, Vector3(-27, 0, -7), Vector3(27, 6.5, 7), {"floor": Color("4c4636"), "wall": Color("35564c"), "sky": Color("26343c"), "fill": Color("7f9a80"), "light": 2.1, "fog": 0.016})
	p.lamps([-22.0, -13.0, -4.0, 5.0, 14.0, 22.0])
	p.way_in(Vector3(-26.9, 0, 0))
	for x in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		Build.window(p.room, Vector3(x, 3.6, -6.9), Vector2(3.0, 3.4), false)
	for x in [-24.5, -19.0, -9.0, -3.0, 5.0, 9.5, 17.0, 23.0]:
		p.tree(Vector3(x, 0, -5.4), 3.0 + 0.4 * sin(x))
		p.tree(Vector3(x + 1.2, 0, 5.6), 2.7 + 0.4 * cos(x), Color("4a7a3c"))
	# Bay 1: four sockets with nothing in them.
	var gaps := []
	for i in 4:
		gaps.append(p.add(Gear.Gap.new(), Vector3(-22.0 + i * 2.4, 1.4, -3.6 if i % 2 == 0 else 3.6), {"title": "empty fuse %d" % (i + 1)}, 0.0 if i % 2 == 0 else PI))
	for i in 4:
		Look.box(p.room, Vector3(0.16, 1.4, 0.16), Vector3(-22.0 + i * 2.4, 0.6, (-3.7 if i % 2 == 0 else 3.7)), p.iron())
	p.each("fuses", "Bridge the four empty fuses", gaps, {"at": Vector3(-10.6, 0, 0)})
	p.gate(-12.0, "fuses")
	# Bay 2: the vents, and the order they have to go in.
	var order := [9, 10, 2, 3]
	var levers := []
	for number in [2, 3, 9, 10]:
		var i: int = [2, 3, 9, 10].find(number)
		var lever: Node3D = p.add(Gear.Lever.new(), Vector3(-8.6 + i * 4.2, 0, -3.4 if i % 2 == 0 else 3.4), {"title": "vent %d" % number})
		levers.append(lever)
	var sorted := []
	for number in order:
		sorted.append(levers[[2, 3, 9, 10].find(number)])
	for i in 4:
		var lever: Node3D = sorted[i]
		lever.cue = func() -> bool: return range(i).all(func(k: int) -> bool: return sorted[k].thrown)
	for i in 3:
		# Which way the heat wants to leave: only a Trace shows it.
		var from: Vector3 = sorted[i].position
		var to: Vector3 = sorted[i + 1].position
		var mark := Gear.Hint.new()
		mark.size = Vector3(0.14, 0.04, from.distance_to(to))
		mark.position = (from + to) / 2.0 + Vector3(0, 0.08 + 0.02 * i, 0)
		mark.rotation.y = atan2(to.x - from.x, to.z - from.z)
		p.room.add_child(mark)
	p.each("vents", "Open the vents the way the heat wants to go: 9, 10, then 2, 3", sorted, {"at": Vector3(9.4, 0, 0)})
	p.gate(8.0, "vents")
	# Bay 3: the gardener, in front of the last door with its instruction.
	var gardener: Node3D = p.add(Things.Usher.new(), Vector3(17.0, 0, -1.0), {"porter": true}, PI / 2.0)
	var card: Node3D = p.add(Gear.Order.new(), Vector3(15.7, 1.5, -1.0), {"id": id, "title": "gardener's order"}, -PI / 2.0)
	Look.box(p.room, Vector3(0.1, 1.4, 0.1), Vector3(15.8, 0.7, -1.0), p.iron())
	gardener.set_meta("card", card)
	p.each("order", "Talk the gardener down: Reword its order", [card])
	p.gate(21.5, "order")
	p.way_out(Vector3(26.9, 0, 0))
	return p.finish()


## Lab 3: a door that wants supervision, a panel eight lamps wide, one that
## keeps changing, and a cascade of eight vessels.
static func lab() -> Node3D:
	var p := Plan.new("lab", Vector3(-28, 0, -5.5), Vector3(28, 5, 5.5), {"floor": Color("6a6872"), "wall": Color("55606e"), "light": 2.2})
	p.lamps([-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0], -1.0, 1.6)
	p.way_in(Vector3(-27.9, 0, 0))
	# The door's Usher, and what it was told.
	p.add(Things.Usher.new(), Vector3(-20.4, 0, 2.6), {"porter": true}, PI / 2.0)
	var card: Node3D = p.add(Gear.Order.new(), Vector3(-19.7, 1.5, -2.2), {"id": "lab", "title": "lab door order"}, -PI / 2.0)
	p.each("order", "The lab opens for supervised students. Reword the order", [card], {"at": Vector3(-18.0, 0, 0)})
	p.gate(-19.0, "order")
	# Two panels.
	var pad: Node3D = p.add(Things.Keypad.new(), Vector3(-12.4, 0, 2.8), {"bits": "EDDEEDED"}, 0.0)
	p.each("panel", "Write to the first panel", [pad], {"at": Vector3(-10.0, 0, 0)})
	p.gate(-11.4, "panel")
	var roll: Node3D = p.add(Gear.Rolling.new(), Vector3(-5.4, 0, -2.8), {"bits": "DEED"})
	p.each("rolling", "This one changes. Write while its lamps are bright", [roll], {"at": Vector3(-3.0, 0, 0)})
	p.gate(-4.4, "rolling")
	p.shelf(Vector3(-8.0, 0, -4.9), 5.0, 2.0, false)
	# The cascade. Each one works only once the one before it is right, and
	# the last four have a broken lead to mend first.
	var bands := [[0.35, 0.65], [-0.65, -0.35], [0.5, 0.75], [-0.75, -0.5], [0.3, 0.75], [-0.75, -0.3], [0.3, 0.75], [-0.75, -0.3]]
	var row := []
	var leads := []
	for i in 8:
		var z := -1.9 if i % 2 == 0 else 1.9
		var x := -0.5 + i * 2.5
		Look.block(p.room, Vector3(1.0, 0.7, 1.0), Vector3(x, 0.35, z * 1.6), Color("3a3944"))
		var flask: Node3D = p.add(Things.Vessel.new(), Vector3(x, 0.7, z * 1.6), {"title": "stage %d" % (i + 1), "low": bands[i][0], "high": bands[i][1]})
		row.append(flask)
		if i >= 4:
			leads.append(p.add(Gear.Gap.new(), Vector3(x, 0.35, z * 1.6 - signf(z) * 0.62), {"title": "lead %d" % (i + 1)}, 0.0 if z < 0.0 else PI))
		p.pipe(Vector3(x + 1.2, 0.12, z), 2.4)
	p.settling(row.slice(0, 4), 2.0, true)
	p.each("neat", "Stages 1 to 4: set each in its band, in order", row.slice(0, 4))
	p.each("leads", "Stages 5 to 8 have no leads. Fix that first", leads)
	var last: Array = row.slice(4)
	for flask in last:
		flask.live = false
	var chained := {"on": false}
	p.ticks.append(func(_delta: float) -> void:
		if not chained.on and p.done("leads"):
			chained.on = true
			p.settling(last, 1.0, true))
	p.each("ugly", "Stages 5 to 8: ugly is fine. In order", last)
	p.gate(20.5, "ugly", 2.8)
	p.way_out(Vector3(27.9, 0, 0))
	return p.finish()


## The same bench at night, with one flask that never sits quite right.
static func labnight() -> Node3D:
	var p := Plan.new("labnight", Vector3(-12, 0, -5.5), Vector3(12, 5, 5.5), {"floor": Color("5a5862"), "wall": Color("454f60"), "light": 1.4, "sky": Color("0c0e18")})
	p.lamps([-7.0, 1.0, 8.0], -1.0, 1.0)
	p.way_in(Vector3(-11.9, 0, 0))
	p.shelf(Vector3(-4.0, 0, -4.9), 7.0, 2.2, false)
	var row := []
	for i in 5:
		var x := -6.0 + i * 2.8
		Look.block(p.room, Vector3(1.0, 0.7, 1.0), Vector3(x, 0.35, -2.0), Color("3a3944"))
		var middle: float = [0.4, 0.5, 0.6, 0.45, 0.55][i]
		var wide: float = [0.1, 0.09, 0.08, 0.07, 0.06][i]
		row.append(p.add(Things.Vessel.new(), Vector3(x, 0.7, -2.0), {"title": "flask %d" % (i + 1), "low": middle - wide, "high": middle + wide}))
	p.settling(row.slice(0, 4), 1.5, true)
	p.each("four", "Four flasks, each in a narrower band than the last", row.slice(0, 4))
	# The fifth warms the fourth's pipe and will not be still.
	var gauge: Node3D = p.add(Gear.Gauge.new(), Vector3(5.2, 1.6, -3.4), {"title": "fifth flask's gauge", "low": -0.12, "high": 0.12, "rough": 0.42, "beat": 3.0, "rest": 0.3})
	row[4].live = false
	p.step("fifth", "The fifth won't sit still. Hold it for twelve seconds", func() -> bool: return gauge.held, {"hold": 12.0, "put": gauge.settle})
	p.talk("leave", "Decide what to do about the fifth", Vector3(5.2, 0, -1.2), "Leave it, or do it again")
	p.way_out(Vector3(11.9, 0, 0))
	return p.finish()
