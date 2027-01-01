extends Node3D
## One climb of Teeter Tor, built from a description in `climbs.gd`. Side on:
## everything lives on one plane, so the climber and every crate, plank, log
## and box move left, right, up and down and turn only about the line of
## sight. The climber is a real rigid body that is only nudged: a push along
## the ground, a hop, and a spring that tries to stand it up.
##
## Parts of a climb, each an Array starting with its kind. x and y are in
## metres; y is where the part's bottom sits.
##   ["ground", x0, x1, top]     rock from far below up to `top`, from x0 to x1
##   ["rock", x, y, w, h]        solid rock, x and y its bottom-left corner
##   ["slope", x0, y0, x1, y1]   a ramp whose top runs from (x0, y0) to (x1, y1)
##   ["ice", x, y, w, h]         the same, but slippery
##   ["crate", x, y]             a crate to shove and climb (1.2 by 0.9)
##   ["heavy", x, y]             a heavy block: weighs three climbers
##   ["box", x, y]               a light box (0.7)
##   ["stack", x, y, cols, rows] light boxes stacked up
##   ["plank", x, y, length, mass]  a loose plank, 2 unless a mass is given
##   ["seesaw", x, y, length, tilt, limit, shift]  a plank that turns
##                               about a pin at x and y, its underside there;
##                               tilt is where it starts and limit how far it
##                               turns, in degrees (25 unless given); shift
##                               moves the plank along from the pin; lips
##                               puts a stop at the ends: true, "left" or
##                               "right"
##   ["log", x, y, r]            a log that rolls
##   ["pendulum", x, y, length, swing, period, phase]  a weight swinging
##                               from (x, y); swing in degrees either way
##   ["lift", x, y, w, rise, period, phase]  a platform that rises and falls
##   ["wind", x, y, w, h, push_x, push_y, on, off]  gusts that push the
##                               climber (and light boxes) while on
##   ["flag", x, y]              a checkpoint flag standing on y
##   ["note", x, text]           words shown once the climber passes x

signal fell(falls: int)
signal flag_reached(index: int)
signal finished
signal said(text: String)
signal bumped(strength: float)

const HERO_HALF := 0.7              # from the climber's middle to its feet
const FLAG_REACH := 1.3
const BALL := 0.55
const SWING_ACROSS := 0.45          # how much of a swing goes across, not through

var climb: Dictionary = {}
var rules: Dictionary = {}
var tint: Dictionary = {}
var hero: RigidBody3D
var camera: Camera3D
var beacon := Vector3.ZERO
var start := Vector3.ZERO
var restart := Vector3.ZERO
var flags: Array = []                # Vector3 where each flag stands
var flag_posts: Array = []           # the banner meshes, coloured when reached
var flag_index := -1                 # the last flag reached
var notes: Array = []                # [x, text, shown]
var winds: Array = []                # {rect, push, on, off, streaks}
var swingers: Array = []             # {body, rope, pivot, length, swing, period, phase}
var lifts: Array = []
var seesaws: Array = []               # {body, limit}                # {body, from, rise, period, phase}
var loose: Array = []                # every moving body: {body, home, section, kind}
var saved: Dictionary = {}           # body -> Transform3D at the last flag
var lowest := 0.0
var way := 0.0                       # -1 left .. 1 right, from the keys or thumbs
var time := 0.0                      # the world's own clock, for gusts and swings
var falls := 0
var done := false
var grounded := false
var on_ice := false
var air_time := 0.0
var _hop_asked := 0.0
var _hop_wait := 0.0
var _last_speed := Vector3.ZERO


func setup(the_climb: Dictionary, the_rules: Dictionary, the_tint: Dictionary) -> void:
	climb = the_climb
	rules = the_rules
	tint = the_tint


func rule(key: String, fallback: Variant) -> Variant:
	return rules.get(key, fallback)


func _ready() -> void:
	process_physics_priority = -1
	_build()


# --- Building ----------------------------------------------------------------

func _material(colour: Color, glow := 0.0, rough := 0.85) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = rough
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _look(parent: Node3D, mesh: Mesh, colour: Color, glow := 0.0) -> MeshInstance3D:
	mesh.surface_set_material(0, _material(colour, glow))
	var look := MeshInstance3D.new()
	look.mesh = mesh
	parent.add_child(look)
	return look


func _collide(body: CollisionObject3D, shape: Shape3D) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _box_shape(size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return shape


## A rigid body that stays on the climb's plane.
func _flat(body: RigidBody3D) -> RigidBody3D:
	body.axis_lock_linear_z = true
	body.axis_lock_angular_x = true
	body.axis_lock_angular_y = true
	return body


func _rock(x: float, y: float, w: float, h: float, icy: bool) -> void:
	var body := StaticBody3D.new()
	var surface := PhysicsMaterial.new()
	surface.friction = 0.02 if icy else 0.9
	body.physics_material_override = surface
	var size := Vector3(w, h, 3.0)
	_collide(body, _box_shape(size))
	if icy:
		body.set_meta("ice", true)
	var rock: Color = tint.get("rock", Jewel.AMETHYST.darkened(0.4))
	var colour := Color("bfeef0") if icy else rock.darkened(0.08 * (int(x * 7.0 + y * 3.0) % 3))
	_look(body, _box_mesh(size), colour, 0.15 if icy else 0.0)
	# A lighter lip along the top, so the edge of every step reads.
	var lip := _look(body, _box_mesh(Vector3(w, 0.08, 3.02)), Color("e9fbff") if icy else rock.lightened(0.35))
	lip.position = Vector3(0, h / 2.0 - 0.04, 0)
	body.position = Vector3(x + w / 2.0, y + h / 2.0, 0)
	add_child(body)
	lowest = minf(lowest, y + h - 1.0)


func _slope(part: Array) -> void:
	var a := Vector2(part[1], part[2])
	var b := Vector2(part[3], part[4])
	var thick := 0.8
	var body := StaticBody3D.new()
	var surface := PhysicsMaterial.new()
	surface.friction = 1.0
	body.physics_material_override = surface
	var size := Vector3(a.distance_to(b), thick, 3.0)
	_collide(body, _box_shape(size))
	var rock: Color = tint.get("rock", Jewel.AMETHYST.darkened(0.4))
	_look(body, _box_mesh(size), rock.lightened(0.05))
	var lip := _look(body, _box_mesh(Vector3(size.x, 0.08, 3.02)), rock.lightened(0.35))
	lip.position = Vector3(0, thick / 2.0 - 0.04, 0)
	var angle := (b - a).angle()
	var mid := (a + b) / 2.0 + Vector2(sin(angle), -cos(angle)) * thick / 2.0
	body.position = Vector3(mid.x, mid.y, 0)
	body.rotation.z = angle
	add_child(body)


## A box whose edges are cut back a little, so it rides over a seam or a
## plank's end instead of catching on it.
func _chamfered(size: Vector3, cut: float) -> ConvexPolygonShape3D:
	var w := size.x / 2.0
	var h := size.y / 2.0
	var d := size.z / 2.0
	var c := minf(cut, minf(w, h) * 0.4)
	var points := PackedVector3Array()
	for z in [-d, d]:
		for p: Vector2 in [Vector2(-w + c, -h), Vector2(w - c, -h), Vector2(w, -h + c), Vector2(w, h - c * 0.5),
				Vector2(w - c * 0.5, h), Vector2(-w + c * 0.5, h), Vector2(-w, h - c * 0.5), Vector2(-w, -h + c)]:
			points.append(Vector3(p.x, p.y, z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape


func _loose_box(kind: String, size: Vector3, at: Vector3, colour: Color, mass: float, friction := 0.7) -> RigidBody3D:
	var body := _flat(RigidBody3D.new())
	body.mass = mass
	body.can_sleep = true
	var surface := PhysicsMaterial.new()
	surface.friction = friction
	body.physics_material_override = surface
	if kind == "plank":
		_collide(body, _box_shape(size))
	else:
		_collide(body, _chamfered(size, 0.08))
	_look(body, _box_mesh(size), colour)
	# Dark bands across the faces, so a box that turns shows it.
	var band := _look(body, _box_mesh(Vector3(size.x * 1.01, size.y * 0.18, size.z * 1.01)), colour.darkened(0.3))
	band.position = Vector3(0, 0, 0)
	body.position = at
	add_child(body)
	_keep(body, kind)
	return body


func _keep(body: Node3D, kind: String) -> void:
	var section := 0
	for f in flags:
		if body.position.x > f.x:
			section += 1
	loose.append({"body": body, "home": body.transform, "section": section, "kind": kind})


func _build() -> void:
	var hour := float(climb.get("hour", 17.5))
	var sky := Environment.new()
	var heavens := Sky.new()
	heavens.sky_material = Jewel.new_sky_material(hour)
	sky.background_mode = Environment.BG_SKY
	sky.sky = heavens
	var light := Jewel.light(hour)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = light.get("ambient", Color("8f7fe0"))
	sky.ambient_light_energy = maxf(0.55, float(light.get("ambient_energy", 0.6)))
	var surroundings := WorldEnvironment.new()
	surroundings.environment = sky
	add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	sun.light_color = Color("d8d0ff")
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Jewel.SAPPHIRE
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-30, -140, 0)
	add_child(fill)
	# Flags first, so every loose part knows which stretch it belongs to.
	for part: Array in climb.get("parts", []):
		if part[0] == "flag":
			flags.append(Vector3(part[1], part[2], 0))
	var p_crate: Color = tint.get("crate", Jewel.CITRINE)
	var p_plank: Color = tint.get("plank", Jewel.AMETHYST)
	for part: Array in climb.get("parts", []):
		match part[0]:
			"ground":
				_rock(part[1], part[3] - 40.0, part[2] - part[1], 40.0, false)
			"rock":
				_rock(part[1], part[2], part[3], part[4], false)
			"slope":
				_slope(part)
			"ice":
				_rock(part[1], part[2], part[3], part[4], true)
			"crate":
				_loose_box("crate", Vector3(1.2, 0.9, 1.2), Vector3(part[1], part[2] + 0.45, 0), p_crate, float(rule("crate.mass", 0.6)))
			"heavy":
				_loose_box("heavy", Vector3(1.0, 1.0, 1.0), Vector3(part[1], part[2] + 0.5, 0), Jewel.RUBY.darkened(0.15), 3.0, 0.3)
			"box":
				_loose_box("box", Vector3(0.7, 0.7, 0.7), Vector3(part[1], part[2] + 0.35, 0), p_crate.lightened(0.15), 0.25)
			"stack":
				for row in int(part[4]):
					for col in int(part[3]):
						var shade := p_crate.lightened(0.15 * ((row + col) % 2))
						_loose_box("box", Vector3(0.7, 0.7, 0.7), Vector3(part[1] + col * 0.72, part[2] + 0.35 + row * 0.705, 0), shade, 0.25)
			"plank":
				_loose_box("plank", Vector3(part[3], 0.2, 1.1), Vector3(part[1], part[2] + 0.1, 0), p_plank, float(part[4]) if part.size() > 4 else 2.0, 0.8)
			"seesaw":
				_seesaw(part)
			"log":
				_log(part)
			"pendulum":
				_pendulum(part)
			"lift":
				_lift(part)
			"wind":
				_wind(part)
			"flag":
				_flag(Vector3(part[1], part[2], 0))
			"note":
				notes.append([float(part[1]), str(part[2]), false])
	var b: Array = climb.get("beacon", [10.0, 0.0])
	beacon = Vector3(b[0], b[1], 0)
	_beacon()
	var s: Array = climb.get("start", [0.0, 0.0])
	start = Vector3(s[0], s[1] + HERO_HALF + 0.05, 0)
	restart = start
	_hero()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12.0
	camera.near = 0.1
	camera.far = 200.0
	add_child(camera)
	camera.position = Vector3(hero.position.x, hero.position.y + 1.5, 30)
	_save_state()


func _seesaw(part: Array) -> void:
	var at := Vector3(part[1], part[2], 0)
	var length: float = part[3]
	var limit := deg_to_rad(float(part[5]) if part.size() > 5 else 25.0)
	var shift: float = float(part[6]) if part.size() > 6 else 0.0
	var body := _flat(RigidBody3D.new())
	body.mass = 0.8
	body.axis_lock_linear_x = true
	body.axis_lock_linear_y = true
	# It turns about the pivot, and its own weight there tips it neither way.
	body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	body.center_of_mass = Vector3.ZERO
	body.angular_damp = 0.8
	body.can_sleep = true
	var surface := PhysicsMaterial.new()
	surface.friction = 0.95
	body.physics_material_override = surface
	var size := Vector3(length, 0.22, 1.2)
	var collider := CollisionShape3D.new()
	collider.shape = _box_shape(size)
	collider.position = Vector3(shift, 0.11, 0)
	body.add_child(collider)
	var p_plank: Color = tint.get("plank", Jewel.AMETHYST)
	var look := _look(body, _box_mesh(size), p_plank.lightened(0.1))
	look.position = Vector3(shift, 0.11, 0)
	# Lips at the ends, if asked for, keep a load from sliding off.
	var lips_at: Variant = part[7] if part.size() > 7 else false
	for end in [-1.0, 1.0]:
		var lips: bool = lips_at is bool and lips_at or lips_at is String and (lips_at == "both" or lips_at == ("left" if end < 0.0 else "right"))
		var cap_size := Vector3(0.12, 0.5 if lips else 0.26, 1.22)
		var cap_at := Vector3(shift + end * (length / 2.0 - 0.06), 0.11 + (0.14 if lips else 0.0), 0)
		var cap := _look(body, _box_mesh(cap_size), Jewel.CITRINE)
		cap.position = cap_at
		if lips:
			var stop := CollisionShape3D.new()
			stop.shape = _box_shape(cap_size)
			stop.position = cap_at
			body.add_child(stop)
	body.position = at
	body.rotation.z = deg_to_rad(float(part[4]) if part.size() > 4 else 0.0)
	add_child(body)
	_keep(body, "seesaw")
	seesaws.append({"body": body, "limit": limit})
	# The pivot it turns on: a post that doesn't touch anything.
	var post := _look(self, _box_mesh(Vector3(0.3, 40.0, 0.3)), Jewel.CITRINE.darkened(0.45))
	post.position = at + Vector3(0, -20.05, -0.75)
	var pin := _look(self, _box_mesh(Vector3(0.35, 0.35, 1.7)), Jewel.CITRINE.darkened(0.2))
	pin.position = at


func _log(part: Array) -> void:
	var r: float = part[3]
	var body := _flat(RigidBody3D.new())
	body.mass = 1.5
	body.angular_damp = 0.3
	body.can_sleep = true
	var surface := PhysicsMaterial.new()
	surface.friction = 0.9
	body.physics_material_override = surface
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = 1.3
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.rotation.x = PI / 2.0
	body.add_child(holder)
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 1.3
	var look := _look(body, mesh, Jewel.SAPPHIRE.darkened(0.2))
	look.rotation.x = PI / 2.0
	# A stripe along the log, so it shows rolling.
	var stripe := _look(body, _box_mesh(Vector3(r * 0.35, r * 2.02, 1.32)), Jewel.CITRINE)
	stripe.position = Vector3.ZERO
	body.position = Vector3(part[1], part[2] + r, 0)
	add_child(body)
	_keep(body, "log")


func _pendulum(part: Array) -> void:
	var pivot := Vector3(part[1], part[2], 0)
	var length: float = part[3]
	# The ball only looks solid: its knock is worked out below, so it can
	# swing through the climb's plane on a slant and only hit near the bottom.
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = BALL
	mesh.height = BALL * 2.0
	mesh.surface_set_material(0, _material(Jewel.RUBY, 0.4))
	ball.mesh = mesh
	add_child(ball)
	var rope := MeshInstance3D.new()
	var rope_mesh := _box_mesh(Vector3(0.07, length, 0.07))
	rope_mesh.surface_set_material(0, _material(Color("2a2340")))
	rope.mesh = rope_mesh
	add_child(rope)
	var anchor := _look(self, _box_mesh(Vector3(0.5, 0.3, 0.5)), Color("2a2340"))
	anchor.position = pivot
	var s := {"body": ball, "rope": rope, "pivot": pivot, "length": length, "swing": deg_to_rad(part[4]), "period": float(part[5]), "phase": float(part[6]) if part.size() > 6 else 0.0, "wait": 0.0}
	swingers.append(s)
	_swing(s)


## Where a swinging ball is. It swings on a slant through the climb's
## plane: mostly towards and away from you, a little across.
func _swing(s: Dictionary) -> void:
	var angle: float = s.swing * sin(TAU * time / s.period + s.phase)
	var across := sin(angle) * SWING_ACROSS
	var through := sin(angle) * sqrt(1.0 - SWING_ACROSS * SWING_ACROSS)
	var dir := Vector3(across, -cos(angle), through)
	s.body.position = s.pivot + dir * s.length
	s.rope.position = s.pivot + dir * s.length / 2.0
	var up := -dir.normalized()
	var side := Vector3.BACK.cross(up)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	s.rope.basis = Basis(side, up, side.cross(up))


## A ball near the climb's plane knocks the climber, and boxes, away.
func _knock(s: Dictionary, delta: float) -> void:
	s.wait -= delta
	var ball: Vector3 = s.body.position
	if absf(ball.z) > BALL + 0.45:
		return
	var reach := BALL + 0.45
	var at := hero.global_position
	if s.wait <= 0.0 and Vector2(at.x - ball.x, at.y - ball.y).length() < reach + 0.3 and absf(ball.z) < reach:
		var away := signf(at.x - ball.x)
		if away == 0.0:
			away = -1.0
		hero.linear_velocity = Vector3(away * 6.5, 3.5, 0)
		hero.angular_velocity.z = -away * 6.0
		s.wait = 0.6
		bumped.emit(8.0)
	for entry: Dictionary in loose:
		var body: RigidBody3D = entry.body
		if entry.kind in ["box", "crate"]:
			var p := body.global_position
			if Vector2(p.x - ball.x, p.y - ball.y).length() < reach + 0.2:
				body.sleeping = false
				body.linear_velocity = Vector3(signf(p.x - ball.x + 0.01) * 5.0, 2.5, 0)


func _lift(part: Array) -> void:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = true
	var size := Vector3(part[3], 0.3, 1.6)
	_collide(body, _box_shape(size))
	_look(body, _box_mesh(size), Jewel.AQUA.darkened(0.35), 0.2)
	var lip := _look(body, _box_mesh(Vector3(part[3], 0.06, 1.62)), Jewel.AQUA, 0.6)
	lip.position = Vector3(0, 0.15, 0)
	var from := Vector3(part[1] + part[3] / 2.0, part[2] - 0.15, 0)
	body.position = from
	add_child(body)
	var l := {"body": body, "from": from, "rise": float(part[4]), "period": float(part[5]), "phase": float(part[6]) if part.size() > 6 else 0.0}
	lifts.append(l)
	_move_lift(l)


## A lift waits a quarter of its time at the bottom, rises, waits a quarter
## at the top and comes down.
func _move_lift(l: Dictionary) -> void:
	var f := fmod(time / l.period + l.phase / TAU + 1.0, 1.0)
	var k := 0.0
	if f < 0.25:
		k = 0.0
	elif f < 0.5:
		k = smoothstep(0.25, 0.5, f)
	elif f < 0.75:
		k = 1.0
	else:
		k = 1.0 - smoothstep(0.75, 1.0, f)
	l.body.position = l.from + Vector3(0, l.rise * k, 0)
	# Anything resting on it rides along, even if it had gone to sleep.
	for entry: Dictionary in loose:
		var body: RigidBody3D = entry.body
		if body.sleeping and absf(body.global_position.x - l.from.x) < 2.5 and absf(body.global_position.y - l.body.position.y) < 1.5:
			body.sleeping = false


func _wind(part: Array) -> void:
	var rect := Rect2(part[1], part[2], part[3], part[4])
	var push := Vector2(part[5], part[6])
	var streaks := CPUParticles3D.new()
	streaks.amount = int(clampf(rect.get_area() * 0.6, 8, 60))
	streaks.lifetime = 1.2
	streaks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	streaks.emission_box_extents = Vector3(rect.size.x / 2.0, rect.size.y / 2.0, 0.2)
	streaks.direction = Vector3(push.x, push.y, 0).normalized()
	streaks.spread = 4.0
	streaks.gravity = Vector3.ZERO
	streaks.initial_velocity_min = 4.0
	streaks.initial_velocity_max = 6.0
	var dash := _box_mesh(Vector3(0.5, 0.05, 0.05) if absf(push.x) >= absf(push.y) else Vector3(0.05, 0.5, 0.05))
	dash.surface_set_material(0, _material(Color(Jewel.PEARL, 0.55), 0.8))
	streaks.mesh = dash
	streaks.position = Vector3(rect.get_center().x, rect.get_center().y, 0.6)
	add_child(streaks)
	winds.append({"rect": rect, "push": push, "on": float(part[7]) if part.size() > 7 else 1.0, "off": float(part[8]) if part.size() > 8 else 0.0, "streaks": streaks})


func gusting(w: Dictionary) -> bool:
	if w.off <= 0.0:
		return true
	return fmod(time, w.on + w.off) < w.on


func _flag(at: Vector3) -> void:
	var pole := _look(self, _box_mesh(Vector3(0.08, 2.0, 0.08)), Jewel.PEARL)
	pole.position = at + Vector3(0, 1.0, -0.8)
	var cloth := _look(self, _box_mesh(Vector3(0.7, 0.45, 0.04)), Jewel.CITRINE, 0.3)
	cloth.position = at + Vector3(0.38, 1.75, -0.8)
	flag_posts.append(cloth)


func _beacon() -> void:
	var b_colour: Color = tint.get("beacon", Jewel.AQUA)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.25
	mesh.bottom_radius = 0.35
	mesh.height = 3.2
	var pillar := _look(self, mesh, b_colour, 1.5)
	pillar.position = beacon + Vector3(0, 1.6, -1.0)
	# The pad on the ground: stand on it to finish.
	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = 1.0
	pad_mesh.bottom_radius = 1.0
	pad_mesh.height = 0.04
	var pad := _look(self, pad_mesh, b_colour, 1.2)
	pad.position = beacon + Vector3(0, 0.03, 0)
	var glow := OmniLight3D.new()
	glow.light_color = b_colour
	glow.light_energy = 1.6
	glow.omni_range = 6.0
	glow.position = beacon + Vector3(0, 2.0, 0.5)
	add_child(glow)


func _hero() -> void:
	hero = _flat(RigidBody3D.new())
	hero.mass = 1.0
	hero.gravity_scale = float(rule("hero.weight", 1.0))
	hero.linear_damp = 0.2
	hero.angular_damp = 1.5
	hero.contact_monitor = true
	hero.max_contacts_reported = 8
	hero.continuous_cd = true
	hero.can_sleep = false
	var grip := PhysicsMaterial.new()
	grip.friction = 0.3
	hero.physics_material_override = grip
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.4
	_collide(hero, capsule)
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.4
	capsule_mesh.height = 1.4
	var h_colour: Color = tint.get("hero", Jewel.RUBY)
	_look(hero, capsule_mesh, h_colour)
	# Eyes, so you can see which way it leans and looks.
	for side in [-0.13, 0.13]:
		var eye := SphereMesh.new()
		eye.radius = 0.08
		eye.height = 0.16
		var e := _look(hero, eye, Jewel.PEARL, 0.5)
		e.position = Vector3(0.18 + side * 0.4, 0.35, 0.33 + side)
	hero.position = start
	add_child(hero)
	for side in ([] if rule("noarms", false) else [-1.0, 1.0]):
		var arm := RigidBody3D.new()
		arm.mass = 0.05
		arm.collision_layer = 0
		arm.collision_mask = 0
		arm.angular_damp = 0.8
		arm.can_sleep = false
		_look(arm, _box_mesh(Vector3(0.16, 0.7, 0.16)), h_colour.lightened(0.25))
		arm.position = start + Vector3(0, 0.0, side * 0.5)
		add_child(arm)
		var shoulder := PinJoint3D.new()
		shoulder.position = start + Vector3(0, 0.35, side * 0.5)
		add_child(shoulder)
		shoulder.node_a = shoulder.get_path_to(hero)
		shoulder.node_b = shoulder.get_path_to(arm)


# --- Checkpoints -------------------------------------------------------------

## Keeps where everything is, to put back after a fall.
func _save_state() -> void:
	saved = {}
	for entry: Dictionary in loose:
		var body: RigidBody3D = entry.body
		# A part of a stretch still ahead goes home; one behind stays where
		# it was left, unless it's lost below the climb.
		if entry.section > flag_index + 1 or body.global_position.y < lowest - 2.0:
			saved[body] = entry.home
		else:
			saved[body] = body.global_transform


## Asked from outside the physics step (a key, a button): done at the next
## step, or the bodies keep where the physics has them.
var _restore_asked := false

func back_to_flag() -> void:
	_restore_asked = true


## Back to the last flag: the climber, and every loose part as it was then.
func restore() -> void:
	_restore_asked = false
	for entry: Dictionary in loose:
		var body: RigidBody3D = entry.body
		_place(body, saved.get(body, entry.home))
	_place(hero, Transform3D(Basis(), restart))
	for child in get_children():
		if child is RigidBody3D and child.collision_layer == 0:
			child.global_position = restart
			child.linear_velocity = Vector3.ZERO
			child.angular_velocity = Vector3.ZERO
	way = 0.0
	_hop_asked = 0.0


func _place(body: RigidBody3D, where: Transform3D) -> void:
	body.global_transform = where
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.sleeping = false


# --- Each step ---------------------------------------------------------------

func hop() -> void:
	_hop_asked = 0.15


func _standing() -> bool:
	on_ice = false
	var state := PhysicsServer3D.body_get_direct_state(hero.get_rid())
	if state == null:
		return false
	var standing := false
	for i in state.get_contact_count():
		# The normal points from what it touches towards the climber.
		if state.get_contact_local_normal(i).y > 0.5:
			standing = true
			var under := state.get_contact_collider_object(i)
			if under != null and under.has_meta("ice"):
				on_ice = true
	return standing


func _physics_process(delta: float) -> void:
	time += delta
	if _restore_asked:
		restore()
	for s in swingers:
		_swing(s)
		if not done:
			_knock(s, delta)
	for l in lifts:
		_move_lift(l)
	for ss: Dictionary in seesaws:
		var body: RigidBody3D = ss.body
		var r := body.rotation.z
		if absf(r) > ss.limit:
			body.rotation.z = clampf(r, -ss.limit, ss.limit)
			if signf(body.angular_velocity.z) == signf(r):
				body.angular_velocity.z = 0.0
	for w: Dictionary in winds:
		var on := gusting(w)
		w.streaks.emitting = on
		if not on:
			continue
		var push := Vector3(w.push.x, w.push.y, 0)
		if w.rect.has_point(Vector2(hero.global_position.x, hero.global_position.y)):
			hero.apply_central_force(push * hero.mass)
		for entry: Dictionary in loose:
			var body: RigidBody3D = entry.body
			if entry.kind == "box" and w.rect.has_point(Vector2(body.global_position.x, body.global_position.y)):
				body.sleeping = false
				body.apply_central_force(push * body.mass * 0.6)
	if done:
		return
	_steer(delta)
	_check_places()


func _steer(delta: float) -> void:
	grounded = _standing()
	air_time = 0.0 if grounded else air_time + delta
	var top_speed := float(rule("hero.speed", 3.8))
	var push := float(rule("hero.push", 20.0))
	var v := hero.linear_velocity
	# Walk towards a speed rather than shove forever, so a climber on the
	# move stays catchable; pushed a little above the middle, it leans.
	var want := way * top_speed
	var force := clampf((want - v.x) * 8.0, -push, push)
	if absf(way) < 0.05:
		force = clampf(-v.x * (5.0 if grounded else 0.0), -push, push)
	if not grounded:
		force *= 0.45
	elif on_ice:
		# Feet get little hold on ice: slow to start, slower to stop.
		force *= 0.2
	hero.apply_force(Vector3(force, 0, 0), hero.global_transform.basis.y * 0.25)
	var up := hero.global_transform.basis.y
	hero.apply_torque(up.cross(Vector3.UP) * float(rule("hero.steady", 16.0)) - hero.angular_velocity * 1.6)
	_hop_wait -= delta
	_hop_asked -= delta
	if _hop_asked > 0.0 and (grounded or air_time < 0.12) and _hop_wait <= 0.0:
		var lift := float(rule("hero.hop", 5.8))
		hero.linear_velocity.y = maxf(hero.linear_velocity.y, 0.0)
		hero.apply_central_impulse(Vector3.UP * lift * hero.mass)
		_hop_wait = 0.35
		_hop_asked = 0.0
		air_time = 1.0
	# Nothing throws the climber faster than this, however hard it's hit.
	if hero.linear_velocity.length() > 12.0:
		hero.linear_velocity = hero.linear_velocity.limit_length(12.0)
	var jolt := (hero.linear_velocity - _last_speed).length()
	if jolt > 4.0:
		bumped.emit(jolt)
	_last_speed = hero.linear_velocity


func _check_places() -> void:
	var at := hero.global_position
	for n in notes:
		if not n[2] and at.x >= n[0]:
			n[2] = true
			said.emit(n[1])
	for i in flags.size():
		if i > flag_index and at.distance_to(flags[i] + Vector3(0, HERO_HALF, 0)) < FLAG_REACH + 0.6 and at.y > flags[i].y:
			flag_index = i
			restart = flags[i] + Vector3(0.0, HERO_HALF + 0.1, 0)
			flag_posts[i].mesh.surface_get_material(0).albedo_color = Jewel.AQUA
			flag_posts[i].mesh.surface_get_material(0).emission = Jewel.AQUA
			_save_state()
			flag_reached.emit(i)
	if at.y < lowest - 4.0:
		falls += 1
		restore()
		fell.emit(falls)
		return
	for entry: Dictionary in loose:
		var body: RigidBody3D = entry.body
		if body.global_position.y < lowest - 6.0:
			_place(body, saved.get(body, entry.home) if entry.section <= flag_index + 1 else entry.home)
	var feet := at.y - HERO_HALF
	if absf(at.x - beacon.x) < 1.0 and feet > beacon.y - 0.3 and feet < beacon.y + 0.6 and grounded:
		done = true
		finished.emit()


## Where the next goal is: the next flag, or the beacon.
func next_goal() -> Vector3:
	if flag_index + 1 < flags.size():
		return flags[flag_index + 1]
	return beacon


func _exit_tree() -> void:
	pass
