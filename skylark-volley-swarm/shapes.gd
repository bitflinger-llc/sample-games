extends RefCounted
## The shapes hornets fly in. Each is called by `send_flight` with the flight,
## the raider, how many and where. Each first draws its outline and an arrow,
## for a second or more, and leaves a way out: a gap, a door, a side.
##
## A hornet follows a path of points, or follows the kite. A lure draws it off
## either, and smoke makes it slow and harmless.

const WARN := 1.25


static func all() -> Dictionary:
	return {"ring": ring, "door": door, "spiral": spiral, "pincers": pincers, "vee": vee, "stream": stream}


## A ring round the kite that closes. The gap is the way out.
static func ring(f: RefCounted, kind: String, many: int, _x: float) -> void:
	var reach := clampf(f.W * 0.4, 210.0, 280.0)
	var centre: Vector2 = f.kite.clamp(Vector2(reach * 0.7, reach + 60.0), Vector2(f.W - reach * 0.7, f.H - reach * 0.75))
	# The gap is on the side with more room, a little up or down.
	var gap_at: float = (0.0 if centre.x < f.W * 0.5 else PI) + f.rng.randf_range(-0.5, 0.35) * (1.0 if centre.x < f.W * 0.5 else -1.0)
	var gap := deg_to_rad(82.0)
	var outline := PackedVector2Array()
	for i in 25:
		outline.append(centre + Vector2.from_angle(gap_at + gap * 0.5 + (TAU - gap) * i / 24.0) * reach)
	f.warn(outline, WARN + 0.25)
	f.warn(PackedVector2Array([centre + Vector2.from_angle(gap_at) * 70.0, centre + Vector2.from_angle(gap_at) * (reach + 60.0)]), WARN + 0.8, false, false)
	many = maxi(many, 10)
	for i in many:
		var out := Vector2.from_angle(gap_at + gap * 0.5 + (TAU - gap) * (i + 0.5) / many)
		_send(f, kind, [centre + out * reach, centre + out * 34.0, centre + Vector2(out.x * 120.0, -f.H)], 0.42, WARN)


## A wall from one side with a door in it. Being over or under the door is
## being in the wall.
static func door(f: RefCounted, kind: String, _many: int, x: float) -> void:
	var left := x < 0.5
	var at: float = clampf(f.kite.y / f.H + f.rng.randf_range(0.1, 0.2) * (1.0 if f.rng.randf() < 0.5 else -1.0), 0.32, 0.8) * f.H
	var half := 108.0 if f.H > f.W else 122.0
	var edge: float = 24.0 if left else f.W - 24.0
	var way := Vector2.RIGHT if left else Vector2.LEFT
	f.warn(PackedVector2Array([Vector2(edge, 90.0), Vector2(edge, at - half), Vector2(edge, at - half) + way * 90.0]), WARN + 0.2)
	f.warn(PackedVector2Array([Vector2(edge, at + half) + way * 90.0, Vector2(edge, at + half), Vector2(edge, f.H - 70.0)]), WARN + 0.2)
	f.warn(PackedVector2Array([Vector2(edge, at), Vector2(f.W - edge, at)]), WARN + 1.4, false, false)
	f.arrow(Vector2(0.0 if left else f.W, at), way, WARN)
	var y := 110.0
	while y < f.H - 74.0:
		if absf(y - at) > half:
			_send(f, kind, [Vector2(-20.0 if left else f.W + 20.0, y), Vector2(f.W + 40.0 if left else -40.0, y)], 0.8, WARN)
		y += 44.0


## Round and round, and nearer. The middle is quiet until the end.
static func spiral(f: RefCounted, kind: String, many: int, x: float) -> void:
	var centre := Vector2(f.across(clampf(x, 0.3, 0.7)), f.H * 0.56)
	var turn := 1.0 if x < 0.5 else -1.0
	var path := []
	var outline := PackedVector2Array()
	for i in 34:
		var part := i / 33.0
		var reach := lerpf(minf(f.W * 0.62, 460.0), 118.0, part)
		var at := centre + Vector2.from_angle(-PI * 0.5 + turn * part * TAU * 2.1) * reach
		path.append(at)
		outline.append(at)
	path[0].y = -40.0
	path.append(Vector2(centre.x + turn * 200.0, -80.0))
	f.warn(outline, WARN + 0.3)
	f.arrow(Vector2(path[0].x, 60.0), Vector2.DOWN, WARN)
	# The middle stays marked until the last of them has gone by.
	var long := 0.0
	for i in range(1, path.size()):
		long += path[i].distance_to(path[i - 1])
	var lasts := long / (speed_of(f, float(f.facts_of(kind).speed)) * 1.35) + many * 0.17
	f.warn(PackedVector2Array([centre + Vector2(0, -44), centre + Vector2(44, 0), centre + Vector2(0, 44), centre + Vector2(-44, 0)]), WARN + lasts - 0.6, true, false)
	for i in maxi(many, 6):
		_send(f, kind, path, 1.35, WARN + i * 0.17)


## Two files that go down the sides, meet where the kite was, and climb. Low
## and to the side is the way out.
static func pincers(f: RefCounted, kind: String, many: int, _x: float) -> void:
	var meet := Vector2(clampf(f.kite.x, f.W * 0.22, f.W * 0.78), clampf(f.kite.y, f.H * 0.45, f.H - 170.0))
	for side: float in [-1.0, 1.0]:
		var edge: float = 34.0 if side < 0.0 else f.W - 34.0
		var path := [Vector2(edge, -30.0), Vector2(edge, meet.y - 190.0)]
		for i in 7:
			var part := (i + 1) / 7.0
			path.append(Vector2(lerpf(edge, meet.x, part), meet.y - 190.0 * (1.0 - sin(part * PI * 0.5))))
		path.append(Vector2(meet.x + side * 26.0, -60.0))
		f.warn(PackedVector2Array(path.slice(0, 9)), WARN + 0.5)
		f.arrow(Vector2(edge, 60.0), Vector2.DOWN, WARN)
		if (side < 0.0) == (meet.x > f.W * 0.5):
			f.warn(PackedVector2Array([meet, Vector2(lerpf(edge, meet.x, 0.42), minf(meet.y + 68.0, f.H - 95.0))]), WARN + 3.2, false, false)
		@warning_ignore("integer_division")
		for i in maxi(many / 2, 4):
			_send(f, kind, path, 1.25, WARN + i * 0.16)


## A wedge that dives for the lanterns. Only its leader can put one out.
static func vee(f: RefCounted, kind: String, many: int, x: float) -> void:
	many = clampi(many, 3, 11)
	var at: float = f.across(clampf(x, 0.2, 0.8))
	var gap := 42.0
	@warning_ignore("integer_division")
	var wide := (many / 2) * gap
	at = clampf(at, wide + 30.0, f.W - wide - 30.0)
	f.warn(PackedVector2Array([Vector2(at - wide - 20.0, 60.0), Vector2(at, 60.0 + wide * 0.9), Vector2(at + wide + 20.0, 60.0)]), WARN)
	for side: float in [-1.0, 1.0]:
		f.warn(PackedVector2Array([Vector2(at + side * (wide + 24.0), 60.0), Vector2(at + side * (wide + 24.0), f.H - 60.0)]), WARN)
	f.arrow(Vector2(at, 40.0), Vector2.DOWN, WARN)
	for i in many:
		@warning_ignore("integer_division")
		var k := (i + 1) / 2 * (1 if i % 2 == 1 else -1)
		_send(f, kind, [Vector2(at + k * gap, -30.0 - absf(k) * gap * 0.8), Vector2(at + k * gap, f.H - 30.0)], 1.55, WARN, {"leads": i == 0})


## A file that follows the kite for six seconds. Flown low, it finds the
## lanterns.
static func stream(f: RefCounted, kind: String, many: int, x: float) -> void:
	var left := x < 0.5
	var start := Vector2(-20.0 if left else f.W + 20.0, f.H * 0.2)
	var way := Vector2(1.0 if left else -1.0, 0.5).normalized()
	f.arrow(Vector2(0.0 if left else f.W, start.y), Vector2(way.x, 0.0), WARN)
	f.warn(PackedVector2Array([start + way * 50.0 + Vector2(0, -36), start + way * 190.0, start + way * 50.0 + Vector2(0, 36)]), WARN)
	for i in maxi(many, 4):
		f.spawn(kind, start, {"mind": _follow, "heading": way, "leads": true, "dims": false}, WARN + i * 0.24)


static func _send(f: RefCounted, kind: String, path: Array, pace: float, delay: float, more := {}) -> void:
	var made := {"mind": _along, "health": 2.0, "full": 2.0, "path": path, "leg": 1, "pace": pace, "dims": false}
	made.merge(more, true)
	f.spawn(kind, path[0], made, delay)


# ------------------------------------------------------------- what hornets think

## A lure or smoke changes a hornet's mind. True when the lure has it.
static func _taken(f: RefCounted, r: Dictionary, w: float) -> bool:
	r.soft = r.get("calm", 0.0) > f.clock
	if not f.spots.has("lure") or f.spots.lure.until < f.clock:
		if r.get("lured", false):
			# The lamp is out: it has lost its place, and goes home.
			r.at.y -= float(r.facts.speed) * 1.3 * f.fs * w
			return true
		return false
	var gap: Vector2 = f.spots.lure.at - r.at
	if gap.length() > f.spots.lure.reach and not r.get("lured", false):
		return false
	r.lured = true
	var way := gap.normalized() if gap.length() > 70.0 else gap.normalized().orthogonal()
	_go(f, r, way, 1.0, w)
	return true


## Hornets keep pace with the shots of the sky they are in, and are slower
## where there is less sky above the kite.
static func pace_of(f: RefCounted, r: Dictionary) -> float:
	return speed_of(f, float(r.facts.speed)) * (0.3 if r.soft else 1.0)


static func speed_of(f: RefCounted, speed: float) -> float:
	return speed * f.fs * f._shot_pace * (0.77 if f.W > f.H else 1.0)


static func _go(f: RefCounted, r: Dictionary, way: Vector2, pace: float, w: float) -> void:
	r.at += way * pace_of(f, r) * pace * w
	r.turn_to = way.angle() - PI * 0.5


static func _along(f: RefCounted, r: Dictionary, w: float) -> void:
	if _taken(f, r, w):
		return
	var to: Vector2 = r.path[r.leg]
	var step: float = pace_of(f, r) * r.pace * w
	r.turn_to = (to - r.at).angle() - PI * 0.5
	r.at = r.at.move_toward(to, step)
	if r.at.distance_to(to) < 3.0:
		r.leg += 1
		if r.leg >= r.path.size():
			r.gone = true
			if r.get("leads", false):
				f.lamp_out(r.at.x)


static func _follow(f: RefCounted, r: Dictionary, w: float) -> void:
	if _taken(f, r, w):
		return
	var pace := 0.92
	if r.age < 6.0:
		var turn: float = clampf(r.heading.angle_to(f.kite - r.at), -1.05 * w, 1.05 * w)
		r.heading = r.heading.rotated(turn)
	else:
		r.heading = r.heading.lerp(Vector2.UP, minf(1.0, 3.0 * w)).normalized()
		pace = 1.5
	_go(f, r, r.heading, pace, w)
	if r.at.y > f.H - 58.0:
		r.gone = true
		if not r.soft:
			f.lamp_out(r.at.x)


# -------------------------------------------------------------- the honey-lamps

## Throws a lamp ahead of the kite. Hornets leave their shape for it, and end
## up in the line of fire.
static func lure(f: RefCounted) -> void:
	f.spots["lure"] = {"at": Vector2(f.kite.x, maxf(f.kite.y - 330.0, 170.0)), "until": f.clock + 3.6, "reach": 2400.0, "colour": "ffb52e"}
	f.notes.append({"what": "bell", "at": f.spots.lure.at, "reach": 160.0})
	f._sound("bell")
	f.say("The lure is lit: hornets fly to it", 1.5)


## Smoke: hornets near the kite are slow and can't sting for a while.
static func smoke(f: RefCounted) -> void:
	var many := 0
	for r in f.raiders:
		if r.kind == "hornet" and r.at.distance_to(f.kite) < 380.0:
			r.calm = f.clock + 4.0
			many += 1
	f.notes.append({"what": "bell", "at": f.kite, "reach": 380.0})
	f._sound("shield")
	f.say("Smoke: %d hornet%s drowsy" % [many, " is" if many == 1 else "s are"], 1.5)
