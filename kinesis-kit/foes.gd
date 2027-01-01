extends RefCounted
## What fights back: droids of three sizes and four temperaments, and
## other students. Nobody is ever badly hurt. A droid that has had enough
## shuts down where it stands, and a student sits down with a hand to
## their nose. The injury is implied, never drawn: no blood on any student,
## which keeps student fights inside PEGI 12. Machines that grab a student
## carry them, upright and apologising; they never pin or drag.

const Thermal := preload("res://layers/kinesis-kit/thermal.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")
const Figure := preload("res://layers/kinesis-kit/figure.gd")
const Robots := preload("res://layers/kinesis-kit/robots.gd")
const Sculpted := preload("res://layers/kinesis-kit/sculpted.gd")


## The part of a foe a student aims at. It hands every skill to its owner,
## and the HUD reads what the owner has left from `pips`.
class Core extends Thermal:
	var keeper: Node3D

	func struck(skill: String, by: Node3D, strength: float) -> bool:
		return keeper.struck(skill, by, strength)

	func takes(skill: String) -> bool:
		return keeper.takes(skill)

	func pips() -> Vector2i:
		return Vector2i(keeper.left, keeper.most)

	## Whether it means anything by it: a student's aim goes to these first.
	func threat() -> bool:
		return keeper.active and not keeper.down and str(keeper.get("temper")) != "calm"

	func apply(amount: float) -> void:
		if keeper.takes_heat():
			super.apply(amount)


## What droids and rivals share.
class Aid:
	## Whether anything solid lies between two places.
	static func blocked(node: Node3D, from: Vector3, to: Vector3) -> bool:
		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		return not node.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## A droid. `size` is small, medium or large: the small are quick and
## light, the large slow, armoured and too heavy to shove. `temper` is how
## it behaves: a `guard` keeps a post and chases whoever comes near it, a
## `patrol` walks a beat and chases what it sees, a `hunter` comes for the
## student from anywhere, and a `calm` one never attacks at all. `intent`
## is what it does when it reaches someone: `tag` knocks them back for
## Strain, `eject` puts them back at the door.
##
## What works on it: Spark stops it for a moment and costs it a pip, once
## per stop. Push and Pull shove it, and it loses a pip if it hits a wall.
## Held Draw freezes it where it stands, and Shatter on a frozen droid
## costs it two. Held Excite makes it vent, which costs it one. A large
## droid shrugs off Spark and can't be shoved: freeze it, then Shatter.
## At no pips it shuts down and sends `droid.down`.
class Droid extends Node3D:
	const SIZES := {
		"small": {"pips": 2, "speed": 3.3, "tall": 0.82, "wide": 0.36, "hit": 8.0, "mass": 0.7, "shove": 7.0, "armour": false},
		"medium": {"pips": 3, "speed": 2.6, "tall": 1.72, "wide": 0.44, "hit": 12.0, "mass": 1.1, "shove": 5.0, "armour": false},
		"large": {"pips": 4, "speed": 1.7, "tall": 2.45, "wide": 0.8, "hit": 18.0, "mass": 1.7, "shove": 0.0, "armour": true},
	}
	const BANDS := {"guard": "c9a227", "patrol": "7b4fe0", "hunter": "b3263c", "calm": "12a87e"}

	var size := "medium"
	var temper := "guard"
	var intent := "tag"
	var title := "drill droid"
	## A patrol's beat. A guard's post is where it was put.
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	## How far it sees, and how far from its post a guard will go.
	var sight := 7.5
	var leash := 8.0
	## Where it may go. Left empty, anywhere.
	var yard := AABB()
	## Finds people by their heat, so anything warm enough draws it off:
	## see `Lure` in gear.gd.
	var by_heat := false
	## Knows people by face and heat, so a Glaze makes a stranger of anyone.
	var by_face := false
	## While false it stands idle and can't be hurt: a drill not begun.
	var active := true
	var colour := Color("56646e")
	var left := 3
	var most := 3
	var down := false
	var stunned := 0.0
	var seized := false
	var core: Node3D

	var _d: Dictionary = {}
	var _post := Vector3.ZERO
	var _toward := true
	var _slide := Vector3.ZERO
	var _rest := 0.0
	## After it reaches someone it goes back to what it was doing for a
	## while, so nobody is ever pinned in a corner.
	var _bored := 0.0
	var _chase := 0.0
	var _slump := 0.0
	var _flash := 0.0
	var _lens: StandardMaterial3D
	var _skeleton: Skeleton3D
	var _at: Array[Vector3] = []
	var _words := ""
	var _words_left := 0.0

	func _ready() -> void:
		# Ushers and droids answer to the same things: `usher.say` reaches
		# whichever is nearest.
		add_to_group("usher")
		add_to_group("droid")
		_d = SIZES.get(size, SIZES.medium)
		most = int(_d.pips)
		left = most
		_post = position
		core = Core.new()
		core.keeper = self
		core.title = title
		core.mass = float(_d.mass)
		core.drift = 0.07
		core.position = Vector3(0, float(_d.tall) * 0.62, 0)
		core.state_changed.connect(_core_changed)
		add_child(core)
		_lens = Look.glow(Jewel.AQUA)
		_build()

	func say(text: String, seconds := 4.5) -> void:
		_words = text
		_words_left = seconds

	## What it is saying, for the screen to show: {text, who, at}, or {}.
	func words() -> Dictionary:
		return {"text": _words, "who": title, "at": global_position + Vector3(0, height() + 0.3, 0)} if _words_left > 0.0 else {}

	func height() -> float:
		return float(_d.tall)

	func takes_heat() -> bool:
		return active and not down

	func _core_changed(_target: Node3D, now: String) -> void:
		if now == "hot" and not down:
			# It dumps the heat through its vents and has to stop to do it.
			core.heat = 0.0
			core.state = "ambient"
			stunned = maxf(stunned, 2.0)
			hurt(1, "vent")

	func takes(skill: String) -> bool:
		if down or not active:
			return false
		match skill:
			"spark":
				return stunned <= 0.0
			"push", "pull":
				return float(_d.shove) > 0.0
			"shatter":
				return seized
		return false

	func struck(skill: String, by: Node3D, strength: float) -> bool:
		if down or not active:
			return false
		match skill:
			"spark":
				if stunned > 0.0:
					return false
				stunned = (1.2 if bool(_d.armour) else 2.6) * strength
				if not bool(_d.armour):
					hurt(1, "spark")
				return true
			"push", "pull":
				if float(_d.shove) <= 0.0:
					return false
				var away := global_position - by.global_position
				away.y = 0.0
				away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
				_slide = (away if skill == "push" else -away) * float(_d.shove) * strength
				stunned = maxf(stunned, 0.7)
				return true
			"shatter":
				if not seized:
					return false
				core.heat = 0.0
				core.state = "ambient"
				seized = false
				stunned = 1.0
				hurt(2, "shatter")
				return true
		return false

	## Shut down before anyone came in: nothing is sent.
	func put_down() -> void:
		left = 0
		down = true
		core.live = false

	func hurt(pips: int, how: String) -> void:
		left = maxi(0, left - pips)
		_flash = 0.35
		Variations.emit_event("droid.hurt", {"droid": self, "name": title, "left": left, "how": how})
		if left <= 0:
			down = true
			core.live = false
			Variations.emit_event("droid.down", {"droid": self, "name": title, "size": size})

	func _bone(bone_name: String, parent: int, at: Vector3) -> int:
		var index := _skeleton.add_bone(bone_name)
		_skeleton.set_bone_parent(index, parent)
		_skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, at - (_at[parent] if parent >= 0 else Vector3.ZERO)))
		_at.append(at)
		return index

	func _turn(bone: int, turn: Vector3) -> void:
		_skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(turn))

	## One mesh on five bones: a base, a body that leans, a head that
	## looks about and two arms that reach. Each size has its own shape,
	## and none of them is square or level. The band round the middle says
	## what temper it has.
	func _build() -> void:
		_skeleton = Skeleton3D.new()
		add_child(_skeleton)
		var tall := float(_d.tall)
		var wide := float(_d.wide)
		var shoulder_y := tall * (0.6 if size == "small" else 0.78)
		var reach := wide * (0.75 if size == "small" else 1.05)
		var base := _bone("base", -1, Vector3.ZERO)
		var torso := _bone("torso", base, Vector3(0, tall * 0.26, 0))
		var head := _bone("head", torso, Vector3(0, tall * (0.72 if size == "small" else 0.86), 0))
		var arm_a := _bone("arm_a", torso, Vector3(-reach, shoulder_y, 0))
		var arm_b := _bone("arm_b", torso, Vector3(reach, shoulder_y, 0))
		_skeleton.reset_bone_poses()
		var shell := Look.tone(colour, true)
		var patch := shell.darkened(0.16)
		var dark := Look.tone(Color("2f2e38"), true)
		var steel := Look.tone(Look.STEEL, true)
		var band := Look.tone(Color(str(BANDS.get(temper, BANDS.guard))), true)
		var ink := Look.INK
		var body := Body.new()
		body.split = 0.1
		var on_base := {base: 1.0}
		var on_torso := {torso: 1.0}
		var on_head := {head: 1.0}
		var stripes := {"mark": 4, "other": band.darkened(0.4), "more": Vector2(3, 0)}
		if Look.story():
			_build_story(body, band, reach, shoulder_y, [base, torso, head, arm_a, arm_b])
			return
		match size:
			"small":
				# A low shell on three castors, like an upturned bowl that
				# has been dropped: one side sits lower than the other.
				var round := Body.ring(6, 0.2)
				for i in 3:
					var a := TAU * i / 3.0 + 0.4
					body.knob(Vector3.ONE * 0.07, Vector3(cos(a) * wide * 0.7, 0.07, sin(a) * wide * 0.7), dark, on_base, 5)
				body.facets([
					[0.1, wide * 0.85, wide * 0.9, dark, on_base], [0.17, wide * 1.02, wide * 1.05, ink, on_base, 0.0, 0.006], [0.24, wide, wide * 1.02, shell, on_base, 0.004, 0.0],
					[tall * 0.3, wide * 0.97, wide * 0.98, band, on_torso, 0.0, 0.008, stripes], [tall * 0.37, wide * 0.94, wide * 0.95, shell, on_torso, 0.006, 0.01],
					[tall * 0.52, wide * 0.78, wide * 0.8, patch, on_torso, 0.01, 0.012], [tall * 0.64, wide * 0.5, wide * 0.52, patch, on_torso, 0.012, 0.01], [tall * 0.7, wide * 0.2, wide * 0.2, steel, {torso: 0.5, head: 0.5}],
				], round)
				# An eye on a stalk, and two short prongs at the front.
				body.facets([[tall * 0.68, 0.05, 0.05, steel, on_head], [tall * 0.84, 0.045, 0.05, steel, on_head, -0.01, 0.004], [tall * 0.86, 0.11, 0.12, shell, on_head, -0.02, 0.0], [tall, 0.1, 0.11, patch, on_head, -0.02, 0.006], [tall + 0.03, 0.03, 0.03, patch, on_head, -0.02, 0.0]], Body.ring(5))
				for side in [-1.0, 1.0]:
					var arm: int = arm_a if side < 0.0 else arm_b
					body.knob(Vector3.ONE * 0.06, Vector3(reach * side, shoulder_y, 0), steel, {arm: 1.0}, 5)
					body.facets([[shoulder_y - 0.34, 0.012, 0.02, steel, {arm: 1.0}, 0.0, reach * side + 0.02 * side], [shoulder_y - 0.3, 0.035, 0.04, dark, {arm: 1.0}, 0.0, reach * side + 0.012 * side], [shoulder_y - 0.05, 0.03, 0.03, steel, {arm: 1.0}, 0.0, reach * side], [shoulder_y, 0.02, 0.02, steel, {arm: 1.0}, 0.0, reach * side]], Body.ring(4))
			"large":
				# A hauler: a tracked slab of a base, a barrel body, and
				# shoulders that hunch higher on one side.
				var square := Body.ring(4)
				var round := Body.ring(6, 0.3)
				body.facets([[0.04, wide * 1.25, wide * 1.5, dark, on_base], [0.14, wide * 1.3, wide * 1.56, ink, on_base, 0.0, 0.01], [0.42, wide * 1.28, wide * 1.52, dark, on_base, 0.01, 0.0, {"mark": 4, "other": Jewel.CITRINE.darkened(0.3), "more": Vector2(5, 0)}], [0.56, wide * 1.1, wide * 1.3, dark, on_base], [0.66, wide * 0.8, wide * 0.9, steel, on_base]], square)
				body.facets([
					[0.62, wide * 0.8, wide * 0.78, shell, on_torso], [0.9, wide * 0.95, wide * 0.9, shell, on_torso, 0.0, 0.01], [1.12, wide, wide * 0.94, band, on_torso, 0.01, 0.014, stripes],
					[1.22, wide, wide * 0.95, shell, on_torso, 0.012, 0.014], [1.6, wide * 1.06, wide * 0.98, patch, on_torso, -0.01, 0.02, {"mark": 1, "other": shell, "more": Vector2(0.2, 0)}], [1.92, wide * 1.12, wide * 0.92, patch, on_torso, -0.04, 0.03],
					[2.08, wide * 0.9, wide * 0.8, shell, on_torso, -0.05, 0.02], [2.16, wide * 0.4, wide * 0.4, steel, {torso: 0.5, head: 0.5}, -0.08, 0.0],
				], round)
				body.facets([[2.12, 0.2, 0.2, steel, on_head, -0.1, 0.0], [2.18, 0.3, 0.28, shell, on_head, -0.12, 0.01], [2.34, 0.31, 0.29, shell, on_head, -0.13, 0.014], [tall, 0.2, 0.2, patch, on_head, -0.1, 0.01], [tall + 0.03, 0.04, 0.04, patch, on_head, -0.1, 0.0]], Body.ring(6))
				for i in 4:
					body.slab(Vector3(0.36 - 0.03 * (i % 2), 0.02, 0.03), Vector3(0.01 * i, 1.36 + i * 0.05, -wide * 0.96 - 0.004 * i), ink, on_torso, Vector3(0, 0, 1.2 - i))
				for side in [-1.0, 1.0]:
					var arm: int = arm_a if side < 0.0 else arm_b
					var x: float = reach * side
					body.knob(Vector3(0.24, 0.26, 0.24), Vector3(x, shoulder_y + 0.03 * side, 0), patch, {arm: 1.0}, 6)
					body.facets([[0.52, 0.2, 0.17, dark, {arm: 1.0}, 0.0, x + 0.03 * side], [0.6, 0.22, 0.2, dark, {arm: 1.0}, 0.0, x + 0.03 * side], [0.82, 0.21, 0.19, dark, {arm: 1.0}, 0.0, x + 0.02 * side], [0.88, 0.13, 0.13, steel, {arm: 1.0}, 0.0, x + 0.02 * side], [1.3, 0.14, 0.14, shell, {arm: 1.0}, 0.0, x + 0.03 * side], [1.38, 0.17, 0.17, steel, {arm: 1.0}, 0.0, x + 0.02 * side], [shoulder_y, 0.15, 0.15, shell, {arm: 1.0}, 0.0, x]], Body.ring(6))
			_:
				# A warden: wheels under a skirt, a narrow waist, square
				# shoulders, and a head like a helmet set a little crooked.
				var round := Body.ring(7)
				for side in [-1.0, 1.0]:
					var axle := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.24 * side, 0.15, 0))
					body.facets([[-0.05, 0.14, 0.14, dark, on_base], [-0.035, 0.15, 0.15, dark, on_base], [0.035, 0.15 if side < 0.0 else 0.142, 0.15, steel, on_base], [0.055, 0.06, 0.06, steel, on_base]], Body.ring(6), axle)
				body.facets([[0.09, wide * 0.9, wide * 0.9, dark, on_base], [0.16, wide, wide, ink, on_base], [0.3, wide * 0.92, wide * 0.9, dark, on_base, 0.0, 0.008], [0.44, wide * 0.6, wide * 0.6, dark, on_base]], round)
				body.facets([
					[0.42, wide * 0.6, wide * 0.6, shell, on_torso], [0.62, wide * 0.5, wide * 0.5, shell, on_torso, 0.0, 0.006], [0.84, wide * 0.52, wide * 0.5, band, on_torso, 0.006, 0.008, stripes],
					[0.93, wide * 0.54, wide * 0.5, shell, on_torso, 0.008, 0.01], [1.2, wide * 0.84, wide * 0.6, shell, on_torso, 0.0, 0.006, {"mark": 1, "other": patch, "more": Vector2(0.2, 0)}], [1.36, wide * 0.98, wide * 0.64, patch, on_torso, -0.01, -0.01],
					[1.44, wide * 0.8, wide * 0.56, patch, on_torso, -0.01, -0.006], [1.5, 0.12, 0.12, steel, {torso: 0.5, head: 0.5}],
				], round)
				body.facets([[1.48, 0.14, 0.14, steel, on_head], [1.52, 0.2, 0.21, shell, on_head, 0.0, 0.006], [1.62, 0.215, 0.23, shell, on_head, -0.01, 0.012], [1.69, 0.18, 0.2, patch, on_head, -0.004, 0.014], [tall + 0.01, 0.05, 0.05, patch, on_head, 0.0, 0.01]], Body.ring(6))
				body.knob(Vector3(0.19, 0.06, 0.08), Vector3(0.008, 1.6, -0.19), ink, on_head, 6)
				for side in [-1.0, 1.0]:
					var arm: int = arm_a if side < 0.0 else arm_b
					var x: float = reach * side
					body.knob(Vector3.ONE * 0.09, Vector3(x, shoulder_y, 0), steel, {arm: 1.0}, 6)
					# A padded mitt: this one is built to shove, not to grip.
					body.facets([[0.6, 0.07, 0.06, dark, {arm: 1.0}, 0.0, x + 0.02 * side], [0.66, 0.1, 0.085, dark, {arm: 1.0}, 0.0, x + 0.02 * side], [0.8, 0.095, 0.08, dark, {arm: 1.0}, 0.0, x + 0.016 * side], [0.84, 0.045, 0.045, steel, {arm: 1.0}, 0.0, x + 0.016 * side], [1.08, 0.05, 0.05, shell, {arm: 1.0}, 0.0, x + 0.02 * side], [1.12, 0.06, 0.06, steel, {arm: 1.0}, 0.0, x + 0.012 * side], [shoulder_y, 0.05, 0.05, shell, {arm: 1.0}, 0.0, x]], Body.ring(6))
		body.rough(0.005 if size != "large" else 0.009, 13 + size.length())
		var material := Look.surface(Look.paint(Color.WHITE, true, 0.5, 0.01), "iron")
		material.set_shader_parameter("marks", 1.0)
		body.skinned(_skeleton, material)
		var eye := BoneAttachment3D.new()
		eye.bone_name = "head"
		_skeleton.add_child(eye)
		match size:
			"small":
				Look.ball(eye, Vector3(0.06, 0.06, 0.04), Vector3(0.0, tall * 0.21, -0.13), _lens)
			"large":
				Look.ball(eye, Vector3(0.16, 0.05, 0.04), Vector3(0.012, 0.16, -0.36), _lens)
			_:
				Look.ball(eye, Vector3(0.15, 0.035, 0.03), Vector3(0.008, 0.12, -0.215), _lens)
		_pose(0.0)

	## The same droid as a storybook toy: see robots.gd.
	func _build_story(body: Body, band: Color, reach: float, shoulder_y: float, bones: Array) -> void:
		body.split = 0.0
		var eyes: Array = []
		# Only the dressed drill hall's chaser, warden and hauler use the
		# authored models. The sweeper and other looks retain their meshes.
		if (size == "small" and temper == "hunter") or (size == "medium" and temper == "guard") or (size == "large" and temper == "calm"):
			var sculpt := Sculpted.skinned(_skeleton, size, band)
			if sculpt != null:
				Sculpted.contact(self, float(_d.wide))
				match size:
					"small":
						eyes = [Vector3(0, 0.548, -0.290), Vector3(0.031, 0.047, 0.015), 0.071]
					"large":
						eyes = [Vector3(0, 1.997, -0.594), Vector3(0.056, 0.086, 0.022), 0.135]
					_:
						eyes = [Vector3(0, 1.322, -0.355), Vector3(0.041, 0.074, 0.021), 0.094]
		if eyes.is_empty():
			eyes = Robots.build(body, size, temper, colour, band, float(_d.tall), float(_d.wide), reach, shoulder_y, bones)
			var material := Look.paint(Color.WHITE, true, 0.5)
			material.set_shader_parameter("marks", 1.0)
			body.skinned(_skeleton, material).layers = 3
		var eye := BoneAttachment3D.new()
		eye.bone_name = "head"
		_skeleton.add_child(eye)
		# Two smooth oval lenses: only a few extra triangles, and no shadow pass.
		var lens_mesh := SphereMesh.new()
		lens_mesh.radius = 1.0
		lens_mesh.height = 2.0
		lens_mesh.radial_segments = 16
		lens_mesh.rings = 8
		for side in [-1.0, 1.0]:
			var lens := Look.part(eye, lens_mesh, eyes[0] - _at[bones[2]] + Vector3(float(eyes[2]) * side, 0, 0), _lens, Vector3.ZERO, true)
			lens.scale = eyes[1]
			lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pose(0.0)

	func _pose(delta: float) -> void:
		var ease_in := 1.0 if delta <= 0.0 else 1.0 - exp(-5.0 * delta)
		_slump = lerpf(_slump, 1.0 if down or seized else 0.0, ease_in)
		var live := 1.0 - _slump
		var t := Time.get_ticks_msec() / 1000.0 + position.x
		var reel := sin(t * 34.0) * (1.0 if stunned > 0.0 and not down else 0.0)
		var shove := clampf(_slide.length() * 0.08, 0.0, 0.5)
		_turn(1, Vector3((-0.05 - 0.2 * _chase) * live - 0.3 * _slump * (1.0 if down else 0.3) + shove + reel * 0.03, sin(t * 1.3) * 0.08 * live * (1.0 - _chase), sin(t * 4.0) * 0.015 * live + reel * 0.04 + (0.07 if down else 0.0)))
		_turn(2, Vector3(-0.45 * _slump * (1.0 if down else 0.2) + 0.08 * _chase, sin(t * 0.8) * 0.6 * live * (1.0 - _chase) + reel * 0.2, reel * 0.12 + (0.2 if down else 0.0)))
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			_turn(3 + i, Vector3((0.12 + 1.15 * _chase + 0.1 * sin(t * 5.0 + i * 2.0) * _chase) * live + 0.03 * _slump - shove * 2.0, 0, (0.05 + 0.1 * _chase) * -side + reel * 0.1))

	func _warmest() -> Node3D:
		var best: Node3D = null
		for lure: Node3D in get_tree().get_nodes_in_group("lure"):
			if lure.warm and (not yard.has_volume() or yard.has_point(lure.global_position + Vector3(0, 0.5, 0))) and (best == null or lure.heat > best.heat):
				best = lure
		return best

	func _stranger(student: Node3D) -> bool:
		return by_face and student.under.has("glaze")

	## Moves by `step`, sliding along whatever it meets. Returns false if
	## it could not move at all.
	func _move(step: Vector3) -> bool:
		if step.length() < 0.0001:
			return true
		var wide := float(_d.wide)
		var from_at := global_position + Vector3(0, 0.35, 0)
		for attempt: Vector3 in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			if attempt.length() < 0.0001:
				continue
			var ahead := attempt.normalized() * (wide + attempt.length())
			if Aid.blocked(self, from_at, from_at + ahead):
				continue
			var next := position + attempt
			if yard.has_volume() and not yard.has_point(next + Vector3(0, 0.5, 0)):
				continue
			position = next
			return true
		return false

	func _physics_process(delta: float) -> void:
		_words_left = maxf(0.0, _words_left - delta)
		_flash = maxf(0.0, _flash - delta)
		_rest = maxf(0.0, _rest - delta)
		_bored = maxf(0.0, _bored - delta)
		stunned = maxf(0.0, stunned - delta)
		seized = core.state == "frozen" and not down
		var student := get_tree().get_first_node_in_group("student") as CharacterBody3D
		var chasing := false
		if down:
			_lens.albedo_color = Color("2a2a33")
		elif _flash > 0.0:
			_lens.albedo_color = Jewel.PEARL
		elif seized:
			_lens.albedo_color = Color("7fb7c9")
		# A shove carries it until something stops it. On ice it carries on.
		if _slide.length() > 0.2:
			var on_ice := false
			for puddle in get_tree().get_nodes_in_group("puddle"):
				if puddle.is_ice() and puddle.covers(global_position):
					on_ice = true
			var was := _slide.length()
			if not _move(_slide * delta) and was > 2.5 and not down:
				_slide = Vector3.ZERO
				stunned = maxf(stunned, 1.4)
				hurt(1, "slam")
			_slide = _slide.move_toward(Vector3.ZERO, (1.5 if on_ice else 9.0) * delta)
		elif active and not down and not seized and stunned <= 0.0 and _rest <= 0.0:
			var goal := _post
			var pace := 0.55
			if temper == "patrol" and from != to:
				goal = to if _toward else from
				if Vector2(goal.x - position.x, goal.z - position.z).length() < 0.2:
					_toward = not _toward
			var warm: Node3D = _warmest() if by_heat else null
			if warm != null:
				goal = warm.global_position
				pace = 1.0
				var apart := goal - global_position
				if Vector2(apart.x, apart.z).length() < float(_d.wide) + 1.1:
					# It has found what it was looking for, and asks it if it
					# feels all right.
					goal = position
			elif student != null and temper != "calm" and _bored <= 0.0 and not student.locked and student.hushed <= 0.0 and not _stranger(student):
				var gap := student.global_position - global_position
				var seen := gap.length() < sight and not Aid.blocked(self, global_position + Vector3(0, height() * 0.8, 0), student.global_position + Vector3(0, 1.2, 0))
				if temper == "hunter":
					seen = not yard.has_volume() or yard.has_point(student.global_position + Vector3(0, 0.5, 0))
				elif temper == "guard":
					seen = seen and student.global_position.distance_to(_post) < leash
				if seen:
					chasing = true
					goal = student.global_position
					pace = 1.0
			var step := goal - position
			step.y = 0.0
			if step.length() > 0.12:
				_move(step.normalized() * float(_d.speed) * pace * delta)
				rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), minf(1.0, 5.0 * delta))
		_chase = lerpf(_chase, 1.0 if chasing else 0.0, 1.0 - exp(-4.0 * delta))
		if not down and not seized and _flash <= 0.0:
			_lens.albedo_color = Jewel.CITRINE if stunned > 0.0 else (Jewel.RUBY if chasing else Jewel.AQUA)
		_pose(delta)
		# Reaching someone.
		if student != null and active and not down and not seized and stunned <= 0.0 and _bored <= 0.0 and temper != "calm" and student.hushed <= 0.0 and not _stranger(student):
			var gap := student.global_position - global_position
			if Vector2(gap.x, gap.z).length() < float(_d.wide) + 0.5 and absf(gap.y) < height():
				_rest = 0.8
				_bored = 3.5 if temper != "hunter" else 2.5
				if intent == "eject":
					student.add_strain(float(_d.hit))
					student.return_to_door()
				else:
					student.knock(global_position, float(_d.hit))
				Variations.emit_event("droid.reached", {"droid": self, "name": title, "intent": intent})


## Another student, squaring up. They circle, wind up where you can see it
## coming, and Push: a knock and some Strain, unless a Ward takes it or
## something solid is between you. Kinesis doesn't take hold on a person,
## so warming and chilling them does nothing, and the only thing that
## lands is a Push or a Pull. Each one that lands costs them a pip, and at
## none they sit down with a hand to their nose and send `rival.down`.
class Rival extends Node3D:
	var colours: Dictionary = {}
	var title := "someone"
	var left := 3
	var most := 3
	## Where they may go. Left empty, anywhere.
	var yard := AABB()
	## While false they stand and watch.
	var active := false
	var down := false
	## Strain a Push of theirs costs you.
	var hit := 14.0
	var every := 2.8
	var core: Node3D
	var figure: Node3D

	var _wind := 0.0
	var _until := 1.6
	var _reel := 0.0
	var _slide := Vector3.ZERO
	var _way := 1.0
	var _words := ""
	var _words_left := 0.0

	func _ready() -> void:
		add_to_group("rival")
		figure = Figure.new()
		figure.colours = colours
		add_child(figure)
		left = most
		core = Core.new()
		core.keeper = self
		core.title = title
		core.position = Vector3(0, 1.2, 0)
		core.live = false
		add_child(core)

	func say(text: String, seconds := 4.0) -> void:
		_words = text
		_words_left = seconds

	## What it is saying, for the screen to show: {text, who, at}, or {}.
	func words() -> Dictionary:
		return {"text": _words, "who": title, "at": global_position + Vector3(0, 2.0, 0)} if _words_left > 0.0 else {}

	func takes_heat() -> bool:
		return false

	## Starts the bout.
	func begin() -> void:
		active = true
		core.live = true
		figure.mood = "focus"

	func takes(skill: String) -> bool:
		return active and not down and _reel <= 0.0 and (skill == "push" or skill == "pull")

	func struck(skill: String, by: Node3D, strength: float) -> bool:
		if down or not active or (skill != "push" and skill != "pull"):
			return false
		if _reel > 0.0:
			return false
		var away := global_position - by.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
		_slide = (away if skill == "push" else -away) * 5.0 * strength
		_reel = 1.3
		# Catching them mid wind-up spoils it.
		_wind = 0.0
		_until = every
		left = maxi(0, left - 1)
		figure.mood = "shock"
		Variations.emit_event("rival.hurt", {"rival": self, "name": title, "left": left})
		if left <= 0:
			_sit()
			Variations.emit_event("rival.down", {"rival": self, "name": title})
		return true

	func _sit() -> void:
		down = true
		core.live = false
		figure.crouch = 1.0
		figure.mood = "sad"
		figure.aim = null

	## Beaten before anyone came in: nothing is sent.
	func put_down() -> void:
		left = 0
		_sit()

	func _move(step: Vector3) -> void:
		for attempt: Vector3 in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			if attempt.length() < 0.0001:
				continue
			var from_at := global_position + Vector3(0, 0.5, 0)
			if Aid.blocked(self, from_at, from_at + attempt.normalized() * (0.4 + attempt.length())):
				continue
			var next := position + attempt
			if yard.has_volume() and not yard.has_point(next + Vector3(0, 0.5, 0)):
				continue
			position = next
			return
		_way = -_way

	func _physics_process(delta: float) -> void:
		_words_left = maxf(0.0, _words_left - delta)
		_reel = maxf(0.0, _reel - delta)
		if _slide.length() > 0.1:
			_move(_slide * delta)
			_slide = _slide.move_toward(Vector3.ZERO, 10.0 * delta)
		var student := get_tree().get_first_node_in_group("student") as CharacterBody3D
		if student == null:
			return
		var gap := student.global_position - global_position
		gap.y = 0.0
		if down or not active:
			figure.aim = null
			return
		rotation.y = lerp_angle(rotation.y, atan2(-gap.x, -gap.z), minf(1.0, 8.0 * delta))
		figure.gaze = student.global_position + Vector3(0, 1.4, 0)
		if _reel > 0.0:
			figure.aim = null
			return
		if figure.mood == "shock":
			figure.mood = "focus"
		if _wind > 0.0:
			# The tell: the hand comes up and brightens for most of a second.
			_wind += delta
			figure.aim = student.global_position + Vector3(0, 1.2, 0)
			figure.charge = clampf(_wind / 0.8, 0.0, 1.0)
			figure.charge_colour = Jewel.CITRINE
			if _wind >= 0.8:
				_wind = 0.0
				_until = every
				figure.aim = null
				var clear := not Aid.blocked(self, global_position + Vector3(0, 1.2, 0), student.global_position + Vector3(0, 1.0, 0))
				if clear and gap.length() < 9.0 and not student.locked:
					student.knock(global_position, hit)
					Variations.emit_event("rival.pushed", {"rival": self, "name": title})
				elif not clear and not student.locked:
					Variations.emit_event("rival.blocked", {"rival": self, "name": title})
			return
		_until -= delta
		if _until <= 0.0:
			_wind = 0.001
			return
		# Circle at five metres or so, closing if you back off.
		var dir := gap.normalized() if gap.length() > 0.01 else Vector3.FORWARD
		var side := Vector3(-dir.z, 0, dir.x) * _way
		var step := side * 1.5 + dir * clampf(gap.length() - 5.0, -1.5, 2.0)
		_move(step * delta)
