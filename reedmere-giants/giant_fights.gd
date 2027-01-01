extends RefCounted
## How each giant fights. Each is a `driver`: a script Reedmere hands the whole
## fight to, as `begin(sim, fight)` once and `step(sim, fight, dt)` sixty times a
## second. `sim.pull` eases the line towards a pull, `sim.line_fails` parts or
## slips it, and `sim.fight_on` runs an ordinary fight for a while.

## What all four share.
class Giant extends RefCounted:
	func begin(_sim: Object, _f: Dictionary) -> void:
		pass

	func tire(sim: Object, f: Dictionary, by: float) -> void:
		f.stamina = clampf(float(f.stamina) - by * (1.25 if sim.easy else 1.0), 0.0, 1.0)

	## Bringing in a giant that has nothing left.
	func bring_in(sim: Object, dt: float) -> void:
		sim.pull(0.5 if sim.holding else 0.14, dt)
		if sim.holding:
			sim.d -= 0.13 * dt
		if sim.d <= 0.04:
			sim.land()


## Bargeman tows the boat. Two things run out: open water, and line.
class Bargeman extends Giant:
	var way := 1.0
	var spool := 1.0            # line left to give
	var bumps := 0
	var _turn := 8.0
	var _held := 0.0
	var _warned := false

	func begin(sim: Object, f: Dictionary) -> void:
		super(sim, f)
		way = 1.0 if sim.boat_x < sim.width * 0.5 else -1.0
		f.side = way
		f.stage = "calm"
		sim.say("Bargeman! He is towing the boat", "warn", 2.5)

	func words(sim: Object, touch: bool) -> String:
		if sim.fight.stamina <= 0.0:
			return "He is done. Bring him in!"
		if spool < 0.35:
			return "Line nearly out! " + ("Hold" if touch else "Hold Space") + " to win some back"
		return "Hold tires him. Let go slows the boat"

	func step(sim: Object, f: Dictionary, dt: float) -> void:
		f.tows = f.stamina > 0.0
		f.sway = move_toward(float(f.sway), way * 150.0 if f.tows else 0.0, 130.0 * dt)
		if f.stamina <= 0.0:
			f.stage = "calm"
			sim.tow = move_toward(sim.tow, 0.0, 200.0 * dt)
			bring_in(sim, dt)
			return
		var part: float = 1.0 - f.stamina
		_turn -= dt
		_held = _held + dt if sim.holding else maxf(0.0, _held - dt * 2.2)
		var goal := 0.0
		var slack := 1.0
		if f.stage == "swing":
			goal = 0.6 if sim.holding else 0.0
			slack = 1.6
			sim.tow = move_toward(sim.tow, way * 60.0, 260.0 * dt)
			if _turn <= 0.0:
				f.stage = "calm"
				f.move = ""
				_turn = sim.rng.randf_range(6.5, 9.5) - part * 2.0
		else:
			goal = (0.58 + 0.1 * _held) if sim.holding else 0.3
			spool = clampf(spool + (0.06 if sim.holding else -0.085) * dt, 0.0, 1.0)
			if spool <= 0.0:
				goal = 1.5
			sim.tow = move_toward(sim.tow, way * ((118.0 + 45.0 * part) if sim.holding else 24.0), 170.0 * dt)
			tire(sim, f, (0.013 if sim.holding else 0.002) * dt)
			if f.stage == "calm" and _turn <= 0.0:
				_tell_turn(sim, f)
			elif f.stage == "tell" and _turn <= 0.0:
				f.stage = "swing"
				way = -way
				f.side = way
				_turn = 1.3
				_warned = false
				sim.happened.emit("move", {"move": "turn"})
		sim.pull(goal, dt)
		sim.d = move_toward(sim.d, lerpf(0.4, 0.8, f.stamina), 0.05 * dt)
		var room: float = (sim.width - 70.0 - sim.boat_x) if way > 0.0 else (sim.boat_x - 70.0)
		if room < 330.0 and not _warned and f.stage == "calm":
			_warned = true
			sim.say("Posts ahead! Let go until he turns", "warn", 2.2)
			sim.happened.emit("tell", {"move": "posts"})
			_turn = minf(_turn, 4.5)
		if room <= 0.0:
			bumps += 1
			way = -way
			f.side = way
			sim.tow = way * 90.0
			f.stage = "swing"
			_turn = 1.2
			_warned = false
			sim.happened.emit("wrong", {})
			if bumps >= 3:
				sim.memory.bumps = 0
				sim.break_off("Three knocks on the posts, and the line went under the boat", "snap", 6.0)
				return
			sim.say("You hit the posts! %d of 3" % bumps, "bad", 2.4)
		sim.line_fails(dt, slack)

	func _tell_turn(sim: Object, f: Dictionary) -> void:
		f.stage = "tell"
		f.move = "turn"
		_turn = 0.95 if not sim.easy else 1.4
		sim.say("He is turning: hold, and take up the slack!", "warn", 1.6)
		sim.happened.emit("tell", {"move": "turn"})

	func draw(c: Object, sim: Object) -> void:
		var at: Vector2 = c.pos(sim.boat_x, 0.0) + Vector2(0, 30.0 * c.u)
		c.gauge(at, 90.0 * c.u, spool, Color("ffd98a") if spool > 0.35 else Color("ff8f6b"))
		c.tag(at + Vector2(0, 34.0 * c.u), "Line left")
		# The wake he pulls.
		for i in 3:
			var back: Vector2 = c.pos(sim.boat_x - signf(sim.tow) * (80.0 + i * 26.0), 0.0)
			c.draw_line(back, back + Vector2(-signf(sim.tow) * 16.0, 0) * c.u, Color(1, 1, 1, clampf(absf(sim.tow) / 160.0, 0.0, 0.8)), 3.0 * c.u)


## Slumber Tom goes slack. Bubbles say whether he means it.
class Tom extends Giant:
	var act := ""               # sham or rest
	var _left := 0.0
	var _next := 5.0
	var _tight := 0.0
	var _work := 0.0
	var _last := "rest"

	func words(sim: Object, _touch: bool) -> String:
		if sim.fight.stamina <= 0.0:
			return "The show is over. Bring him in!"
		if act != "":
			return "He has gone slack. Is he asleep, or acting?"
		return "Reeling in..." if sim.holding else "Hold to reel"

	func step(sim: Object, f: Dictionary, dt: float) -> void:
		if act == "":
			_next -= dt
			if f.stage == "calm" and f.stamina > 0.0 and (_next <= 0.0 or sim.d < 0.12):
				if sim.d < 0.12:
					sim.d = 0.12
				_begin_act(sim, f)
				return
			sim.fight_on(dt)
			return
		_left -= dt
		if sim.d < 0.32:
			sim.d += 0.14 * dt      # he sinks a little, where his bubbles show
		f.fish.beat = float(f.fish.beat) + dt * (2.4 if act == "sham" else -1.5)
		if act == "sham":
			sim.pull(0.86 if sim.holding else 0.0, dt)
			if f.tension > 0.62:
				_tight += dt
			if _tight > 0.22:
				_burst(sim, f)
				return
			if sim.holding:
				sim.d = maxf(sim.d - 0.03 * dt, 0.1)
		else:
			sim.pull(0.6 if sim.holding else 0.13, dt)
			if sim.holding:
				_work += dt
				sim.d = maxf(sim.d - 0.12 * dt, 0.08)
		if sim.line_fails(dt):
			return
		if _left <= 0.0:
			if act == "sham":
				tire(sim, f, 0.06)
				sim.say("You didn't believe it. He looks put out", "good", 2.2)
				sim.happened.emit("answered", {"good": true})
			elif _work > 1.7:
				tire(sim, f, 0.06)
				sim.say("That one was real, and you made use of it", "good", 2.2)
				sim.happened.emit("answered", {"good": true})
			else:
				sim.say("He really was resting. Now he is fresh again", "bad", 2.2)
				tire(sim, f, -0.05)
			_end_act(sim, f)

	func _begin_act(sim: Object, f: Dictionary) -> void:
		act = "sham" if _last == "rest" or sim.rng.randf() < 0.45 else "rest"
		_last = act
		_left = sim.rng.randf_range(4.2, 5.6)
		_tight = -1.0                # a moment to notice, whatever the hand was doing
		_work = 0.0
		f.belly = true
		f.stage = "act"
		f.move = ""
		sim.message_left = 0.0
		sim.happened.emit("look", {})

	func _end_act(sim: Object, f: Dictionary) -> void:
		act = ""
		f.belly = false
		f.stage = "calm"
		f.t = 1.3
		_next = sim.rng.randf_range(4.5, 8.0)

	func _burst(sim: Object, f: Dictionary) -> void:
		_end_act(sim, f)
		tire(sim, f, -0.06)
		f.tension = 0.86
		f.stage = "move"
		f.move = "run"
		f.lasts = 1.7
		f.t = 1.7
		f.bad = 0.0
		f.whole = 0.0
		sim.say("He was acting! Let go!", "bad", 1.7)
		sim.happened.emit("move", {"move": "run"})

	func draw(c: Object, sim: Object) -> void:
		if act != "sham":
			return
		var from: Vector2 = c.pos(sim.hook_x(), sim.d)
		for i in 7:
			var rise := fposmod(sim.clock * 0.9 + i * 0.143, 1.0)
			var at: Vector2 = from + Vector2(sin(rise * 8.0 + i) * 9.0, -16.0 - rise * 90.0) * c.u
			if at.y > c.pos(0.0, 0.0).y:
				c.glint(at, (4.0 + 5.0 * rise) * c.u)


## Widow Sedge makes for the weed on one side or the other. Holding on the
## other side of her leans the rod and turns her.
class Widow extends Giant:
	var leans := true
	var off := 0.0              # -1 is the weed on the left, 1 on the right
	var push := 0.0
	var caught := 0
	var _t := 1.6
	var _good := 0.0
	var _whole := 0.0
	var _again := 0
	var _feint := false

	func words(sim: Object, touch: bool) -> String:
		if sim.fight.stamina <= 0.0:
			return "She gives in. Bring her up!"
		if sim.fight.stage == "weed":
			return "In the weed! Hold to drag her out"
		if sim.fight.stage == "calm":
			return "Hold on either side to reel" if touch else "Hold A or D to reel"
		return ""

	func step(sim: Object, f: Dictionary, dt: float) -> void:
		f.sway = off * 230.0
		if f.stamina <= 0.0:
			f.stage = "calm"
			off = move_toward(off, 0.0, 0.5 * dt)
			bring_in(sim, dt)
			return
		_t -= dt
		var part: float = 1.0 - f.stamina
		var lean: float = float(sim.lean) if sim.holding else 0.0
		match str(f.stage):
			"weed":
				sim.pull(0.7 if sim.holding else 0.25, dt)
				if sim.holding:
					off = move_toward(off, 0.0, 0.42 * dt)
				if absf(off) < 0.45:
					_rest(sim, f)
			"tell":
				sim.pull(0.55 if sim.holding else 0.2, dt)
				if _t <= 0.0:
					if _feint:
						_feint = false
						push = -push
						f.side = push
						_t = 0.75
						sim.say("No: the other way!", "warn", 1.4)
						sim.happened.emit("tell", {"move": "side"})
					else:
						f.stage = "move"
						_t = sim.rng.randf_range(2.0, 2.9)
						_good = 0.0
						_whole = 0.0
						sim.say(_order(), "warn", _t)
						sim.happened.emit("move", {"move": "side"})
			"move":
				_whole += dt
				if lean == -push:
					sim.pull(1.1, dt, 0.8)
					off = move_toward(off, -push * 0.3, 0.38 * dt)
					_good += dt
				elif lean == push:
					sim.pull(0.3, dt)
					off += push * (0.5 + 0.15 * part) * dt
				else:
					sim.pull(0.3, dt)
					off += push * (0.3 + 0.1 * part) * dt
				if absf(off) >= 1.0:
					caught += 1
					off = signf(off)
					tire(sim, f, -0.06)
					sim.happened.emit("wrong", {})
					if caught >= 3:
						sim.break_off("Three times into the weed, and she is home", "snap", 6.0)
						return
					f.stage = "weed"
					f.move = ""
					sim.say("She made the weed. %d of 3" % caught, "bad", 2.0)
				elif _t <= 0.0:
					if _good > _whole * 0.45:
						tire(sim, f, 1.0 / 24.0)
						sim.say("You turned her", "good", 1.2)
						sim.happened.emit("answered", {"good": true})
					else:
						sim.say("She went where she liked", "bad", 1.2)
						sim.happened.emit("answered", {"good": false})
					if _again > 0:
						_again -= 1
						_tell(sim, f)
					else:
						_rest(sim, f)
			_:
				sim.pull(0.56 if sim.holding else 0.0, dt)
				off = move_toward(off, 0.0, 0.16 * dt)
				if sim.holding:
					sim.d = maxf(sim.d - 0.02 * dt, 0.3)
				if _t <= 0.0:
					_again = 1 if part > 0.6 and sim.rng.randf() < 0.6 else 0
					_tell(sim, f)
		sim.line_fails(dt)

	func _order() -> String:
		return "Lean right!" if push < 0.0 else "Lean left!"

	func _tell(sim: Object, f: Dictionary) -> void:
		push = 1.0 if sim.rng.randf() < 0.5 else -1.0
		if absf(off) > 0.55:
			push = -signf(off)
		_feint = f.stamina < 0.7 and sim.rng.randf() < 0.4
		f.side = push
		f.move = "side"
		f.stage = "tell"
		_t = (0.85 if not sim.easy else 1.2)
		sim.say("She turns for the weed on the %s. %s" % ["left" if push < 0.0 else "right", _order()], "warn", _t)
		sim.happened.emit("tell", {"move": "side"})

	func _rest(sim: Object, f: Dictionary) -> void:
		f.stage = "calm"
		f.move = ""
		_t = sim.rng.randf_range(1.2, 2.2)

	func draw(c: Object, sim: Object) -> void:
		# The weed walls she is making for, and how near she is.
		var middle: float = sim.boat_x + sim.flow * sim.d * sim.d
		for side in [-1.0, 1.0]:
			for k in 7:
				var sway: float = sin(sim.clock + k * 1.7) * 8.0 * c.motion
				var foot: Vector2 = c.pos(middle + side * (262.0 + k * 9.0), 1.0)
				var top: Vector2 = c.pos(middle + side * (250.0 + k * 12.0) + sway, 0.3 + 0.06 * (k % 3))
				c.draw_polyline(PackedVector2Array([foot, foot.lerp(top, 0.5) + Vector2(-sway * c.u, 0), top]), Color("3fb083") if k % 2 == 0 else Color("23705a"), 7.0 * c.u)
		if sim.holding and sim.fight.stage != "calm":
			var from: Vector2 = c.pos(middle, sim.d)
			c.tag(from + Vector2(sim.lean * 70.0, 70.0) * c.u, "Leaning left" if sim.lean < 0 else "Leaning right")


## Nightmouth charges the boat, and swallows the lamplight.
class Nightmouth extends Giant:
	var out := false
	var _left := 0.0
	var _next := 14.0
	var _phase := 0.0

	func words(sim: Object, _touch: bool) -> String:
		if sim.fight.stamina <= 0.0:
			return "He has had enough. Bring him up!"
		if out:
			return "Dark! Keep the mark in the green, by feel"
		return "Reeling in..." if sim.holding else "Hold to reel"

	func step(sim: Object, f: Dictionary, dt: float) -> void:
		if not out:
			_next -= dt
			if f.stage == "calm" and f.stamina > 0.0 and (_next <= 0.0 or sim.d < 0.12):
				sim.d = maxf(sim.d, 0.12)
				out = true
				sim.memory.lamp_out = true
				_left = sim.rng.randf_range(5.5, 7.5)
				_phase = sim.rng.randf() * TAU
				f.stage = "act"
				f.move = ""
				sim.message_left = 0.0
				sim.happened.emit("tell", {"move": "dark"})
				return
			sim.fight_on(dt)
			return
		_left -= dt
		_phase += dt
		f.fish.beat = float(f.fish.beat) + dt * 3.0
		# He leans on the line and eases off, with no warning but the pull.
		var gust: float = sin(_phase * 1.5) * 0.24 + sin(_phase * 2.7) * 0.1
		sim.pull(clampf((0.98 if sim.holding else 0.1) + gust, 0.0, 1.25), dt, 0.8)
		sim.d = clampf(sim.d + (-0.03 if sim.holding else 0.03) * dt, 0.1, 0.95)
		if sim.line_fails(dt):
			sim.memory.lamp_out = false
			return
		if _left <= 0.0:
			out = false
			sim.memory.lamp_out = false
			_next = sim.rng.randf_range(12.0, 17.0)
			f.stage = "calm"
			f.t = 1.4
			tire(sim, f, 0.06)
			sim.say("The lamp is lit again, and he is still there", "good", 2.2)
			sim.happened.emit("answered", {"good": true})


## A roach on the hook, kept down in the dark for something larger. It never
## breaks the line. The twist `hunt` does the rest.
class Little extends RefCounted:
	func words(_sim: Object, _touch: bool) -> String:
		return "Hold to lift the roach, let go to sink it"

	func begin(_sim: Object, _f: Dictionary) -> void:
		pass

	func step(sim: Object, _f: Dictionary, dt: float) -> void:
		sim.pull(0.45 if sim.holding else 0.22, dt)
		sim.d = clampf(sim.d + (-0.13 if sim.holding else 0.1) * dt, 0.12, 0.9)


## Junk on the bed: swung up with pulls in time.
class Haul extends RefCounted:
	var mark := 0.0             # where the swinging mark is, 0 to 1
	var speed := 1.1
	var got := 0
	var bad := 0
	var swing := 0.0
	var _was := true
	const NEED := 6
	const LOW := 0.36
	const HIGH := 0.64

	func begin(sim: Object, f: Dictionary) -> void:
		speed = float(f.fish.get("swing", 1.1)) * (0.75 if sim.easy else 1.0)
		f.tension = 0.3
		f.quiet = true          # no pull to watch, only the swing
		_was = true

	func words(sim: Object, touch: bool) -> String:
		return ("Tap" if touch else "Press Space") + " when the mark is in the light part: %d of %d" % [got, NEED]

	func step(sim: Object, f: Dictionary, dt: float) -> void:
		swing += dt * speed * PI
		mark = 0.5 - 0.5 * cos(swing)
		f.tension = move_toward(f.tension, 0.3, dt)
		var pressed: bool = sim.holding and not _was
		if sim.taps and sim.holding:
			sim.holding = false
		_was = sim.holding
		if pressed:
			if mark > LOW and mark < HIGH:
				got += 1
				f.tension = 0.6
				# Each good pull changes the swing: heavier, then lighter.
				speed *= 1.22 if got % 2 == 1 else 0.84
				sim.happened.emit("answered", {"good": true})
			else:
				got = maxi(0, got - 1)
				bad += 1
				sim.memory.bad_pulls = int(sim.memory.get("bad_pulls", 0)) + 1
				sim.say("It slips back", "bad", 0.7)
				sim.happened.emit("answered", {"good": false})
		var goal: float = lerpf(float(f.fish.home_d), 0.0, float(got) / NEED)
		sim.d = move_toward(sim.d, maxf(goal, 0.03), 0.6 * dt)
		if got >= NEED and sim.d <= 0.05:
			sim.memory.cleared = f.fish.junk
			sim._line_free()

	func draw_catch(c: Object, sim: Object, at: Vector2) -> void:
		sim.memory.painter.junk(c, int(sim.fight.fish.junk), at + Vector2(0, 26.0 * c.u), sin(swing) * 0.25)

	func draw(c: Object, sim: Object) -> void:
		var wide: float = 290.0 * c.u
		var at: Vector2 = c.pos(sim.hook_x(), sim.d) + Vector2(-wide * 0.5, 78.0 * c.u)
		var tall: float = 26.0 * c.u
		c.draw_rect(Rect2(at - Vector2(4, 4) * c.u, Vector2(wide, tall) + Vector2(8, 8) * c.u), Color("17141f"))
		c.draw_rect(Rect2(at, Vector2(wide, tall)), Color("4a3f86"))
		c.draw_rect(Rect2(at + Vector2(wide * LOW, 0), Vector2(wide * (HIGH - LOW), tall)), Color("8ff0d8"))
		var x := at.x + wide * mark
		c.draw_rect(Rect2(x - 5.0 * c.u, at.y - 7.0 * c.u, 10.0 * c.u, tall + 14.0 * c.u), Color("17141f"))
		c.draw_rect(Rect2(x - 3.0 * c.u, at.y - 5.0 * c.u, 6.0 * c.u, tall + 10.0 * c.u), Color("ffd98a"))
