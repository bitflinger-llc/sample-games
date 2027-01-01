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
## A target picked by hand (next, previous, a tap) is kept until it can't be
## reached, or has been behind the camera this long.
const PICKED_HOLD := 3.0
const SAFE := 1.0
const CHEST := Vector3(0, 1.2, 0)
## What blocks Kinesis: thick stone and running water sit on this layer.
const DENSE := 16
const CAMERA_BACK := 4.4
const CAMERA_UP := 1.55
const SHOULDER := 0.55
## Nearer than this, and the camera looks for somewhere better to be.
const NEAR := 1.5
## How much room the camera keeps round itself, in metres.
const LENS := 0.26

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
## True while the target is one the player chose, and focus leaves it be.
var picked := false
## The last thing worth saying about aiming, and how long it still shows.
var aim_note := {"text": "", "left": 0.0, "about": ""}
var _unseen := 0.0
## True once a hold has done what it was for. Nothing more is cast until
## the buttons are let go. A new student starts this way, so a button held
## through a swap or a door doesn't carry over.
var _spent := true
## True from the moment a hold has something to work on until it is let go.
var _working := false
var _on_ice := false
var _close := false
## How the camera is placed now, as `_weigh` takes it, and how many steps
## until it looks for a better way.
var _way: Array = []
var _think := 0
var _lens: PhysicsShapeQueryParameters3D
## What can be taken out of the camera's way: [{mesh, box, until}].
var _trim: Array = []
var _tidy := 0
var _outlined := false
var _through: StandardMaterial3D
var _tilt := 0.0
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
## Any other spell on this student that lasts, by id: the seconds left.
var under: Dictionary = {}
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
	glow.light_energy = 1.23 if Look.story() else 1.6
	glow.omni_range = 8.0 if Look.story() else 9.0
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


## Ends whatever is being cast. A button still down starts nothing more
## until it has been let go.
func stop_casting() -> void:
	casting = 0
	set_progress = 0.0
	_working = false
	_spent = true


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
	for id in under.keys():
		under[id] = float(under[id]) - delta
		if under[id] <= 0.0:
			under.erase(id)
	# A Ward shows as a pale shell and a Hush as a dim one, and each thins
	# as it runs out.
	_shell.visible = warded > 0.0 or hushed > 0.0 or under.has("glaze")
	if under.has("glaze") and warded <= 0.0 and hushed <= 0.0:
		(_shell.material_override as StandardMaterial3D).albedo_color = Color(Jewel.CITRINE, 0.05 + 0.1 * clampf(float(under.glaze) / 4.0, 0.0, 1.0))
	elif _shell.visible:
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
	# Not while they are working on something: it would swing out of view.
	if _looked > 1.0 and absf(controls.move.x) > 0.3 and not _working:
		yaw -= controls.move.x * 0.9 * delta
	yaw = wrapf(yaw, -PI, PI)


## Puts the camera behind the student, or in the nearest place to that from
## which they can be seen. What the player asked for comes first. When a wall,
## a beam or a corner is in the way, a few other places are weighed: higher,
## looking further down, over the other shoulder. See `_weigh`.
func _place_camera(blend: float) -> void:
	var first := blend >= 1.0
	var usual := _weigh(0.0, 0.0, SHOULDER)
	var best := usual
	if float(usual.cost) > 0.12:
		_think -= 1
		if first or _think <= 0 or _way.is_empty():
			_think = 5
			for rise in [0.0, 0.8, 1.6]:
				for down in [0.0, 0.35, 0.8]:
					for side in [SHOULDER, -SHOULDER]:
						var other := _weigh(rise, down, side)
						# Where it already is counts for something, or it
						# would go back and forth between two as good.
						if not _way.is_empty() and _way == [rise, down, side]:
							other.cost -= 0.25
						if other.cost < best.cost:
							best = other
			_way = best.way
		else:
			best = _weigh(_way[0], _way[1], _way[2])
	else:
		_way = usual.way
	var at: Vector3 = camera.global_position.lerp(best.at, blend)
	var pivot := global_position + Vector3(0, CAMERA_UP, 0)
	# On its way there it can cut a corner that the place it is going to
	# doesn't. A cut in the picture is better than the inside of a wall.
	var cut := first or (at.distance_to(best.at) > 0.05 and _clear(pivot, at) < 0.98)
	camera.global_position = best.at if cut else at
	# It turns as fast as it moves, or they drop out of the picture on the way.
	_tilt = float(best.tilt) if cut else move_toward(lerpf(_tilt, float(best.tilt), blend), float(best.tilt), 0.01)
	camera.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch - _tilt)
	_close = camera.global_position.distance_to(pivot) < 0.55
	_clear_view(first)


## Works out one place for the camera, and what is wrong with it: {at, tilt,
## cost, way}. `rise` lifts it straight up first, `down` turns it to look
## down that much more, and `side` is which shoulder it looks over.
func _weigh(rise: float, down: float, side: float) -> Dictionary:
	var pivot := global_position + Vector3(0, CAMERA_UP, 0)
	var from := pivot
	if rise > 0.0:
		from = pivot + Vector3(0, rise * _clear(pivot, pivot + Vector3(0, rise, 0)), 0)
	var to := from + Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, maxf(pitch - down, -1.35)) * Vector3(side, 0.0, CAMERA_BACK)
	var at := from.lerp(to, _clear(from, to))
	# Turned down just far enough that their head stays above the bottom edge.
	var off := at - (global_position + Vector3(0, 1.45, 0))
	var out := maxf(0.0, off.dot(Basis(Vector3.UP, yaw).z))
	var tilt := clampf(maxf(down, atan2(off.y, maxf(out, 0.01)) + pitch - 0.38), 0.0, 1.3) if rise + down > 0.0 or at.distance_to(pivot) < NEAR else 0.0
	var turn := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch - tilt), at)
	var lost := 0.0
	for height in [1.5, 1.0, 0.45]:
		var point := global_position + Vector3(0, height, 0)
		var seen := turn.affine_inverse() * point
		var edge := 0.56 * -seen.z
		if seen.z > -0.2 or absf(seen.y) > edge or absf(seen.x) > edge * 1.5 or _behind_wall(at, point):
			lost += 1.0
	var gap := at.distance_to(pivot)
	return {"at": at, "tilt": tilt, "way": [rise, down, side],
		"cost": (0.1 if lost == 1.0 else lost) + maxf(0.0, NEAR - gap) * 0.9 + (2.0 if gap < 0.75 else 0.0) + rise * 0.25 + down * 0.45 + (0.1 if side < 0.0 else 0.0)}


## How far from `from` toward `to` the camera can go, 0 to 1, with room
## round it: a lens that only just clears a corner still shows inside it.
func _clear(from: Vector3, to: Vector3) -> float:
	if _lens == null:
		_lens = PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = LENS
		_lens.shape = ball
		_lens.collision_mask = 1
	_lens.transform = Transform3D(Basis.IDENTITY, from)
	_lens.motion = to - from
	var went := get_world_3d().direct_space_state.cast_motion(_lens)
	return went[0] if went.size() > 0 else 1.0


func _behind_wall(from: Vector3, to: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


## Takes what can be walked through out of the way: people standing in front
## of the lens, and trimmings such as a curtain or a lintel. A wall is never
## taken away. If the student is behind one all the same, their outline
## shows through it.
func _clear_view(first: bool) -> void:
	var from := camera.global_position
	var to_you := global_position + Vector3(0, CAMERA_UP, 0) - from
	for figure: Node3D in get_tree().get_nodes_in_group("figure"):
		if figure == _figure:
			continue
		var offset := figure.global_position + Vector3(0, 1.2, 0) - from
		var along := clampf(offset.dot(to_you) / maxf(to_you.length_squared(), 0.01), 0.0, 1.0)
		var beside := offset - to_you * along
		var across := Vector2(beside.x, beside.z).length()
		figure.visible = not ((along < 0.85 and across < 0.5 and absf(beside.y) < 1.1) or (Vector2(offset.x, offset.z).length() < 0.9 and absf(offset.y) < 1.2))
	_tidy -= 1
	if _tidy > 0 and not first:
		return
	_tidy = 4
	if _trim.is_empty():
		_find_trim()
	var points := []
	var walled := 0
	for height in [1.5, 1.0, 0.45]:
		var point := global_position + Vector3(0, height, 0)
		points.append(from.lerp(point, 0.93))
		walled += int(_behind_wall(from, point))
	var right := camera.global_basis.x * 0.24
	for shoulder: Vector3 in [right, -right]:
		points.append(from.lerp(global_position + Vector3(0, 1.1, 0) + shoulder, 0.93))
	var now := Time.get_ticks_msec()
	for one in _trim:
		if not is_instance_valid(one.mesh):
			continue
		var box: AABB = one.box
		var beside := from.clamp(box.position, box.end) - from
		# Right at the lens, and not behind it, it would fill the picture.
		var blocks: bool = beside.length() < 0.22 or (beside.length() < 0.9 and beside.dot(-camera.global_basis.z) > 0.0)
		for point: Vector3 in points:
			blocks = blocks or box.intersects_segment(from, point) != null
		if blocks:
			one.until = now + 300
			one.mesh.visible = false
		elif one.until > 0 and now > one.until:
			one.until = 0
			one.mesh.visible = true
	_outline(walled >= 2)


## Everything in the room that is only there to be looked at.
func _find_trim() -> void:
	_trim = [{"mesh": null, "box": AABB(), "until": 0}]
	var room := get_parent()
	for mesh: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var glow := mesh.material_override as StandardMaterial3D
		if not mesh.visible or (glow != null and glow.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			continue
		var above: Node = mesh.get_parent()
		while above != room and above != null:
			if above is CollisionObject3D or above is Skeleton3D or above.is_in_group("figure") or above.is_in_group("usher") or above.is_in_group("thermal"):
				break
			above = above.get_parent()
		if above != room:
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		# Floorboards and anything else lying flat hides nobody.
		if box.end.y > global_position.y - 50.0 and box.size.y > 0.05:
			_trim.append({"mesh": mesh, "box": box, "until": 0})


func _outline(on: bool) -> void:
	if on == _outlined:
		return
	_outlined = on
	if _through == null:
		_through = StandardMaterial3D.new()
		_through.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_through.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_through.no_depth_test = true
		_through.albedo_color = Color(Jewel.AQUA, 0.5)
	for mesh: MeshInstance3D in _figure.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _through if on else null


## Puts back what was taken out of the way, for whoever is looked at next.
func _exit_tree() -> void:
	for one in _trim:
		if one.until > 0 and is_instance_valid(one.mesh):
			one.mesh.visible = true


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
	last_skill.ago += delta
	aim_note.left = maxf(0.0, float(aim_note.left) - delta)
	_cool = maxf(0.0, _cool - delta)
	_flash = maxf(0.0, _flash - delta)
	_figure.aim = _flash_at if _flash > 0.0 else null
	if _flash > 0.0:
		_figure.charge = 1.0
	var want := 0
	var pressing := false
	for index in 2:
		if slots[index] in ["excite", "draw"] and controls.held("slot_a" if index == 0 else "slot_b"):
			pressing = true
			want += int(slots[index] == "excite") - int(slots[index] == "draw")
	# A hold does one job on one thing. Once that has ended, or something
	# else has had the screen, letting go comes before starting another.
	if not pressing:
		_spent = false
		_working = false
	elif locked:
		_spent = true
	var options := _in_reach()
	if _working and not _spent:
		var why := _lost(_cast_on)
		if why != "":
			_say_aim(why, _cast_on)
			_spent = true
			_let_go()
	_look_for(delta, free, options)
	if not free or _spent:
		want = 0
	for index in 2:
		if controls.take("slot_a" if index == 0 else "slot_b") and free:
			if slots[index] in ["excite", "draw"]:
				if target == null:
					_say_nothing_here()
			elif _cool <= 0.0:
				_cool = Skills.COOLDOWN
				slot_pressed.emit(index)
				if not is_inside_tree() or locked:
					# What was cast has ended this student's turn.
					return
	if want == 0 or target == null:
		casting = 0
		set_progress = 0.0
		_rest += delta
		if _rest > REST:
			strain = maxf(0.0, strain - Students.recovery(student) * delta)
		return
	if want != casting:
		set_progress = 0.0
	casting = want
	_cast_on = target
	_working = true
	set_progress += delta
	_figure.aim = target.anchor_point()
	_figure.charge = 0.35 + 0.65 * set_fraction()
	_figure.charge_colour = Jewel.CITRINE if want > 0 else Jewel.AQUA
	var far := clampf(chest().distance_to(target.anchor_point()) / maxf(reach(), 0.1), 0.0, 1.0)
	var holding := set_progress >= Students.set_time(student)
	if holding:
		# Reach is checked every step, when heat moves, not when aim began.
		target.apply(want * Students.power(student) * (1.0 - 0.5 * far * far) * delta)
	# The far edge of reach costs two and a half times as much and does
	# half. This comes last: too much of it ends the student's turn.
	add_strain(Students.strain_rate(student) * (1.0 + 1.5 * far * far) * (1.0 if holding else 0.5) * delta)


## Chooses what is aimed at while nothing is being cast. A thing picked by
## hand is kept until it can't be reached, has been out of view for a while
## or something else is picked.
func _look_for(delta: float, free: bool, options: Array) -> void:
	if free:
		for by in [1, -1]:
			if controls.take("next" if by > 0 else "prev"):
				_step(options, by)
				picked = target != null
				_unseen = 0.0
				if _working and target != _cast_on:
					_spent = true
	if _working and not _spent:
		return
	_rescore -= delta
	if target != null and not options.has(target):
		if picked:
			_say_aim(_lost(target), target)
		_let_go()
	if target != null:
		_unseen = _unseen + delta if camera.is_position_behind(target.anchor_point()) else 0.0
		if _unseen > (PICKED_HOLD if picked else 0.0):
			_let_go()
	if picked:
		return
	if target == null and not options.is_empty():
		target = _best(options)
		_rescore = RESCORE
	elif target != null and _rescore <= 0.0:
		# Look again every so often, and move only to something clearly
		# better, so focus follows the player without flickering.
		_rescore = RESCORE
		var best := _best(options)
		if best != null and best != target and _score(best) < _score(target) * SWITCH:
			target = best


func _let_go() -> void:
	target = null
	picked = false
	_unseen = 0.0


## Why a cast at `thing` can't go on, or "" if it can.
func _lost(thing: Variant) -> String:
	if not is_instance_valid(thing) or not thing.is_inside_tree() or not thing.live:
		return "Target cleared"
	if chest().distance_to(thing.anchor_point()) > reach():
		return "Target out of range"
	return "Blocked" if _blocked(thing) else ""


## What to say to someone who casts at nothing.
func _say_nothing_here() -> void:
	for thing in get_tree().get_nodes_in_group("thermal"):
		if thing.live and thing.is_inside_tree() and not camera.is_position_behind(thing.anchor_point()):
			var gap := chest().distance_to(thing.anchor_point())
			if gap < reach() * 1.8:
				_say_aim("Blocked" if gap < reach() else "Move closer", thing)
				return
	_say_aim("Aim at an object")


## `about` is the thing it is said of, so its name is still there once it is
## no longer aimed at.
func _say_aim(text: String, about: Variant = null) -> void:
	aim_note = {"text": text, "left": 1.8, "about": str(about.title) if is_instance_valid(about) else ""}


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
			"trace":
				for hint in get_tree().get_nodes_in_group("hint"):
					hint.show_now()
		if float(skill.get("lasts", 0.0)) > 0.0:
			under[id] = float(skill.lasts)
	else:
		# If focus had settled on something that can't take it, it moves to
		# the nearest thing in reach that can. A thing the player picked is
		# what they meant, so it lands there or nowhere.
		if not is_instance_valid(target):
			_let_go()
		if not picked and (target == null or not target.takes(id)):
			var able := _in_reach().filter(func(option: Node3D) -> bool: return option.takes(id))
			if not able.is_empty():
				target = _best(able)
		if target != null and is_instance_valid(target):
			_flash = 0.3
			_flash_at = target.anchor_point()
			_figure.charge_colour = Jewel.AMETHYST
			hit = target.struck(id, self, strength)
			if not hit:
				_say_aim("%s can't affect this" % str(skill.get("name", id)), target)
		else:
			_say_nothing_here()
	# A spell that lands on nothing still costs half.
	last_skill = {"id": id, "hit": hit, "ago": 0.0}
	Variations.emit_event("skill.used", {"id": id, "student": str(student.get("id", "")), "target": target if is_instance_valid(target) else null, "hit": hit})
	add_strain(float(skill.get("strain", 10.0)) * (1.0 if hit else 0.5))
	return hit


## Picks the live target nearest a point on the screen, if one is close. If
## the nearest can't be reached from here, it says so instead.
func select_on_screen(point: Vector2) -> void:
	var nearest: Node3D = null
	var gap := 110.0
	for option in get_tree().get_nodes_in_group("thermal"):
		if not option.live or not option.is_inside_tree():
			continue
		var at: Vector3 = option.anchor_point()
		if camera.is_position_behind(at) or chest().distance_to(at) > reach() * 2.0:
			continue
		var d := camera.unproject_position(at).distance_to(point)
		if d < gap:
			gap = d
			nearest = option
	if nearest == null:
		return
	if chest().distance_to(nearest.anchor_point()) > reach():
		_say_aim("Move closer", nearest)
	elif _blocked(nearest):
		_say_aim("Blocked", nearest)
	else:
		if _working and nearest != _cast_on:
			_spent = true
		target = nearest
		picked = true
		_unseen = 0.0


func _in_reach() -> Array:
	var found := []
	var from := chest()
	var limit := reach()
	for node in get_tree().get_nodes_in_group("thermal"):
		if not node.live or not node.is_inside_tree():
			continue
		var at: Vector3 = node.anchor_point()
		if from.distance_to(at) > limit:
			continue
		if not _blocked(node):
			found.append(node)
	return found


func _blocked(thing: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(chest(), thing.anchor_point(), DENSE)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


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
