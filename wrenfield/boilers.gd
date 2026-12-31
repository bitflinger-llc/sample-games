extends RefCounted
## The boiler house, where first years do evening duty. Three bays in a
## row. Steam from the boiler can go three ways: out of two bypass vents,
## which blow across the doorways between the bays, or down the feed to
## the number two pump. Each way has a valve: hot opens it, frozen shuts
## it. The job is steam to the pump and nowhere else, and then to get the
## pump going, with a Spark or by warming it through.
##
## The boiler has to breathe somewhere. Shut all three valves and the
## pressure climbs until the relief valve lifts, which puts every valve
## back where it started.
##
## Sent: boiler.valve {way, open}, boiler.routed, boiler.blew, boiler.dry,
## boiler.pumping.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Thermal := preload("res://layers/kinesis-kit/thermal.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")

const BRICK := Color("54433f")
const IRON := Color("3f3d49")
const COPPER := Color("9a5a3a")
## Where the two cross walls stand, and how wide their doorways are.
const WALLS := [-5.0, 6.0]
const GAP := 2.6
## Seconds the boiler will put up with every valve shut.
const BREATH := 8.0


## The number two feed pump. It only runs while it is `fed`. A Spark on
## its starter gets it going, and so does warming it right through.
class Pump extends Thermal:
	var fed := false
	## True once someone has tried to start it some other way than a Spark.
	var tried := false
	var running := false
	var _skeleton: Skeleton3D
	var _spin := 0.0
	var _bulb: StandardMaterial3D

	func _ready() -> void:
		title = "number two pump"
		mass = 2.2
		drift = 0.1
		anchor = Vector3(0, 1.0, 0)
		var iron := Look.surface(Look.paint(Color("3d5a52")), "iron")
		var body := Look.solid(self, Vector3(1.6, 1.3, 1.1), Vector3(0, 0.65, 0))
		Look.box(body, Vector3(1.8, 0.18, 1.3), Vector3(0, -0.56, 0), Look.surface(Look.paint(IRON), "iron"), Vector3(0, 2, 0))
		Look.hewn(body, [[-0.5, 0.5, 0.42], [0.0, 0.56, 0.46], [0.45, 0.46, 0.4], [0.62, 0.2, 0.2]], Vector3(-0.1, 0, 0), iron, 7, 0.3)
		Look.drum(body, 0.16, 0.16, 0.9, Vector3(0.55, -0.1, 0), Look.surface(Look.paint(COPPER), "iron"), Vector3(0, 0, 90))
		Look.box(body, Vector3(0.3, 0.2, 0.24), Vector3(-0.3, 0.74, 0.1), Look.paint(Look.BRASS, false, 0.3), Vector3(0, 12, 0))
		# The flywheel, on a bone of its own so it can turn.
		_skeleton = Skeleton3D.new()
		_skeleton.position = Vector3(0.1, 0.75, 0.66)
		add_child(_skeleton)
		_skeleton.add_bone("wheel")
		_skeleton.reset_bone_poses()
		var made := Body.new()
		var dark := Look.tone(Color("2b2a34"), true)
		for i in 10:
			var a := TAU * i / 10.0
			var off := Look._chance(i, 3, 8, 1)
			made.box(Vector3(0.3 + 0.02 * off, 0.08, 0.1), Vector3(cos(a) * 0.45, sin(a) * 0.45, 0), dark, {0: 1.0}, Vector3(0, 0, rad_to_deg(a) + 90.0))
		for i in 3:
			made.box(Vector3(0.9, 0.06, 0.05), Vector3.ZERO, dark.lightened(0.1), {0: 1.0}, Vector3(0, 0, 60.0 * i + 7.0))
		made.lump(Vector3(0.1, 0.1, 0.08), Vector3.ZERO, Color("b9832a"), {0: 1.0})
		made.rough(0.005, 23)
		made.skinned(_skeleton, Look.surface(Look.paint(Color.WHITE, true, 0.5, 0.008), "iron"))
		_bulb = Look.glow(Jewel.RUBY)
		Look.ball(self, Vector3.ONE * 0.09, Vector3(-0.3, 1.56, 0.1), _bulb)

	func takes(skill: String) -> bool:
		return skill == "spark" and not running

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if skill != "spark" or running:
			if fed and not running:
				tried = true
				Variations.emit_event("boiler.nospark", {})
			return false
		if fed:
			_start()
		else:
			_spin = 3.0
			Variations.emit_event("boiler.dry", {})
		return true

	func _crossed(now: String) -> void:
		if now == "hot" and not running:
			if fed and bool(Variations.rule("wrenfield.pump_needs_spark", false)):
				_spin = 1.5
				tried = true
				Variations.emit_event("boiler.nospark", {})
			elif fed:
				_start()
			else:
				_spin = 3.0
				Variations.emit_event("boiler.dry", {})

	func _start() -> void:
		running = true
		live = false
		Variations.emit_event("boiler.pumping", {})

	## Running before anyone came in: nothing is sent.
	func put_running() -> void:
		running = true
		live = false

	func _process(delta: float) -> void:
		_spin = 5.0 if running else move_toward(_spin, 0.0, delta * 2.5)
		_skeleton.rotate_z(_spin * delta)
		_bulb.albedo_color = Jewel.EMERALD if running else (Jewel.CITRINE if fed else Jewel.RUBY)


## Live steam blowing down across a doorway. Nobody walks through it, and
## standing close costs Strain.
class Jet extends Node3D:
	var on := true
	var wide := 2.6
	var _collider: CollisionShape3D
	var _steam: CPUParticles3D

	func _ready() -> void:
		var body := Look.solid(self, Vector3(0.9, 3.0, wide), Vector3(0, 1.5, 0))
		_collider = body.get_child(0)
		var iron := Look.surface(Look.paint(IRON), "iron")
		Look.drum(self, 0.1, 0.1, wide + 0.4, Vector3(0, 3.1, 0), Look.surface(Look.paint(COPPER), "iron"), Vector3(90, 0, 0))
		for i in 4:
			Look.drum(self, 0.05, 0.09, 0.16, Vector3(0, 2.98, -wide / 2.0 + 0.4 + i * (wide - 0.8) / 3.0), iron, Vector3(0, 0, 3.0 * (i - 1.5)))
		_steam = CPUParticles3D.new()
		_steam.amount = 70
		_steam.lifetime = 0.7
		_steam.position = Vector3(0, 2.9, 0)
		_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_steam.emission_box_extents = Vector3(0.1, 0.05, wide / 2.0 - 0.2)
		_steam.direction = Vector3.DOWN
		_steam.spread = 10.0
		_steam.gravity = Vector3.ZERO
		_steam.initial_velocity_min = 4.0
		_steam.initial_velocity_max = 5.5
		_steam.scale_amount_min = 0.7
		_steam.scale_amount_max = 1.6
		var puff := QuadMesh.new()
		puff.size = Vector2(0.7, 0.7)
		var mist := Look.glow(Color(0.94, 0.92, 0.98, 0.3))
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
		_steam.mesh = puff
		add_child(_steam)

	func _physics_process(delta: float) -> void:
		_collider.disabled = not on
		_steam.emitting = on
		if not on:
			return
		for node: Node3D in get_tree().get_nodes_in_group("student"):
			var gap := to_local(node.global_position)
			if absf(gap.x) < 1.5 and absf(gap.z) < wide / 2.0 + 0.3 and node.has_method("add_strain"):
				node.add_strain(14.0 * delta)


## A cross wall with a doorway in the middle.
static func _wall(room: Node3D, x: float) -> void:
	var tall := 5.0
	var side := 6.0 - GAP / 2.0
	for sign in [-1.0, 1.0]:
		Look.block(room, Vector3(0.7, tall, side), Vector3(x, tall / 2.0, sign * (GAP / 2.0 + side / 2.0)), BRICK, 1 | 16, "blocks")
	Look.block(room, Vector3(0.7, tall - 3.3, GAP), Vector3(x, 3.3 + (tall - 3.3) / 2.0, 0), BRICK.darkened(0.1), 1 | 16, "blocks")
	Look.box(room, Vector3(0.8, 0.2, GAP + 0.5), Vector3(x, 3.3, 0), Look.surface(Look.paint(IRON), "iron"), Vector3(0.5, 0, 0))


## A boiler: a riveted drum on brick, a fire door, and a stack to the roof.
static func _boiler(room: Node3D, at: Vector3, lit: bool) -> void:
	var holder := Node3D.new()
	holder.position = at
	room.add_child(holder)
	Look.block(holder, Vector3(3.4, 0.9, 2.4), Vector3(0, 0.45, 0), BRICK.darkened(0.15), 1, "blocks")
	var drum := Look.solid(holder, Vector3(3.2, 2.2, 2.2), Vector3(0, 2.0, 0))
	Look.hewn(drum, [[-1.6, 1.0, 1.0], [-1.45, 1.1, 1.1], [1.45, 1.1, 1.08], [1.6, 1.0, 1.0]], Vector3.ZERO, Look.surface(Look.paint(Color("4a4a56")), "iron"), 9, 0.2, Vector3(0, 0, 90))
	for band in [-1.0, 0.0, 1.0]:
		Look.ring(drum, 1.12, 0.035, Vector3(band, 0, 0), Look.surface(Look.paint(IRON.darkened(0.2)), "iron"), Vector3(0, 0, 90 + 2.0 * band))
	Look.box(holder, Vector3(0.9, 0.7, 0.12), Vector3(-0.4, 0.5, 1.22), Look.surface(Look.paint(IRON.darkened(0.3)), "iron"), Vector3(0, 0, 1.5))
	if lit:
		Look.quad(holder, Vector2(0.6, 0.12), Vector3(-0.4, 0.42, 1.29), Look.glow(Color("e8742a")))
		Build.lamp(room, at + Vector3(-0.4, 0.5, 2.0), Color("e8742a"), 1.4, 5.0)
	Look.drum(holder, 0.32, 0.36, 3.6, Vector3(0.9, 4.9, -0.3), Look.surface(Look.paint(IRON), "iron"), Vector3(0, 0, 1.2))


## A pressure dial with a needle on a bone. Returns a Callable that takes
## 0 to 1 and swings the needle.
static func _dial(room: Node3D, at: Vector3, turn: float) -> Callable:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	room.add_child(holder)
	Look.drum(holder, 0.42, 0.42, 0.1, Vector3.ZERO, Look.surface(Look.paint(Look.BRASS, false, 0.3), "iron"), Vector3(90, 0, 0))
	Look.drum(holder, 0.37, 0.37, 0.02, Vector3(0, 0, 0.06), Look.paint(Color("d8d2c0"), false, 0.2), Vector3(90, 0, 0))
	Look.box(holder, Vector3(0.16, 0.05, 0.01), Vector3(0.24, 0.2, 0.075), Look.paint(Jewel.RUBY, false, 0.0), Vector3(0, 0, 40))
	var skeleton := Skeleton3D.new()
	skeleton.position = Vector3(0, 0, 0.085)
	holder.add_child(skeleton)
	skeleton.add_bone("needle")
	skeleton.reset_bone_poses()
	var made := Body.new()
	made.box(Vector3(0.03, 0.34, 0.012), Vector3(0, 0.13, 0), Color("17141f"), {0: 1.0}, Vector3(0, 0, 0.6))
	made.lump(Vector3(0.035, 0.035, 0.02), Vector3.ZERO, Color("17141f"), {0: 1.0})
	made.skinned(skeleton, Look.paint(Color.WHITE, false, 0.0))
	return func(level: float) -> void:
		skeleton.set_bone_pose_rotation(0, Quaternion(Vector3(0, 0, 1), lerpf(1.9, -1.9, clampf(level, 0.0, 1.0))))


static func boilerhouse() -> Node3D:
	var room := Room.new()
	room.id = "boilerhouse"
	Build.shell(room, Vector3(-16, 0, -6), Vector3(16, 7, 6), Color("3f3a3a"), BRICK)
	room.entrance = Vector3(-14.4, 0, 0)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("1a1516"), Color("8a7a74"), 2.0, 0.012)
	for x in [-11.0, 0.5, 11.0]:
		Build.lamp(room, Vector3(x, 5.2, 1.0), Color("e0b070"), 1.7, 12.0)
		Look.drum(room, 0.3, 0.06, 0.2, Vector3(x, 5.6, 1.0), Look.surface(Look.paint(IRON), "iron"))
		Look.ball(room, Vector3.ONE * 0.1, Vector3(x, 5.46, 1.0), Look.glow(Color("e0b070")))
	for wall in WALLS:
		_wall(room, wall)
	_boiler(room, Vector3(-11.5, 0, -4.2), true)
	_boiler(room, Vector3(-11.5, 0, 4.4), false)
	# The steam main: along the north wall at head height, through both
	# cross walls, with a drop to each valve. None of it is level.
	var copper := Look.surface(Look.paint(COPPER), "iron")
	Look.drum(room, 0.14, 0.14, 24.0, Vector3(1.5, 3.6, -5.5), copper, Vector3(0, 0, 90.4))
	Look.drum(room, 0.1, 0.1, 9.0, Vector3(4.5, 3.9, 5.5), copper, Vector3(0, 0, 89.5))
	Look.drum(room, 0.1, 0.1, 11.0, Vector3(4.6, 3.75, 0.0), copper, Vector3(90.6, 0, 0))
	# Coal, a barrow with a flat tyre, and shovels.
	for i in 9:
		var off := Look._chance(i, 2, 9, 5)
		Look.chunk(room, Vector3(0.3 + 0.1 * off, 0.22, 0.28), Vector3(-15.0 + 0.5 * absf(off), 0.15, 2.2 + i * 0.3), Look.paint(Color("1c1a1f")), 5, Vector3(20.0 * off, 40.0 * i, 0))
	var barrow := Look.solid(room, Vector3(1.2, 0.7, 0.7), Vector3(-8.2, 0.35, 3.6))
	Look.box(barrow, Vector3(1.1, 0.4, 0.66), Vector3(0, 0.12, 0), Look.surface(Look.paint(Color("55604a")), "iron"), Vector3(0, 0, -6))
	Look.drum(barrow, 0.2, 0.2, 0.09, Vector3(0.6, -0.17, 0), Look.paint(Color("1c1a1f")), Vector3(90, 0, 0))

	# The three ways steam can go.
	var ways := [
		{"title": "west bypass valve", "at": Vector3(-8.2, 1.5, -5.3), "open": true},
		{"title": "feed valve", "at": Vector3(-1.5, 1.5, -5.3), "open": false},
		{"title": "east bypass valve", "at": Vector3(3.4, 1.5, 5.3), "open": true, "turn": PI},
	]
	var valves: Array = []
	for way in ways:
		var valve := Things.Valve.new()
		valve.title = way.title
		valve.open = way.open
		valve.position = way.at
		valve.rotation.y = float(way.get("turn", 0.0))
		room.add_child(valve)
		valves.append(valve)
		Look.drum(room, 0.09, 0.09, 2.3, Vector3(way.at.x, 2.6, way.at.z - 0.02), copper, Vector3(0, 0, 1.0))
	var jets: Array = []
	for wall in WALLS:
		var jet := Jet.new()
		jet.wide = GAP
		jet.position = Vector3(wall, 0, 0)
		room.add_child(jet)
		jets.append(jet)
	var dials := [_dial(room, Vector3(-9.6, 2.3, -3.0), 0.0), _dial(room, Vector3(5.6, 2.2, -3.0), -PI / 2.0)]

	# Middle bay: a sweeper on its beat along the south side, under the
	# east bypass valve, and the north side to stand in out of its way.
	var sweeper := Foes.Droid.new()
	sweeper.size = "small"
	sweeper.temper = "patrol"
	sweeper.title = "sweeper"
	sweeper.position = Vector3(-3.0, 0, 3.6)
	sweeper.from = Vector3(-3.0, 0, 3.6)
	sweeper.to = Vector3(4.4, 0, 3.6)
	sweeper.sight = 3.0
	sweeper.yard = AABB(Vector3(-4.4, -1, -5.6), Vector3(9.8, 8, 11.2))
	room.add_child(sweeper)
	Look.crate(room, Vector3(1.2, 1.0, 1.2), Vector3(-3.2, 0.5, -2.6), Color("6b4a2c"))
	Look.crate(room, Vector3(1.0, 0.7, 1.4), Vector3(1.2, 0.35, 4.6), Color("3a4a5a"))

	# East bay: the pump, the pipe that feeds it, and the way out.
	var pump := Pump.new()
	pump.position = Vector3(11.0, 0, -2.6)
	room.add_child(pump)
	Look.drum(room, 0.12, 0.12, 2.8, Vector3(11.5, 2.2, -4.2), copper, Vector3(40, 0, 0))
	Look.box(room, Vector3(0.5, 0.7, 0.04), Vector3(9.4, 1.7, -5.92), Look.paint(Color("d8d2c0"), false, 0.3), Vector3(0, 0, -1.5))
	var out := Build.door(room, Vector3(15.9, 0, 0), -1.0, false)

	var start := [true, false, true]
	var seen := {"open": start.duplicate(), "routed": false, "held": 0.0, "done": false}
	room.tick = func(delta: float) -> void:
		for i in valves.size():
			if valves[i].open != seen.open[i]:
				seen.open[i] = valves[i].open
				Variations.emit_event("boiler.valve", {"way": i + 1, "open": valves[i].open})
		jets[0].on = valves[0].open
		jets[1].on = valves[2].open
		var routed: bool = valves[1].open and not valves[0].open and not valves[2].open
		pump.fed = routed
		if routed and not seen.routed:
			seen.routed = true
			Variations.emit_event("boiler.routed", {})
		# Every valve shut: the pressure has nowhere to go.
		var shut: bool = not valves[0].open and not valves[1].open and not valves[2].open
		seen.held = seen.held + delta if shut else maxf(0.0, seen.held - delta * 3.0)
		var level: float = 0.35 + 0.65 * float(seen.held) / BREATH
		for dial in dials:
			dial.call(level + 0.02 * sin(Time.get_ticks_msec() / 90.0))
		if seen.held >= BREATH:
			seen.held = 0.0
			for i in valves.size():
				valves[i].put(start[i])
			for node: Node3D in room.get_tree().get_nodes_in_group("student"):
				if node.has_method("add_strain"):
					node.add_strain(18.0)
			Variations.emit_event("boiler.blew", {})
		if pump.running and not seen.done:
			seen.done = true
			Build.open_door(out)
	# Valves stay as they were left, unless all three were shut: the relief
	# valve would have put those back.
	room.keep = func() -> Dictionary:
		var ways_open := []
		for valve in valves:
			ways_open.append(valve.open)
		return {"done": seen.done, "routed": seen.routed, "open": ways_open if ways_open.has(true) else start.duplicate()}
	room.restore = func(was: Dictionary) -> void:
		var ways_open: Variant = was.get("open", start)
		if ways_open is Array and ways_open.size() == valves.size() and ways_open.has(true):
			for i in valves.size():
				valves[i].put(bool(ways_open[i]))
				seen.open[i] = valves[i].open
		seen.routed = bool(was.get("routed", false))
		seen.done = bool(was.get("done", false))
		if seen.done:
			pump.fed = true
			pump.put_running()
			Build.open_door(out, true)
	room.status = func() -> Dictionary:
		if seen.done:
			return {}
		if not pump.fed:
			return {"detail": "Steam to the pump: no."}
		return {"detail": "Steam to the pump: yes. " + ("Pump needs a spark." if pump.tried else "The pump isn't turning yet.")}
	room.set_meta("open", func() -> bool: return seen.done)
	room.spots = [
		{"id": "card", "at": Vector3(9.4, 0, -4.9), "radius": 1.6, "prompt": "Read the duty card"},
		{"id": "out", "at": Vector3(15.0, 0, 0), "radius": 1.5, "prompt": "Go on",
			"when": func() -> bool: return seen.done},
	]
	return room
