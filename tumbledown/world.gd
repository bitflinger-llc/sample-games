extends Node2D
## One Tumbledown board: the physics and the drawing, with no buttons or
## words. Everything sits in board units (a level is 1000 by 1000 unless it
## says otherwise), and the screen shows the board by moving the canvas layer
## it lives in, so turning a phone never moves a body.
##
## A level is a Dictionary:
##   name, hint, par           its name, a hint and the fewest taps it takes
##   balls: [[x, y], ...]      marbles; every one has to end up in a cup
##   cups:  [[x, y], ...]      cups, by the middle of the cup
##   one_each: true            each cup takes just one marble
##   parts: [{k, p, s, r, ...}, ...]
## Each part has a kind `k`, a place `p` [x, y], a size `s` [wide, tall] and
## a turn `r` in degrees. The kinds:
##   wall     stays put
##   prop     stays put until tapped away
##   plank    loose: it falls, tips and slides
##   brick    loose, and tapping takes it away
##   seesaw   a plank on a pin; `pin` moves the pin along it (-1 to 1)
##   flip     a ramp that tapping turns to `to` degrees and back; `pin` as above
##   bumper   a springy round post; `s` [across]
##   rock     a heavy loose ball; `s` [across]
##   gate     stays put until something rests on a pad with the same `tag`
##   pad      a floor strip: a marble, rock, plank or brick resting on it
##            opens the gates with its `tag`

signal tapped(taps: int)
signal solved(taps: int)
signal lost(reason: String)
signal gate_opened(tag: String)

const INK := Color("17141f")
const AMETHYST := Color("7b4fe0")
const AQUA := Color("2ee6c5")
const SAPPHIRE := Color("2f6bea")
const RUBY := Color("e3386b")
const CITRINE := Color("f6b93b")
const EMERALD := Color("12a87e")
const PEARL := Color("f0ecfa")
const CUP_WIDE := 150.0
const CUP_DEEP := 90.0
const QUIET_SPEED := 6.0
const TAPPABLE := ["prop", "brick", "flip"]

var level: Dictionary = {}
var size := Vector2(1000, 1000)
var taps := 0
var state := "play"            # play, solved or lost
var time := 0.0
var quiet_for := 0.0           # how long nothing has moved
var marble_size := 22.0
var marble_bounce := 0.2
var colours := {}
var pulse := 0.0
var endless := false           # marbles may leave without losing (for tools)
var picked := -1               # a part picked with the keys, ringed

var balls: Array[RigidBody2D] = []
var cups: Array[Vector2] = []
var parts: Array[Dictionary] = []   # {body, k, half, r, to, pin, tag, gone, round}
var pads: Array[Dictionary] = []    # {at, half, tag, held, done}
var _settled := 0.0
var _awake_for := 0.0
var _opened := {}


func colour(name: String, fallback: Color) -> Color:
	return Color(str(colours[name])) if colours.has(name) else fallback


## Builds the level. Call once, after adding the board to the tree.
func setup(new_level: Dictionary, rules := {}) -> void:
	level = new_level
	marble_size = float(rules.get("marble.size", 22.0))
	marble_bounce = float(rules.get("marble.bounce", 0.2))
	colours = rules.get("colours", {})
	if level.has("size"):
		size = Vector2(float(level.size[0]), float(level.size[1]))
	for row in level.get("parts", []):
		_add_part(row)
	for at in level.get("cups", []):
		_add_cup(Vector2(float(at[0]), float(at[1])))
	for at in level.get("balls", []):
		balls.append(_add_ball(Vector2(float(at[0]), float(at[1])), marble_size, marble_bounce, 1.0))
	queue_redraw()


# --- Building ----------------------------------------------------------------

func _rect(body: CollisionObject2D, wide: Vector2, offset := Vector2.ZERO) -> void:
	var shape := RectangleShape2D.new()
	shape.size = wide
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = offset
	body.add_child(collider)


func _circle(body: CollisionObject2D, radius: float) -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)


func _material(bounce: float, friction: float) -> PhysicsMaterial:
	var m := PhysicsMaterial.new()
	m.bounce = bounce
	m.friction = friction
	return m


func _loose(mass: float) -> RigidBody2D:
	var body := RigidBody2D.new()
	body.mass = maxf(0.05, mass)
	# A body at rest sleeps, so a stack stays put instead of creeping; but
	# taking away what it rests on does not wake it, so every change wakes
	# every body (wake_all).
	body.can_sleep = true
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	return body


func _add_part(row: Dictionary) -> void:
	var k := str(row.get("k", "wall"))
	var at := Vector2(float(row.p[0]), float(row.p[1]))
	var s: Array = row.get("s", [100, 20])
	var wide := Vector2(float(s[0]), float(s[1]) if s.size() > 1 else float(s[0]))
	var turn := deg_to_rad(float(row.get("r", 0.0)))
	var part := {"k": k, "half": wide / 2.0, "r": turn, "tag": str(row.get("tag", "")), "gone": false, "round": false, "pin": 0.0}
	var body: CollisionObject2D
	match k:
		"plank", "brick":
			body = _loose(wide.x * wide.y / 4000.0 * float(row.get("m", 1.0)))
			body.physics_material_override = _material(0.05, float(row.get("f", 0.7)))
			_rect(body, wide)
		"seesaw":
			var pin := clampf(float(row.get("pin", 0.0)), -1.0, 1.0)
			part.pin = pin
			var plank := _loose(wide.x * wide.y / 4000.0 * float(row.get("m", 1.0)))
			plank.physics_material_override = _material(0.05, 0.8)
			# The body sits on the pin, so it turns about it.
			_rect(plank, wide, Vector2(-pin * wide.x / 2.0, 0))
			plank.position = at + Vector2(pin * wide.x / 2.0, 0).rotated(turn)
			plank.rotation = turn
			plank.angular_damp = float(row.get("damp", 0.6))
			add_child(plank)
			var anchor := StaticBody2D.new()
			anchor.position = plank.position
			anchor.collision_layer = 0
			anchor.collision_mask = 0
			add_child(anchor)
			var joint := PinJoint2D.new()
			joint.position = plank.position
			add_child(joint)
			joint.node_a = joint.get_path_to(anchor)
			joint.node_b = joint.get_path_to(plank)
			joint.disable_collision = true
			part.body = plank
			part.anchor = plank.position
			parts.append(part)
			return
		"flip":
			var pin := clampf(float(row.get("pin", 0.0)), -1.0, 1.0)
			part.pin = pin
			part.to = deg_to_rad(float(row.get("to", -float(row.get("r", 0.0)))))
			part.up = false
			var moving := AnimatableBody2D.new()
			moving.sync_to_physics = true
			moving.physics_material_override = _material(0.1, 0.5)
			_rect(moving, wide, Vector2(-pin * wide.x / 2.0, 0))
			moving.position = at + Vector2(pin * wide.x / 2.0, 0).rotated(turn)
			moving.rotation = turn
			add_child(moving)
			part.body = moving
			part.want = turn
			parts.append(part)
			return
		"bumper":
			body = StaticBody2D.new()
			body.physics_material_override = _material(float(row.get("bounce", 0.85)), 0.2)
			_circle(body, wide.x / 2.0)
			part.round = true
		"rock":
			body = _loose(float(row.get("m", 3.0)))
			body.physics_material_override = _material(0.1, 0.6)
			_circle(body, wide.x / 2.0)
			body.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
			body.angular_damp = 2.0
			part.round = true
		"pad":
			body = StaticBody2D.new()
			body.physics_material_override = _material(0.0, 0.9)
			_rect(body, wide)
			pads.append({"at": at, "half": wide / 2.0, "r": turn, "tag": part.tag, "held": 0.0, "done": false})
		_:
			body = StaticBody2D.new()
			body.physics_material_override = _material(float(row.get("bounce", 0.1)), float(row.get("f", 0.6)))
			_rect(body, wide)
	body.position = at
	body.rotation = turn
	add_child(body)
	part.body = body
	parts.append(part)


func _add_cup(at: Vector2) -> void:
	cups.append(at)
	var cup := StaticBody2D.new()
	cup.physics_material_override = _material(0.0, 0.9)
	cup.position = at
	_rect(cup, Vector2(CUP_WIDE + 16.0, 16.0), Vector2(0, CUP_DEEP / 2.0))
	_rect(cup, Vector2(16.0, CUP_DEEP), Vector2(-CUP_WIDE / 2.0, 0))
	_rect(cup, Vector2(16.0, CUP_DEEP), Vector2(CUP_WIDE / 2.0, 0))
	add_child(cup)


func _add_ball(at: Vector2, radius: float, bounce: float, mass: float) -> RigidBody2D:
	var ball := _loose(mass)
	ball.physics_material_override = _material(bounce, 0.6)
	_circle(ball, radius)
	# Let it roll: the default spin damping stops a marble on a gentle slope.
	ball.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	ball.angular_damp = 0.1
	ball.position = at
	add_child(ball)
	return ball


# --- Tapping -----------------------------------------------------------------

## The parts a tap can change, in the order they were listed.
func tappables() -> Array[int]:
	var found: Array[int] = []
	for i in parts.size():
		if parts[i].k in TAPPABLE and not parts[i].gone:
			found.append(i)
	return found


## The part a tap at `point` (board units) means, or -1. A tap counts when it
## lands on a part or within `slack` of its edge; failing that, the nearest
## part within `reach` of the tap.
func part_at(point: Vector2, slack: float, reach: float) -> int:
	var best := -1
	var best_gap := INF
	for i in tappables():
		var gap := _gap(i, point)
		if gap <= maxf(slack, reach) and gap < best_gap:
			best = i
			best_gap = gap
	return best


## How far `point` is from the edge of a part (0 inside it).
func _gap(i: int, point: Vector2) -> float:
	var part: Dictionary = parts[i]
	var body: Node2D = part.body
	var local := body.transform.affine_inverse() * point
	local.x += part.pin * part.half.x
	var outside := Vector2(maxf(0.0, absf(local.x) - part.half.x), maxf(0.0, absf(local.y) - part.half.y))
	return outside.length()


func tap(i: int) -> bool:
	if state != "play" or i < 0 or i >= parts.size() or parts[i].gone or not parts[i].k in TAPPABLE:
		return false
	var part: Dictionary = parts[i]
	if part.k == "flip":
		part.up = not part.up
		part.want = part.to if part.up else part.r
	else:
		part.gone = true
		part.body.queue_free()
	taps += 1
	quiet_for = 0.0
	wake_all()
	tapped.emit(taps)
	queue_redraw()
	return true


# --- Each step ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	time += delta
	if _awake_for > 0.0:
		_awake_for -= delta
		_wake()
	pulse += delta
	for part in parts:
		if part.k == "flip" and not part.gone:
			var body: AnimatableBody2D = part.body
			var step := 9.0 * delta
			if absf(body.rotation - part.want) > 0.0001:
				body.rotation = move_toward(body.rotation, part.want, step)
				wake_all()
	if state == "play":
		_check_pads(delta)
		_check(delta)
	var moving := false
	for part in parts:
		if part.gone or not is_instance_valid(part.body):
			continue
		if part.body is RigidBody2D:
			var rb: RigidBody2D = part.body
			if rb.linear_velocity.length() > QUIET_SPEED or absf(rb.angular_velocity) > 0.15:
				moving = true
		elif part.k == "flip" and absf(part.body.rotation - part.want) > 0.001:
			moving = true
	for ball in balls:
		if ball.linear_velocity.length() > QUIET_SPEED:
			moving = true
	quiet_for = 0.0 if moving else quiet_for + delta
	queue_redraw()


func _check_pads(delta: float) -> void:
	for pad in pads:
		if pad.done:
			continue
		var on := false
		for ball in balls + _weights():
			var local: Vector2 = (ball.position - pad.at).rotated(-pad.r)
			if absf(local.x) <= pad.half.x + 4.0 and local.y < 0.0 and local.y > -pad.half.y - 70.0:
				on = true
		pad.held = pad.held + delta if on else 0.0
		if pad.held > 0.25:
			pad.done = true
			_open(pad.tag)


## Everything loose that can weigh a pad down.
func _weights() -> Array:
	var found := []
	for part in parts:
		if part.k in ["rock", "plank", "brick"] and not part.gone:
			found.append(part.body)
	return found


## Wakes every loose body, after something they may rest on has changed,
## and keeps them awake for a moment: a body only just woken would otherwise
## fall asleep again before it had begun to move.
func wake_all() -> void:
	_awake_for = 0.6
	_wake()


func _wake() -> void:
	for ball in balls:
		ball.sleeping = false
	for part in parts:
		if not part.gone and part.body is RigidBody2D:
			part.body.sleeping = false


func _open(tag: String) -> void:
	_opened[tag] = true
	wake_all()
	for part in parts:
		if part.k == "gate" and part.tag == tag and not part.gone:
			part.gone = true
			part.body.queue_free()
	gate_opened.emit(tag)


func _check(delta: float) -> void:
	var all_in := true
	var used := {}
	for ball in balls:
		var at := ball.position
		if at.y > size.y + 120.0 or at.x < -120.0 or at.x > size.x + 120.0:
			if endless:
				all_in = false
				continue
			state = "lost"
			lost.emit("fell")
			return
		var cup := cup_of(at)
		if cup < 0 or ball.linear_velocity.length() > 40.0:
			all_in = false
		# In a level marked `one_each`, each cup takes one marble.
		if level.get("one_each", false) and used.has(cup):
			all_in = false
		used[cup] = true
	_settled = _settled + delta if all_in else 0.0
	if _settled > 0.6:
		state = "solved"
		solved.emit(taps)


func cup_of(at: Vector2) -> int:
	for i in cups.size():
		var d := at - cups[i]
		if absf(d.x) < CUP_WIDE / 2.0 - 4.0 and d.y > -CUP_DEEP / 2.0 - 6.0 and d.y < CUP_DEEP / 2.0:
			return i
	return -1


func is_quiet(for_seconds := 0.4) -> bool:
	return quiet_for >= for_seconds


# --- Drawing -----------------------------------------------------------------

func _slab(xf: Transform2D, half: Vector2, offset: Vector2, fill: Color, edge: Color, width: float) -> void:
	var a := xf * (offset + Vector2(-half.x, -half.y))
	var b := xf * (offset + Vector2(half.x, -half.y))
	var c := xf * (offset + Vector2(half.x, half.y))
	var d := xf * (offset + Vector2(-half.x, half.y))
	draw_colored_polygon(PackedVector2Array([a, b, c, d]), fill)
	# A lighter facet along the top edge, as cut stone catches light.
	var t := minf(half.y, 7.0) / maxf(1.0, half.y * 2.0)
	draw_colored_polygon(PackedVector2Array([a, b, b.lerp(c, t), a.lerp(d, t)]), fill.lightened(0.28))
	draw_polyline(PackedVector2Array([a, b, c, d, a]), edge, width)


func _draw() -> void:
	var glow := 0.5 + 0.5 * sin(pulse * 4.0)
	# The board: a deep panel with a faint dotted grid.
	draw_rect(Rect2(Vector2.ZERO, size), Color("1d1830"))
	for x in range(50, int(size.x), 100):
		for y in range(50, int(size.y), 100):
			draw_circle(Vector2(x, y), 2.0, Color(PEARL, 0.07))
	draw_rect(Rect2(Vector2.ZERO, size), Color(AMETHYST, 0.5), false, 4.0)
	for pad in pads:
		var xf := Transform2D(pad.r, pad.at)
		_slab(xf, pad.half, Vector2.ZERO, EMERALD if not pad.done else EMERALD.lightened(0.3), EMERALD.lightened(0.5), 2.0)
		var top: Vector2 = pad.at + Vector2(0, -pad.half.y - 26.0)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-12, -10), top + Vector2(12, -10), top + Vector2(0, 6)]), Color(EMERALD.lightened(0.4), 0.5 + 0.5 * (1.0 if pad.done else glow)))
	for part in parts:
		if part.gone or not is_instance_valid(part.body):
			continue
		var body: Node2D = part.body
		var xf := body.transform
		match part.k:
			"wall":
				_slab(xf, part.half, Vector2.ZERO, colour("wall", SAPPHIRE), SAPPHIRE.lightened(0.35), 2.0)
			"prop", "brick":
				var fill := colour("prop", RUBY)
				if part.k == "brick":
					fill = fill.darkened(0.08)
				_slab(xf, part.half, Vector2.ZERO, fill, PEARL.lerp(fill, 0.5 - 0.4 * glow), 3.0)
				# Two dots: this one can be tapped.
				var n := Vector2(minf(part.half.x * 0.5, 16.0), 0)
				draw_circle(xf * -n, 4.0, Color(PEARL, 0.85))
				draw_circle(xf * n, 4.0, Color(PEARL, 0.85))
			"plank":
				_slab(xf, part.half, Vector2.ZERO, colour("plank", AMETHYST), AMETHYST.lightened(0.4), 2.0)
			"seesaw":
				var stand: Vector2 = part.anchor
				draw_colored_polygon(PackedVector2Array([stand, stand + Vector2(-26, 46), stand + Vector2(26, 46)]), Color(SAPPHIRE, 0.7))
				_slab(xf, part.half, Vector2(-part.pin * part.half.x, 0), colour("plank", AMETHYST), AMETHYST.lightened(0.4), 2.0)
				draw_circle(body.position, 9.0, CITRINE)
			"flip":
				var fill := colour("prop", RUBY)
				# Where it will turn to, faintly.
				var other: float = part.r if part.up else part.to
				var ghost := Transform2D(other, body.position)
				_slab(ghost, part.half, Vector2(-part.pin * part.half.x, 0), Color(fill, 0.16), Color(PEARL, 0.25), 2.0)
				_slab(xf, part.half, Vector2(-part.pin * part.half.x, 0), fill, PEARL.lerp(fill, 0.5 - 0.4 * glow), 3.0)
				draw_circle(body.position, 10.0, PEARL)
				draw_circle(body.position, 5.0, fill.darkened(0.3))
			"bumper":
				draw_circle(body.position, part.half.x, EMERALD)
				draw_arc(body.position, part.half.x - 5.0, 0, TAU, 32, EMERALD.lightened(0.5), 4.0)
				draw_circle(body.position + Vector2(-part.half.x, -part.half.x) * 0.3, part.half.x * 0.25, Color(PEARL, 0.5))
			"rock":
				draw_circle(body.position, part.half.x, Color("4a3a78"))
				draw_arc(body.position, part.half.x, 0, TAU, 24, AMETHYST.lightened(0.3), 3.0)
				draw_line(body.position, body.position + Vector2.from_angle(body.rotation) * part.half.x, Color(PEARL, 0.35), 3.0)
			"gate":
				_slab(xf, part.half, Vector2.ZERO, Color(EMERALD, 0.35), EMERALD.lightened(0.4), 3.0)
				var long: float = maxf(part.half.x, part.half.y)
				var along := Vector2(1, 0) if part.half.x >= part.half.y else Vector2(0, 1)
				for j in range(-2, 3):
					var c := xf * (along * long * j * 0.4)
					draw_circle(c, 5.0, EMERALD.lightened(0.5))
			"pad":
				pass
			_:
				_slab(xf, part.half, Vector2.ZERO, SAPPHIRE, SAPPHIRE.lightened(0.35), 2.0)
	if picked >= 0 and picked < parts.size() and not parts[picked].gone and is_instance_valid(parts[picked].body):
		var p: Dictionary = parts[picked]
		var centre: Vector2 = p.body.transform * Vector2(-p.pin * p.half.x, 0)
		draw_arc(centre, maxf(p.half.x, p.half.y) + 18.0, 0, TAU, 40, CITRINE, 6.0)
	for i in cups.size():
		var at := cups[i]
		var lit := false
		for ball in balls:
			if cup_of(ball.position) == i:
				lit = true
		var c := colour("cup", AQUA)
		var w := CUP_WIDE / 2.0
		var h := CUP_DEEP / 2.0
		if lit:
			draw_rect(Rect2(at + Vector2(-w, -h), Vector2(CUP_WIDE, CUP_DEEP)), Color(c, 0.18))
		var rim := PackedVector2Array([at + Vector2(-w, -h), at + Vector2(-w, h), at + Vector2(w, h), at + Vector2(w, -h)])
		draw_polyline(rim, c, 16.0)
		draw_circle(at + Vector2(-w, -h), 8.0, c.lightened(0.3))
		draw_circle(at + Vector2(w, -h), 8.0, c.lightened(0.3))
	for ball in balls:
		var c := colour("marble", CITRINE)
		draw_circle(ball.position, marble_size, c)
		draw_circle(ball.position + Vector2(-marble_size, -marble_size) * 0.3, marble_size * 0.3, Color(PEARL, 0.7))
		draw_arc(ball.position, marble_size, 0, TAU, 28, c.darkened(0.3), 2.0)
