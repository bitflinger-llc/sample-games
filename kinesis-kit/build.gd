extends RefCounted
## Building blocks for rooms: a shell to stand in, air and light, windows,
## doors and people. Sizes are metres. Any layer on the kit may use these.

const Look := preload("res://layers/kinesis-kit/look.gd")
const Figure := preload("res://layers/kinesis-kit/figure.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")


## Floor, four walls and a ceiling, each a metre thick: far more than
## anything can travel in one physics step.
static func shell(room: Node3D, low: Vector3, high: Vector3, floor_colour: Color, wall_colour: Color, roof := true) -> void:
	var size := high - low
	var mid := (low + high) / 2.0
	room.bounds = AABB(low - Vector3(0.5, 3.0, 0.5), size + Vector3(1.0, 6.0, 1.0))
	if Look.story():
		# The same six boxes to be stopped by. What is seen is drawn once the
		# room is whole, so its windows and doors can be left open.
		Look.Story.Lay.room = {"low": low, "high": high, "floor": floor_colour, "wall": wall_colour, "roof": roof}
		Look.Story.Lay.bounds = AABB(low, size)
		Look.solid(room, Vector3(size.x + 2, 1, size.z + 2), Vector3(mid.x, low.y - 0.5, mid.z))
		Look.solid(room, Vector3(1, size.y, size.z + 2), Vector3(low.x - 0.5, mid.y, mid.z))
		Look.solid(room, Vector3(1, size.y, size.z + 2), Vector3(high.x + 0.5, mid.y, mid.z))
		Look.solid(room, Vector3(size.x + 2, size.y, 1), Vector3(mid.x, mid.y, low.z - 0.5))
		Look.solid(room, Vector3(size.x + 2, size.y, 1), Vector3(mid.x, mid.y, high.z + 0.5))
		Look.solid(room, Vector3(size.x + 2, 1, size.z + 2), Vector3(mid.x, high.y + 0.5, mid.z))
		return
	var ground := Look.solid(room, Vector3(size.x + 2, 1, size.z + 2), Vector3(mid.x, low.y - 0.5, mid.z))
	Look.box(ground, Vector3(size.x + 2, 1, size.z + 2), Vector3.ZERO, Look.built(Look.paint(floor_colour, false, 0.45), "tiles"))
	Look.block(room, Vector3(1, size.y, size.z + 2), Vector3(low.x - 0.5, mid.y, mid.z), wall_colour, 1, "blocks")
	Look.block(room, Vector3(1, size.y, size.z + 2), Vector3(high.x + 0.5, mid.y, mid.z), wall_colour, 1, "blocks")
	Look.block(room, Vector3(size.x + 2, size.y, 1), Vector3(mid.x, mid.y, low.z - 0.5), wall_colour, 1, "blocks")
	Look.block(room, Vector3(size.x + 2, size.y, 1), Vector3(mid.x, mid.y, high.z + 0.5), wall_colour.darkened(0.15), 1, "blocks")
	if roof:
		Look.block(room, Vector3(size.x + 2, 1, size.z + 2), Vector3(mid.x, high.y + 0.5, mid.z), wall_colour.darkened(0.3))
	else:
		Look.solid(room, Vector3(size.x + 2, 1, size.z + 2), Vector3(mid.x, high.y + 0.5, mid.z))


static func air(room: Node3D, sky: Color, ambient: Color, energy: float, fog: float) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var named := Look.look()
	environment.ambient_light_color = Color.WHITE if named == "stark" else (ambient.lerp(Color("fff1e0"), 0.5) if named == "simple" else ambient)
	environment.ambient_light_energy = energy * float(Look.FILL.get(named, 1.0))
	environment.fog_enabled = fog > 0.0
	environment.fog_light_color = sky.lightened(0.08)
	environment.fog_density = fog
	var world := WorldEnvironment.new()
	world.environment = environment
	room.add_child(world)


static func sun(room: Node3D, turn: Vector3, colour: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = turn
	light.light_color = colour
	light.light_energy = energy
	light.shadow_enabled = true
	# Two slices of shadow, not the usual four: every slice draws the room again.
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = 32.0
	if Look.story():
		# Only what moves throws a shadow, and only near by.
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		light.directional_shadow_max_distance = 16.0
		light.shadow_blur = 1.3
		light.shadow_opacity = 0.58
		light.light_color = colour.lerp(Color("f4dcbd"), 0.15)
		light.light_energy = energy * 0.94
	room.add_child(light)


static func lamp(room: Node3D, at: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = colour
	light.light_energy = energy * float(Look.LAMPS.get(Look.look(), 1.0))
	light.omni_range = reach * (1.25 if Look.LAMPS.has(Look.look()) else 1.0)
	if Look.story():
		# Walls and floors have their lamplight already.
		light.light_cull_mask = 2
		if Look.Story.gathering and not Look.Story.Lay.dressed:
			Look.Story.Lay.lights.append([at, colour, energy * 1.2, reach])
	room.add_child(light)
	return light


## A tall window on a wall that faces +Z: glass that glows, glazing bars, a
## sill, and a shaft of daylight leaning into the room.
static func window(room: Node3D, at: Vector3, size: Vector2, shaft := true) -> void:
	if Look.story():
		Look.Story.Lay.openings.append([at, size.x + 0.44, size.y + 0.44])
	# The glass stands proud of the wall, which is never quite flat.
	Look.quad(room, size, at + Vector3(0, 0, 0.06), Look.glow(Color("9db2c4")))
	Look.quad(room, Vector2(size.x, size.y * 0.45), at + Vector3(0, size.y * 0.27, 0.065), Look.glow(Color(0.82, 0.88, 0.93, 0.5)))
	var ink := Look.paint(Look.INK, false, 0.0)
	for bar in [-size.x / 6.0, size.x / 6.0]:
		Look.box(room, Vector3(0.07, size.y, 0.06), at + Vector3(bar, 0, 0.09), ink)
	for bar in [-size.y / 6.0, size.y / 6.0]:
		Look.box(room, Vector3(size.x, 0.07, 0.06), at + Vector3(0, bar, 0.09), ink)
	var stone := Look.paint(Color("5a5563"))
	Look.box(room, Vector3(size.x + 0.5, 0.22, 0.5), at + Vector3(0, -size.y / 2.0 - 0.11, 0.2), stone)
	Look.box(room, Vector3(size.x + 0.5, 0.22, 0.3), at + Vector3(0, size.y / 2.0 + 0.11, 0.1), stone)
	for side in [-1.0, 1.0]:
		Look.box(room, Vector3(0.22, size.y, 0.3), at + Vector3(side * (size.x / 2.0 + 0.11), 0, 0.1), stone)
	if shaft:
		var reach := at.y + size.y / 2.0
		var beam := Look.quad(room, Vector2(size.x, reach * 1.45), Vector3(at.x + 0.6, reach / 2.0, at.z + reach * 0.5), Look.glow(Color(0.73, 0.8, 0.86, 0.055), true), Vector3(-44, 0, -6))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Where the light lands.
		Look.quad(room, Vector2(size.x, size.y * 0.9), Vector3(at.x + 1.2, 0.012, at.z + reach * 0.95), Look.glow(Color(0.73, 0.8, 0.86, 0.11), true), Vector3(-90, 0, 0))


## A door in an end wall, shuttered or open, with a lamp over it that says
## which. The shutter is slats on two bones, so it gathers upward as it
## opens. Returns what `open_door` needs.
static func door(room: Node3D, at: Vector3, facing: float, open: bool) -> Dictionary:
	if Look.story():
		Look.Story.Lay.openings.append([at + Vector3(0, 1.6, 0), 2.5, 3.2])
	var frame := Look.paint(Color("23212b"))
	Look.box(room, Vector3(0.3, 3.0, 2.2), at + Vector3(0, 1.5, 0), Look.paint(Look.INK, false, 0.2))
	Look.box(room, Vector3(0.4, 3.2, 0.25), at + Vector3(0, 1.6, -1.2), frame)
	Look.box(room, Vector3(0.44, 3.24, 0.27), at + Vector3(0, 1.62, 1.21), frame)
	Look.box(room, Vector3(0.42, 0.3, 2.75), at + Vector3(0, 3.2, 0), frame, Vector3(1.2, 0, 0))
	var skeleton := Skeleton3D.new()
	skeleton.position = at + Vector3(facing * 0.2, 0, 0)
	room.add_child(skeleton)
	skeleton.add_bone("top")
	skeleton.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0)))
	skeleton.add_bone("foot")
	skeleton.reset_bone_poses()
	var body := Body.new()
	var key := hash(Vector3i((at * 10.0).round()))
	for i in 10:
		var t := (float(i) + 0.5) / 10.0
		var off := Look._chance(i, key, 1, 0)
		var hung := {0: t, 1: 1.0 - t}
		body.box(Vector3(0.1 + 0.02 * absf(off), 0.285, 2.2 + 0.03 * off), Vector3(0.012 * off, 0.15 + i * 0.3, 0.01 * off), Color("3b3a45").lightened(0.05 * off), hung, Vector3(1.1 * off, 0, 0))
		body.box(Vector3(0.15, 0.045, 2.22), Vector3(0, 0.3 + i * 0.3, 0), Color("55535f"), hung, Vector3(-0.9 * off, 0, 0))
	body.rough(0.006, key)
	body.skinned(skeleton, Look.paint(Color.WHITE, false, 0.5))
	if open:
		skeleton.set_bone_pose_position(1, Vector3(0, 2.75, 0))
	var colour := Jewel.EMERALD if open else Jewel.CITRINE
	var bulb := Look.ball(room, Vector3.ONE * 0.13, at + Vector3(facing * 0.35, 3.65, 0), Look.glow(colour))
	var light := lamp(room, at + Vector3(facing * 0.9, 3.5, 0), colour, 1.6, 5.0)
	return {"shutter": skeleton, "bulb": bulb, "lamp": light}


## `at_once` skips the shutter's rise, for a door that was opened before.
static func open_door(door: Dictionary, at_once := false) -> void:
	var skeleton: Skeleton3D = door.shutter
	if at_once:
		skeleton.set_bone_pose_position(1, Vector3(0, 2.75, 0))
	else:
		skeleton.create_tween().tween_method(func(lift: float) -> void:
			skeleton.set_bone_pose_position(1, Vector3(0, lift, 0)), 0.0, 2.75, 1.4).set_trans(Tween.TRANS_SINE)
	(door.bulb.material_override as StandardMaterial3D).albedo_color = Jewel.EMERALD
	door.lamp.light_color = Jewel.EMERALD


static func person(room: Node3D, at: Vector3, turn: float, tall: float, colours: Dictionary) -> void:
	var figure := Figure.new()
	figure.colours = colours
	if tall > 0.0:
		figure.tall = tall
	figure.position = at
	figure.rotation.y = turn
	room.add_child(figure)
