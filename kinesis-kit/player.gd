extends CharacterBody3D
## The student the player walks around as, and the camera behind them.
##
## Movement runs on the physics step with one capsule, so a slow frame can't
## carry anyone through a wall. A jump is allowed for a moment after walking
## off a ledge, and one pressed just before landing still happens. Leaving
## the room's bounds by any route puts the student back at the door.

signal winded
## A slot button was pressed while the student was free to act: 0 or 1.
signal slot_pressed(index: int)

const Students := preload("res://layers/kinesis-kit/students.gd")
const Figure := preload("res://layers/kinesis-kit/figure.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Skills := preload("res://layers/kinesis-kit/skills.gd")

const COYOTE := 0.1
const ACCEL := 32.0
const AIR_ACCEL := 14.0
const ICE_ACCEL := 3.0
const MAX_FALL := 28.0
const STRAIN_CAP := 100.0
const REST := 0.8
## Focus looks again for a better target this often, in seconds, while
## nothing is being cast...
const RESCORE := 0.25
## ...and moves only when another scores this much better (lower).
const SWITCH := 0.75
## A target picked by hand (next, previous, a tap) is kept this long.
const PICKED_HOLD := 3.0
const SAFE := 1.0
const CHEST := Vector3(0, 1.2, 0)
## What blocks Kinesis: thick stone and running water sit on this layer.
const DENSE := 16
const CAMERA_BACK := 4.4
const CAMERA_UP := 1.55

var student: Dictionary = {}
var controls: CanvasLayer
var bounds := AABB(Vector3(-20, -2, -20), Vector3(40, 20, 40))
var entrance := Vector3.ZERO
## Which way the student and the camera face on arrival, in radians.
var entrance_yaw := 0.0
## Where to stand at first, if not at the door: a Vector3, and the way to face.
var start_at: Variant = null
var start_yaw := 0.0
var strain := 0.0
var target: Node3D
var casting := 0
var set_progress := 0.0
## True while a conversation or a fade has the student.
var locked := false
var camera: Camera3D
var yaw := 0.0
var pitch := -0.18

var _figure: Node3D
var _ring: MeshInstance3D
var _shell: MeshInstance3D
var _coyote := 0.0
var _rising := false
var _rest := 0.0
var _safe := 0.0
var _stun := 0.0
var _cast_on: Node3D
## Seconds until focus looks again for something better.
var _rescore := 0.0
## Seconds a target picked by hand is kept before focus may move on.
var _picked := 0.0
var _on_ice := false
var _close := false
var _looked := 0.0
## The last spell cast, and how long ago: {"id", "hit", "ago"}.
var last_skill := {"id": "", "hit": false, "ago": 99.0}
## The spells this student can use now. The game keeps it up to date.
var known: Array = []
## What is in the two slots, by id. "excite" and "draw" are held; anything
## else is pressed. The game keeps it up to date.
var slots: Array = ["excite", "draw"]
var _flash := 0.0
var _cool := 0.0
## Seconds a Ward will still wait for a knock, and a Hush will still last.
var warded := 0.0
var hushed := 0.0
var _flash_at := Vector3.ZERO


func _ready() -> void:
	add_to_group("student")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.2
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.66
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position = Vector3(0, 0.83, 0)
	add_child(collider)
	_figure = Figure.new()
	_figure.colours = student
	add_child(_figure)
	var torus := TorusMesh.new()
	torus.outer_radius = reach()
	torus.inner_radius = reach() - 0.05
	torus.rings = 96
	torus.ring_segments = 3
	_ring = Look.part(self, torus, Vector3(0, 0.03, 0), Look.glow(Color(Jewel.PEARL, 0.13)))
	_ring.scale.y = 0.02
	_shell = Look.ball(self, Vector3(0.75, 1.05, 0.75), Vector3(0, 0.95, 0), Look.glow(Color(Jewel.AQUA, 0.0), true))
	_shell.visible = false
	# A soft light goes with the student, so whatever they are doing can be
	# seen in the darkest corner of a room. It casts no shadow.
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.3, 0.6)
	glow.light_color = Color("f3e6d2")
	glow.light_energy = 1.6
	glow.omni_range = 9.0
	glow.omni_attenuation = 1.4
	add_child(glow)
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.1
	camera.top_level = true
	add_child(camera)
	position = entrance if start_at == null else start_at
	yaw = entrance_yaw if start_at == null else start_yaw
	_figure.rotation.y = yaw
	_place_camera(1.0)
	camera.make_current()


func chest() -> Vector3:
	return global_position + CHEST


func reach() -> float:
	return Students.reach(student)


## 0 to 1: how far through setting the routine the student is.
func set_fraction() -> float:
	var needed := Students.set_time(student)
	return 1.0 if needed <= 0.0 else clampf(set_progress / needed, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_safe = maxf(0.0, _safe - delta)
	_stun = maxf(0.0, _stun - delta)
	warded = maxf(0.0, warded - delta)
	hushed = maxf(0.0, hushed - delta)
	# A Ward shows as a pale shell and a Hush as a dim one, and each thins
	# as it runs out.
	_shell.visible = warded > 0.0 or hushed > 0.0
	if _shell.visible:
		var left := warded / Skills.WARD if warded > 0.0 else hushed / Skills.HUSH
		(_shell.material_override as StandardMaterial3D).albedo_color = Color(Jewel.AQUA if warded > 0.0 else Jewel.AMETHYST, 0.05 + 0.13 * left)
	var free := not locked and _stun <= 0.0
	_turn_camera(delta, free)
	var stick: Vector2 = controls.move if free else Vector2.ZERO
	var want := Basis(Vector3.UP, yaw) * Vector3(stick.x, 0, stick.y)
	var speed := float(Variations.rule("player.speed", 4.3))
	var accel := AIR_ACCEL
	if is_on_floor():
		accel = ICE_ACCEL if _on_ice else ACCEL
		_coyote = COYOTE
		_rising = false
	else:
		_coyote = maxf(0.0, _coyote - delta)
	if _stun <= 0.0:
		var flat := Vector3(velocity.x, 0, velocity.z).move_toward(want * speed, accel * delta)
		velocity.x = flat.x
		velocity.z = flat.z
	velocity.y = maxf(velocity.y - float(Variations.rule("world.gravity", 22.0)) * delta, -MAX_FALL)
	if free and _coyote > 0.0 and controls.take("jump"):
		velocity.y = float(Variations.rule("player.jump", 6.6))
		_coyote = 0.0
		_rising = true
	# Letting go early makes a short hop. Only once for each jump.
	if _rising and velocity.y > 0.0 and not controls.held("jump"):
		velocity.y *= 0.45
		_rising = false
	move_and_slide()
	_on_ice = false
	for puddle in get_tree().get_nodes_in_group("puddle"):
		if puddle.is_ice() and puddle.covers(global_position):
			_on_ice = true
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if flat_speed > 0.4 and _stun <= 0.0:
		_figure.rotation.y = lerp_angle(_figure.rotation.y, atan2(-velocity.x, -velocity.z), minf(1.0, 12.0 * delta))
	_figure.pace = clampf(flat_speed / maxf(speed, 0.1), 0.0, 1.2) if is_on_floor() else 0.0
	_figure.airborne = not is_on_floor()
	_figure.visible = not _close and (_safe <= 0.0 or int(_safe * 14.0) % 2 == 1)
	if not bounds.has_point(global_position):
		return_to_door()
	_cast(delta, free)
	_place_camera(minf(1.0, 14.0 * delta))


func _turn_camera(delta: float, free: bool) -> void:
	if not free:
		controls.take_look_drag()
		return
	var drag: Vector2 = controls.take_look_drag()
	var stick: Vector2 = controls.look
	if drag != Vector2.ZERO or stick != Vector2.ZERO:
		_looked = 0.0
	else:
		_looked += delta
	yaw -= stick.x * 2.4 * delta + drag.x * 0.006
	pitch = clampf(pitch - stick.y * 1.4 * delta - drag.y * 0.004, -0.95, 0.4)
	# Left alone for a moment, the camera swings round behind a student who
	# is walking sideways, so one thumb is enough to get about.
	if _looked > 1.0 and absf(controls.move.x) > 0.3:
		yaw -= controls.move.x * 0.9 * delta
	yaw = wrapf(yaw, -PI, PI)


func _place_camera(blend: float) -> void:
	var pivot := global_position + Vector3(0, CAMERA_UP, 0)
	var aim := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var wanted := pivot + aim * Vector3(0.55, 0.0, CAMERA_BACK)
	# Pull the camera in front of any wall between it and the student, so it
	# never sees through one.
	var query := PhysicsRayQueryParameters3D.create(pivot, wanted, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		wanted = pivot.lerp(hit.position, maxf(0.0, 1.0 - 0.3 / maxf(pivot.distance_to(hit.position), 0.31)))
	camera.global_position = camera.global_position.lerp(wanted, blend)
	# Backed against a wall, the camera ends up inside the student's head.
	# Better to see the room than the back of it.
	_close = camera.global_position.distance_to(pivot) < 0.55
	camera.global_basis = aim


func return_to_door() -> void:
	global_position = entrance
	velocity = Vector3.ZERO
	_stun = 0.0


## Shoves the student away from `from` and adds Strain, unless they were hit
## a moment ago.
func knock(from: Vector3, cost: float) -> void:
	if _safe > 0.0 or locked:
		return
	_safe = SAFE
	if warded > 0.0:
		# The Ward takes it, and is spent.
		warded = 0.0
		Variations.emit_event("ward.spent", {"student": str(student.get("id", ""))})
		return
	_stun = 0.28
	var away := global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	velocity = away * 5.5 + Vector3(0, 3.6, 0)
	add_strain(cost)


func add_strain(amount: float) -> void:
	strain = clampf(strain + amount, 0.0, STRAIN_CAP)
	if amount > 0.0:
		_rest = 0.0
	if strain >= STRAIN_CAP and not locked:
		winded.emit()


func _cast(delta: float, free: bool) -> void:
	var options := _in_reach()
	_rescore -= delta
	_picked = maxf(0.0, _picked - delta)
	if target != null and not options.has(target):
		target = null
	# Something behind the camera is out of view: let it go, unless it was
	# picked by hand a moment ago or is being worked on now.
	if target != null and casting == 0 and _picked <= 0.0 and camera.is_position_behind(target.anchor_point()):
		target = null
	if free:
		if controls.take("next"):
			_step(options, 1)
			_picked = PICKED_HOLD
		if controls.take("prev"):
			_step(options, -1)
			_picked = PICKED_HOLD
	if target == null and not options.is_empty():
		target = _best(options)
		_rescore = RESCORE
	elif target != null and casting == 0 and _picked <= 0.0 and _rescore <= 0.0:
		# Look again every so often, and move only to something clearly
		# better, so focus follows the player without flickering.
		_rescore = RESCORE
		var best := _best(options)
		if best != null and best != target and _score(best) < _score(target) * SWITCH:
			target = best
	var want := 0
	if free:
		for index in 2:
			if controls.held("slot_a" if index == 0 else "slot_b"):
				want += int(slots[index] == "excite") - int(slots[index] == "draw")
	_figure.aim = null
	last_skill.ago += delta
	_cool = maxf(0.0, _cool - delta)
	for index in 2:
		if controls.take("slot_a" if index == 0 else "slot_b") and free and _cool <= 0.0:
			_cool = Skills.COOLDOWN
			slot_pressed.emit(index)
	_flash = maxf(0.0, _flash - delta)
	if _flash > 0.0:
		_figure.aim = _flash_at
		_figure.charge = 1.0
	if want == 0 or target == null:
		casting = 0
		_cast_on = null
		set_progress = 0.0
		_rest += delta
		if _rest > REST:
			strain = maxf(0.0, strain - Students.recovery(student) * delta)
		return
	if want != casting or _cast_on != target:
		set_progress = 0.0
	casting = want
	_cast_on = target
	set_progress += delta
	_figure.aim = target.anchor_point()
	_figure.charge = 0.35 + 0.65 * set_fraction()
	_figure.charge_colour = Jewel.CITRINE if want > 0 else Jewel.AQUA
	var far := clampf(chest().distance_to(target.anchor_point()) / maxf(reach(), 0.1), 0.0, 1.0)
	var holding := set_progress >= Students.set_time(student)
	# The far edge of reach costs two and a half times as much and does half.
	add_strain(Students.strain_rate(student) * (1.0 + 1.5 * far * far) * (1.0 if holding else 0.5) * delta)
	if holding:
		# Reach is checked here, at the moment heat moves, not when aim began.
		target.apply(want * Students.power(student) * (1.0 - 0.5 * far * far) * delta)


## Casts the spell `id` at whatever is aimed at, or on the student for a
## spell that is its own target. Returns whether it landed on anything.
func cast_spell(id: String) -> bool:
	var skill: Dictionary = Skills.all().get(id, {})
	if skill.is_empty() or not known.has(id):
		return false
	var strength := clampf(Students.power(student) / 0.9, 0.6, 1.2)
	var hit := false
	if bool(skill.get("self", false)):
		hit = true
		_flash = 0.3
		_flash_at = chest() + Vector3(0, 0.6, 0)
		match id:
			"ward":
				warded = Skills.WARD
			"hush":
				hushed = Skills.HUSH
	else:
		# If what is aimed at can't take it, it lands on the nearest thing
		# in reach that can.
		if target == null or not is_instance_valid(target) or not target.takes(id):
			var able := _in_reach().filter(func(option: Node3D) -> bool: return option.takes(id))
			if not able.is_empty():
				target = _best(able)
		if target != null and is_instance_valid(target):
			_flash = 0.3
			_flash_at = target.anchor_point()
			_figure.charge_colour = Jewel.AMETHYST
			hit = target.struck(id, self, strength)
	# A spell that lands on nothing still costs half.
	add_strain(float(skill.get("strain", 10.0)) * (1.0 if hit else 0.5))
	last_skill = {"id": id, "hit": hit, "ago": 0.0}
	Variations.emit_event("skill.used", {"id": id, "student": str(student.get("id", "")), "target": target, "hit": hit})
	return hit


## Picks the live target nearest a point on the screen, if one is close.
func select_on_screen(point: Vector2) -> void:
	var nearest: Node3D = null
	var gap := 110.0
	for option in _in_reach():
		var at: Vector3 = option.anchor_point()
		if camera.is_position_behind(at):
			continue
		var d := camera.unproject_position(at).distance_to(point)
		if d < gap:
			gap = d
			nearest = option
	if nearest != null:
		target = nearest
		_picked = PICKED_HOLD


func _in_reach() -> Array:
	var found := []
	var from := chest()
	var limit := reach()
	var space := get_world_3d().direct_space_state
	for node in get_tree().get_nodes_in_group("thermal"):
		if not node.live or not node.is_inside_tree():
			continue
		var at: Vector3 = node.anchor_point()
		if from.distance_to(at) > limit:
			continue
		var query := PhysicsRayQueryParameters3D.create(from, at, DENSE)
		if not space.intersect_ray(query).is_empty():
			continue
		found.append(node)
	return found


func _best(options: Array) -> Node3D:
	var best: Node3D = null
	var score := INF
	for option in options:
		var s := _score(option)
		if s < score:
			score = s
			best = option
	return best


## How good a target `option` is: lower is better. Distance and angle
## together, so something close and a little to one side beats something
## far off dead ahead, and whatever fights back first.
func _score(option: Node3D) -> float:
	var offset: Vector3 = option.anchor_point() - chest()
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	var flat := Vector3(offset.x, 0.0, offset.z)
	var facing := flat.normalized().dot(ahead.normalized()) if flat.length() > 0.05 and ahead.length() > 0.05 else 1.0
	# Straight ahead counts as it is, square to one side nearly double,
	# right behind nearly triple: a smooth slope, not a cutoff.
	var s := offset.length() * (1.0 + 0.9 * (1.0 - facing))
	if option.has_method("threat") and option.threat():
		s *= 0.6
	return s


func _step(options: Array, by: int) -> void:
	if options.is_empty():
		return
	# Left to right as the camera sees them.
	var right := camera.global_basis.x
	var from := chest()
	options.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return (a.anchor_point() - from).dot(right) < (b.anchor_point() - from).dot(right))
	var at := options.find(target)
	target = options[posmod(at + by, options.size())] if at >= 0 else options[0]
