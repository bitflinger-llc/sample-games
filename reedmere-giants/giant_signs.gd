extends RefCounted
## What happens in the giants' outings besides the fights: wakes to follow,
## posts to keep off, junk to lift, ledges to light. Each extends the parent's
## twist.gd and joins its `twists` rule.

const Twist := preload("res://layers/reedmere/twist.gd")

static func all() -> Dictionary:
	return {"wake": Wake, "posts": Posts, "robber": Robber, "junk": Junk, "ledges": Ledges, "ledge-lights": LedgeLights, "hunt": Hunt, "ladder": Ladder}


## Something large crosses and sinks. Touch the bed where it went down.
class Wake extends Twist:
	var found := 0
	var wrong := 0
	var x := 0.0
	var way := 1.0
	var stage := "wait"         # wait, cross, mud
	var spot := 0.0
	var t := 2.5
	var _touched := false
	var _rings: Array[Dictionary] = []
	var _next_ring := 2.0
	const NEED := 5
	const NEAR := 75.0

	func step(sim: Object, dt: float) -> void:
		t -= dt
		_next_ring -= dt
		if _next_ring <= 0.0:
			_next_ring = sim.rng.randf_range(1.2, 2.6)
			_rings.append({"x": sim.rng.randf_range(80.0, sim.width - 80.0), "t": 2.2})
		for i in range(_rings.size() - 1, -1, -1):
			_rings[i].t -= dt
			if _rings[i].t <= 0.0:
				_rings.remove_at(i)
		match stage:
			"wait":
				if t <= 0.0:
					# He always passes near enough to be seen, then sinks further on.
					way = 1.0 if sim.boat_x < sim.width * 0.5 else -1.0
					if sim.rng.randf() < 0.3:
						way = -way
					x = clampf(sim.boat_x - way * 460.0, 40.0, sim.width - 40.0)
					spot = clampf(sim.boat_x + way * sim.rng.randf_range(190.0, 640.0), 110.0, sim.width - 110.0)
					if absf(spot - sim.boat_x) < 150.0:
						spot = sim.boat_x - way * 260.0
						x = sim.boat_x + way * 200.0
						way = -way
					stage = "cross"
					sim.happened.emit("tell", {"move": "wake"})
					sim.say("There he goes!", "warn", 1.8)
			"cross":
				x = move_toward(x, spot, (150.0 + 22.0 * found) * dt)
				if absf(x - spot) < 1.0:
					stage = "mud"
					t = (24.0 - 2.0 * found) * (1.3 if sim.easy else 1.0)
					sim.happened.emit("move", {"move": "jump"})
			"mud":
				if t <= 0.0:
					stage = "wait"
					t = 2.0
					sim.say("The mud has settled. Wait for him to pass again", "", 2.6)
		var down: bool = sim.d > 0.94
		if down and not _touched:
			_touched = true
			if stage == "mud" and absf(sim.hook_x() - spot) < NEAR:
				found += 1
				stage = "wait"
				t = 3.0
				sim.say("A scale as big as a saucer! %d of %d" % [found, NEED], "good", 2.6)
				sim.happened.emit("answered", {"good": true})
			else:
				wrong += 1
				sim.say("Only sand here" if stage != "mud" else ("Only sand. It was further to the %s" % ("right" if spot > sim.hook_x() else "left")), "bad", 2.4)
				sim.happened.emit("answered", {"good": false})
		elif sim.d < 0.85:
			_touched = false

	func goal(_sim: Object) -> Dictionary:
		return {"text": "Signs", "have": found, "count": NEED, "done": found >= NEED}

	func extra(_sim: Object, about: Dictionary) -> bool:
		return about.type == "sharp" and wrong == 0

	func draw_over(c: Object, sim: Object) -> void:
		var u: float = c.u
		for ring in _rings:
			var part: float = 1.0 - ring.t / 2.2
			c.draw_arc(c.pos(ring.x, 0.0) + Vector2(0, 5.0 * u), (4.0 + 14.0 * part) * u, 0.1, PI - 0.1, 10, Color(1, 1, 1, 0.6 * (1.0 - part)), 2.0 * u)
		if stage == "cross":
			var at: Vector2 = c.pos(x, 0.0)
			for i in 5:
				var back := at + Vector2(-way * (12.0 + i * 24.0), 0) * u
				c.draw_line(back, back + Vector2(-way * 20.0, (6.0 + i * 3.0)) * u, Color(1, 1, 1, 0.95 - i * 0.15), 4.0 * u)
				c.draw_line(back, back + Vector2(-way * 20.0, -(6.0 + i * 3.0)) * u, Color(1, 1, 1, 0.95 - i * 0.15), 4.0 * u)
			c.species.draw(c, sim.kinds["Bargeman"], c.pos(x, 0.2), 230.0 * u, way, sim.clock * 2.0, 0.0, Color(0.05, 0.07, 0.2, 0.55))
			c.beyond(x, 0.04, "his wake", Color("f0ecfa"))
		elif stage == "mud":
			# A cloud of mud on the bed, thinning, and for a moment the splash.
			var full: float = 24.0 * (1.3 if sim.easy else 1.0)
			var thick := clampf(t / full, 0.0, 1.0)
			for i in 7:
				var puff: Vector2 = c.pos(spot + (i - 3) * 20.0 + sin(sim.clock + i) * 5.0, 0.97 - 0.02 * (i % 3))
				c.draw_circle(puff, (16.0 + 5.0 * (i % 3)) * u, Color(0.72, 0.56, 0.38, 0.16 + 0.34 * thick))
			if t > full - 7.0:
				for i in 3:
					var part := fposmod(sim.clock * 0.8 + i * 0.33, 1.0)
					c.draw_arc(c.pos(spot, 0.0) + Vector2(0, 6.0 * u), (14.0 + 60.0 * part) * u, 0.05, PI - 0.05, 18, Color(1, 1, 1, 0.9 * (1.0 - part)), 3.5 * u)


## The mooring posts Bargeman would like you to meet.
class Posts extends Twist:
	func draw_over(c: Object, sim: Object) -> void:
		for x in [50.0, sim.width - 50.0]:
			if sim.tow * (x - sim.boat_x) > 0.0:
				c.beyond(x, 0.04, "posts", Color("ffb35c"))
			for k in 2:
				var foot: Vector2 = c.pos(x + (k * 22.0 - 11.0), 0.16)
				var top := foot + Vector2(0, -0.16 * (c.lake.foot_y - c.lake.top_y) - (46.0 - k * 12.0) * c.u)
				c.draw_line(foot, top, Color("5a3d28"), 13.0 * c.u)
				c.draw_line(top + Vector2(-3, 4) * c.u, foot + Vector2(-3, 0) * c.u, Color("8a6444"), 3.0 * c.u)
				c.draw_line(top + Vector2(-8, 8) * c.u, top + Vector2(8, 8) * c.u, Color("ffe9c2"), 4.0 * c.u)
			c.mark(c.pos(x, 0.0) + Vector2(0, -74.0 * c.u), "!", Color("ffb35c"), 0.9)


## Slumber Tom's shadow, drifting about the creek. He takes what is played too
## near him.
class Robber extends Twist:
	var x := 1000.0
	var goal_x := 1000.0
	var keen := 0.0
	var taken := 0
	var _t := 9.0
	var _warned := false
	const NEAR := 210.0

	func begin(sim: Object) -> void:
		x = sim.width * 0.72
		goal_x = x

	func step(sim: Object, dt: float) -> void:
		_t -= dt
		if _t <= 0.0:
			_t = sim.rng.randf_range(12.0, 17.0)
			goal_x = sim.rng.randf_range(0.12, 0.88) * sim.width
			if absf(goal_x - sim.boat_x) < 200.0 and sim.rng.randf() < 0.5:
				goal_x = fposmod(goal_x + sim.width * 0.4, sim.width * 0.8) + sim.width * 0.1
		x = move_toward(x, goal_x, 55.0 * dt)
		if sim.phase != "fight":
			keen = maxf(0.0, keen - dt * 0.5)
			_warned = false

	func fighting(sim: Object, fight: Dictionary, dt: float) -> void:
		if fight.fish.name == "boot":
			return
		if absf(sim.hook_x() - x) < NEAR:
			keen += dt * (0.17 if not sim.easy else 0.11)
			if keen > 0.25 and not _warned:
				_warned = true
				sim.say("Tom has noticed! Bring it in quickly", "warn", 1.8)
				sim.happened.emit("heron", {})
		else:
			keen = maxf(0.0, keen - dt * 0.25)
		if keen >= 1.0:
			keen = 0.0
			taken += 1
			sim.break_off("Tom took it off your hook, politely", "splash")

	func extra(_sim: Object, about: Dictionary) -> bool:
		return about.type == "unrobbed" and taken == 0

	func draw_under(c: Object, sim: Object) -> void:
		var tom: Dictionary = sim.kinds["Slumber Tom"]
		var level := lerpf(0.86, 0.5, keen)
		c.species.draw(c, tom, c.pos(x, level), 240.0 * c.u, 1.0 if goal_x > x else -1.0, sim.clock, 0.0, Color(0.04, 0.08, 0.16, 0.62 + 0.3 * keen))
		c.dashes(c.pos(x - NEAR, 0.02), c.pos(x + NEAR, 0.02), Color("ffb35c"))
		c.dashes(c.pos(x - NEAR, 0.02), c.pos(x - NEAR, 0.95), Color(1.0, 0.7, 0.36, 0.35))
		c.dashes(c.pos(x + NEAR, 0.02), c.pos(x + NEAR, 0.95), Color(1.0, 0.7, 0.36, 0.35))

	func draw_over(c: Object, sim: Object) -> void:
		c.beyond(x, 0.5, "Tom", Color("ffb35c"))
		if keen > 0.02 and sim.phase == "fight":
			c.gauge(c.pos(sim.hook_x(), sim.d) + Vector2(0, 74.0 * c.u), 80.0 * c.u, keen, Color("ff9d5c"), "Tom")


## Five pieces of junk to swing up out of the Widow's lane.
class Junk extends Twist:
	const NAMES := ["old gate", "cart wheel", "kettle", "chair", "boat sign"]
	const NEED := 5
	var pieces: Array[Dictionary] = []

	func begin(sim: Object) -> void:
		var order := [0, 1, 2, 3, 4]
		for i in range(4, 0, -1):
			var k: int = sim.rng.randi() % (i + 1)
			var held: int = order[i]
			order[i] = order[k]
			order[k] = held
		for i in NEED:
			pieces.append({"junk": order[i], "x": (0.1 + i * 0.2 + sim.rng.randf_range(-0.04, 0.04)) * sim.width, "d": sim.rng.randf_range(0.8, 0.93), "done": false, "swing": 0.85 + 0.17 * i})
		sim.memory.painter = self

	func step(sim: Object, _dt: float) -> void:
		if sim.memory.has("cleared"):
			for piece in pieces:
				if piece.junk == sim.memory.cleared and not piece.done:
					piece.done = true
					sim.say("%s: up it comes" % sim.Species.capital(NAMES[piece.junk]), "good", 2.2)
					sim.happened.emit("released", {})
			sim.memory.erase("cleared")
		if sim.phase != "fish" or sim.d < 0.3:
			return
		for piece in pieces:
			if not piece.done and Vector2(piece.x, piece.d * sim.deep).distance_to(sim.hook()) < 40.0:
				var kind: Dictionary = sim.kinds["bream"].duplicate()
				kind.name = NAMES[piece.junk]
				kind.fight = "haul"
				sim.hooked({"id": -1 - piece.junk, "name": NAMES[piece.junk], "kind": kind, "scale": 1.0, "cm": 0, "length": 60.0, "x": piece.x, "d": piece.d, "home_d": piece.d, "junk": piece.junk, "swing": piece.swing, "way": 1.0, "beat": 0.0, "mood": "hooked", "wary": 0.0})
				sim.say("Hooked: the %s. Pull in time with its swing" % NAMES[piece.junk], "", 1.4)
				return

	func goal(_sim: Object) -> Dictionary:
		var have := 0
		for piece in pieces:
			have += 1 if piece.done else 0
		return {"text": "Junk lifted", "have": have, "count": NEED, "done": have >= NEED}

	func extra(sim: Object, about: Dictionary) -> bool:
		return about.type == "steady" and int(sim.memory.get("bad_pulls", 0)) <= int(about.count)

	func draw_over(c: Object, sim: Object) -> void:
		for piece in pieces:
			if piece.done or (sim.phase == "fight" and sim.fight.fish.get("junk", -1) == piece.junk):
				continue
			var at: Vector2 = c.pos(piece.x, piece.d)
			junk(c, piece.junk, at, 0.12)
			c.draw_arc(at, (34.0 + 3.0 * sin(sim.clock * 3.0)) * c.u, 0.0, TAU, 22, Color("ffd98a", 0.75), 2.0 * c.u)

	func junk(c: Object, which: int, at: Vector2, angle: float) -> void:
		c.draw_set_transform(at, angle, Vector2(c.u, c.u))
		var wood := Color("b07a4a")
		var iron := Color("aab4d8")
		match which:
			0:
				for i in 4:
					c.draw_line(Vector2(-26, -18 + i * 12), Vector2(26, -18 + i * 12), wood, 5.0)
				c.draw_line(Vector2(-24, -22), Vector2(-24, 24), wood.lightened(0.2), 6.0)
				c.draw_line(Vector2(24, -22), Vector2(24, 24), wood.lightened(0.2), 6.0)
				c.draw_line(Vector2(-22, 18), Vector2(22, -18), wood.lightened(0.1), 4.0)
			1:
				c.draw_arc(Vector2.ZERO, 23.0, 0.0, TAU, 24, wood, 6.0)
				for i in 4:
					c.draw_line(Vector2(cos(i * PI / 4.0), sin(i * PI / 4.0)) * 22.0, -Vector2(cos(i * PI / 4.0), sin(i * PI / 4.0)) * 22.0, wood.lightened(0.2), 3.5)
				c.draw_circle(Vector2.ZERO, 6.0, iron)
			2:
				c.draw_circle(Vector2(0, 4), 18.0, iron)
				c.draw_rect(Rect2(-16, 12, 32, 9), iron.darkened(0.2))
				c.draw_line(Vector2(14, 4), Vector2(30, -8), iron, 6.0)
				c.draw_arc(Vector2(0, -6), 17.0, PI, TAU, 12, iron.lightened(0.3), 3.5)
			3:
				c.draw_line(Vector2(-14, -28), Vector2(-14, 24), wood, 5.0)
				c.draw_line(Vector2(-14, 0), Vector2(16, 0), wood.lightened(0.25), 6.0)
				c.draw_line(Vector2(15, 0), Vector2(15, 24), wood, 5.0)
				c.draw_line(Vector2(-14, -22), Vector2(4, -22), wood, 4.0)
			4:
				c.draw_rect(Rect2(-30, -14, 60, 24), wood)
				c.draw_rect(Rect2(-26, -10, 52, 16), Color("4b3fa0"))
				for i in 3:
					c.draw_line(Vector2(-20 + i * 15, 2), Vector2(-14 + i * 15, -6), Color("ffd98a"), 3.0)
		c.draw_set_transform(Vector2.ZERO)


## Four ledges in the dark to hang lamps on, and a mouth that likes lamps.
class Ledges extends Twist:
	var ledges: Array[Dictionary] = []
	var x := 0.0
	var down := 0.8
	var way := 1.0
	var mood := "roam"          # roam, look, rush, away
	var t := 0.0
	var eaten := 0
	const NEED := 6
	const SIGHT := 330.0

	func begin(sim: Object) -> void:
		var depths := [0.5, 0.82, 0.62, 0.9, 0.7, 0.56]
		var turn: int = sim.rng.randi() % 6
		for i in NEED:
			ledges.append({"x": (0.08 + i * 0.168 + sim.rng.randf_range(-0.03, 0.03)) * sim.width, "d": depths[(i + turn) % 6], "hung": 0.0, "lit": false})
		x = sim.width * (0.1 if sim.rng.randf() < 0.5 else 0.9)

	func step(sim: Object, dt: float) -> void:
		var hook: Vector2 = sim.hook()
		var here := Vector2(x, down * sim.deep)
		t -= dt
		match mood:
			"roam":
				x += way * (100.0 if not sim.easy else 60.0) * dt
				if x < 40.0:
					way = 1.0
				elif x > sim.width - 40.0:
					way = -1.0
				down = 0.7 + 0.14 * sin(sim.clock * 0.3)
				if sim.d > 0.34 and here.distance_to(hook) < SIGHT:
					mood = "look"
					t = 1.7 if not sim.easy else 2.4
					way = signf(hook.x - x) if absf(hook.x - x) > 1.0 else way
					sim.say("Eyes! Lift the lamp to the top!", "warn", 1.7)
					sim.happened.emit("pike", {})
			"look":
				if sim.d <= 0.34:
					mood = "away"
					t = 2.0
				elif t <= 0.0:
					mood = "rush"
			"rush":
				here = here.move_toward(hook, 430.0 * dt)
				x = here.x
				down = here.y / sim.deep
				if sim.d <= 0.3:
					mood = "away"
					t = 2.0
				elif here.distance_to(hook) < 40.0:
					eaten += 1
					mood = "away"
					t = 3.5
					sim.left = maxf(0.0, sim.left - 12.0)
					sim._line_free()
					sim.say("He ate the lamp. Fetching another costs you 12 seconds", "bad", 3.0)
					sim.happened.emit("lost", {"fish": {}, "sound": "snap"})
			"away":
				x += way * 190.0 * dt
				down = move_toward(down, 0.86, 0.3 * dt)
				if x < 40.0 or x > sim.width - 40.0:
					way = -way
				if t <= 0.0:
					mood = "roam"
		for ledge in ledges:
			if ledge.lit:
				continue
			if Vector2(ledge.x, ledge.d * sim.deep).distance_to(hook) < 44.0 and sim._still > 0.05 and sim.phase == "fish":
				ledge.hung += dt / (3.2 if not sim.easy else 2.2)
				if ledge.hung >= 1.0:
					ledge.lit = true
					sim.say("The lamp holds. %d of %d" % [_lit(), NEED], "good", 2.4)
					sim.happened.emit("answered", {"good": true})
			else:
				ledge.hung = maxf(0.0, ledge.hung - dt * 0.3)

	func _lit() -> int:
		var count := 0
		for ledge in ledges:
			count += 1 if ledge.lit else 0
		return count

	func hides(sim: Object, fish: Dictionary) -> bool:
		var at: Vector2 = sim.at(fish)
		for lamp: Array in lights(sim):
			if at.distance_to(Vector2(lamp[0], lamp[1] * sim.deep)) < lamp[2]:
				return false
		return true

	func goal(_sim: Object) -> Dictionary:
		return {"text": "Lamps hung", "have": _lit(), "count": NEED, "done": _lit() >= NEED}

	func extra(_sim: Object, about: Dictionary) -> bool:
		return about.type == "unbitten" and eaten == 0

	func lights(sim: Object) -> Array:
		var out := [[sim.hook_x(), sim.d, 165.0]]
		# The shader takes four lamps: the hook's, then the nearest lit ledges.
		var lit := ledges.filter(func(ledge: Dictionary) -> bool: return ledge.lit)
		lit.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.x - sim.boat_x) < absf(b.x - sim.boat_x))
		for ledge: Dictionary in lit.slice(0, 3):
			out.append([ledge.x, ledge.d, 135.0])
		return out

	func draw_under(c: Object, _sim: Object) -> void:
		for ledge in ledges:
			var at: Vector2 = c.pos(ledge.x, ledge.d)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-64, 16) * c.u, at + Vector2(-20, 11) * c.u, at + Vector2(62, 15) * c.u, at + Vector2(38, 44) * c.u, at + Vector2(-34, 50) * c.u]), Color("6a628f"))
			c.draw_line(at + Vector2(-60, 16) * c.u, at + Vector2(60, 14) * c.u, Color("a69dd0"), 3.0 * c.u)

	func draw_over(c: Object, sim: Object) -> void:
		for ledge in ledges:
			var at: Vector2 = c.pos(ledge.x, ledge.d)
			if ledge.lit:
				c.draw_circle(at, 15.0 * c.u, Color(1.0, 0.8, 0.4, 0.35))
				c.draw_circle(at, 7.0 * c.u, Color("ffe2a6"))
			elif ledge.hung > 0.02:
				c.draw_arc(at, 28.0 * c.u, -PI * 0.5, -PI * 0.5 + TAU * ledge.hung, 24, Color("ffd98a"), 5.0 * c.u)

	## Drawn above the dark: his eyes, and a faint ring on the water over each
	## ledge still to light.
	func draw_signs(c: Object, sim: Object) -> void:
		for ledge in ledges:
			if not ledge.lit:
				var foot: Vector2 = c.pos(ledge.x, ledge.d)
				c.draw_dashed_line(c.pos(ledge.x, 0.02), foot, Color(1.0, 0.85, 0.5, 0.3), 2.0 * c.u, 8.0 * c.u)
				c.draw_arc(foot, 12.0 * c.u, 0.0, TAU, 14, Color(1.0, 0.85, 0.5, 0.6), 2.5 * c.u)
		if mood != "away":
			eyes(c, c.pos(x, down), way, 1.0 if mood == "roam" else 1.5)

	static func eyes(c: Object, at: Vector2, side: float, big: float) -> void:
		var glow := 0.55 if big < 1.2 else 0.95
		for k in [-1.0, 1.0]:
			var eye: Vector2 = at + Vector2(side * 12.0 + k * 13.0, 0) * c.u * big
			c.draw_circle(eye, 8.0 * c.u * big, Color(0.8, 0.95, 0.9, 0.25 * glow))
			c.draw_circle(eye, 5.0 * c.u * big, Color(0.9, 1.0, 0.85, glow))
			c.draw_circle(eye + Vector2(side * 1.5, 0) * c.u * big, 2.0 * c.u * big, Color(0.05, 0.05, 0.12, glow))


## The lamps you hung, still burning for the last fight.
class LedgeLights extends Twist:
	var spots: Array[Vector2] = []

	func begin(sim: Object) -> void:
		for i in 2:
			spots.append(Vector2((0.27 + i * 0.46) * sim.width, 0.72))

	func lights(sim: Object) -> Array:
		if sim.memory.get("lamp_out", false):
			return []
		return spots.map(func(at: Vector2) -> Array: return [at.x, at.y, 170.0])

	func draw_over(c: Object, _sim: Object) -> void:
		for spot in spots:
			var at: Vector2 = c.pos(spot.x, spot.y)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-50, 16) * c.u, at + Vector2(48, 14) * c.u, at + Vector2(24, 42) * c.u, at + Vector2(-24, 44) * c.u]), Color("6a628f"))
			c.draw_circle(at, 7.0 * c.u, Color("ffe2a6"))


## Nightmouth comes for a roach on your hook. Strike as his mouth opens.
class Hunt extends Twist:
	var stage := "lurk"         # lurk, come, open
	var t := 5.0
	var side := 1.0
	var gap := 700.0
	var _was := false

	func step(sim: Object, dt: float) -> void:
		if sim.phase != "fight" or sim.fight.fish.name != "roach":
			stage = "lurk"
			t = 4.0
			_was = true
			return
		var fresh: bool = sim.holding and not _was
		_was = sim.holding
		t -= dt
		match stage:
			"lurk":
				gap = 700.0
				if sim.d < 0.5:
					t = maxf(t, 2.0)
					if sim.message_left <= 0.0:
						sim.say("Too shallow. Let the roach go deeper", "", 1.2)
				elif t <= 0.0:
					stage = "come"
					side = 1.0 if sim.rng.randf() < 0.5 else -1.0
					gap = 520.0
					sim.say("Something is coming from the %s. Keep still" % ("right" if side > 0.0 else "left"), "warn", 2.4)
					sim.happened.emit("heron", {})
			"come":
				gap = move_toward(gap, 90.0, (150.0 if not sim.easy else 120.0) * dt)
				if fresh or sim.d < 0.42:
					stage = "lurk"
					t = 4.5
					sim.say("You moved too soon, and he turned away", "bad", 2.2)
				elif gap <= 90.0:
					stage = "open"
					t = 1.0 if not sim.easy else 1.5
					sim.happened.emit("bite", {})
			"open":
				sim.say("HIS MOUTH IS OPEN: STRIKE!", "warn", 0.2)
				if fresh:
					var fish: Dictionary = sim.make_fish("Nightmouth", 0.5)
					fish.x = sim.hook_x()
					fish.d = sim.d
					sim._arrivals.append({"name": "roach", "t": 8.0})
					stage = "lurk"
					var hand: int = sim.lean
					sim.hooked(fish)
					sim.lean = hand
					sim.holding = true
					sim.say("Nightmouth! Hold on!", "good", 2.0)
				elif t <= 0.0:
					stage = "lurk"
					t = 5.0
					sim.break_off("He took the roach, and left you the hook", "slip")

	func draw_signs(c: Object, sim: Object) -> void:
		if sim.phase != "fight" or sim.fight.fish.name != "roach" or stage == "lurk":
			return
		var at: Vector2 = c.pos(sim.hook_x() + side * gap, sim.d)
		if stage == "open":
			var wide := 62.0 + 8.0 * sin(sim.clock * 20.0)
			var hook: Vector2 = c.pos(sim.hook_x(), sim.d)
			c.draw_arc(hook, wide * c.u, 0.35, PI - 0.35, 20, Color("e3386b"), 9.0 * c.u)
			c.draw_arc(hook, wide * c.u, PI + 0.35, TAU - 0.35, 20, Color("e3386b"), 9.0 * c.u)
			c.draw_arc(hook, 84.0 * c.u, -PI * 0.5, -PI * 0.5 + TAU * clampf(t, 0.0, 1.0), 28, Color("ffd34d"), 6.0 * c.u)
		Ledges.eyes(c, at, -side, 1.7)


## Each fish kept must be longer than the last: the mark moves up.
class Ladder extends Twist:
	var _count := 0

	func step(sim: Object, _dt: float) -> void:
		if sim.basket.size() != _count:
			_count = sim.basket.size()
			sim.wants[0].cm = int(sim.basket[-1].cm) + 1
			sim.say("The next must be %d cm or more" % int(sim.wants[0].cm), "good", 3.0)
