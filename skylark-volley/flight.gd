extends RefCounted
## One flight, from the first raider to the last: everything that moves, and
## nothing that is drawn. It runs in steps of a sixtieth of a second however
## fast the screen is, so a flight turns out the same on a slow phone.
##
## The field always holds as much sky as 1280 by 720 units, in the shape of the
## screen: tall and narrow upright, low and wide on its side. Places are parts
## of it, 0 to 1, and speeds down the screen follow its height, so a raider is
## in the sky for as long either way.

const Attacks := preload("attacks.gd")
const STEP := 1.0 / 60.0
const AREA := 1280.0 * 720.0
const LAMPS := 8
const WAYS := ["weave", "straight", "dive", "swoop", "perch", "left", "right", "rise", "chase"]
const FORMS := ["file", "row", "vee", "stair", "pair", "rain"]
const FACTS := {"health": 1.0, "speed": 100.0, "sway": 0.0, "shots": 0.0, "points": 10, "size": 20.0, "colour": "f0ecfa"}
const HINTS := {"fan": "Aimed shots: step aside", "ring": "A ring: find the gap", "beam": "A beam: follow the arrow to the safe side", "charge": "Get out of the lane", "curtain": "Go through the door",
	"bolts": "Leave the marked columns", "spiral": "Turn with the spiral", "walls": "A wall: find the gap", "gust": "A gust is coming", "rise": "Shots from below", "call": "Help is coming for it", "clouds": "It hides in the cloud"}

var send_event := Callable()   # (name, payload): the game's events
var cue := Callable()          # (name): a sound
var plan := {}
var rules := {}
var opts := {}
var classic := false
var rng := RandomNumberGenerator.new()

var W := 1280.0
var H := 720.0
var fx := 1.0
var fy := 1.0
var fs := 1.0                  # their shots, a little faster in a taller sky
var fall := 1.0                # how fast things come down
var band := 1.0                # the part of the width that raiders use
var clock := 0.0               # seconds flown
var t := 0.0                   # seconds on the timetable: it waits for captains
var over := false
var won := false
var why := ""                  # what the last hit was

var kite := Vector2.ZERO
var keys := Vector2.ZERO
var kite_facts := {}
var tails: Array = []          # the facts of each tail worn
var tail_ids: Array = []
var lives := 3
var full_lives := 3
var lines := 1
var safe := 0.0
var shield := 0.0              # seconds until it is back; 0 is up
var act_wait := 0.0            # seconds until the tail's button works again
var act_full := 1.0
var trail := PackedVector2Array()
var glow := 0.0                # how far the kite lights a dark sky
var moved := 0.0
var heading := Vector2.ZERO    # units a second, smoothed

var points := 0
var downed := 0
var streak := 0
var best_streak := 0
var hits := 0
var lamps: Array[bool] = []
var seeds := 0
var seeds_seen := 0
var gates_passed := 0
var gates_seen := 0
var bolted := 0
var boss_hits := 0             # taken while a captain or guardian was there
var boss_seconds := 0.0
var got_past := 0

var raiders: Array[Dictionary] = []
var guardian := {}             # the captain or guardian in the sky, or empty
var mine_at := PackedVector2Array()
var mine_way := PackedVector2Array()
var mine_harm := PackedFloat32Array()
var mine_kind := PackedByteArray()   # 0 a shot, 1 a needle, 2 a spark
var mine_last := PackedInt32Array()
var shot_at := PackedVector2Array()
var shot_way := PackedVector2Array()
var catches: Array[Dictionary] = []  # {what, at, age}: things to fly into
var gates: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var clouds: Array[Dictionary] = []
var winds: Array[Dictionary] = []
var wind := 0.0                # units a second, now
var balloon := {}
var arrows: Array[Dictionary] = []   # {at, way, until}: something comes in there
var marks: Array[Dictionary] = []    # {points, closed, until, from}: outlines of what is coming
var beam := {}                 # {at, way, live}
var spots := {}                # a place by name, for games built on this one: {at, until}
var notes: Array[Dictionary] = []    # what the view has yet to show: {what, at, ...}

var note := ""
var note_until := 0.0
var held := {}                 # why the timetable waits: {for, until}
var place := {}                # the last checkpoint

var _next := 0
var _later: Array[Dictionary] = []
var _left := 0.0
var _fire := 0.0
var _volley := 0
var _serial := 0
var _aim := Vector2.ZERO
var _facts := {}
var _told := {}
var _volleys := 0
var _boss_done := false
var _lamp_until := 0.0
var _encore := 0
var _sparks := {}
var _shot_pace := 1.0
var _wait_pace := 1.0
var _step_before := Vector2.ZERO


# ------------------------------------------------------------------- setting up

func start(the_plan: Dictionary, the_rules: Dictionary, the_opts: Dictionary, shape: Vector2, seed_number := 0, from := {}) -> void:
	plan = the_plan
	rules = the_rules
	opts = the_opts
	classic = plan.get("classic", false)
	if seed_number == 0:
		rng.randomize()
	else:
		rng.seed = seed_number
	fit(shape)
	for i in LAMPS:
		lamps.append(true)
	var given := clampi(int(Variations.rule("kite.lives", 3)), 1, 99)
	if classic:
		full_lives = given
		kite = Vector2(W * 0.5, H * 0.833)
	else:
		kite_facts = rules.kites.get(opts.get("kite", ""), {})
		for id: Variant in opts.get("tails", []):
			if rules.tails.has(id):
				tail_ids.append(id)
				tails.append(rules.tails[id])
		full_lives = maxi(1, int(kite_facts.get("hearts", 4)) + given - 3)
		if opts.get("gentle", false):
			full_lives += 2
			_shot_pace = 0.75
			_wait_pace = 1.3
		elif opts.get("bold", false):
			full_lives = maxi(2, full_lives - 2)
			_shot_pace = 1.2
			_wait_pace = 0.8
		# Later skies are hotter: their shots a little faster and closer together.
		_shot_pace *= clampf(float(plan.get("heat", 1.0)), 0.5, 2.0)
		_wait_pace /= clampf(float(plan.get("heat", 1.0)), 0.5, 2.0)
		kite = Vector2(W * 0.5, H * 0.78)
		lines = 2
		glow = 250.0 if plan.get("dark", false) else 0.0
		for tail: Dictionary in tails:
			if tail.has("act"):
				act_full = float(tail.get("wait", 12.0))
		if plan.has("balloon"):
			balloon = {"at": Vector2(W * 0.5, H * 0.5), "hearts": int(plan.balloon), "full": int(plan.balloon), "hurt": 0.0}
	lives = full_lives
	_aim = kite
	for i in 12:
		trail.append(kite + Vector2(0, 10.0 * i))
	if not from.is_empty():
		_take_up(from)
	say("Drag to fly" if classic else str(plan.get("opening", "")), 2.5)


func fit(shape: Vector2) -> void:
	var aspect := clampf(shape.x / maxf(shape.y, 1.0), 0.42, 2.4)
	var was := Vector2(W, H)
	W = sqrt(AREA * aspect)
	H = AREA / W
	fx = W / 1280.0
	fy = H / 720.0
	# A wide sky gives less warning and more ground to cover. So there raiders
	# keep to the middle of it, come down slower, and their shots do too.
	var wide := clampf((W / H - 1.0) / 1.0, 0.0, 1.0)
	fs = pow(fy, 0.4) if classic else pow(fy, 0.6) * (1.0 - 0.15 * wide)
	band = 1.0 if classic else minf(1.0, 900.0 / W)
	fall = fy * (1.0 if classic else 1.0 - 0.16 * wide)
	if clock <= 0.0 or was.is_equal_approx(Vector2(W, H)):
		return
	# The screen was turned: everything keeps its part of the sky.
	var by := Vector2(W, H) / was
	kite *= by
	_aim *= by
	for r in raiders:
		r.at *= by
		r.home *= by.x
		if r.has("aim_at"):
			r.aim_at *= by
	for i in mine_at.size():
		mine_at[i] *= by
	for i in shot_at.size():
		shot_at[i] *= by
	for i in trail.size():
		trail[i] *= by
	for list: Array in [catches, clouds, arrows]:
		for one: Dictionary in list:
			one.at *= by
	for gate in gates:
		gate.y *= by.y
	for mark in marks:
		for i in mark.points.size():
			mark.points[i] *= by
	for one: String in spots:
		spots[one].at *= by
	if not balloon.is_empty():
		balloon.at *= by
	beam = {}


## Where a part of the sky, 0 to 1 from the left, is.
func across(part: float) -> float:
	return W * (0.5 + (part - 0.5) * band)


## Everything about a kind of raider, with anything missing or senseless put right.
func facts_of(kind: String) -> Dictionary:
	if not _facts.has(kind):
		var made := FACTS.duplicate()
		for table: Variant in [rules.get("more", {}), Variations.rule("raiders")]:
			if table is Dictionary and table.get(kind) is Dictionary:
				made.merge(table[kind], true)
		for key: String in ["health", "speed", "sway", "shots", "size"]:
			made[key] = float(made[key]) if made[key] is float or made[key] is int else float(FACTS[key])
		made.health = maxf(made.health, 1.0)
		made.size = clampf(made.size, 4.0, 200.0)
		made.speed = maxf(made.speed, 5.0)
		_facts[kind] = made
	return _facts[kind]


func knows(kind: String) -> bool:
	return (Variations.rule("raiders") is Dictionary and (Variations.rule("raiders") as Dictionary).has(kind)) or rules.get("more", {}).has(kind)


func _checkpoint() -> void:
	var mask := 0
	for i in LAMPS:
		mask |= int(lamps[i]) << i
	place = {"row": _next, "t": t, "boss": not _boss_done and _next >= (plan.flights as Array).size(), "lines": maxi(lines, 3), "lamps": mask, "points": points, "downed": downed, "streak": streak, "best_streak": best_streak, "hits": hits,
		"seeds": seeds, "seeds_seen": seeds_seen, "gates": gates_passed, "gates_seen": gates_seen, "bolted": bolted, "boss_hits": boss_hits, "past": got_past, "balloon": int(balloon.get("hearts", 0))}
	_event("sky.checkpoint", {"sky": str(plan.get("id", ""))})


func _take_up(from: Dictionary) -> void:
	_next = clampi(int(from.row), 0, (plan.flights as Array).size())
	t = float(from.t)
	clock = maxf(t, 1.0)
	lines = clampi(int(from.lines), 1, 5)
	for i in LAMPS:
		lamps[i] = int(from.lamps) >> i & 1 == 1
	if lit() < int(plan.get("guard", 1)) + 2:
		for i in LAMPS:
			lamps[i] = lamps[i] or i % 2 == 0
	points = int(from.points)
	downed = int(from.downed)
	streak = int(from.streak)
	best_streak = int(from.best_streak)
	hits = int(from.hits)
	seeds = int(from.seeds)
	seeds_seen = int(from.seeds_seen)
	gates_passed = int(from.gates)
	gates_seen = int(from.gates_seen)
	bolted = int(from.bolted)
	boss_hits = int(from.boss_hits)
	got_past = int(from.past)
	if not balloon.is_empty():
		balloon.hearts = clampi(int(from.balloon), mini(3, balloon.full), balloon.full)
	moved = 999.0
	place = from.duplicate()


# ---------------------------------------------------------- what others may ask

func lit() -> int:
	return lamps.count(true)


func say(text: String, seconds := 3.0) -> void:
	note = text
	note_until = clock + seconds


func pushed(by: Vector2) -> void:
	_aim += by
	moved += by.length()


## Calls in raiders: the `send_flight` handed out with `clock.tick`. `form` is
## how they fly together, or a name from the `shapes` rule.
func send_flight(kind: String, count: int, x: float, form := "file", way := "weave") -> bool:
	if not knows(kind) or over:
		return false
	var shapes: Dictionary = rules.get("shapes", {})
	if shapes.has(form):
		shapes[form].call(self, kind, clampi(count, 0, 60), x)
	else:
		send(kind, clampi(count, 0, 30), x, form, way)
	return true


func send(kind: String, count: int, x: float, form := "file", way := "weave") -> void:
	var size: float = facts_of(kind).size
	var side := way in ["left", "right"]
	var gap := maxf(size * 2.7, 72.0) / (H if side else W * band)
	if count > 1:
		gap = minf(gap, 0.88 / (count - 1))
	var wait := 1.15 if side or way == "rise" else 0.0
	for i in count:
		var at := x
		var delay := wait
		match form:
			"row":
				at += (i - (count - 1) * 0.5) * gap
			"vee":
				@warning_ignore("integer_division")
				var k := (i + 1) / 2 * (1 if i % 2 == 1 else -1)
				at += k * gap
				delay += absi(k) * 0.2
			"stair":
				at += (i - (count - 1) * 0.5) * gap
				delay += i * 0.22
			"pair":
				at = x if i % 2 == 0 else 1.0 - x
				@warning_ignore("integer_division")
				delay += i / 2 * 0.42
			"rain":
				at = fposmod(x + i * 0.382, 0.9) + 0.05
				delay += i * 0.32
			_:
				delay += i * 0.35
		at = clampf(at, 0.12, 0.62) if side else clampf(at, 0.05, 0.95)
		if wait > 0.0:
			_later.append({"at": clock + delay - wait, "arrow": way, "x": at})
		_later.append({"at": clock + delay, "kind": kind, "x": at, "way": way})


## Puts one raider in the sky, now or later. `more` may hold a `mind`: a
## Callable `(flight, raider, seconds)` that moves it instead of its way.
func spawn(kind: String, at: Vector2, more := {}, delay := 0.0) -> void:
	if delay > 0.0:
		_later.append({"at": clock + delay, "kind": kind, "place": at, "more": more})
	else:
		_add(kind, at, more)


## Shows an outline for some seconds: what is coming, and where.
func warn(outline: PackedVector2Array, seconds: float, closed := false, danger := true) -> void:
	marks.append({"points": outline, "closed": closed, "from": clock, "until": clock + seconds, "danger": danger})
	_sound("warn")


func arrow(at: Vector2, way: Vector2, seconds := 1.1) -> void:
	arrows.append({"at": at, "way": way, "until": clock + seconds})


func shoot(at: Vector2, way: Vector2) -> void:
	if shot_at.size() < 260:
		shot_at.append(at)
		shot_way.append(way * _shot_pace * fs)


## Where a raider at `at` aims: at the kite, and every other time at where the
## kite is going. Only a kite that never turns is caught by that.
func target(at: Vector2, speed: float) -> Vector2:
	_volleys += 1
	if _volleys % 2 == 1:
		return kite
	var ahead := kite + heading * minf(kite.distance_to(at) / maxf(speed * _shot_pace * fs, 1.0), 2.6) * 0.9
	return Vector2(clampf(ahead.x, 30.0, W - 30.0), clampf(ahead.y, kite.y - 120.0, H - 60.0))


## Clears their shots within `reach` of `at`. Gives back how many went.
func hush(at: Vector2, reach: float) -> int:
	var gone := 0
	for i in range(shot_at.size() - 1, -1, -1):
		if shot_at[i].distance_to(at) < reach:
			notes.append({"what": "puff", "at": shot_at[i]})
			_drop_shot(i)
			gone += 1
	return gone


func hurt(r: Dictionary, harm: float, by := "") -> void:
	if r.get("shut", false) or r.get("gone", false):
		return
	r.health -= harm
	r.hurt = 0.12
	if r.health <= 0.0:
		if r.has("boss"):
			Attacks.part_gone(self, r)
		else:
			_down(r, by)


## The tail's own button: a bell, a lure, whatever it is.
func use_tail() -> bool:
	if over or classic or act_wait > 0.0:
		return false
	for tail: Dictionary in tails:
		if tail.has("act"):
			act_wait = float(tail.get("wait", 12.0))
			if tail.act is Callable:
				tail.act.call(self)
			else:
				var gone := hush(kite, float(tail.get("reach", 260.0)))
				notes.append({"what": "bell", "at": kite, "reach": float(tail.get("reach", 260.0))})
				_sound("bell")
				say("The bell cleared %d shot%s" % [gone, "" if gone == 1 else "s"], 1.2)
			return true
	return false


func has_button() -> bool:
	for tail in tails:
		if tail.has("act"):
			return true
	return false


## Whether a cloud or the dark hides a thing there from the player.
func hidden(at: Vector2) -> bool:
	var gap := at.distance_to(kite)
	for cloud in clouds:
		if gap > 220.0 and ((at - cloud.at) / (cloud.half as Vector2)).length() < 0.92:
			return true
	return false


# ---------------------------------------------------------------- moving it all

func advance(delta: float) -> void:
	_left += minf(delta, 0.25)
	while _left >= STEP and not over:
		_left -= STEP
		step()


func rest() -> float:
	return _left


func step() -> void:
	var w := STEP
	if opts.get("slow", false) and _shot_close():
		w *= 0.45
	clock += w
	var hold := not guardian.is_empty() or not held.is_empty()
	if not hold:
		var before := int(t)
		t += w
		if int(t) > before:
			_event("clock.tick", {"seconds": int(t), "send_flight": send_flight, "note": say, "sky": plan})
	if note != "" and clock > note_until:
		note = ""
	_move_kite(w)
	_timetable()
	if not classic:
		_weather(w)
	_shoot_up(w)
	_move_mine(w)
	_move_raiders(w)
	_move_shots(w)
	_move_catches(w)
	if not over:
		_finish_line()


func _shot_close() -> bool:
	for i in shot_at.size():
		var gap := kite - shot_at[i]
		if gap.length_squared() < 8100.0 and gap.dot(shot_way[i]) > 0.0:
			return true
	return false


func _move_kite(w: float) -> void:
	_step_before = kite
	safe = maxf(0.0, safe - w)
	act_wait = maxf(0.0, act_wait - w)
	if shield > 0.0:
		shield = maxf(0.0, shield - w)
		if shield == 0.0:
			_sound("shield")
	var low := Vector2(30, 80) if classic else Vector2(28, 96)
	var high := Vector2(W - 30, H - 30) if classic else Vector2(W - 28, H - 92)
	var quick := float(kite_facts.get("speed", 1.0))
	if keys != Vector2.ZERO:
		kite += keys * 520.0 * quick * STEP
		moved += 520.0 * STEP
		_aim = kite
	_aim = _aim.clamp(low, high)
	kite = kite.move_toward(_aim, (4000.0 if classic else 1150.0 * quick) * STEP)
	if wind != 0.0:
		kite.x += wind * w
		_aim.x += wind * w
	kite = kite.clamp(low, high)
	heading = heading.lerp(((kite - _step_before) / STEP).limit_length(420.0), 0.08)
	# The tail follows a point at a time.
	var lead := kite + Vector2(0, 14)
	for i in trail.size():
		var gap := trail[i] - lead
		gap.y += 1.6
		gap.x += wind * 0.004
		trail[i] = lead + gap.limit_length(11.0)
		lead = trail[i]


func _timetable() -> void:
	var rows: Array = plan.flights
	while held.is_empty() and guardian.is_empty() and _next < rows.size() and float(rows[_next][0]) <= t:
		var row: Array = rows[_next]
		_next += 1
		_row(row)
	if not held.is_empty():
		var done := clock > float(held.until)
		match str(held.for):
			"move":
				done = done or moved > 300.0
			"down":
				done = done or downed > 0 or raiders.is_empty() and _later.is_empty()
			"charm":
				done = done or lines > int(held.count)
			"clear":
				done = done or raiders.is_empty()
		if done:
			held = {}
			note = ""
	for i in range(_later.size() - 1, -1, -1):
		if _later[i].at <= clock:
			var due := _later[i]
			_later.remove_at(i)
			if due.has("arrow"):
				var x: float = due.x
				match str(due.arrow):
					"left": arrow(Vector2(0, x * H), Vector2.RIGHT)
					"right": arrow(Vector2(W, x * H), Vector2.LEFT)
					_: arrow(Vector2(across(x), H), Vector2.UP)
			elif due.has("catch"):
				catches.append({"what": due.catch, "at": Vector2(across(due.x), -20.0), "age": 0.0, "home": across(due.x)})
				seeds_seen += int(due.catch == "seed")
			elif due.has("place"):
				_add(due.kind, due.place, due.more)
			else:
				var way := str(due.way)
				var size: float = facts_of(due.kind).size
				var at := Vector2(across(due.x), -40.0 if classic else -size - 10.0)
				if way == "left":
					at = Vector2(-size, due.x * H)
				elif way == "right":
					at = Vector2(W + size, due.x * H)
				elif way == "rise":
					at = Vector2(across(due.x), H + size)
				_add(due.kind, at, {"way": way, "calls": due.get("calls", false)})


func _row(row: Array) -> void:
	var what := str(row[1])
	if knows(what):
		if row.size() >= 4:
			send(what, clampi(int(row[2]), 0, 60), float(row[3]), str(row[4]) if row.size() > 4 else "file", str(row[5]) if row.size() > 5 else "weave")
		return
	if classic:
		return
	match what:
		"say":
			say(str(row[2]), 3.6)
		"until":
			held = {"for": row[2], "until": clock + 14.0, "count": lines}
			say(str(row[3]), 14.0)
		"wind":
			winds.append({"way": signf(float(row[2])), "age": 0.0, "lasts": float(row[3]), "push": 250.0 * (float(row[4]) if row.size() > 4 else 1.0)})
			_sound("gust")
		"gate":
			add_wall(float(row[2]), float(row[3]), float(row[4]) if row.size() > 4 else 0.0)
			gates_seen += 1
		"seeds":
			for i in int(row[2]):
				var x := float(row[3])
				match str(row[4]) if row.size() > 4 else "arc":
					"arc": x += sin(i * 0.9) * 0.16
					"rain": x = fposmod(x + i * 0.382, 0.8) + 0.1
				_later.append({"at": clock + i * 0.42, "catch": "seed", "x": clampf(x, 0.08, 0.92)})
		"heart", "glow", "charm":
			_later.append({"at": clock, "catch": what, "x": float(row[2])})
		"bolt":
			for x: Variant in row[2]:
				add_bolt(float(x))
		"cloud":
			add_cloud(float(row[2]), float(row[3]), float(row[4]) if row.size() > 4 else 190.0)
		"captain":
			call_guardian(str(row[2]))


func add_wall(x: float, wide: float, slide := 0.0) -> void:
	gates.append({"y": -20.0, "x": clampf(x, 0.14, 0.86), "half": maxf(wide * 0.5, 74.0) * (1.15 if W > H else 1.0), "slide": slide, "age": 0.0, "past": false, "speed": 118.0 * fall})


func add_bolt(x: float, wide := 92.0, tell := 1.3) -> void:
	bolts.append({"x": clampf(x, 0.02, 0.98), "half": wide * 0.5 * minf(1.0, sqrt(fx) * 1.1), "age": 0.0, "tell": tell, "struck": false})


func add_cloud(x: float, wide: float, tall := 190.0) -> void:
	var half := Vector2(wide * W * 0.5, tall * 0.5 * minf(fy, 1.4))
	clouds.append({"at": Vector2(x * W, -half.y), "half": half, "speed": 46.0 * fy, "seed": _serial + clouds.size()})


# --------------------------------------------------------------------- weather

func _weather(w: float) -> void:
	wind = 0.0
	for i in range(winds.size() - 1, -1, -1):
		var gust := winds[i]
		gust.age += w
		var blown: float = gust.age - 1.3
		if blown > gust.lasts:
			winds.remove_at(i)
		elif blown > 0.0:
			wind += gust.way * gust.push * minf(1.0, minf(blown * 3.0, (gust.lasts - blown) * 3.0))
	for i in range(gates.size() - 1, -1, -1):
		var gate := gates[i]
		gate.age += w
		var y: float = gate.y
		gate.y += gate.speed * w
		var middle := wall_x(gate)
		var body := _body()
		var within: bool = absf(kite.x - middle) < gate.half - body * 0.6
		if gate.y + 13.0 > kite.y - body and gate.y - 13.0 < kite.y + body and not within:
			_hit("You flew into the wall beside a gate")
		if y < kite.y and gate.y >= kite.y and not gate.past:
			gate.past = true
			if within and safe <= 0.0 and not gate.get("theirs", false):
				gate.good = true
				gates_passed += 1
				_score(60, Vector2(middle, kite.y))
				_sound("gate")
				_event("gate.passed", {"gates": gates_passed})
		if gate.y > H + 40.0:
			gates.remove_at(i)
	for i in range(bolts.size() - 1, -1, -1):
		var bolt := bolts[i]
		bolt.age += w
		if bolt.age >= bolt.tell:
			if not bolt.struck:
				bolt.struck = true
				_sound("thunder")
				for r in raiders:
					if not r.has("boss") and absf(r.at.x - bolt.x * W) < bolt.half + r.size * 0.5 and r.at.y > -10.0 and r.health < 60.0:
						bolted += 1
						_down(r, "lightning")
			if absf(kite.x - bolt.x * W) < bolt.half + _body() * 0.5:
				_hit("Lightning struck the column you were in")
		if bolt.age > bolt.tell + 0.3:
			bolts.remove_at(i)
	for i in range(clouds.size() - 1, -1, -1):
		clouds[i].at += Vector2(wind * 0.3, clouds[i].speed) * w
		if clouds[i].at.y > H + clouds[i].half.y:
			clouds.remove_at(i)
	if not balloon.is_empty():
		balloon.hurt = maxf(0.0, balloon.hurt - w)
		balloon.at = Vector2(W * (0.5 + 0.3 * band * sin(clock * 0.21)) + wind * 0.12, H * (0.56 + 0.05 * sin(clock * 0.5)))
	if glow > 0.0:
		glow = maxf(230.0, glow - 5.0 * w)


func wall_x(gate: Dictionary) -> float:
	var edge: float = gate.half + 20.0
	return clampf(across(gate.x + sin(gate.age * 1.1) * gate.slide), edge, W - edge)


# ------------------------------------------------------------------- the kite's

func _shoot_up(w: float) -> void:
	_fire -= w
	if _fire > 0.0:
		return
	_fire += clampf(float(Variations.rule("kite.pace", 0.16)), 0.03, 5.0)
	_volley += 1
	var harm := float(Variations.rule("kite.harm", 1)) * float(kite_facts.get("harm", 1.0))
	var up := Vector2(0, -900.0 * fy)
	for line in lines:
		var at := kite + Vector2((line - (lines - 1) * 0.5) * 18.0, -20.0)
		_mine(at, up, harm, 0)
		if plan.get("mirror", false):
			_mine(Vector2(at.x, kite.y + 20.0), -up, harm, 0)
	for tail: Dictionary in tails:
		if tail.has("side") and _volley % int(tail.side) == 0:
			for way in [-1.0, 1.0]:
				_mine(kite + Vector2(way * 16.0, -12.0), up.rotated(way * 0.27), harm * float(tail.get("harm", 1.0)), 0)
				if plan.get("mirror", false):
					_mine(kite + Vector2(way * 16.0, 12.0), -up.rotated(way * 0.27), harm * float(tail.get("harm", 1.0)), 0)
		if tail.has("needle") and _volley % int(tail.needle) == 0:
			_mine(kite + Vector2(0, -26.0), up * 1.1, harm * float(tail.get("harm", 4.0)), 1)
		if tail.has("spark") and _volley % int(tail.spark) == 0 and not raiders.is_empty():
			_mine(kite + Vector2(0, -16.0), up * 0.5, harm * float(tail.get("harm", 3.0)), 2)
		if tail.has("ribbon"):
			for r in raiders:
				for i in range(1, trail.size(), 2):
					if trail[i].distance_to(r.at) < r.size + 12.0 and r.at.y > 0.0:
						hurt(r, float(tail.ribbon) * float(Variations.rule("kite.pace", 0.16)) * harm, "ribbon")
						break


func _mine(at: Vector2, way: Vector2, harm: float, kind: int) -> void:
	mine_at.append(at)
	mine_way.append(way)
	mine_harm.append(harm)
	mine_kind.append(kind)
	mine_last.append(0)


func _drop_mine(i: int) -> void:
	var last := mine_at.size() - 1
	mine_at[i] = mine_at[last]
	mine_way[i] = mine_way[last]
	mine_harm[i] = mine_harm[last]
	mine_kind[i] = mine_kind[last]
	mine_last[i] = mine_last[last]
	mine_at.resize(last)
	mine_way.resize(last)
	mine_harm.resize(last)
	mine_kind.resize(last)
	mine_last.resize(last)


func _move_mine(w: float) -> void:
	for i in range(mine_at.size() - 1, -1, -1):
		if mine_kind[i] == 2:
			var near := INF
			var to := Vector2.ZERO
			for r in raiders:
				var gap: float = r.at.distance_squared_to(mine_at[i])
				if gap < near and r.at.y > 0.0 and not r.get("shut", false):
					near = gap
					to = r.at
			if near < INF:
				var turn := clampf(mine_way[i].angle_to(to - mine_at[i]), -5.0 * w, 5.0 * w)
				mine_way[i] = mine_way[i].rotated(turn)
		var at := mine_at[i] + mine_way[i] * w
		mine_at[i] = at
		if at.y < -20.0 or at.y > H + 20.0 or at.x < -20.0 or at.x > W + 20.0:
			_drop_mine(i)
	for gate in gates:
		var middle := wall_x(gate)
		for i in range(mine_at.size() - 1, -1, -1):
			var at := mine_at[i]
			if absf(at.y - gate.y) < 14.0 + absf(mine_way[i].y) * w and absf(at.x - middle) > gate.half:
				_drop_mine(i)
	# A shot may cross a raider between two steps, so its whole path is looked at.
	for r in raiders:
		if r.get("gone", false):
			continue
		var centre: Vector2 = r.at
		if centre.y < (-900.0 if classic else -4.0) or centre.y > H + 4.0:
			continue
		var reach: float = r.size + (0.0 if classic else 4.0)
		var id: int = r.id
		for i in range(mine_at.size() - 1, -1, -1):
			var gap := mine_at[i] - centre
			if gap.x > reach + 12.0 or gap.x < -reach - 12.0 or gap.y > reach + 32.0 or gap.y < -reach - 32.0:
				continue
			var path := mine_way[i] * w
			var along := clampf(gap.dot(path) / maxf(path.length_squared(), 0.001), 0.0, 1.0)
			if (gap - path * along).length_squared() > reach * reach or mine_last[i] == id:
				continue
			var harm := mine_harm[i]
			if mine_kind[i] == 1:
				mine_last[i] = id
			else:
				_drop_mine(i)
			hurt(r, harm, "shot")
			if r.get("gone", false):
				break


# ----------------------------------------------------------------- the raiders

func _add(kind: String, at: Vector2, more := {}) -> Dictionary:
	var facts := facts_of(kind)
	_serial += 1
	var r := {"id": _serial, "kind": kind, "facts": facts, "at": at, "was": at, "health": float(facts.health), "full": float(facts.health), "size": float(facts.size), "age": 0.0,
		"wait": float(facts.shots) * (1.0 if classic else rng.randf_range(0.7, 1.1)), "home": at.x, "way": "weave", "stage": 0, "hurt": 0.0, "dims": true}
	r.merge(more, true)
	if r.way in ["left", "right", "rise"]:
		r.dims = false
	raiders.append(r)
	return r


func _move_raiders(w: float) -> void:
	var some_gone := false
	for n in raiders.size():
		var r := raiders[n]
		if r.get("gone", false):
			some_gone = true
			continue
		var facts: Dictionary = r.facts
		r.was = r.at
		r.age += w
		r.hurt = maxf(0.0, r.hurt - w)
		if r.has("boss"):
			Attacks.step(self, r, w)
		elif r.has("mind"):
			r.mind.call(self, r, w)
		else:
			_fly(r, facts, w)
		if r.get("gone", false):
			some_gone = true
			continue
		if facts.shots > 0.0 and not r.has("boss"):
			_think_of_shooting(r, facts, w)
		var at: Vector2 = r.at
		if at.y > (H + 60.0 if classic else H - 50.0) and not r.has("boss") and r.way != "rise" and not r.has("mind"):
			r.gone = true
			some_gone = true
			if not classic and r.dims:
				lamp_out(at.x)
		elif r.age > 1.5 and (at.x < -90.0 or at.x > W + 90.0 or at.y < -160.0 or at.y > H + 90.0) and not r.has("boss"):
			r.gone = true
			some_gone = true
		elif at.distance_to(kite) < (r.size + 12.0 if classic else r.size * 0.82 + _body() * 0.7) and not r.get("soft", false):
			_hit("You flew into %s" % name_of(r))
	if some_gone:
		raiders = raiders.filter(func(r: Dictionary) -> bool: return not r.get("gone", false))


func _fly(r: Dictionary, facts: Dictionary, w: float) -> void:
	var speed: float = facts.speed
	match str(r.way):
		"straight":
			r.at.y += speed * fall * w
		"swoop":
			r.at.y += speed * fall * w
			var part := smoothstep(0.1, 0.75, r.at.y / H)
			r.at.x = lerpf(r.home, W - r.home, part)
		"left", "right":
			r.at.x += speed * 1.25 * maxf(fx, 0.6) * w * (1.0 if r.way == "left" else -1.0)
			r.at.y += sin(r.age * 2.6) * 60.0 * w
		"rise":
			r.at.y -= speed * 0.9 * fall * w
			r.at.x = r.home + sin(r.age * 1.8) * facts.sway * 0.5 * fx * band
		"dive":
			# Down a little, a look at the kite, and then straight at it.
			if r.stage == 0:
				r.at.y += speed * 1.5 * fall * w
				if r.at.y > H * 0.24:
					r.stage = 1
					r.stage_age = 0.0
					r.aim_at = kite
					_sound("warn")
			elif r.stage == 1:
				r.stage_age += w
				if r.stage_age > 0.75:
					r.stage = 2
					r.dash = (r.aim_at - r.at).normalized() * speed * 3.4 * fs
			else:
				r.at += r.dash * w
		"perch":
			var stop: float = H * (0.2 + 0.07 * (r.id % 3))
			if r.at.y < stop or r.age > float(facts.get("stay", 9.0)):
				r.at.y += speed * (1.6 if r.at.y < stop else 2.2) * fall * w
			r.at.x = clampf(r.home + sin(r.age * 1.2) * facts.sway * fx * band, r.size, W - r.size)
		"chase":
			var to: Vector2 = balloon.at if not balloon.is_empty() else Vector2(r.home, H)
			var way: Vector2 = (to - r.at).normalized()
			way.x += sin(r.age * 3.0) * 0.3
			r.at += way * speed * fs * w
			if not balloon.is_empty() and r.at.distance_to(balloon.at) < r.size + 44.0:
				r.gone = true
				balloon.hearts -= 1
				balloon.hurt = 0.5
				notes.append({"what": "burst", "at": r.at, "size": r.size, "colour": facts.colour})
				_sound("hurt")
				_event("balloon.hit", {"hearts": balloon.hearts})
				if balloon.hearts <= 0:
					why = "The balloon was torn: the hooked raiders got to it"
					_end(false)
				else:
					say("The balloon is hit! %d patch%s left" % [balloon.hearts, "" if balloon.hearts == 1 else "es"], 2.0)
		_:
			r.at.y += speed * fall * w
			# The biggest raiders stop a quarter of the way down and hold there.
			if r.size > 50.0:
				r.at.y = minf(r.at.y, H * 0.236)
			r.at.x = clampf(r.home + sin(r.age * 1.8) * facts.sway * fx * band, r.size, maxf(W - r.size, r.size))
	if not classic and wind != 0.0:
		r.home += wind * 0.25 * w


func _think_of_shooting(r: Dictionary, facts: Dictionary, w: float) -> void:
	r.wait -= w
	if r.wait > 0.0 or r.at.y <= 0.0:
		return
	r.wait = maxf(0.1, float(facts.shots)) * (1.0 if classic else _wait_pace * float(facts.get("ease", 1.0)))
	if classic:
		shoot(r.at, (kite - r.at).normalized() * 240.0)
		return
	# Too low, or too near to be fair: it holds its fire.
	if r.at.y > H * 0.7 or r.at.distance_to(kite) < 190.0 or r.get("calm", 0.0) > clock:
		return
	Attacks.volley(self, facts.get("fire", {}), r.at)


func name_of(r: Dictionary) -> String:
	if r.has("boss"):
		return str(r.boss.name) if str(r.boss.name).begins_with("The ") or str(r.boss.name).begins_with("Captain") else "the " + str(r.boss.name)
	return str(r.facts.get("one", ("an " if str(r.kind).left(1) in "aeiou" else "a ") + str(r.kind)))


func _down(r: Dictionary, by: String) -> void:
	if r.get("gone", false):
		return
	r.gone = true
	downed += 1
	var worth := int(r.facts.points)
	if classic:
		points += worth
	else:
		streak += 1
		best_streak = maxi(best_streak, streak)
		_score(worth, r.at)
	notes.append({"what": "burst", "at": r.at, "size": r.size, "colour": r.facts.colour, "by": by})
	_sound("pop" if r.size < 30.0 else "burst")
	_event("raider.downed", {"raider": r.kind, "points": points})
	if r.has("dies"):
		r.dies.call(self, r)
	if downed % maxi(1, int(Variations.rule("charm.every", 8))) == 0:
		catches.append({"what": "charm", "at": r.at.clamp(Vector2(40, 0), Vector2(W - 40, H * 0.7)), "age": 0.0, "home": r.at.x})


func times() -> float:
	return minf(3.0, 1.0 + floorf(streak / 10.0) * 0.25)


func _score(worth: int, at: Vector2) -> void:
	var got := int(worth * times() * (1.5 if opts.get("bold", false) else 1.0))
	points += got
	if worth >= 50:
		notes.append({"what": "points", "at": at, "text": "+%d" % got})


func lamp_out(x: float) -> void:
	got_past += 1
	streak = 0
	# Raiders side by side put out one between them.
	if clock < _lamp_until:
		return
	_lamp_until = clock + 0.5
	var near := -1
	for i in LAMPS:
		if lamps[i] and (near < 0 or absf(lamp_x(i) - x) < absf(lamp_x(near) - x)):
			near = i
	if near < 0:
		return
	lamps[near] = false
	notes.append({"what": "lamp", "at": Vector2(lamp_x(near), H - 40.0)})
	_sound("lamp")
	_event("lantern.out", {"lit": lit()})
	if lit() < int(plan.get("guard", 1)):
		why = "Too many raiders got past: the lanterns are out"
		_end(false)
	else:
		say("A raider got past: %d of %d lanterns lit" % [lit(), LAMPS], 2.0)


## A charm lights the nearest dark lantern again.
func _relight() -> bool:
	var near := -1
	for i in LAMPS:
		if not lamps[i] and (near < 0 or absf(lamp_x(i) - kite.x) < absf(lamp_x(near) - kite.x)):
			near = i
	if near < 0:
		return false
	lamps[near] = true
	notes.append({"what": "lamp", "at": Vector2(lamp_x(near), H - 40.0)})
	return true


func lamp_x(i: int) -> float:
	return W * (i + 0.5) / LAMPS


# ----------------------------------------------------------------- their shots

func _drop_shot(i: int) -> void:
	var last := shot_at.size() - 1
	shot_at[i] = shot_at[last]
	shot_way[i] = shot_way[last]
	shot_at.resize(last)
	shot_way.resize(last)


func _body() -> float:
	return float(kite_facts.get("body", 13.0))


func _move_shots(w: float) -> void:
	var reach := 14.0 if classic else _body()
	var struck := false
	for i in range(shot_at.size() - 1, -1, -1):
		var from := shot_at[i]
		var at := from + shot_way[i] * w
		shot_at[i] = at
		if at.y > H + 20.0 or at.y < -60.0 or at.x < -20.0 or at.x > W + 20.0:
			_drop_shot(i)
			continue
		# Both have moved: how near did they come on the way?
		var a := from - _step_before
		if a.length_squared() > 40000.0:
			continue
		var path := (at - kite) - a
		var along := clampf(-a.dot(path) / maxf(path.length_squared(), 0.0001), 0.0, 1.0)
		if (a + path * along).length_squared() < reach * reach:
			_drop_shot(i)
			struck = true
	if struck:
		_hit("A shot hit you")
	for gate in gates:
		var middle := wall_x(gate)
		for i in range(shot_at.size() - 1, -1, -1):
			if absf(shot_at[i].y - gate.y) < 13.0 and absf(shot_at[i].x - middle) > gate.half:
				_drop_shot(i)
	if not beam.is_empty() and beam.live:
		var way: Vector2 = beam.way
		var gap: Vector2 = kite - beam.at
		var along := gap.dot(way)
		if along > 0.0 and absf(gap.cross(way)) < 15.0 + _body() * 0.6:
			_hit("The beam swept over you")


func _hit(reason: String) -> void:
	if safe > 0.0 or over:
		return
	safe = 2.0
	if not classic:
		for tail: Dictionary in tails:
			if tail.has("shield") and shield <= 0.0:
				shield = float(tail.shield)
				safe = 1.2
				hush(kite, 120.0)
				notes.append({"what": "bell", "at": kite, "reach": 90.0})
				_sound("shield")
				say("The shell took it. Back in %d seconds" % int(shield), 2.0)
				return
	why = reason
	hits += 1
	lives -= 1
	streak = 0
	if not guardian.is_empty():
		boss_hits += 1
	if classic:
		lines = maxi(1, lines - 1)
	else:
		hush(kite, 170.0)
		say(reason, 2.0)
	notes.append({"what": "hit", "at": kite})
	_sound("hurt")
	_event("kite.hit", {"lives": lives})
	if lives <= 0:
		_end(false)


# --------------------------------------------------------------- things to catch

func _move_catches(w: float) -> void:
	for i in range(catches.size() - 1, -1, -1):
		var one := catches[i]
		one.age += w
		var what := str(one.what)
		one.at.y += (140.0 if classic else (104.0 if what == "seed" else 96.0)) * fall * w
		if what == "seed":
			one.at.x = one.home + sin(one.age * 1.7) * 34.0
			one.home = clampf(one.home + wind * 0.4 * w, 30.0, W - 30.0)
		else:
			# It leans towards the kite, so the eighth raider may fall anywhere.
			one.at.x = clampf(move_toward(one.at.x, kite.x, 70.0 * w), 24.0, W - 24.0)
		var reach := 34.0 if classic else 46.0
		if one.at.distance_to(kite) < reach:
			catches.remove_at(i)
			_caught(what, one.at)
		elif one.at.y > H + 20.0:
			catches.remove_at(i)


func _caught(what: String, at: Vector2) -> void:
	match what:
		"charm":
			var full := lines >= 5
			lines = mini(5, lines + 1)
			if not classic:
				var lamp := _relight()
				if full:
					_score(150, at)
				else:
					notes.append({"what": "points", "at": at, "text": "%d lines of fire" % lines})
				if lamp:
					say("The charm lit a lantern again", 1.6)
			_sound("charm")
			_event("charm.caught", {"lines": lines})
		"heart":
			lives = mini(full_lives, lives + 1)
			notes.append({"what": "points", "at": at, "text": "+1 heart"})
			_sound("charm")
		"glow":
			glow = 430.0
			notes.append({"what": "points", "at": at, "text": "Brighter"})
			_sound("charm")
		"seed":
			seeds += 1
			_score(20, at)
			_sound("seed")
			_event("seed.caught", {"seeds": seeds})


# --------------------------------------------------------- guardians and the end

func call_guardian(name: String) -> void:
	var facts: Dictionary = rules.guardians.get(name, {})
	if facts.is_empty():
		return
	_facts[name] = FACTS.duplicate()
	_facts[name].merge(facts, true)
	guardian = _add(name, Vector2(W * 0.5, -float(facts.size) * 1.5), {})
	guardian.boss = facts
	guardian.wait = 0.0
	boss_seconds = 0.0
	Attacks.enter(self, guardian)
	_sound("boss")
	say(str(facts.get("say", "%s is here" % facts.name)), 2.6)
	_event("guardian.arrived", {"guardian": name})


func guardian_down(r: Dictionary) -> void:
	var name := str(r.kind)
	r.gone = true
	guardian = {}
	beam = {}
	shot_at.resize(0)
	shot_way.resize(0)
	bolts.clear()
	streak += 5
	best_streak = maxi(best_streak, streak)
	_score(int(r.boss.get("points", 500)), r.at)
	notes.append({"what": "burst", "at": r.at, "size": r.size * 1.6, "colour": r.facts.colour, "by": "big"})
	_sound("bossdown")
	_event("guardian.downed", {"guardian": name})
	say(str(r.boss.get("last", "%s is beaten" % r.boss.name)), 2.6)
	for one in raiders:
		if one.get("calls", false):
			_down(one, "with it")
	if _next >= (plan.flights as Array).size() and name == str(plan.get("guardian", "")):
		_boss_done = true
	else:
		catches.append({"what": "heart", "at": Vector2(clampf(r.at.x, 60.0, W - 60.0), r.at.y), "age": 0.0, "home": r.at.x})
		_checkpoint()


func told(what: String) -> bool:
	if _told.has(what):
		return true
	_told[what] = true
	return false


func _finish_line() -> void:
	if _next < (plan.flights as Array).size() or not _later.is_empty() or not raiders.is_empty() or not held.is_empty():
		return
	if classic:
		_end(true)
		return
	if plan.has("guardian") and not _boss_done:
		if guardian.is_empty():
			if not place.get("boss", false):
				_checkpoint()
			call_guardian(str(plan.guardian))
		return
	if not gates.is_empty() or not bolts.is_empty() or not catches.is_empty():
		return
	if seeds < int(plan.get("need", 0)):
		# Not enough yet: more fall, with a few raiders among them.
		_encore += 1
		say("%d more to go: some more will fall" % (int(plan.need) - seeds), 3.0)
		_row([0, "seeds", 9, 0.2 + 0.6 * fposmod(_encore * 0.38, 1.0), "arc"])
		send("gnat", 5, 0.5, "vee")
		return
	_end(true)


func _end(good: bool) -> void:
	if over:
		return
	over = true
	won = good
	if good and not classic:
		points += lit() * 50 + maxi(lives, 0) * 100
	note = ""
	_sound("win" if good else "lose")
	_event("game.ended", {"won": won, "points": points})


## How each of the sky's aims went: {text, met, now}.
func aims() -> Array:
	var out := []
	for aim: Dictionary in plan.get("aims", []):
		var n := int(aim.get("n", 0))
		var met := false
		var now := ""
		match str(aim.kind):
			"lamps":
				met = lit() >= n
				now = "%d lit" % lit()
			"boss":
				met = boss_hits == 0
				now = ("untouched" if won or not guardian.is_empty() else "not met yet") if met else "hit %s" % count_of(boss_hits, "time")
			"hits":
				met = hits <= n
				now = "never hit" if hits == 0 else "hit %s" % count_of(hits, "time")
			"seeds":
				met = seeds >= n
				now = "%d caught" % seeds
			"gates":
				met = gates_passed >= n
				now = "%d of %d" % [gates_passed, gates_seen]
			"balloon":
				met = int(balloon.get("hearts", 0)) >= n
				now = "%d left" % int(balloon.get("hearts", 0))
			"bolts":
				met = bolted >= n
				now = "%d so far" % bolted if not over else "%d" % bolted
			"streak":
				met = best_streak >= n
				now = "best %d" % best_streak
			"lines":
				met = lines >= n
				now = "%d" % lines
		out.append({"id": str(aim.kind), "text": str(aim.text), "met": met, "now": now})
	return out


static func count_of(number: int, what: String) -> String:
	return "once" if number == 1 and what == "time" else "%d %s%s" % [number, what, "" if number == 1 else "s"]


func _event(name: String, payload: Dictionary) -> void:
	if send_event.is_valid():
		send_event.call(name, payload)


func _sound(name: String) -> void:
	if cue.is_valid():
		cue.call(name)
