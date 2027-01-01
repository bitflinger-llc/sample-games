extends RefCounted
## The things in a room that react to heat, and the Ushers.

const Thermal := preload("res://layers/kinesis-kit/thermal.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")



## Water on the floor. Warm it and it steams away; freeze it and it is ice,
## which is slippery and, as far as an Usher is concerned, no better.
class Puddle extends Thermal:
	var radius := 1.3
	var amount := 1.0
	## A Leak that tops this puddle up while it drips.
	var source: Node3D
	var _disc: MeshInstance3D
	var _shine: MeshInstance3D
	var _steam: CPUParticles3D
	var _water: StandardMaterial3D

	func _ready() -> void:
		if title == "something":
			title = "puddle"
		mass = 1.2
		drift = 0.1
		anchor = Vector3(0, 0.1, 0)
		add_to_group("puddle")
		_water = StandardMaterial3D.new()
		_water.roughness = 0.08
		_water.metallic = 0.3
		_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_disc = Look.part(self, Look.pool(position), Vector3(0, 0.022, 0), _water, Vector3.ZERO, true)
		_shine = Look.part(self, Look.pool(position + Vector3(3, 0, 5)), Vector3(-0.25, 0.027, 0.2), Look.glow(Color(0.9, 0.94, 0.97, 0.3)), Vector3.ZERO, true)
		_steam = CPUParticles3D.new()
		_steam.amount = 16
		_steam.lifetime = 1.8
		_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_steam.direction = Vector3.UP
		_steam.spread = 12.0
		_steam.gravity = Vector3.ZERO
		_steam.initial_velocity_min = 0.5
		_steam.initial_velocity_max = 1.1
		_steam.scale_amount_min = 0.6
		_steam.scale_amount_max = 1.4
		var puff := QuadMesh.new()
		puff.size = Vector2(0.5, 0.5)
		var mist := Look.glow(Color(0.94, 0.92, 0.98, 0.16))
		# A soft round puff, drawn here so it costs no picture.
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
		mist.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mist.distance_fade_min_distance = 0.8
		mist.distance_fade_max_distance = 2.5
		mist.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		puff.material = mist
		_steam.mesh = puff
		_steam.emitting = false
		add_child(_steam)

	## Gone, and gone before anyone came in: nothing is sent.
	func dry_up() -> void:
		amount = 0.0
		live = false
		heat = 0.0
		state = "ambient"
		steadied = 0.0

	func is_wet() -> bool:
		return amount > 0.02 and state != "frozen"

	func is_ice() -> bool:
		return amount > 0.02 and state == "frozen"

	## Whether feet at `point` are standing in it.
	func covers(point: Vector3) -> bool:
		var offset := point - global_position
		return Vector2(offset.x, offset.z).length() < radius * amount and absf(offset.y) < 0.5

	func _tick(delta: float) -> void:
		if heat >= 0.6 and amount > 0.0:
			amount = maxf(0.0, amount - 0.7 * heat * delta)
			if amount <= 0.02:
				amount = 0.0
				live = false
				heat = 0.0
				state = "ambient"
				Variations.emit_event("target.changed", {"name": title, "state": "dry"})
		if source != null and source.dripping and amount < 1.0:
			if amount <= 0.02:
				Variations.emit_event("target.changed", {"name": title, "state": "wet"})
			amount = minf(1.0, amount + 0.22 * delta)
			live = true

	func _process(_delta: float) -> void:
		var wide := radius * amount
		_disc.visible = amount > 0.02
		_shine.visible = _disc.visible
		_disc.scale = Vector3(wide, 1.0, wide * 0.8)
		_shine.scale = Vector3(wide * 0.45, 1.0, wide * 0.26)
		var colour := Color("5f7688", 0.82)
		if state == "frozen":
			colour = Color("d6ecf5", 0.95)
		elif heat > 0.0:
			colour = colour.lerp(Color(Jewel.CITRINE, 0.9), heat * 0.7)
		elif heat < 0.0:
			colour = colour.lerp(Color(Jewel.AQUA, 0.9), -heat * 0.6)
		_water.albedo_color = colour
		_water.emission_enabled = absf(heat) > 0.05
		_water.emission = glow_colour()
		_water.emission_energy_multiplier = absf(heat) * 0.8
		_steam.emitting = heat > 0.3 and amount > 0.02
		_steam.emission_box_extents = Vector3(wide * 0.6, 0.02, wide * 0.5)


## A pipe joint that drips until it is frozen shut. It thaws on its own.
class Leak extends Thermal:
	var dripping := true
	var drop := 6.0
	var _drops: Array[MeshInstance3D] = []
	var _ice: MeshInstance3D
	var _halo: MeshInstance3D

	func _ready() -> void:
		title = "leaking joint"
		mass = 1.0
		Look.box(self, Vector3(0.5, 0.42, 0.42), Vector3.ZERO, Look.paint(Color("7a6a55"), true))
		for i in 3:
			_drops.append(Look.ball(self, Vector3(0.05, 0.08, 0.05), Vector3.ZERO, Look.glow(Color("a9c0d2"))))
		var cone := CylinderMesh.new()
		cone.top_radius = 0.12
		cone.bottom_radius = 0.0
		cone.height = 0.7
		_ice = Look.part(self, cone, Vector3(0, -0.55, 0), Look.glow(Color("d6ecf5")))
		_halo = Look.ball(self, Vector3.ONE * 0.6, Vector3.ZERO, Look.glow(Color(Jewel.AQUA, 0.0), true))

	## Frozen for good: it neither thaws nor drips again, and nothing is sent.
	func seal() -> void:
		live = false
		heat = -1.0
		state = "frozen"
		dripping = false
		drift = 0.0

	func _crossed(now: String) -> void:
		dripping = now != "frozen"
		# Thawing takes `usher.patience` seconds from fully frozen.
		drift = 0.35 / maxf(float(Variations.rule("usher.patience", 30.0)), 1.0)

	func _process(_delta: float) -> void:
		var t := fmod(Time.get_ticks_msec() / 1000.0, 1.1) / 1.1
		for i in 3:
			var fall := fmod(t + i / 3.0, 1.0)
			_drops[i].visible = dripping
			_drops[i].position = Vector3(0, -0.25 - fall * fall * drop, 0)
		_ice.visible = not dripping
		(_halo.material_override as StandardMaterial3D).albedo_color = Color(Jewel.AQUA, clampf(-heat, 0.0, 1.0) * 0.35)


## The part an Usher moves on. Freeze its oil and the Usher stops.
class Joint extends Thermal:
	var _halo: MeshInstance3D

	func _ready() -> void:
		title = "Usher hydraulics"
		mass = 1.0
		_halo = Look.ball(self, Vector3.ONE * 0.45, Vector3.ZERO, Look.glow(Color(Jewel.AQUA, 0.0), true))

	func _crossed(_now: String) -> void:
		drift = 0.35 / maxf(float(Variations.rule("usher.patience", 30.0)), 1.0)

	func _process(_delta: float) -> void:
		(_halo.material_override as StandardMaterial3D).albedo_color = Color(Jewel.AQUA, clampf(-heat, 0.0, 1.0) * 0.5)


## An Usher: helpful, literal, in the way. It has no lines of its own: it
## sends `usher.seized` and `usher.bumped`, and says whatever a game asks
## it to with `say`.
## A mopping one rolls up and down
## and bumps a student it runs into. A porter stands where it was told to
## wait, with luggage raised on its lift, and is solid. Neither can be hurt.
## Both stop while their hydraulics are frozen, and a porter lowers its
## lift, which makes it short enough to climb over.
class Usher extends Node3D:
	const TALL := 2.4
	const LOW := 0.8

	var porter := false
	## A mopping Usher rolls between these two points.
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var speed := 1.1
	var joint: Node3D
	var seized := false
	var _toward := true
	var _body: StaticBody3D
	var _shape: BoxShape3D
	var _collider: CollisionShape3D
	var _lower := 0.0
	var _deck: Node3D
	var _lens: StandardMaterial3D
	var _skeleton: Skeleton3D
	var _at: Array[Vector3] = []
	var _slump := 0.0
	var _roll := 0.0
	var _words := ""
	var _words_left := 0.0

	func _ready() -> void:
		add_to_group("usher")
		joint = Joint.new()
		joint.position = Vector3(0, 0.3, 0) if not porter else Vector3(0, 0.45, 0)
		add_child(joint)
		_lens = Look.glow(Jewel.AQUA)
		if porter:
			_build_porter()
		else:
			_build_mopper()

	func say(text: String, seconds := 4.5) -> void:
		_words = text
		_words_left = seconds

	## What it is saying, for the screen to show: {text, who, at}, or {}.
	func words() -> Dictionary:
		return {"text": _words, "who": "Porter" if porter else "Usher", "at": global_position + Vector3(0, height() + 0.4, 0)} if _words_left > 0.0 else {}

	func height() -> float:
		return lerpf(TALL, LOW, _lower) if porter else 2.0

	func _bone(bone_name: String, parent: int, at: Vector3) -> int:
		var index := _skeleton.add_bone(bone_name)
		_skeleton.set_bone_parent(index, parent)
		_skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, at - (_at[parent] if parent >= 0 else Vector3.ZERO)))
		_at.append(at)
		return index

	func _turn(bone: int, turn: Vector3) -> void:
		_skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(turn))

	## One mesh on a skeleton: a base on wheels, a body that leans, a head
	## that looks about, an arm that hangs and an arm that mops. It was
	## built by hand and has been mended since: nothing on it is quite
	## round or quite straight.
	func _painted() -> ShaderMaterial:
		var material := Look.surface(Look.paint(Color.WHITE, true, 0.5, 0.01), "iron")
		material.set_shader_parameter("marks", 1.0)
		return material

	func _build_mopper() -> void:
		_skeleton = Skeleton3D.new()
		add_child(_skeleton)
		var base := _bone("base", -1, Vector3.ZERO)
		var torso := _bone("torso", base, Vector3(0, 0.46, 0))
		var head := _bone("head", torso, Vector3(0, 1.9, 0))
		var arm_a := _bone("arm_a", torso, Vector3(-0.35, 1.56, 0))
		var fore_a := _bone("fore_a", arm_a, Vector3(-0.39, 1.1, 0))
		var arm_b := _bone("arm_b", torso, Vector3(0.35, 1.56, 0))
		var fore_b := _bone("fore_b", arm_b, Vector3(0.39, 1.1, 0))
		var mop := _bone("mop", fore_b, Vector3(0.39, 0.66, 0))
		var strands := _bone("strands", mop, Vector3(0.39, -0.74, 0))
		_skeleton.reset_bone_poses()
		var shell := Look.tone(Look.SHELL, true)
		var patch := shell.darkened(0.14)
		var steel := Look.tone(Look.STEEL, true)
		var dark := Look.tone(Color("3f3d49"), true)
		var band := Look.tone(Jewel.AMETHYST, true)
		var ink := Look.INK
		var body := Body.new()
		var round := Body.ring(7)
		body.split = 0.1
		var on_base := {base: 1.0}
		var on_torso := {torso: 1.0}
		var on_head := {head: 1.0}
		# Two wheels, one worn smaller than the other, under a skirt with a
		# rubber bumper round the bottom.
		for side in [-1.0, 1.0]:
			var axle := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.26 * side, 0.16 if side < 0.0 else 0.152, 0))
			body.facets([[-0.055, 0.15, 0.15, dark, on_base], [-0.04, 0.16, 0.16, dark, on_base], [0.04, 0.16 if side < 0.0 else 0.15, 0.16, steel, on_base], [0.06, 0.07, 0.07, steel, on_base]], Body.ring(6), axle)
		body.facets([
			[0.1, 0.4, 0.4, dark, on_base], [0.16, 0.43, 0.44, ink, on_base], [0.215, 0.445, 0.45, dark, on_base, 0.0, 0.006],
			[0.26, 0.43, 0.42, dark, on_base, 0.004, 0.01], [0.36, 0.39, 0.39, dark, on_base, 0.0, 0.006, {"mark": 4, "other": Jewel.CITRINE.darkened(0.25), "more": Vector2(2, 0)}], [0.48, 0.3, 0.3, dark, on_base],
		], round)
		# The body: a bell that narrows to a waist and swells to shoulders
		# that do not quite sit level.
		body.facets([
			[0.46, 0.3, 0.3, shell, on_torso], [0.62, 0.285, 0.28, shell, on_torso, 0.0, 0.004], [0.7, 0.27, 0.265, shell, on_torso, 0.004, 0.008],
			[0.98, 0.255, 0.25, shell, on_torso, 0.008, 0.012], [1.08, 0.262, 0.256, band, on_torso, 0.008, 0.01, {"mark": 4, "other": band.darkened(0.35), "more": Vector2(3, 0)}], [1.125, 0.264, 0.258, shell, on_torso, 0.006, 0.01],
			[1.25, 0.27, 0.27, shell, on_torso, 0.0, 0.004, {"mark": 1, "other": patch, "more": Vector2(0.18, 0)}], [1.5, 0.31, 0.3, shell, on_torso, -0.006, -0.008], [1.66, 0.335, 0.32, patch, on_torso, -0.004, -0.012],
			[1.76, 0.31, 0.3, patch, on_torso, 0.0, -0.008], [1.83, 0.2, 0.2, steel, on_torso], [1.9, 0.12, 0.125, steel, {torso: 0.5, head: 0.5}], [1.94, 0.13, 0.13, steel, on_head],
		], round)
		# A plate riveted over an old dent, a speaker grille and service lights.
		body.line = 0.4
		body.slab(Vector3(0.17, 0.24, 0.02), Vector3(0.13, 0.84, -0.243), patch, on_torso, Vector3(2, -27, 5))
		for i in 5:
			body.slab(Vector3(0.16 - 0.012 * (i % 2), 0.012, 0.02), Vector3(0.004 * i, 1.36 + i * 0.035, -0.288 - i * 0.006), ink, on_torso, Vector3(0, 0, 1.5 - i))
		for i in 3:
			body.knob(Vector3.ONE * 0.016, Vector3((i - 1) * 0.05, 1.27 + 0.004 * i, -0.268), Jewel.EMERALD if i == 0 else Color("5a5563"), on_torso, 4)
		body.line = 1.0
		# The head, a dark visor, and an aerial that has been bent and bent back.
		body.facets([
			[1.92, 0.16, 0.16, shell, on_head], [1.98, 0.29, 0.26, shell, on_head, 0.0, 0.004], [2.08, 0.325, 0.29, shell, on_head, 0.0, 0.01],
			[2.2, 0.3, 0.27, patch, on_head, 0.004, 0.012], [2.29, 0.2, 0.18, patch, on_head, 0.006, 0.006], [2.325, 0.03, 0.03, patch, on_head],
		], round)
		body.knob(Vector3(0.25, 0.115, 0.1), Vector3(0.004, 2.09, -0.2), ink, on_head, 6)
		for side in [-1.0, 1.0]:
			body.slab(Vector3(0.05, 0.12, 0.12), Vector3(0.31 * side, 2.1 + 0.01 * side, 0.0), steel, on_head, Vector3(0, 0, 4.0 * side))
		body.line = 0.5
		body.facets([[2.28, 0.01, 0.01, steel, on_head, 0.06, 0.14], [2.4, 0.009, 0.009, steel, on_head, 0.07, 0.146], [2.47, 0.008, 0.008, steel, on_head, 0.05, 0.166], [2.56, 0.007, 0.007, steel, on_head, 0.056, 0.17], [2.585, 0.02, 0.02, Jewel.AQUA, on_head, 0.056, 0.17], [2.61, 0.004, 0.004, Jewel.AQUA, on_head, 0.056, 0.17]], Body.ring(4))
		body.line = 1.0
		# Arms: each is one mesh, so the elbow folds. Both hang at rest.
		for side in [-1.0, 1.0]:
			var upper: int = arm_a if side < 0.0 else arm_b
			var lower: int = fore_a if side < 0.0 else fore_b
			var x: float = 0.35 * side
			var out: float = 0.39 * side
			body.knob(Vector3.ONE * 0.08, Vector3(x, 1.56, 0), steel, {upper: 1.0}, 6)
			body.facets([
				[0.66, 0.03, 0.03, shell, {lower: 1.0}, 0.0, out], [0.74, 0.036, 0.038, shell, {lower: 1.0}, 0.0, out], [1.04, 0.034, 0.034, steel, {lower: 1.0}, 0.0, out],
				[1.1, 0.05, 0.05, steel, {lower: 0.5, upper: 0.5}, 0.0, out], [1.15, 0.05, 0.05, shell, {upper: 1.0}, 0.0, out - 0.006 * side],
				[1.2, 0.04, 0.04, shell, {upper: 1.0}, 0.0, out - 0.01 * side], [1.5, 0.042, 0.04, shell, {upper: 1.0}, 0.0, x], [1.56, 0.03, 0.03, shell, {upper: 1.0}, 0.0, x],
			], Body.ring(6))
			body.knob(Vector3(0.05, 0.06, 0.055), Vector3(out, 0.63, 0), dark, {lower: 1.0}, 5)
		# The mop: a handle that has warped, a clamp, and a head of thick
		# strands that drag behind it.
		var held := {mop: 1.0}
		var wood := Look.tone(Look.WOOD, true)
		body.facets([
			[-0.74, 0.02, 0.02, wood, held, 0.0, 0.39], [-0.3, 0.021, 0.021, wood, held, 0.012, 0.396], [0.2, 0.022, 0.022, wood, held, -0.008, 0.384],
			[0.7, 0.022, 0.022, wood, held, 0.006, 0.39], [1.14, 0.02, 0.02, wood, held, 0.0, 0.392], [1.16, 0.006, 0.006, wood, held, 0.0, 0.392],
		], Body.ring(5))
		body.slab(Vector3(0.6, 0.06, 0.1), Vector3(0.39, -0.72, 0), dark, held, Vector3(0, 4, -2))
		var strand := Look.tone(Color("b8b2a4"), true)
		for i in 9:
			var x := 0.39 - 0.27 + i * 0.068
			var drag := {mop: 0.3, strands: 0.7}
			body.facets([[-1.06 - 0.02 * (i % 3), 0.02, 0.022, strand, {strands: 1.0}, 0.02 * ((i % 2) * 2 - 1), x + 0.01 * (i % 3 - 1)], [-0.9, 0.034, 0.03, strand, drag, 0.0, x], [-0.75, 0.03, 0.03, strand, held, 0.0, x]], Body.ring(4))
		body.rough(0.004, 7)
		body.skinned(_skeleton, _painted())
		var eye := BoneAttachment3D.new()
		eye.bone_name = "head"
		_skeleton.add_child(eye)
		Look.ball(eye, Vector3(0.085, 0.085, 0.05), Vector3(0.004, 0.19, -0.275), _lens)
		_pose(0.0)

	## Where everything is this moment. `delta` 0 sets the pose outright.
	func _pose(delta: float) -> void:
		var ease_in := 1.0 if delta <= 0.0 else 1.0 - exp(-3.0 * delta)
		_slump = lerpf(_slump, 1.0 if seized else 0.0, ease_in)
		var live := 1.0 - _slump
		var t := Time.get_ticks_msec() / 1000.0
		var sweep := sin(t * 2.5) * 0.4 * live
		# It leans into its work, rocks as it rolls, and sags when it stops.
		_turn(1, Vector3(-0.05 * live - 0.16 * _slump + sin(t * 5.0) * 0.008 * live, sweep * 0.25, sin(t * 2.5) * 0.02 * live + 0.03 * _slump))
		_turn(2, Vector3(0.06 * live - 0.4 * _slump, -sweep * 0.5 + sin(t * 0.7) * 0.3 * live, 0.12 * _slump))
		_turn(3, Vector3(0.1 * live + 0.02, 0, -0.06))
		_turn(4, Vector3(0.25 * live + 0.05, 0, 0))
		var reach := lerpf(0.9, 0.5, _slump)
		var bend := lerpf(0.5 + 0.12 * cos(t * 2.5), 0.25, _slump)
		_turn(5, Vector3(reach, sweep, 0.05))
		_turn(6, Vector3(bend, 0, 0))
		# The handle is held so its head stays on the floor.
		var drop := 1.56 - 0.46 * cos(reach) - 0.44 * cos(reach + bend) - 0.07
		_turn(7, Vector3(acos(clampf(drop / 1.4, 0.0, 1.0)) - reach - bend, 0, 0))
		_turn(8, Vector3(0.55 + sweep * 0.5, 0, -sweep * 0.9))

	## A trolley whose deck rides on a bellows between two bones, so the
	## bellows folds as the deck sinks.
	func _build_porter() -> void:
		_body = StaticBody3D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		_shape = BoxShape3D.new()
		_collider = CollisionShape3D.new()
		_collider.shape = _shape
		_body.add_child(_collider)
		add_child(_body)
		_skeleton = Skeleton3D.new()
		add_child(_skeleton)
		var base := _bone("base", -1, Vector3.ZERO)
		var deck := _bone("deck", -1, Vector3(0, TALL, 0))
		_skeleton.reset_bone_poses()
		var steel := Look.tone(Look.STEEL, true)
		var frame := Look.tone(Color("57535e"), true)
		var tyre := Look.INK.lightened(0.08)
		var shell := Look.tone(Look.SHELL, true)
		var band := Look.tone(Jewel.AMETHYST, true)
		var hide := Look.tone(Color("4a4654"), true)
		var body := Body.new()
		var on_base := {base: 1.0}
		var on_deck := {deck: 1.0}
		var square := Body.ring(4)
		body.split = 0.1
		# The chassis sags a little in the middle and one corner sits proud.
		body.facets([[0.02, 0.96, 1.9, frame, on_base], [0.1, 0.99, 1.92, frame, on_base, 0.01, 0.0], [0.25, 0.985, 1.9, frame, on_base, 0.0, 0.012], [0.27, 0.93, 1.84, frame, on_base]], square)
		for side in [-1.0, 1.0]:
			for way in [-1.0, 1.0]:
				var worn: float = 0.008 * (side + way)
				var axle := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.72 * way, 0.16 - worn * 0.5, 0.95 * side))
				body.facets([[-0.07, 0.15 - worn, 0.15 - worn, tyre, on_base], [-0.05, 0.16 - worn, 0.16 - worn, tyre, on_base], [0.05, 0.16 - worn, 0.16 - worn, steel, on_base], [0.075, 0.07, 0.07, steel, on_base]], Body.ring(6), axle)
			body.slab(Vector3(1.5, 0.1, 0.1), Vector3(0, 0.14, 1.38 * side), tyre, on_base, Vector3(0, 1.5 * side, 1.0))
		# The bellows: every fold hangs between the base and the deck.
		var folds := 14
		var cuts := []
		for i in folds + 1:
			var t := float(i) / float(folds)
			var wide := 0.74 if i % 2 == 0 else 0.6
			cuts.append([lerpf(0.27, TALL - 0.45, t), wide + 0.02 * Look._chance(i, 3, 0, 0), wide * 2.1 + 0.03 * Look._chance(i, 4, 0, 0), hide if i % 2 == 0 else hide.darkened(0.25), {base: 1.0 - t, deck: t}, 0.012 * Look._chance(i, 5, 0, 0), 0.012 * Look._chance(i, 6, 0, 0)])
		body.facets(cuts, square)
		body.facets([[TALL - 0.45, 0.98, 1.9, shell, on_deck], [TALL - 0.36, 1.0, 1.92, band, on_deck, 0.0, 0.01, {"mark": 5, "other": band.darkened(0.4), "more": Vector2(6, 1)}], [TALL - 0.33, 1.0, 1.92, shell, on_deck, 0.0, 0.01], [TALL - 0.35 + 0.0, 0.97, 1.88, shell, on_deck]], square)
		body.rough(0.006, 11)
		body.skinned(_skeleton, _painted())
		var ride := BoneAttachment3D.new()
		ride.bone_name = "deck"
		_skeleton.add_child(ride)
		_deck = ride
		var trunks := [[Color("6b4a2c"), -0.85, 0.8], [Color("3a4a5a"), 0.0, 0.85], [Color("7a3b2c"), 0.86, 0.78]]
		for trunk in trunks:
			# For show only: the deck's own box is what a student stands on.
			Look.trunk(_deck, Vector3(1.1, 0.35, trunk[2]), Vector3(0.02 * trunk[1], -0.175, trunk[1]), trunk[0], 0)
		Look.ball(_deck, Vector3(0.2, 0.2, 0.2), Vector3(-0.78, -0.3, 0), Look.paint(Look.SHELL, true))
		Look.ball(_deck, Vector3(0.1, 0.12, 0.16), Vector3(-0.9, -0.3, 0), Look.paint(Look.INK, false, 0.0))
		Look.ball(_deck, Vector3(0.05, 0.075, 0.075), Vector3(-0.97, -0.3, 0), _lens)
		_fit()

	func _fit() -> void:
		var tall := height()
		_shape.size = Vector3(1.4, tall, 2.8)
		_collider.position = Vector3(0, tall / 2.0, 0)
		_skeleton.set_bone_pose_position(1, Vector3(0, tall, 0))

	func _physics_process(delta: float) -> void:
		_words_left = maxf(0.0, _words_left - delta)
		var was := seized
		seized = joint.state == "frozen"
		_lens.albedo_color = Color("7fb7c9") if seized else Jewel.AQUA
		var student := get_tree().get_first_node_in_group("student") as CharacterBody3D
		if porter:
			if seized and not was:
				Variations.emit_event("usher.seized", {"usher": self, "porter": true})
			# It only rises again once nobody is on it or beside it, so it
			# can never lift or squeeze a student into the ceiling.
			var clear := student == null or absf(student.global_position.x - global_position.x) > 2.6
			var goal := 1.0 if seized else (0.0 if clear else _lower)
			_lower = move_toward(_lower, goal, delta * (1.6 if goal > _lower else 0.7))
			_fit()
			return
		if seized:
			if not was:
				Variations.emit_event("usher.seized", {"usher": self, "porter": false})
			_pose(delta)
			return
		var goal := to if _toward else from
		var step := (goal - position)
		step.y = 0.0
		if step.length() < 0.1:
			_toward = not _toward
		else:
			position += step.normalized() * speed * delta
			rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), minf(1.0, 4.0 * delta))
		_pose(delta)
		if student != null:
			var gap := student.global_position - global_position
			if Vector2(gap.x, gap.z).length() < 0.85 and absf(gap.y) < 1.8:
				student.knock(global_position, 10.0)
				Variations.emit_event("usher.bumped", {"usher": self})


## A heavy crate. Push shoves it one step away from whoever cast it and
## Pull brings it one step nearer, along whichever way it is most nearly
## in line with them, if there is room. It can be stood on, and a Plate
## feels its weight.
class Block extends Thermal:
	var size := Vector3(1.2, 1.0, 1.2)
	## How far one Push or Pull moves it, in metres.
	var step := 1.5
	var colour := Color("6a4a2e")
	## Ground the crate may never cover, in its parent's space: the
	## gateways a room doesn't want it wedged in or pushed through. Only
	## x and z count.
	var fences: Array = []
	var _body: StaticBody3D
	var _goal := Vector3.ZERO

	func _ready() -> void:
		if title == "something":
			title = "crate"
		# Far too much wood to warm through.
		mass = 30.0
		anchor = Vector3(0, size.y * 0.6, 0)
		add_to_group("block")
		_body = Look.crate(self, size, Vector3(0, size.y / 2.0, 0), colour)
		_goal = position

	func takes(skill: String) -> bool:
		return skill == "push" or skill == "pull"

	func struck(skill: String, by: Node3D, _strength: float) -> bool:
		if skill != "push" and skill != "pull":
			return false
		var away := global_position - by.global_position
		var way := Vector3(signf(away.x), 0, 0) if absf(away.x) >= absf(away.z) else Vector3(0, 0, signf(away.z))
		if skill == "pull":
			way = -way
		if position.distance_to(_goal) > 0.05 or _fenced(position + way * step) or not _free(global_position + way * step):
			return false
		_goal = position + way * step
		Variations.emit_event("thing.moved", {"name": title, "node": self, "to": _goal})
		return true

	## Slides the crate to `at`, in the room's own space, if it is standing
	## still and there is room for it there. A machine that tidies uses this.
	func slide_to(at: Vector3) -> bool:
		var there := at if get_parent() == null else (get_parent() as Node3D).to_global(at)
		if position.distance_to(_goal) > 0.05 or position.distance_to(at) < 0.05 or _fenced(at) or not _free(there):
			return false
		_goal = at
		Variations.emit_event("thing.moved", {"name": title, "node": self, "to": _goal})
		return true

	## Whether the crate standing at `at`, in its parent's space, would
	## cover any of its fences.
	func _fenced(at: Vector3) -> bool:
		var foot := Rect2(Vector2(at.x, at.z) - Vector2(size.x, size.z) / 2.0, Vector2(size.x, size.z))
		for fence: AABB in fences:
			if foot.intersects(Rect2(fence.position.x, fence.position.z, fence.size.x, fence.size.z)):
				return true
		return false

	## Whether the crate would fit at `at` with nothing and nobody in it.
	func _free(at: Vector3) -> bool:
		var shape := BoxShape3D.new()
		shape.size = size * 0.9
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, size.y / 2.0 + 0.06, 0))
		query.collision_mask = 3
		query.exclude = [_body.get_rid()]
		return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

	func _tick(delta: float) -> void:
		position = position.move_toward(_goal, 5.0 * delta)


## A plate in the floor that feels weight: a Block, the student, or a
## podmate left standing on it. It sends `plate.changed` each time.
class Plate extends Node3D:
	var title := "floor plate"
	var radius := 0.8
	var down := false
	var _lamp: StandardMaterial3D

	func _ready() -> void:
		add_to_group("plate")
		Look.box(self, Vector3(1.7, 0.05, 1.7), Vector3(0, 0.025, 0), Look.surface(Look.paint(Color("3a3944")), "iron"), Vector3(0, 3, 0))
		Look.box(self, Vector3(1.4, 0.05, 1.4), Vector3(0, 0.055, 0), Look.surface(Look.paint(Look.BRASS.darkened(0.2), false, 0.4), "iron"), Vector3(0, -2, 0))
		_lamp = Look.glow(Jewel.CITRINE)
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			Look.ball(self, Vector3(0.05, 0.03, 0.05), Vector3(corner.x * 0.76, 0.06, corner.y * 0.76), _lamp)

	func _physics_process(_delta: float) -> void:
		var on := false
		for group in ["block", "student", "standing"]:
			for node: Node3D in get_tree().get_nodes_in_group(group):
				var gap := node.global_position - global_position
				if Vector2(gap.x, gap.z).length() < radius and absf(gap.y) < 0.6:
					on = true
		if on != down:
			down = on
			_lamp.albedo_color = Jewel.EMERALD if down else Jewel.CITRINE
			Variations.emit_event("plate.changed", {"name": title, "node": self, "down": down})


## A pane across the way. Warm or at rest it flexes and holds. Frozen, it
## is brittle, and Shatter breaks it for good.
class Brittle extends Thermal:
	var size := Vector3(0.1, 2.6, 3.0)
	var broken := false
	var _body: StaticBody3D
	var _glass: StandardMaterial3D
	var _pane: MeshInstance3D
	var _shards: Node3D

	func _init() -> void:
		mass = 1.8
		drift = 0.05

	func _ready() -> void:
		if title == "something":
			title = "practice pane"
		anchor = Vector3(0, size.y * 0.5, 0)
		_body = Look.solid(self, size, Vector3(0, size.y / 2.0, 0))
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.15
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pane = Look.box(self, size * Vector3(0.5, 1.0, 1.0), Vector3(0, size.y / 2.0, 0), _glass)
		var iron := Look.surface(Look.paint(Color("3f3d49")), "iron")
		for side in [-1.0, 1.0]:
			Look.box(self, Vector3(0.18, size.y + 0.1, 0.14), Vector3(0, size.y / 2.0, side * size.z / 2.0), iron, Vector3(0, 0, 0.6 * side))
		Look.box(self, Vector3(0.18, 0.12, size.z + 0.2), Vector3(0, size.y + 0.04, 0), iron, Vector3(0.5, 0, 0))
		# What is left of it afterward, lying where it fell.
		_shards = Node3D.new()
		_shards.visible = false
		add_child(_shards)
		var ice := Look.glow(Color("d6ecf5", 0.8))
		for i in 14:
			var a := Look._chance(i, 3, 7, 0)
			var b := Look._chance(i, 5, 2, 1)
			Look.spike(_shards, 0.05 + 0.06 * absf(a), 0.25 + 0.3 * absf(b), Vector3(0.7 * a, 0.03, b * size.z * 0.5), ice, Vector3(84 + 10 * a, 170 * b, 0), 3)

	func takes(skill: String) -> bool:
		return skill == "shatter" and state == "frozen" and not broken

	func _break() -> void:
		broken = true
		live = false
		_body.queue_free()
		_pane.visible = false
		_shards.visible = true

	## Broken before anyone came in: nothing is sent.
	func put_broken() -> void:
		if not broken:
			_break()

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if skill != "shatter" or broken:
			return false
		if state != "frozen":
			Variations.emit_event("thing.held", {"name": title, "node": self})
			return false
		_break()
		Variations.emit_event("thing.broken", {"name": title, "node": self})
		return true

	func _process(_delta: float) -> void:
		var cold := clampf(-heat, 0.0, 1.0)
		_glass.albedo_color = Color("7fa6b8", 0.34).lerp(Color("e4f3fa", 0.92), cold)
		_glass.emission_enabled = heat > 0.05
		_glass.emission = Jewel.CITRINE
		_glass.emission_energy_multiplier = maxf(heat, 0.0) * 0.6


## A flask on a stand that wants to be kept at one warmth: anywhere from
## `low` to `high`. A brass band on its gauge marks where, a bead shows
## where it is now, and its lamp goes green while the two agree. It drifts
## back toward the room's warmth like anything else, so holding several at
## once means going round them, or a Steady. It sends `vessel.changed`
## {name, node, held} each time it comes into its band or leaves it.
class Vessel extends Thermal:
	var low := 0.4
	var high := 0.75
	var held := false
	## How much larger than a real flask it is built, so its gauge can be
	## read from across a room.
	var big := 1.6
	var _liquid: StandardMaterial3D
	var _bead: MeshInstance3D
	var _bulb: StandardMaterial3D
	var _ring: MeshInstance3D

	func _init() -> void:
		# Slow to move, so a hand has time to stop inside the band.
		mass = 2.5
		drift = 0.04

	func _ready() -> void:
		if title == "something":
			title = "flask"
		anchor = Vector3(0, 0.3 * big, 0)
		add_to_group("vessel")
		var iron := Look.surface(Look.paint(Color("3f3d49")), "iron")
		# A tripod, none of its legs quite the same length.
		for i in 3:
			var turn := TAU * i / 3.0 + 0.3
			Look.drum(self, 0.012, 0.014, 0.24 + 0.01 * i, Vector3(cos(turn) * 0.1, 0.11, sin(turn) * 0.1), iron, Vector3(rad_to_deg(sin(turn)) * 0.3, 0, rad_to_deg(-cos(turn)) * 0.3))
		Look.ring(self, 0.1, 0.012, Vector3(0, 0.23, 0), iron)
		_liquid = StandardMaterial3D.new()
		_liquid.roughness = 0.2
		_liquid.emission_enabled = true
		Look.turned(self, [Vector2(0.0, 0.0), Vector2(0.1, 0.01), Vector2(0.13, 0.08), Vector2(0.1, 0.16), Vector2(0.04, 0.2)], Vector3(0, 0.235, 0), _liquid, Vector3(1.0, 1.0, 0.94))
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color("cfe3ea", 0.28)
		glass.roughness = 0.1
		Look.turned(self, [Vector2(0.0, 0.0), Vector2(0.115, 0.0), Vector2(0.15, 0.09), Vector2(0.11, 0.19), Vector2(0.042, 0.25), Vector2(0.04, 0.42), Vector2(0.052, 0.44)], Vector3(0, 0.23, 0), glass, Vector3(1.0, 1.0, 0.95))
		# The gauge: a post beside the flask, cold at the foot and hot at
		# the top, with a brass sleeve where the flask belongs and a ring
		# that rides up and down to show where it is.
		var post := Vector3(0.27, 0.0, 0.0)
		Look.drum(self, 0.014, 0.018, 0.66, post + Vector3(0, 0.33, 0), Look.paint(Color("23212b")), Vector3(0, 0, 1.2))
		Look.drum(self, 0.05, 0.06, 0.02, post + Vector3(0, 0.01, 0), iron)
		Look.drum(self, 0.03, 0.03, 0.3 * (high - low), post + Vector3(0, 0.33 + 0.3 * (low + high) / 2.0, 0), Look.paint(Look.BRASS, false, 0.3))
		_bead = Look.ring(self, 0.05, 0.014, post + Vector3(0, 0.33, 0), Look.glow(Color.WHITE))
		_bulb = Look.glow(Jewel.CITRINE)
		Look.ball(self, Vector3.ONE * 0.04, post + Vector3(0, 0.7, 0), _bulb)
		_ring = Look.ring(self, 0.22, 0.01, Vector3(0, 0.36, 0), Look.glow(Color(Jewel.AMETHYST, 0.8)))
		_ring.visible = false
		scale = Vector3.ONE * big

	func _tick(_delta: float) -> void:
		var now := heat >= low and heat <= high
		if now != held:
			held = now
			_bulb.albedo_color = Jewel.EMERALD if held else Jewel.CITRINE
			Variations.emit_event("vessel.changed", {"name": title, "node": self, "held": held})

	func _process(_delta: float) -> void:
		_bead.position.y = 0.33 + 0.3 * heat
		(_bead.material_override as StandardMaterial3D).albedo_color = glow_colour() if absf(heat) > 0.05 else Color("d8d2e6")
		_liquid.albedo_color = Color("6f7f8c").lerp(glow_colour(), clampf(absf(heat) * 2.0, 0.0, 1.0))
		_liquid.emission = glow_colour()
		_liquid.emission_energy_multiplier = 0.2 + absf(heat) * 1.4
		_ring.visible = steadied > 0.0
		_ring.rotation.y += 0.02


## A handwheel on a pipe. Warm it until it is hot and it opens; freeze it
## and it shuts. In between it stays however it was left. Its lamp is
## green while it is open, and it sends `valve.changed` {name, node, open}
## each time it changes.
class Valve extends Thermal:
	var open := false
	var _skeleton: Skeleton3D
	var _bulb: StandardMaterial3D
	var _halo: MeshInstance3D
	var _turn := 0.0

	func _ready() -> void:
		if title == "something":
			title = "valve"
		mass = 1.3
		drift = 0.25
		add_to_group("valve")
		var iron := Look.surface(Look.paint(Color("3f3d49")), "iron")
		# The body of the valve, a flange each side, and the stem.
		Look.hewn(self, [[-0.2, 0.16, 0.16], [-0.1, 0.2, 0.19], [0.1, 0.19, 0.2], [0.2, 0.16, 0.16]], Vector3.ZERO, iron, 6, 0.2, Vector3(0, 0, 90))
		for side in [-0.24, 0.24]:
			Look.drum(self, 0.22, 0.22, 0.05, Vector3(side, 0, 0), iron, Vector3(0, 0, 90 + 20.0 * side))
		Look.drum(self, 0.035, 0.04, 0.3, Vector3(0, 0, 0.3), Look.paint(Look.BRASS, false, 0.3), Vector3(90, 0, 0))
		_skeleton = Skeleton3D.new()
		_skeleton.position = Vector3(0, 0, 0.46)
		add_child(_skeleton)
		_skeleton.add_bone("wheel")
		_skeleton.reset_bone_poses()
		var red := Look.tone(Jewel.RUBY.darkened(0.25), true)
		var made := Body.new()
		# A rim of eight short lengths, none of them the same, and four spokes.
		for i in 8:
			var a := TAU * i / 8.0
			var off := Look._chance(i, 4, 2, 6)
			made.box(Vector3(0.2 + 0.02 * off, 0.045, 0.05), Vector3(cos(a) * 0.24, sin(a) * 0.24, 0.006 * off), red, {0: 1.0}, Vector3(0, 0, rad_to_deg(a) + 90.0))
		for i in 2:
			made.box(Vector3(0.48, 0.035, 0.03), Vector3.ZERO, red.darkened(0.15), {0: 1.0}, Vector3(0, 0, 90.0 * i + 4.0))
		made.lump(Vector3(0.05, 0.05, 0.04), Vector3.ZERO, Color("b9832a"), {0: 1.0})
		made.rough(0.004, 7)
		made.skinned(_skeleton, Look.surface(Look.paint(Color.WHITE, true, 0.5, 0.008), "iron"))
		_bulb = Look.glow(Jewel.CITRINE)
		Look.ball(self, Vector3.ONE * 0.06, Vector3(0, 0.34, 0.1), _bulb)
		_halo = Look.ball(self, Vector3.ONE * 0.5, Vector3(0, 0, 0.3), Look.glow(Color(Jewel.AQUA, 0.0), true))
		_turn = 1.0 if open else 0.0

	func _crossed(now: String) -> void:
		var was := open
		if now == "hot":
			open = true
		elif now == "frozen":
			open = false
		if open != was:
			Variations.emit_event("valve.changed", {"name": title, "node": self, "open": open})

	## Sets it open or shut without anyone having cast on it.
	func put(to: bool) -> void:
		open = to
		heat = 0.0
		state = "ambient"

	func _process(delta: float) -> void:
		_turn = move_toward(_turn, 1.0 if open else 0.0, delta * 0.8)
		_skeleton.set_bone_pose_rotation(0, Quaternion(Vector3(0, 0, 1), _turn * TAU * 1.25))
		_bulb.albedo_color = Jewel.EMERALD if open else Jewel.CITRINE
		var tint := glow_colour()
		(_halo.material_override as StandardMaterial3D).albedo_color = Color(tint, clampf(absf(heat), 0.0, 1.0) * 0.4)


## A machine's panel, showing a code on its lamps: lit for a tap of Excite,
## dark-ringed for a tap of Draw. A student who can Write taps the code
## while aiming at it. Holding Excite or Draw on it does nothing much.
class Keypad extends Thermal:
	var bits := "EDDE"
	var done := false
	var _lamps: Array[MeshInstance3D] = []

	func _ready() -> void:
		title = "door panel"
		mass = 40.0
		anchor = Vector3(0, 1.25, 0)
		var iron := Look.surface(Look.paint(Color("3f3d49")), "iron")
		Look.box(self, Vector3(0.14, 1.0, 0.14), Vector3(0, 0.5, 0), iron, Vector3(0, 0, 1.5))
		Look.box(self, Vector3(0.16, 0.5, 0.2 + 0.2 * bits.length()), Vector3(0, 1.25, 0), iron, Vector3(-3, 0, 0))
		for i in bits.length():
			var z := (i - (bits.length() - 1) / 2.0) * 0.2
			var on := bits[i] == "E"
			_lamps.append(Look.ball(self, Vector3(0.05, 0.07, 0.07) if on else Vector3(0.03, 0.045, 0.045), Vector3(-0.09, 1.27, z), Look.glow(Jewel.CITRINE if on else Jewel.AQUA)))
			if not on:
				Look.ring(self, 0.07, 0.012, Vector3(-0.085, 1.27, z), Look.glow(Jewel.AQUA), Vector3(0, 0, 90))

	## What to tap, or "" once it has been written.
	func code() -> String:
		return "" if done else bits

	func takes(skill: String) -> bool:
		return skill == "write" and not done

	## Written before anyone came in: nothing is sent.
	func put_done() -> void:
		done = true
		live = false
		for lamp in _lamps:
			(lamp.material_override as StandardMaterial3D).albedo_color = Jewel.EMERALD

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if skill != "write" or done:
			return false
		put_done()
		Variations.emit_event("panel.written", {"name": title, "node": self})
		return true


## Bars across the way that sink into the floor while `open` is true and
## rise again when it is not. They wait for anyone, or any crate, standing
## in them. A gate that waits on something other than a plate can show
## it: `seals` red lamps along the top, one going out for each of `left`
## that is done, so the lock explains itself.
class Gate extends Node3D:
	var size := Vector3(0.16, 2.6, 3.0)
	var open := false
	## How many lamps the lock shows. 0: just the one bulb on the post.
	var seals := 0
	## How many of those are still lit.
	var left := 0:
		set(value):
			left = value
			_light_seals()
	var _lift := 0.0
	var _collider: CollisionShape3D
	var _skeleton: Skeleton3D
	var _bulb: StandardMaterial3D
	var _seal_lamps: Array = []

	func _ready() -> void:
		var body := Look.solid(self, size, Vector3(0, size.y / 2.0, 0))
		_collider = body.get_child(0)
		_skeleton = Skeleton3D.new()
		add_child(_skeleton)
		_skeleton.add_bone("bars")
		_skeleton.reset_bone_poses()
		var iron := Look.tone(Color("4a4856"), true)
		var made := Body.new()
		var count := int(size.z / 0.3)
		for i in count + 1:
			var z := -size.z / 2.0 + size.z * float(i) / float(count)
			var off := Look._chance(i, 9, 4, 0)
			made.facets([[0.0, 0.035, 0.035, iron, {0: 1.0}, z, 0.01 * off], [size.y * 0.5, 0.032, 0.036, iron, {0: 1.0}, z + 0.012 * off, 0.0], [size.y - 0.06, 0.035, 0.035, iron, {0: 1.0}, z, -0.008 * off], [size.y, 0.004, 0.004, iron, {0: 1.0}, z, 0.0]], Body.ring(5))
		for y in [0.25, size.y - 0.3]:
			made.slab(Vector3(0.09, 0.07, size.z), Vector3(0, y, 0), iron.darkened(0.15), {0: 1.0}, Vector3(0.6, 0, 0))
		made.rough(0.004, 5)
		made.skinned(_skeleton, Look.surface(Look.paint(Color.WHITE, true, 0.5, 0.008), "iron"))
		var post := Look.surface(Look.paint(Color("2b2a34")), "iron")
		for side in [-1.0, 1.0]:
			Look.box(self, Vector3(0.3, size.y + 0.3, 0.24), Vector3(0, (size.y + 0.3) / 2.0, side * (size.z / 2.0 + 0.12)), post, Vector3(0, 0, 0.8 * side))
		if Look.story():
			# Brass at the head and foot of each post, and a rail over the bars.
			var brass := Look.paint(Color("a57c42"))
			for side in [-1.0, 1.0]:
				for y in [0.12, size.y + 0.24]:
					Look.box(self, Vector3(0.36, 0.16, 0.3), Vector3(0, y, side * (size.z / 2.0 + 0.12)), brass)
				Look.box(self, Vector3(0.14, 0.1, 0.42), Vector3(0, size.y - 0.09, side * (size.z / 2.0 - 0.12)), post, Vector3(side * 45.0, 0, 0))
			Look.box(self, Vector3(0.2, 0.12, size.z), Vector3(0, size.y + 0.06, 0), brass)
		_bulb = Look.glow(Jewel.CITRINE)
		Look.ball(self, Vector3.ONE * 0.09, Vector3(0, size.y + 0.42, size.z / 2.0 + 0.12), _bulb)
		if seals > 0:
			# A plate on each face of the wall above the bars, with a lamp
			# for each thing the gate is waiting on.
			for face in [-1.0, 1.0]:
				Look.box(self, Vector3(0.05, 0.3, 0.3 * seals + 0.24), Vector3(face * 0.38, size.y + 0.36, 0), post, Vector3(0, 0, 1.2 * face))
			for i in seals:
				var lamp := Look.glow(Jewel.RUBY)
				for face in [-1.0, 1.0]:
					Look.ball(self, Vector3(0.08, 0.15, 0.15), Vector3(face * 0.42, size.y + 0.36, (i - (seals - 1) / 2.0) * 0.3), lamp)
				_seal_lamps.append(lamp)
			_light_seals()

	## Open already when the room is built, with no waiting for the bars.
	func put_open() -> void:
		open = true
		_lift = 1.0

	func _light_seals() -> void:
		for i in _seal_lamps.size():
			(_seal_lamps[i] as StandardMaterial3D).albedo_color = Jewel.RUBY if i < left else Color("2b2a34")

	func _physics_process(delta: float) -> void:
		var goal := 1.0 if open else 0.0
		if not open and _lift > 0.2:
			# Never rise through someone, or through a crate: bars that meet
			# something in their way stop where they are.
			for group in ["student", "block"]:
				for node: Node3D in get_tree().get_nodes_in_group(group):
					var gap := to_local(node.global_position)
					var half := 0.8 if group == "student" else 0.75
					if absf(gap.x) < half and absf(gap.z) < size.z / 2.0 + (0.4 if group == "student" else 0.6):
						goal = _lift
		_lift = move_toward(_lift, goal, delta * 1.3)
		_skeleton.set_bone_pose_position(0, Vector3(0, -_lift * (size.y + 0.05), 0))
		_collider.disabled = _lift > 0.75
		_bulb.albedo_color = Jewel.EMERALD if open else Jewel.CITRINE
