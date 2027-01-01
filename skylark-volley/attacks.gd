extends RefCounted
## What captains and guardians do. Each attack is a line of data: `do` says
## which, `tell` how long it is shown before it begins, and the rest how much of
## it there is. Every one of them leaves a way out, and shows it.
##
## A guardian goes in, rests, tells, attacks, and rests again. Each of its
## phases is one part of its health bar with attacks of its own.

const DOWN := PI * 0.5


## One raider's volley: `aim` (a single shot), `fan` or `ring`.
static func volley(f: RefCounted, fire: Dictionary, at: Vector2) -> void:
	var speed := float(fire.get("speed", 190.0))
	var to: float = (f.target(at, speed) - at).angle()
	match str(fire.get("do", "aim")):
		"fan":
			var n := int(fire.get("n", 3))
			var step := deg_to_rad(float(fire.get("spread", 40.0))) / maxf(n - 1, 1)
			for i in n:
				f.shoot(at, Vector2.from_angle(to + (i - (n - 1) * 0.5) * step) * speed)
		"ring":
			var n := int(fire.get("n", 10))
			for i in n:
				f.shoot(at, Vector2.from_angle(to + (i + 0.5) * TAU / n) * speed)
		_:
			f.shoot(at, Vector2.from_angle(to) * speed)


static func enter(f: RefCounted, b: Dictionary) -> void:
	b.shut = true
	b.state = "enter"
	b.time = 0.0
	b.phase = 0
	b.turn = 0
	b.act = {}
	b.sway = 0.0
	b.from = b.at
	b.dims = false
	_fill(f, b)


static func _fill(f: RefCounted, b: Dictionary) -> void:
	var part: Dictionary = b.boss.phases[b.phase]
	var most := float(part.health) * (0.85 if f.opts.get("gentle", false) else 1.0)
	b.health = most
	b.full = most
	# Its armour: raiders that circle it. Nothing hurts it until they are gone.
	b.armour = []
	var armour: Dictionary = part.get("armour", {})
	for i in int(armour.get("many", 0)):
		var one: Dictionary = f._add(str(armour.kind), b.at, {"mind": _circle, "of": b, "angle": i * TAU / int(armour.many), "reach": float(armour.get("reach", b.size + 50.0)), "spin": float(armour.get("spin", 0.5)), "dims": false, "calls": true})
		b.armour.append(one)


static func _circle(_f: RefCounted, r: Dictionary, w: float) -> void:
	if r.of.get("gone", false):
		r.gone = true
		return
	r.angle += float(r.spin) * w
	r.at = r.of.at + Vector2.from_angle(r.angle) * r.reach * minf(1.0, 0.3 + r.age * 0.6)


static func armoured(b: Dictionary) -> bool:
	return b.armour.any(func(r: Dictionary) -> bool: return not r.get("gone", false))


static func home_of(f: RefCounted, b: Dictionary) -> Vector2:
	var roam := float(b.boss.phases[b.phase].get("roam", b.boss.get("roam", 0.28)))
	var x: float = f.across(0.5 + roam * sin(b.sway))
	var y := float(b.boss.get("y", 0.21)) + float(b.boss.phases[b.phase].get("dip", 0.0)) * (0.4 if f.W > f.H else 1.0) * sin(b.sway * 1.7)
	return Vector2(clampf(x, b.size, f.W - b.size), f.H * y + sin(b.age * 1.4) * 8.0)


## A part of the bar is empty: a breath, and then the next, or the end.
static func part_gone(f: RefCounted, b: Dictionary) -> void:
	if b.state == "turn":
		return
	f.beam = {}
	f.hush(f.kite, 5000.0)
	if b.phase + 1 >= b.boss.phases.size():
		f.guardian_down(b)
		return
	b.phase += 1
	b.turn = 0
	b.state = "turn"
	b.time = 0.0
	b.shut = true
	b.act = {}
	_fill(f, b)
	f.notes.append({"what": "burst", "at": b.at, "size": b.size, "colour": b.facts.colour, "by": "big"})
	f._sound("phase")
	f.say(str(b.boss.phases[b.phase].get("say", "It changes its tune")), 2.4)


static func step(f: RefCounted, b: Dictionary, w: float) -> void:
	b.time += w
	f.boss_seconds += w
	var act: Dictionary = b.act
	var still: bool = b.state in ["tell", "act"] and str(act.get("do", "")) in ["beam", "charge"]
	if not still:
		b.sway += w * float(b.boss.get("rate", 0.7))
	var home := home_of(f, b)
	if not b.state in ["enter", "turn"]:
		var shut := armoured(b)
		if b.shut and not shut:
			f._sound("phase")
			f.say(str(b.boss.get("open", "It is open: fire!")), 1.8)
		b.shut = shut
	match str(b.state):
		"enter":
			b.at = b.from.lerp(home, smoothstep(0.0, 1.8, b.time))
			if b.time > 1.8:
				b.shut = false
				b.state = "rest"
				b.time = 0.0
		"turn":
			b.at = b.at.lerp(home, 0.08)
			if b.time > 1.7:
				b.shut = false
				b.state = "rest"
				b.time = 0.0
		"rest":
			b.at = b.at.lerp(home, 0.1)
			var part: Dictionary = b.boss.phases[b.phase]
			if b.time > float(part.get("rest", 1.1)) * f._wait_pace:
				var list: Array = part.attacks
				b.act = (list[b.turn % list.size()] as Dictionary).duplicate()
				b.turn += 1
				b.state = "tell"
				b.time = 0.0
				_begin(f, b, b.act)
		"tell":
			if not still:
				b.at = b.at.lerp(home, 0.1)
			_telling(f, b, act, w)
			if b.time > float(act.get("tell", 0.8)):
				b.state = "act"
				b.time = 0.0
				act.age = 0.0
				act.next = 0.0
				act.count = 0
		"act":
			if not still:
				b.at = b.at.lerp(home, 0.1)
			act.age += w
			if _run(f, b, act, w):
				b.state = "rest"
				b.time = 0.0
				b.act = {}
				f.beam = {}


static func _begin(f: RefCounted, b: Dictionary, a: Dictionary) -> void:
	var to: float = (f.kite - b.at).angle()
	a.aim = to
	var name := str(a.do)
	if not f.told("hint-" + name):
		var hint := str(a.get("hint", f.HINTS.get(name, "")))
		if hint != "":
			f.say(hint, 2.2)
	f._sound("warn")
	match name:
		"ring":
			a.gap_at = to + deg_to_rad(f.rng.randf_range(16.0, 34.0)) * (1.0 if f.rng.randf() < 0.5 else -1.0)
		"curtain", "rise":
			a.door = _door(f)
		"walls":
			a.door = _door(f)
		"beam":
			# It starts on the kite's own side and stops well short of the other.
			var side := -1.0 if f.kite.x < f.W * 0.5 else 1.0
			var y: float = f.H * 0.84
			var far := float(a.get("cover", 0.62))
			var start := Vector2(-30.0 if side < 0.0 else f.W + 30.0, y)
			var stop := Vector2(f.W * far if side < 0.0 else f.W * (1.0 - far), y)
			a.side = side
			a.from = (start - b.at).angle()
			a.to = (stop - b.at).angle()
			if absf(angle_difference(a.from, a.to)) > PI * 0.95:
				a.to = DOWN
			a.stop_x = stop.x
			f.beam = {"at": b.at, "way": Vector2.from_angle(a.from), "live": false, "from": a.from, "to": a.to}
		"charge":
			a.x = f.kite.x
		"bolts":
			a.marks = []


static func _door(f: RefCounted) -> float:
	var here: float = 0.5 + (f.kite.x / f.W - 0.5) / f.band
	var x: float = here + f.rng.randf_range(0.16, 0.34) * (1.0 if f.rng.randf() < 0.5 else -1.0)
	if x < 0.14 or x > 0.86:
		x = here - (x - here)
	return clampf(x, 0.15, 0.85)


static func _telling(f: RefCounted, b: Dictionary, a: Dictionary, w: float) -> void:
	match str(a.do):
		"fan":
			if b.time < float(a.get("tell", 0.8)) - 0.35:
				a.aim = (f.kite - b.at).angle()
		"charge":
			# It lines up, then the lane is fixed.
			if b.time < float(a.get("tell", 1.2)) - 0.75:
				a.x = clampf(f.kite.x, b.size, f.W - b.size)
			b.at.x = lerpf(b.at.x, a.x, 0.12)
		"beam":
			f.beam.at = b.at


## Does a moment of the attack. True when it is over.
static func _run(f: RefCounted, b: Dictionary, a: Dictionary, w: float) -> bool:
	if a.has("run"):
		return a.run.call(f, b, a, w)
	var speed := float(a.get("speed", 180.0))
	var times := int(a.get("times", 1))
	var every := float(a.get("every", 0.7))
	match str(a.do):
		"fan":
			if a.age >= a.next:
				a.next += every
				a.count += 1
				if a.count > 1:
					a.aim = (f.target(b.at, speed) - b.at).angle()
				var n := int(a.get("n", 5))
				var step := deg_to_rad(float(a.get("spread", 60.0))) / maxf(n - 1, 1)
				for i in n:
					f.shoot(b.at, Vector2.from_angle(a.aim + (i - (n - 1) * 0.5) * step) * speed)
				f._sound("shot")
			return a.count >= times
		"ring":
			if a.age >= a.next:
				a.next += every
				a.count += 1
				var n := int(a.get("n", 22))
				var gap := deg_to_rad(float(a.get("gap", 40.0))) * 0.5
				for i in n:
					var angle: float = a.gap_at + (i + 0.5) * TAU / n
					if absf(angle_difference(angle, a.gap_at)) > gap:
						f.shoot(b.at, Vector2.from_angle(angle) * speed)
				a.gap_at += deg_to_rad(float(a.get("drift", 14.0))) * (1.0 if a.count % 2 == 0 else -1.0)
				f._sound("shot")
			return a.count >= times
		"spiral":
			var arms := int(a.get("arms", 3))
			while a.age >= a.next:
				a.next += every
				for i in arms:
					f.shoot(b.at, Vector2.from_angle(a.aim + 0.4 + a.next * float(a.get("turn", 0.7)) + i * TAU / arms) * speed)
			return a.age > float(a.get("lasts", 3.0))
		"curtain", "rise":
			if a.age >= a.next:
				a.next += every
				a.count += 1
				var half: float = f.across(float(a.get("door", 0.5)))
				var wide := maxf(float(a.get("wide", 200.0)), 170.0) * 0.5
				var n := int(f.W / 52.0)
				var up := str(a.do) == "rise"
				for i in n + 1:
					var x: float = i * f.W / n
					if absf(x - half) > wide:
						f.shoot(Vector2(x, f.H - 50.0 if up else b.at.y), Vector2(0, -speed if up else speed))
				if times > 1:
					a.door = clampf(a.door + 0.13 * (1.0 if a.door < 0.5 else -1.0), 0.15, 0.85)
				f._sound("shot")
			return a.count >= times
		"walls":
			if a.age >= a.next and a.count < times:
				a.next += every
				a.count += 1
				f.add_wall(a.door, float(a.get("wide", 210.0)), float(a.get("slide", 0.0)))
				f.gates[-1].theirs = true
				a.door = clampf(a.door + 0.28 * (1.0 if a.door < 0.5 else -1.0), 0.16, 0.84)
			# It waits for its walls to be past before it thinks of anything else.
			return a.count >= times and not f.gates.any(func(gate: Dictionary) -> bool: return gate.y < f.kite.y)
		"beam":
			var lasts := float(a.get("lasts", 2.6))
			var part: float = clampf(a.age / lasts, 0.0, 1.0)
			var way := Vector2.from_angle(lerp_angle(a.from, a.to, part))
			f.beam = {"at": b.at, "way": way, "live": true, "from": a.from, "to": a.to}
			return part >= 1.0
		"charge":
			var down := 0.42
			var low: float = f.H - 150.0
			if a.age < down:
				b.at.y = lerpf(b.at.y, low, clampf(w * 9.0, 0.0, 1.0))
			elif a.age > down + 0.35:
				b.at.y = lerpf(b.at.y, f.H * float(b.boss.get("y", 0.21)), clampf(w * 3.2, 0.0, 1.0))
			return a.age > down + 1.6
		"bolts":
			if a.age >= a.next:
				a.next += every
				a.count += 1
				var here: float = f.kite.x / f.W
				match str(a.get("form", "near")):
					"march":
						var n := times
						var x: float = (a.count - 0.5) / n
						f.add_bolt(x if a.aim > DOWN else 1.0 - x, float(a.get("wide", 100.0)))
					"near":
						f.add_bolt(here)
						f.add_bolt(here + (0.3 if here < 0.5 else -0.3))
					"comb":
						for i in 5:
							f.add_bolt((i + (0.25 if a.count % 2 == 0 else 0.75)) / 5.0, minf(100.0, f.W * 0.09))
			return a.count >= times
		"gust":
			f.winds.append({"way": 1.0 if f.kite.x < f.W * 0.5 else -1.0, "age": 1.3 - 0.4, "lasts": float(a.get("lasts", 2.6)), "push": float(a.get("push", 260.0))})
			f._sound("gust")
			return true
		"clouds":
			f.add_cloud(0.3, 0.5, 230.0)
			f.add_cloud(0.75, 0.45, 230.0)
			return true
		"send":
			# A shape from the `shapes` rule, or any flight.
			if a.count == 0:
				a.count = 1
				f.send_flight(str(a.get("kind", "gnat")), int(a.get("many", 8)), float(a.get("x", 0.3 if b.turn % 2 == 0 else 0.7)), str(a.get("form", "file")))
			return a.age > float(a.get("lasts", 2.4))
		"call":
			for row: Array in a.flights:
				var before: int = f._later.size()
				f.send(str(row[0]), int(row[1]), float(row[2]), str(row[3]) if row.size() > 3 else "file", str(row[4]) if row.size() > 4 else "weave")
				for i in range(before, f._later.size()):
					f._later[i].calls = true
			return true
	return true
