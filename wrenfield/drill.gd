extends RefCounted
## The drill hall: the old gymnasium, where first years are taught what
## Excite and Draw turn into. Four bays, end to end, and a way out of each
## that asks for something different:
##
##   1. A gate held open by a floor plate. Put the crate on it with a Push
##      or a Pull, or leave someone standing on it.
##   2. A pane across the way and a small droid on a beat in front of it.
##      Freeze the pane and Shatter it, or put the second crate on the
##      plate that holds the side gate open.
##   3. The floor: a warden at its post, a small hunter, and a hauler that
##      is only carrying things. The gate opens when the first two are down.
##   4. The ring, and someone in it who wants a bout.
##
## Crates are fenced out of every gateway, so one can't be wedged under a
## gate or pushed on into a bay where it is no use. The bay 3 gate shows a
## red lamp for each droid it waits on.
##
## Sent: drillhall.gate {bay, open}, drillhall.bay {bay} the first time
## someone walks into bay 3 or 4, drillhall.locked {bay, waiting} on
## walking up to a way on that is still shut for a reason other than a
## plate, drillhall.cleared, drillhall.bout, drillhall.done.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")
const Art := preload("res://layers/wrenfield/drill_story.gd")

const BRICK := Color("4b3f47")
const BOARD := Color("6a5238")
## Where each cross wall stands, and the gap in the middle of it.
const WALLS := [-12.0, -2.0, 12.0]
const GAP := 3.0


## A piece of a cross wall. It stops bodies, and thick stone stops Kinesis.
static func _slab(room: Node3D, size: Vector3, at: Vector3) -> void:
	if Look.story():
		Look.solid(room, size, at, 1 | 16)
	else:
		Look.block(room, size, at, BRICK, 1 | 16, "blocks")


## A cross wall with a gap in the middle, and at `side_gap` a second,
## narrower one near the north wall.
static func _wall(room: Node3D, x: float, side_gap := false) -> void:
	var tall := 4.2
	var south := 6.0 - GAP / 2.0
	_slab(room, Vector3(0.6, tall, south), Vector3(x, tall / 2.0, GAP / 2.0 + south / 2.0))
	if side_gap:
		# North of the middle gap: a pier, a gap of 1.6 m, and the rest.
		_slab(room, Vector3(0.6, tall, 1.3), Vector3(x, tall / 2.0, -GAP / 2.0 - 0.65))
		_slab(room, Vector3(0.6, tall, 1.6), Vector3(x, tall / 2.0, -5.2))
		_slab(room, Vector3(0.6, tall - 2.5, 1.6), Vector3(x, 2.5 + (tall - 2.5) / 2.0, -3.6))
	else:
		_slab(room, Vector3(0.6, tall, south), Vector3(x, tall / 2.0, -GAP / 2.0 - south / 2.0))
	if Look.story():
		return
	# A coping along the top, laid by someone in a hurry.
	Look.box(room, Vector3(0.8, 0.16, 12.0), Vector3(x, tall + 0.08, 0), Look.surface(Look.paint(Look.STONE), "stone"), Vector3(0.4, 0, 0))
	Look.box(room, Vector3(0.7, tall - 2.7, GAP), Vector3(x, 2.7 + (tall - 2.7) / 2.0, 0), Look.built(Look.paint(BRICK.darkened(0.1)), "blocks"))


## Wall bars: the ladders every old gym has along one side.
static func _bars(room: Node3D, x: float) -> void:
	var wood := Look.surface(Look.paint(BOARD.lightened(0.08)), "timber")
	for side in [-0.75, 0.0, 0.75]:
		Look.box(room, Vector3(0.09, 3.2, 0.12), Vector3(x + side, 1.65, 5.9), wood, Vector3(0, 0, 0.5 * side))
	for i in 11:
		Look.drum(room, 0.022, 0.022, 1.5, Vector3(x, 0.3 + i * 0.28, 5.84), wood, Vector3(0, 0, 90))


## A bench with a slat missing.
static func _bench(room: Node3D, at: Vector3, turn: float) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	room.add_child(holder)
	var wood := Look.surface(Look.paint(BOARD.darkened(0.1)), "timber")
	for i in 3:
		if i != 1 or at.x > 0.0:
			Look.box(holder, Vector3(2.4, 0.05, 0.11), Vector3(0, 0.42, (i - 1) * 0.13), wood, Vector3(0, 0.6 * (i - 1), 0))
	for side in [-1.0, 1.0]:
		Look.box(holder, Vector3(0.07, 0.4, 0.38), Vector3(side * 1.0, 0.2, 0), Look.surface(Look.paint(Color("3f3d49")), "iron"), Vector3(0, 0, 1.5 * side))
	Look.solid(holder, Vector3(2.4, 0.44, 0.4), Vector3(0, 0.22, 0))


## A roof truss across the hall, and a lamp hanging from it.
static func _truss(room: Node3D, x: float, lit: Color) -> void:
	var wood := Look.surface(Look.paint(Color("3b2c22")), "timber")
	Look.box(room, Vector3(0.3, 0.36, 12.0), Vector3(x, 7.1, 0), wood, Vector3(0.3, 0, 0))
	for side in [-1.0, 1.0]:
		Look.box(room, Vector3(0.24, 0.26, 6.3), Vector3(x, 7.75, side * 3.0), wood, Vector3(side * 12.0, 0, 0))
		Look.box(room, Vector3(0.2, 0.22, 2.6), Vector3(x, 7.55, side * 2.4), wood, Vector3(side * -42.0, 0, 0))
	Look.box(room, Vector3(0.22, 1.2, 0.22), Vector3(x, 7.8, 0), wood)
	Look.drum(room, 0.012, 0.012, 1.5, Vector3(x + 0.02, 6.2, 0.0), Look.paint(Look.INK, false, 0.0))
	Look.drum(room, 0.06, 0.34, 0.26, Vector3(x + 0.02, 5.38, 0.0), Look.surface(Look.paint(Color("2e4a44")), "iron"))
	Look.ball(room, Vector3.ONE * 0.11, Vector3(x + 0.02, 5.26, 0.0), Look.glow(lit))
	Build.lamp(room, Vector3(x, 4.9, 0.0), lit, 1.7, 11.0)


## Everything in the hall that is not part of a bay's puzzle.
static func _dress(room: Node3D) -> void:
	# Boards over the flags, and the lines of three different games.
	Look.box(room, Vector3(44, 0.03, 12), Vector3(0, 0.0, 0), Look.built(Look.paint(BOARD, false, 0.5), "planks"))
	var paint_a := Look.paint(Color("b8b2a4"), false, 0.0)
	var paint_b := Look.paint(Jewel.RUBY.darkened(0.35), false, 0.0)
	for z in [-4.6, 4.6]:
		Look.box(room, Vector3(43.0, 0.004, 0.07), Vector3(0, 0.018, z), paint_a, Vector3(0, 0.15, 0))
	for x in [-17.0, -7.0, 5.0, 17.0]:
		Look.ring(room, 1.8, 0.035, Vector3(x, 0.018, 0.2), paint_b).scale = Vector3(1.0, 0.1, 1.0)
	# High windows down the north side, and wall bars down the south.
	for i in 8:
		var x := -19.0 + i * 5.4
		Build.window(room, Vector3(x, 5.6, -5.98), Vector2(2.2, 3.2), i % 2 == 0)
		Look.box(room, Vector3(0.7, 8.4, 0.5), Vector3(x + 2.7, 4.2, -5.8), Look.built(Look.paint(BRICK.darkened(0.12)), "blocks"))
	for x in [-18.5, -15.5, -8.5, -5.5, 2.5, 8.5, 15.5, 18.5]:
		_bars(room, x)
	var lamps := [Look.LAMP, Color("d9c9a8"), Look.LAMP, Color("c9d2e0"), Look.LAMP]
	for i in 5:
		_truss(room, -18.0 + i * 9.0, lamps[i])
	# Climbing ropes, tied off, and one that has come loose.
	var rope := Look.surface(Look.paint(Color("a8946a")), "cloth")
	for at in [Vector3(-16.4, 0, -4.8), Vector3(-15.6, 0, -4.9), Vector3(6.0, 0, -5.1), Vector3(15.0, 0, -5.0)]:
		var loose: bool = at.x > 5.0 and at.x < 7.0
		Look.drum(room, 0.03, 0.03, 6.4 if not loose else 5.2, Vector3(at.x, 7.0 - (3.2 if not loose else 2.6), at.z), rope, Vector3(1.5 if not loose else 5.0, 0, 0.8))
		Look.ball(room, Vector3(0.06, 0.09, 0.06), Vector3(at.x, 0.62 if not loose else 1.8, at.z + (0.08 if not loose else 0.22)), rope)
	_bench(room, Vector3(-19.0, 0, -5.2), 0.02)
	_bench(room, Vector3(-9.0, 0, 5.1), -0.03)
	_bench(room, Vector3(16.5, 0, -5.2), 0.04)
	# Mats, a vaulting horse nobody has moved in years, and a scoreboard.
	var mat := Look.surface(Look.paint(Color("2b4a66")), "cloth")
	Look.box(room, Vector3(2.0, 0.09, 1.2), Vector3(-19.6, 0.06, 4.6), mat, Vector3(0, 4, 0))
	Look.box(room, Vector3(2.0, 0.09, 1.2), Vector3(-19.5, 0.15, 4.65), Look.surface(Look.paint(Color("6b2a3a")), "cloth"), Vector3(0, -3, 0.6))
	var horse := Look.solid(room, Vector3(1.6, 1.1, 0.5), Vector3(-3.6, 0.55, 4.7))
	Look.box(horse, Vector3(1.6, 0.34, 0.46), Vector3(0, 0.38, 0), Look.surface(Look.paint(Color("5a3a26")), "cloth"), Vector3(0, 0, 1.0))
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		Look.box(horse, Vector3(0.07, 0.82, 0.07), Vector3(corner.x * 0.62, -0.14, corner.y * 0.18), Look.surface(Look.paint(BOARD.darkened(0.2)), "timber"), Vector3(corner.y * 5.0, 0, corner.x * -7.0))
	Look.box(room, Vector3(2.4, 1.1, 0.08), Vector3(5.0, 5.4, 5.92), Look.paint(Color("1c1a22")), Vector3(0, 0, -0.8))
	for i in 2:
		Look.box(room, Vector3(0.7, 0.7, 0.03), Vector3(4.3 + i * 1.4, 5.4, 5.87), Look.paint(Color("d8d2c0"), false, 0.2), Vector3(0, 0, 2.0 - 4.0 * i))


static func drillhall() -> Node3D:
	var room := Room.new()
	room.id = "drillhall"
	Build.shell(room, Vector3(-22, 0, -6), Vector3(22, 8.4, 6), Color("4a4038"), BRICK)
	room.entrance = Vector3(-20.0, 0, 0)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("1a1820"), Color("7a7488"), 2.1, 0.006)
	Build.sun(room, Vector3(-50, 168, 0), Look.DAYLIGHT, 1.5)
	if Look.story():
		Art.light(room, WALLS)
		Art.dress(room, WALLS, GAP)
	else:
		_dress(room)

	for i in WALLS.size():
		_wall(room, WALLS[i], i == 1)
	var cells := [AABB(Vector3(-21.6, -1, -5.7), Vector3(9.2, 8, 11.4)), AABB(Vector3(-11.4, -1, -5.7), Vector3(9.0, 8, 11.4)),
		AABB(Vector3(-1.4, -1, -5.7), Vector3(13.0, 8, 11.4)), AABB(Vector3(12.6, -1, -5.7), Vector3(9.0, 8, 11.4))]

	# Where a crate may never stand: every gap in the cross walls.
	var gateways := [AABB(Vector3(WALLS[1] - 0.3, -1, -4.4), Vector3(0.6, 8, 1.6))]
	for x in WALLS:
		gateways.append(AABB(Vector3(x - 0.3, -1, -GAP / 2.0), Vector3(0.6, 8, GAP)))

	# Bay 1: the plate, the crate and the gate.
	var gate_1 := Things.Gate.new()
	gate_1.position = Vector3(WALLS[0], 0, 0)
	room.add_child(gate_1)
	var plate := Things.Plate.new()
	plate.position = Vector3(-15.0, 0, 3.4)
	room.add_child(plate)
	var crate := Things.Block.new()
	crate.position = Vector3(-16.5, 0, 3.4)
	crate.fences = gateways
	room.add_child(crate)

	# Bay 2: the pane, the side gate with its panel, and a sweeper.
	var pane := Things.Brittle.new()
	pane.position = Vector3(WALLS[1], 0, 0)
	room.add_child(pane)
	var gate_2 := Things.Gate.new()
	gate_2.size = Vector3(0.16, 2.5, 1.6)
	gate_2.position = Vector3(WALLS[1], 0, -3.6)
	room.add_child(gate_2)
	var plate_2 := Things.Plate.new()
	plate_2.position = Vector3(-5.0, 0, -3.6)
	room.add_child(plate_2)
	var crate_2 := Things.Block.new()
	crate_2.position = Vector3(-8.0, 0, -3.6)
	crate_2.colour = Color("3a4a5a")
	crate_2.fences = gateways
	room.add_child(crate_2)
	var sweeper := Foes.Droid.new()
	sweeper.size = "small"
	sweeper.temper = "patrol"
	sweeper.title = "sweeper"
	sweeper.position = Vector3(-6.0, 0, 4.0)
	sweeper.from = Vector3(-6.0, 0, 4.0)
	sweeper.to = Vector3(-6.0, 0, -1.4)
	sweeper.sight = 5.0
	sweeper.yard = cells[1]
	room.add_child(sweeper)
	Look.crate(room, Vector3(1.1, 0.9, 1.1), Vector3(-10.4, 0.45, 2.2), Color("3a4a5a"))

	# Bay 3: the floor. A puddle under a dripping joint, cover, and three
	# droids of three sizes, only two of which mean anything by it.
	Look.drum(room, 0.09, 0.09, 13.0, Vector3(5.0, 4.6, 5.5), Look.surface(Look.paint(Color("5b4a3a")), "iron"), Vector3(0, 0, 90))
	var leak := Things.Leak.new()
	leak.position = Vector3(3.2, 4.6, 5.5)
	leak.drop = 4.3
	room.add_child(leak)
	for spot in [[Vector3(3.2, 0, 4.4), leak], [Vector3(5.6, 0, -1.2), null]]:
		var puddle := Things.Puddle.new()
		puddle.position = spot[0]
		puddle.source = spot[1]
		room.add_child(puddle)
	Look.block(room, Vector3(0.5, 1.3, 2.2), Vector3(2.4, 0.65, -3.2), BRICK.lightened(0.06), 1, "blocks")
	Look.block(room, Vector3(2.2, 1.3, 0.5), Vector3(7.6, 0.65, 3.4), BRICK.lightened(0.06), 1, "blocks")
	var spare := Things.Block.new()
	spare.position = Vector3(1.6, 0, 1.6)
	spare.colour = Color("3a4a5a")
	spare.fences = gateways
	room.add_child(spare)
	var warden := Foes.Droid.new()
	warden.size = "medium"
	warden.temper = "guard"
	warden.title = "warden"
	warden.position = Vector3(10.2, 0, 0)
	warden.rotation.y = PI / 2.0
	warden.leash = 9.5
	warden.yard = cells[2]
	room.add_child(warden)
	var hunter := Foes.Droid.new()
	hunter.size = "small"
	hunter.temper = "hunter"
	hunter.title = "chaser"
	hunter.position = Vector3(8.0, 0, -4.4)
	hunter.yard = cells[2]
	room.add_child(hunter)
	var hauler := Foes.Droid.new()
	hauler.size = "large"
	hauler.temper = "calm"
	hauler.title = "hauler"
	hauler.colour = Color("6a6252")
	hauler.position = Vector3(4.4, 0, -4.4)
	hauler.from = Vector3(0.6, 0, -4.4)
	hauler.to = Vector3(10.4, 0, -4.4)
	hauler.yard = cells[2]
	room.add_child(hauler)
	var gate_3 := Things.Gate.new()
	gate_3.position = Vector3(WALLS[2], 0, 0)
	# A lamp for the warden and one for the chaser.
	gate_3.seals = 2
	gate_3.left = 2
	room.add_child(gate_3)

	# Bay 4: the ring, someone waiting in it, and the way out.
	var ropes := Look.surface(Look.paint(Color("8c2448")), "cloth")
	for side in [-1.0, 1.0]:
		for height in [0.5, 0.95]:
			Look.drum(room, 0.025, 0.025, 7.0, Vector3(17.0, height, side * 4.3), ropes, Vector3(0, 0, 90))
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		Look.box(room, Vector3(0.14, 1.15, 0.14), Vector3(17.0 + corner.x * 3.5, 0.57, corner.y * 4.3), Look.surface(Look.paint(Color("2b2a34")), "iron"), Vector3(corner.y * 1.5, 0, corner.x * -2.0))
	if not Look.story():
		Look.box(room, Vector3(7.0, 0.05, 8.6), Vector3(17.0, 0.03, 0), Look.surface(Look.paint(Color("3a4658")), "cloth"))
	var rival := Foes.Rival.new()
	rival.title = "sparring partner"
	rival.colours = {"skin": "c8a07a", "hair": "3a2a20", "coat": "2d5a3a", "trim": "d8d2e6", "legs": "22212b",
		"tall": 1.78, "cut": "fringe", "wear": "varsity", "manner": "swagger",
		"scores": {"focus": 12, "output": 14, "stamina": 13, "mass": 13, "read": 10, "rapport": 10}}
	# Two crash mats stood on end: a shove doesn't come through one.
	for pad in [Vector3(15.9, 0, -2.1), Vector3(17.3, 0, 2.2)]:
		Look.block(room, Vector3(0.45, 1.5, 1.5), pad + Vector3(0, 0.78, 0), Color("7a5a2e"))
		for strap in [0.4, 1.15]:
			Look.box(room, Vector3(0.49, 0.07, 1.54), pad + Vector3(0, strap, 0), Look.surface(Look.paint(Color("2b2a34")), "cloth"))
	rival.position = Vector3(19.0, 0, 0.6)
	rival.rotation.y = PI / 2.0
	rival.yard = AABB(Vector3(13.6, -1, -4.0), Vector3(6.8, 8, 8.0))
	room.add_child(rival)
	var out := Build.door(room, Vector3(21.9, 0, 0), -1.0, false)

	var seen := {"cleared": false, "bout": false, "done": false, "gate_1": false, "gate_2": false,
		"bay_3": false, "bay_4": false, "at_3": false, "at_out": false, "bay": 1, "side": false}
	room.tick = func(_delta: float) -> void:
		var you: Node3D = room.get_tree().get_first_node_in_group("student") if room.is_inside_tree() else null
		if you != null:
			var at := room.to_local(you.global_position)
			# A bay someone has got through stays got through: its way on is
			# left open behind them, and the game saves there.
			for bay in [2, 3, 4]:
				if seen.bay < bay and at.x > WALLS[bay - 2] + 1.0:
					seen.bay = bay
					if bay == 3:
						seen.side = seen.side or gate_2.open
					Variations.emit_event("checkpoint", {})
			for bay in [3, 4]:
				var key := "bay_%d" % bay
				if not seen[key] and at.x > WALLS[bay - 2] + 0.6 and absf(at.z) < 5.5:
					seen[key] = true
					Variations.emit_event("drillhall.bay", {"bay": bay})
			# Walking up to a way on that is still shut says what it waits for.
			var near_3: bool = not seen.cleared and at.x > WALLS[2] - 2.2 and at.x < WALLS[2] and absf(at.z) < GAP / 2.0 + 0.6
			if near_3 and not seen.at_3:
				var waiting := []
				if not warden.down:
					waiting.append("warden")
				if not hunter.down:
					waiting.append("chaser")
				Variations.emit_event("drillhall.locked", {"bay": 3, "waiting": waiting})
			seen.at_3 = near_3
			var near_out: bool = not seen.done and at.x > 20.2 and absf(at.z) < 1.6
			if near_out and not seen.at_out:
				Variations.emit_event("drillhall.locked", {"bay": 4, "waiting": ["bout"]})
			seen.at_out = near_out
		gate_3.left = int(not warden.down) + int(not hunter.down)
		if plate.down != seen.gate_1:
			seen.gate_1 = plate.down
			gate_1.open = plate.down or seen.bay >= 2
			Variations.emit_event("drillhall.gate", {"bay": 1, "open": plate.down})
		if plate_2.down != seen.gate_2:
			seen.gate_2 = plate_2.down
			gate_2.open = plate_2.down or seen.side
			Variations.emit_event("drillhall.gate", {"bay": 2, "open": plate_2.down})
		if not seen.cleared and warden.down and hunter.down:
			seen.cleared = true
			gate_3.open = true
			Variations.emit_event("drillhall.cleared", {})
		if not seen.done and rival.down:
			seen.done = true
			Build.open_door(out)
			Variations.emit_event("drillhall.done", {})
	room.keep = func() -> Dictionary:
		return {"bay": seen.bay, "side": seen.side, "pane": pane.broken, "sweeper": sweeper.down, "warden": warden.down,
			"chaser": hunter.down, "cleared": seen.cleared, "done": seen.done, "bay_3": seen.bay_3, "bay_4": seen.bay_4}
	room.restore = func(was: Dictionary) -> void:
		for key in ["side", "cleared", "done", "bay_3", "bay_4"]:
			seen[key] = bool(was.get(key, false))
		seen.bay = clampi(int(was.get("bay", 1)), 1, 4)
		if seen.done:
			seen.cleared = true
			seen.bout = true
		if seen.cleared:
			seen.bay = maxi(seen.bay, 3)
		if seen.bay >= 2:
			gate_1.put_open()
		if bool(was.get("pane", false)) or (seen.bay >= 3 and not seen.side):
			pane.put_broken()
		if seen.side:
			gate_2.put_open()
		for foe in [[sweeper, "sweeper"], [warden, "warden"], [hunter, "chaser"]]:
			if bool(was.get(foe[1], false)) or (seen.cleared and foe[1] != "sweeper"):
				foe[0].put_down()
		if seen.cleared:
			gate_3.put_open()
		if seen.done:
			rival.put_down()
			Build.open_door(out, true)
		if seen.bay >= 2:
			room.entrance = Vector3(WALLS[seen.bay - 2] + 1.4, 0, 0)
			room.moved_in = true
	room.status = func() -> Dictionary:
		if seen.done:
			return {}
		var says := "Bay %d of 4." % seen.bay
		if seen.bay == 3 and not seen.cleared:
			says += " Still up: %s." % ("the warden and the chaser" if not warden.down and not hunter.down else ("the warden" if not warden.down else "the chaser"))
		elif seen.bay == 4:
			says += " Win the bout." if seen.bout else " Step into the ring."
		return {"detail": says}
	room.set_meta("open", func() -> bool: return seen.done)
	room.set_meta("rival", rival)
	room.set_meta("bout", func() -> bool:
		if seen.bout:
			return false
		seen.bout = true
		return true)
	room.spots = [
		{"id": "ring", "at": Vector3(14.6, 0, 0), "radius": 1.6, "prompt": "Step into the ring",
			"when": func() -> bool: return not seen.bout},
		{"id": "out", "at": Vector3(20.9, 0, 0), "radius": 1.5, "prompt": "Go on",
			"when": func() -> bool: return seen.done},
	]
	return room
