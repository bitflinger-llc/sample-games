extends RefCounted
## The season's twists, by the names its outings use. layer.gd puts them in the
## `twists` rule.

const Twist := preload("twist.gd")

static func all() -> Dictionary:
	return {"current": Current, "weed": Weed, "shoal": Shoal, "guard": Guard, "heron": Heron, "lamp": Lamp, "rival": Rival, "lairs": Lairs, "lesson": Lesson}


## The river takes the line: more the deeper it goes, and in slow surges.
class Current extends Twist:
	var base := 0.0

	func begin(sim: Object) -> void:
		base = sim.flow

	func step(sim: Object, _dt: float) -> void:
		sim.flow = base * (1.0 + 0.2 * sin(sim.clock * 0.4))

	func draw_over(c: Object, sim: Object) -> void:
		# Where the line would drift from here, down to the bed.
		if sim.phase != "fish":
			return
		for i in range(1, 15):
			var down := i / 14.0
			var from: Vector2 = c.pos(sim.boat_x + sim.flow * down * down, down * 0.985)
			c.draw_circle(from, c.u * 3.0, Color(c.tint.line, 0.8))


## Stems that hold a hook, and hide a fish that dives among them.
class Weed extends Twist:
	var beds: Array[Dictionary] = []
	var _caught := 0.0

	func begin(sim: Object) -> void:
		var count := int(sim.plan.get("weed", 5))
		for i in count:
			var x: float = (i + 0.5 + sim.rng.randf_range(-0.28, 0.28)) * sim.width / count
			if absf(x - sim.boat_x) < 60.0:
				x += 90.0
			beds.append({"x": x, "top": sim.rng.randf_range(0.5, 0.72), "wide": 22.0})

	func near(x: float) -> Dictionary:
		var best := {}
		for bed in beds:
			if best.is_empty() or absf(bed.x - x) < absf(best.x - x):
				best = bed
		return best

	func step(sim: Object, dt: float) -> void:
		if sim.phase != "fish":
			_caught = 0.0
			return
		var bed := near(sim.hook_x())
		if not bed.is_empty() and absf(bed.x - sim.hook_x()) < bed.wide and sim.d > bed.top + 0.02:
			_caught += dt
			if _caught > 0.45:
				_caught = 0.0
				sim.snag("Caught in the weed. Hold to pull free")
		else:
			_caught = 0.0

	func at_the_bed(sim: Object, _fight: Dictionary) -> bool:
		sim.break_off("It dived into the weed, and the line parted", "snap")
		return true

	func draw_over(c: Object, sim: Object) -> void:
		for bed in beds:
			for k in 5:
				var sway: float = sin(sim.clock * 0.9 + k * 1.3 + bed.x) * 7.0 * c.motion
				var foot: Vector2 = c.pos(bed.x + (k - 2) * 9.0, 1.0)
				var top: Vector2 = c.pos(bed.x + (k - 2) * 10.0 + sway, bed.top + 0.05 * absf(k - 2))
				var mid := foot.lerp(top, 0.5) + Vector2(-sway * 0.7 * c.u, 0)
				c.draw_polyline(PackedVector2Array([foot, mid, top]), Color("2f8f6a") if k % 2 == 0 else Color("23705a"), 6.0 * c.u)
				for leaf in 4:
					var at := foot.lerp(top, 0.25 + leaf * 0.2)
					var side := 1.0 if (leaf + k) % 2 == 0 else -1.0
					c.draw_line(at, at + Vector2(side * 11.0, -9.0) * c.u, Color("3fb083"), 3.5 * c.u)


## One shoal that feeds only together, under a beam of light that wanders.
class Shoal extends Twist:
	var x := 500.0
	var goal_x := 500.0
	var level := 0.78
	var _wait := 18.0
	var _count := 0

	func begin(sim: Object) -> void:
		x = sim.width * (0.22 if sim.rng.randf() < 0.5 else 0.68)
		goal_x = x

	func _move_on(sim: Object) -> void:
		var hop: float = sim.rng.randf_range(300.0, 560.0)
		goal_x = x + (hop if x < sim.width * 0.5 else -hop)
		goal_x = clampf(goal_x, 170.0, sim.width - 330.0)
		_wait = 24.0

	func step(sim: Object, dt: float) -> void:
		var part: float = 1.0 - clampf(sim.left / float(sim.plan.seconds), 0.0, 1.0)
		level = lerpf(0.78, 0.24, part)
		_wait -= dt
		var now := 0
		for want in sim.wants:
			now += int(want.have)
		if now > _count:
			_count = now
			sim.say("The shoal takes fright and moves on", "warn", 2.6)
			_move_on(sim)
		elif _wait <= 0.0 and sim.phase == "fish" and sim.suitor.is_empty():
			_move_on(sim)
		x = move_toward(x, goal_x, 95.0 * dt)
		for fish in sim.fishes:
			if fish.name == str(sim.plan.shoal):
				fish.home = [(x - 105.0) / sim.width, (x + 105.0) / sim.width]
				fish.band = [level - 0.07, level + 0.07]
				fish.level = clampf(fish.level, level - 0.07, level + 0.07)
				if absf(fish.x - x) > 160.0 and not is_same(fish, sim.suitor):
					fish.x = move_toward(fish.x, x, 120.0 * dt)

	func wish(sim: Object, fish: Dictionary) -> float:
		return 1.0 if fish.name != str(sim.plan.shoal) or absf(sim.hook_x() - x) < 190.0 else 0.0

	func draw_under(c: Object, sim: Object) -> void:
		var top: Vector2 = c.pos(x - 50.0, 0.0)
		var low: Vector2 = c.pos(x, 1.0)
		var u: float = c.u
		var glow := Color(1.0, 0.97, 0.9, 0.17)
		var none := Color(glow, 0.0)
		for i in 3:
			var half := (52.0 + i * 34.0) * u
			c.draw_polygon(PackedVector2Array([Vector2(top.x - half * 0.7, top.y), Vector2(top.x + half * 0.7, top.y), Vector2(low.x + half * 1.5, low.y), Vector2(low.x - half * 1.5, low.y)]), PackedColorArray([glow, glow, none, none]))
		c.beyond(x, 0.06, "the shoal", Color("ffe9a8"))
		var ring := fposmod(sim.clock * 0.7, 1.0)
		c.draw_arc(top + Vector2(50.0 * u, 3.0 * u), (10.0 + ring * 34.0) * u, PI, TAU, 14, Color(1, 1, 1, 0.5 * (1.0 - ring)), 2.0 * u)


## A pike on her nest. She looks before she comes, and she bites through line.
class Guard extends Twist:
	var x := 800.0
	var down := 0.8
	var way := 1.0
	var mood := "rest"          # rest, look, rush, home
	var t := 0.0
	var bites := 0
	var beat := 0.0
	const LEFT := 0.37
	const RIGHT := 0.63
	const TOP := 0.5

	func begin(sim: Object) -> void:
		x = sim.width * 0.5

	func inside(sim: Object) -> bool:
		return sim.d > TOP and sim.hook_x() > sim.width * LEFT and sim.hook_x() < sim.width * RIGHT

	func step(sim: Object, dt: float) -> void:
		beat += dt * (6.0 if mood == "rush" else 1.5)
		var hook: Vector2 = sim.hook()
		var here := Vector2(x, down * sim.deep)
		match mood:
			"rest":
				x += way * 45.0 * dt
				if x > sim.width * (RIGHT - 0.05):
					way = -1.0
				elif x < sim.width * (LEFT + 0.05):
					way = 1.0
				down = move_toward(down, 0.82, 0.1 * dt)
				if inside(sim):
					mood = "look"
					t = 1.5 if not sim.easy else 2.2
					sim.say("The pike has seen your hook: lift it!", "warn", 1.6)
					sim.happened.emit("pike", {})
			"look":
				way = signf(hook.x - x) if absf(hook.x - x) > 4.0 else way
				t -= dt
				if not inside(sim):
					mood = "rest"
				elif t <= 0.0:
					mood = "rush"
			"rush":
				way = signf(hook.x - x) if absf(hook.x - x) > 4.0 else way
				here = here.move_toward(hook, 420.0 * dt)
				x = here.x
				down = here.y / sim.deep
				if not inside(sim):
					mood = "home"
					t = 1.2
				elif here.distance_to(hook) < 26.0:
					_bite(sim)
			"home":
				t -= dt
				down = move_toward(down, 0.82, 0.25 * dt)
				if t <= 0.0 and down > 0.7:
					mood = "rest"

	func _bite(sim: Object) -> void:
		bites += 1
		mood = "home"
		t = 3.0
		var text := "She bit through your line. %d of 3" % bites
		if sim.phase == "fight":
			sim.break_off(text, "snap")
		else:
			sim._line_free()
			sim.suitor = {}
			sim.say(text, "bad", 3.0)
			sim.happened.emit("lost", {"fish": {}, "sound": "snap"})
		if bites >= 3:
			sim.finish(false, "The pike bit through your line three times. She wins this one.")

	func extra(_sim: Object, about: Dictionary) -> bool:
		return about.type == "unbitten" and bites == 0

	func draw_under(c: Object, sim: Object) -> void:
		# Her patch: a paler, combed piece of the bed with a ring of stems.
		var a: Vector2 = c.pos(sim.width * LEFT, TOP)
		var b: Vector2 = c.pos(sim.width * RIGHT, 1.0)
		c.draw_rect(Rect2(a, b - a), Color(0.95, 0.3, 0.45, 0.07 if mood == "rest" else 0.17))
		c.dashes(a, Vector2(b.x, a.y), Color(1.0, 0.5, 0.6, 0.75))
		c.dashes(a, Vector2(a.x, b.y), Color(1.0, 0.5, 0.6, 0.45))
		c.dashes(Vector2(b.x, a.y), b, Color(1.0, 0.5, 0.6, 0.45))
		var nest: Vector2 = c.pos(sim.width * 0.5, 0.975)
		for i in 9:
			c.draw_circle(nest + Vector2((i - 4) * 9.0, (i % 2) * -5.0) * c.u, 5.0 * c.u, Color("f6d98b"))

	func draw_over(c: Object, sim: Object) -> void:
		var at: Vector2 = c.pos(x, down)
		c.species.draw(c, sim.kinds["old pike"], at, 150.0 * c.u, way, beat)
		if mood == "look" or mood == "rush":
			c.mark(at + Vector2(0, -44.0 * c.u), "!", Color("ff6b7a"))


## A heron that helps itself to any fish kept too long near the top.
class Heron extends Twist:
	const GAUGE_WIDE := 70.0
	var eager := 0.0
	var stolen := 0
	var _warned := false
	var _swoop := 0.0
	var _from := Vector2.ZERO
	const TOP := 0.32

	func step(_sim: Object, dt: float) -> void:
		_swoop = maxf(0.0, _swoop - dt)
		eager = maxf(0.0, eager - dt * 0.12)

	func fighting(sim: Object, _fight: Dictionary, dt: float) -> void:
		if sim.d < TOP:
			eager += dt * (0.12 + (0.27 if not sim.easy else 0.18))
			if eager > 0.4 and not _warned:
				_warned = true
				sim.say("The heron is watching. Keep the fish deep until it is tired!", "warn", 2.4)
				sim.happened.emit("heron", {})
		if eager >= 1.0:
			stolen += 1
			eager = 0.0
			_warned = false
			_swoop = 0.9
			_from = Vector2(sim.hook_x(), 0.05)
			sim.break_off("The heron took it. It is not even sorry", "splash")
		if eager < 0.2:
			_warned = false

	func extra(_sim: Object, about: Dictionary) -> bool:
		return about.type == "unrobbed" and stolen == 0

	## Where its gauge is drawn: over its head, or below the HUD if that
	## would cover it (the pull bar and a two-line warning sit up there too).
	func gauge_spot(c: Object) -> Vector2:
		var stand: Vector2 = c.pos(c.left_edge() + 60.0, 0.0) + Vector2(0, -6.0 * c.u)
		if _swoop > 0.0:
			stand = stand.lerp(c.pos(_from.x, 0.0), sin(_swoop / 0.9 * PI))
		return c.clear_of_hud(stand + Vector2(0, -112.0 * c.u), GAUGE_WIDE * c.u, 9.0 * c.u, "Heron")

	func draw_over(c: Object, sim: Object) -> void:
		# It stands by the boat's left bank, leans as it grows keen, and swoops.
		var stand: Vector2 = c.pos(c.left_edge() + 60.0, 0.0) + Vector2(0, -6.0 * c.u)
		var lean := eager
		var u: float = c.u
		if _swoop > 0.0:
			stand = stand.lerp(c.pos(_from.x, 0.0), sin(_swoop / 0.9 * PI))
		var grey := Color("c3cff0")
		var body := stand + Vector2(0, -44.0 * u)
		c.draw_line(stand + Vector2(-5 * u, 0), body, Color("f6b93b"), 2.5 * u)
		c.draw_line(stand + Vector2(6 * u, 0), body, Color("f6b93b"), 2.5 * u)
		c.draw_colored_polygon(PackedVector2Array([body + Vector2(-30, 8) * u, body + Vector2(-6, -14) * u, body + Vector2(14, -8) * u, body + Vector2(12, 6) * u, body + Vector2(-8, 12) * u]), grey)
		var head := body + Vector2(lerpf(10.0, 44.0, lean), lerpf(-46.0, -14.0, lean)) * u
		c.draw_polyline(PackedVector2Array([body + Vector2(10, -4) * u, body + Vector2(lerpf(20.0, 26.0, lean), lerpf(-20.0, -24.0, lean)) * u, head]), grey, 6.0 * u)
		c.draw_circle(head, 7.0 * u, grey)
		c.draw_colored_polygon(PackedVector2Array([head + Vector2(4, -3) * u, head + Vector2(30, 5) * u, head + Vector2(4, 4) * u]), Color("ffb35c"))
		c.draw_circle(head + Vector2(2, -2) * u, 1.8 * u, Color("17141f"))
		c.draw_line(head + Vector2(-3, -5) * u, head + Vector2(-20, -10) * u, Color("4a4a80"), 2.5 * u)
		c.dashes(c.pos(c.left_edge(), TOP), c.pos(c.right_edge(), TOP), Color(0.76, 0.82, 1.0, 0.25 + 0.5 * eager))
		if eager > 0.03:
			c.gauge(stand + Vector2(0, -112.0 * u), GAUGE_WIDE * u, eager, Color("ff9d5c"), "Heron")


## Night: only the lamps show anything.
class Lamp extends Twist:
	const HOOK := 175.0
	const BOAT := 210.0

	func lights(sim: Object) -> Array:
		if sim.memory.get("lamp_out", false):
			return []
		return [[sim.boat_x, -0.02, BOAT], [sim.hook_x(), sim.d, HOOK]]

	func hides(sim: Object, fish: Dictionary) -> bool:
		if is_same(fish, sim.suitor) and fish.mood != "look":
			return false
		var at: Vector2 = sim.at(fish)
		return at.distance_to(sim.hook()) > HOOK and at.distance_to(Vector2(sim.boat_x, 0)) > BOAT


## Another angler, who fishes to a plan you can read.
class Rival extends Twist:
	var name := "Odda Tandy"
	var x := 1200.0
	var spot := 1200.0
	var mood := "row"           # row, fish, show
	var t := 0.0
	var kg := 0.0
	var mine := 0.0
	var spoiled := 0
	var last := ""
	var _next := 0.0
	var _taken := false
	var _seen := 0

	func begin(sim: Object) -> void:
		name = str(sim.plan.get("rival", name))
		x = sim.width * 0.78
		_plan_next(sim)
		spot = _next
		_plan_next(sim)

	func _plan_next(sim: Object) -> void:
		for i in 12:
			_next = sim.rng.randf_range(0.12, 0.88) * sim.width
			if absf(_next - spot) > 280.0:
				break

	func step(sim: Object, dt: float) -> void:
		t += dt
		while _seen < sim.landed.size():
			mine += float(sim.landed[_seen].kg)
			_seen += 1
		if sim.phase == "fight" and not _taken and sim.fight.fish.name != "boot" and mood != "show" and absf(sim.hook_x() - spot) < 170.0:
			_taken = true
			spoiled += 1
			sim.say("You got there first! Nothing here for " + name.get_slice(" ", 0), "good", 2.4)
		match mood:
			"row":
				x = move_toward(x, spot, 150.0 * dt)
				if absf(x - spot) < 1.0:
					mood = "fish"
					t = 0.0
			"fish":
				if t > 11.0:
					mood = "show"
					t = 0.0
					if _taken:
						last = "nothing"
					else:
						var catch: float = sim.rng.randf_range(1.2, 2.1) * (0.7 if sim.easy else 1.0)
						kg += catch
						last = "+%.1f kg" % catch
						sim.happened.emit("rival", {})
			"show":
				if t > 2.2:
					mood = "row"
					t = 0.0
					spot = _next
					_taken = false
					_plan_next(sim)

	func light_gone(sim: Object) -> bool:
		if mine > kg:
			sim.finish(true, "")
		else:
			sim.finish(false, "%s landed %.1f kg and you landed %.1f kg." % [name, kg, mine])
		return true

	func extra(_sim: Object, about: Dictionary) -> bool:
		return about.type == "spoil" and spoiled >= int(about.count)

	func goal(_sim: Object) -> Dictionary:
		return {"text": "You %.1f kg, %s %.1f kg" % [mine, name.get_slice(" ", 1), kg], "have": -1, "count": 0, "done": false}

	func settled(sim: Object, fish: Dictionary, record: Dictionary) -> bool:
		record.kept = true
		sim.say("%s: %.1f kg" % [c_name(sim, fish), record.kg], "good")
		sim._arrivals.append({"name": fish.name, "t": 4.0})
		return true

	func c_name(sim: Object, fish: Dictionary) -> String:
		return sim.Species.capital(sim.Species.one(fish.kind))

	func draw_over(c: Object, sim: Object) -> void:
		var u: float = c.u
		c.boat(c.pos(x, 0.0), Color("e3386b"), -1.0)
		if mood == "fish":
			c.draw_line(c.pos(x, 0.0) + Vector2(0, -36.0 * u), c.pos(x, 0.55), Color(1, 0.8, 0.85, 0.7), 1.5 * u)
		if mood == "show":
			c.tag(c.pos(x, 0.0) + Vector2(0, -74.0 * u), last)
		for i in 2:
			var where := spot if i == 0 else _next
			if i == 0 and mood == "show":
				continue
			var foot: Vector2 = c.pos(where, 0.0)
			var pole := 58.0 if i == 0 else 40.0
			var colour := Color("e3386b") if i == 0 else Color(0.89, 0.22, 0.42, 0.55)
			c.draw_line(foot, foot + Vector2(0, -pole * u), Color("f0ecfa"), 2.0 * u)
			c.draw_colored_polygon(PackedVector2Array([foot + Vector2(0, -pole) * u, foot + Vector2(26, -pole + 8) * u, foot + Vector2(0, -pole + 17) * u]), colour)
		c.beyond(x, 0.03, name.get_slice(" ", 1), Color("ff8fab"))
		if mood != "show" and absf(spot - x) > 60.0:
			c.beyond(spot, 0.11, "her spot", Color("ff8fab"))
		var a: Vector2 = c.pos(spot - 170.0, 0.015)
		var b: Vector2 = c.pos(spot + 170.0, 0.015)
		c.dashes(a, b, Color("ff8fab"))


## A legend with four resting places. Bubbles give him away.
class Lairs extends Twist:
	var spots: Array[float] = []
	var now := 0
	var _t := 0.0
	var _lonely := 0.0

	func begin(sim: Object) -> void:
		for i in 4:
			spots.append((0.14 + i * 0.24 + sim.rng.randf_range(-0.05, 0.05)) * sim.width)
		now = 0 if sim.rng.randf() < 0.5 else 3
		_t = 40.0

	func step(sim: Object, dt: float) -> void:
		_t -= dt
		_lonely = _lonely + dt if absf(sim.boat_x - spots[now]) > 320.0 else 0.0
		var busy: bool = sim.phase == "fight" or (not sim.suitor.is_empty() and sim.suitor.name == str(sim.plan.lairs))
		if _t <= 0.0 and not busy:
			_t = 45.0
			now = (now + (1 if sim.rng.randf() < 0.5 else 3)) % 4
			sim.say("The bubbles stop. He has moved to another place", "warn", 3.0)
		for fish in sim.fishes:
			if fish.name == str(sim.plan.lairs):
				fish.home = [(spots[now] - 40.0) / sim.width, (spots[now] + 40.0) / sim.width]
				if sim.clock < 0.1:
					fish.x = spots[now]
				if absf(fish.x - spots[now]) > 60.0 and not is_same(fish, sim.suitor):
					fish.x = move_toward(fish.x, spots[now], 160.0 * dt)
					fish.way = signf(spots[now] - fish.x)

	func draw_over(c: Object, sim: Object) -> void:
		if sim.phase == "fight" and sim.fight.fish.name == str(sim.plan.lairs):
			return
		if _lonely > 12.0:
			c.beyond(spots[now], 0.05, "bubbles", Color("bfe8ff"))
		var from: float = sim.kinds[str(sim.plan.lairs)].depth[1]
		for i in 9:
			var rise := fposmod(sim.clock * 0.16 + i * 0.111, 1.0)
			var at: Vector2 = c.pos(spots[now] + sin(rise * 9.0 + i) * 9.0, from * (1.0 - rise))
			c.glint(at, (2.0 + 4.0 * rise) * c.u)
		var ring := fposmod(sim.clock * 0.5, 1.0)
		c.draw_arc(c.pos(spots[now], 0.0) + Vector2(0, 4.0 * c.u), (8.0 + 30.0 * ring) * c.u, PI, TAU, 14, Color(1, 1, 1, 0.7 * (1.0 - ring)), 2.0 * c.u)


## The lesson: each thing is done once, for real, with nothing to lose.
class Lesson extends Twist:
	var part := 0               # row, sink, wait, fight, done
	var target := 0.0
	var touch := true
	var _held := 0.0

	func begin(sim: Object) -> void:
		target = sim.boat_x + 210.0

	func step(sim: Object, dt: float) -> void:
		sim.chatter = false
		match part:
			0:
				_tell(sim, "The boat: touch the water under the flag, and it rows there" if touch else "The boat: hold D until you reach the flag")
				if absf(sim.boat_x - target) < 45.0:
					part = 1
					sim.happened.emit("answered", {"good": true})
			1:
				if absf(sim.boat_x - target) > 130.0:
					part = 0
				elif sim.taps:
					_tell(sim, "The hook: touch the water at the dashed line. The hook goes that deep" if touch else "The hook: hold S until it reaches the dashed line")
				else:
					_tell(sim, "The hook: hold at the dashed line. Let go, and the hook stays there" if touch else "The hook: hold S until it reaches the dashed line, then let go")
				_held = _held + dt if absf(sim.d - 0.45) < 0.07 and sim._still > 0.1 else 0.0
				if _held > 0.4:
					part = 2
					sim.happened.emit("answered", {"good": true})
					_send(sim)
			2:
				if sim.phase == "fight":
					part = 3
				elif sim.suitor.is_empty():
					if absf(sim.d - 0.45) > 0.12:
						part = 1
					elif sim.message_left <= 0.0:
						_send(sim)
				elif sim.suitor.mood == "bite":
					sim.suitor.t = maxf(sim.suitor.t, 0.9)   # in the lesson it waits for you
				elif sim.suitor.mood in ["look", "come"]:
					_tell(sim, "A perch has seen the worm. Keep still and wait")
			3:
				if sim.phase == "fish":
					if sim.landed.size() > 0:
						part = 4
						sim.finish(true, "")
					elif sim.message_left <= 0.0:
						part = 1

	func fighting(sim: Object, fight: Dictionary, _dt: float) -> void:
		if fight.stage == "calm" and sim.message_left <= 0.05:
			_tell(sim, ("Tap" if sim.taps else "Hold") + ("" if touch else " Space") + " to reel. Keep the white mark in the green")
		elif fight.stage == "tell":
			_tell(sim, "It is about to run. LET GO until it stops!")
		elif fight.stage == "move":
			_tell(sim, "Let it run: that is what tires it")

	func _tell(sim: Object, text: String) -> void:
		sim.say(text, "", 0.3)

	func _send(sim: Object) -> void:
		for fish in sim.fishes:
			if fish.name == "perch":
				var side := -1.0 if sim.rng.randf() < 0.5 else 1.0
				fish.x = sim.hook_x() + side * 150.0
				fish.d = sim.d + 0.02
				fish.way = -side
				fish.wary = 0.0
				fish.mood = "look"
				fish.t = 0.8
				fish.from = sim.d
				sim.suitor = fish
				return

	func draw_over(c: Object, sim: Object) -> void:
		if part == 0:
			var foot: Vector2 = c.pos(target, 0.0)
			c.draw_line(foot, foot + Vector2(0, -52.0 * c.u), Color("f0ecfa"), 3.0 * c.u)
			c.draw_colored_polygon(PackedVector2Array([foot + Vector2(0, -52) * c.u, foot + Vector2(28, -43) * c.u, foot + Vector2(0, -33) * c.u]), Color("ffd166"))
			var under: Vector2 = c.pos(target, 0.12)
			c.draw_arc(under, (16.0 + 5.0 * sin(sim.clock * 4.0)) * c.u, 0.0, TAU, 24, Color("ffd166"), 3.0 * c.u)
		elif part == 1:
			c.dashes(c.pos(sim.boat_x - 90.0, 0.45), c.pos(sim.boat_x + 90.0, 0.45), Color("ffd166"), 4.0)
			if touch:
				c.draw_arc(c.pos(sim.boat_x + 55.0, 0.45), (16.0 + 5.0 * sin(sim.clock * 4.0)) * c.u, 0.0, TAU, 24, Color("ffd166"), 3.0 * c.u)
