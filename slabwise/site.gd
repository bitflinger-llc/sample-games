extends RefCounted
## One tower being built: what slides, where it lands and what is left of it.
## Nothing here draws. Where a slab is at any moment is worked out from the
## time alone, so a tap is judged at its own moment and not at the last frame,
## and a tower goes the same way at 20 frames a second as at 120.

signal happened(what: String, info: Dictionary)

const WAIT := 0.34             # from a landing to the next slab
const GUARD := 0.22            # a tap this soon after a slab appears is the last one's echo
const LEAST := 0.12            # less than this left on the tower is a miss
const ROW := 3                 # perfects in a row that give width back
const WIDEN := 0.5
const MORE := 6                # slabs added when a storey's own goal isn't met
const HANDS := 3

var plan := {}
var rules := {}                # offers, twists, speed, size, window: see yard.gd
var easy := false
var seed_number := 1

var t := 0.0
var phase := "wait"            # wait, slide, choose, over
var stacks: Array = []         # each {at, size}: the slab the next one lands on
var slabs: Array = []          # what has landed, bottom first
var active: Array = []         # what is sliding; the first answers the tap
var options: Array = []        # two offers, while the player chooses
var twists: Array = []
var lights: Array = []         # lanterns on the tower: {at, colour, size}
var flames: Array = []         # carried on top: {colour, strength}
var height := 0
var storey := 0
var laid := 0                  # in this storey
var room := 0                  # slabs this storey has
var lives := 3
var hands := 0
var row := 0
var won := false
var why := ""
var tilt := 0.0                # how far a balance tower leans, in slab-metres
var stats := {}
var ledge := {}
var last := {}                 # the last landing, for the picture of it
var gust_from := 0.0

var _spawn_at := 0.0
var _chosen := {}
var _attempt := 0
var _top := Vector3(4, 0.6, 4) # as wide as the tower may be
var _beat_at := 0.0
var _beat_n := 0
var _rows_here := 0
var _perfects_here := 0
var _rng := RandomNumberGenerator.new()


func start(new_plan: Dictionary, with: Dictionary, number: int) -> void:
	plan = new_plan
	rules = with
	seed_number = number
	var base: Array = plan.get("base", [4.0, 4.0])
	var scale: Vector3 = rules.get("size", Vector3(1, 0.6, 1))
	_top = Vector3(float(base[0]) * scale.x, scale.y, float(base[1]) * scale.z)
	stacks.clear()
	for foot: Array in plan.get("piers", [[0.0, 0.0]]):
		stacks.append({"at": Vector3(foot[0], 0, foot[1]), "size": _top})
	lives = int(plan.get("lives", 3))
	hands = int(plan.get("hands", 0))
	stats = {"perfects": 0, "misses": 0, "best_row": 0, "hands": 0, "goes": 1, "cut": 0.0, "rows": 0, "broad": 0}
	twists.clear()
	for name: String in plan.get("twists", []):
		if rules.get("twists", {}).get(name) is Script:
			var twist: RefCounted = rules.twists[name].new()
			twist.site = self
			twists.append(twist)
	for twist in twists:
		twist.begin()
	_open_storey()
	_spawn_at = t + 0.7
	_keep_ledge()


func storey_plan() -> Dictionary:
	var all: Array = plan.get("storeys", [{}])
	return all[mini(storey, all.size() - 1)]


func total() -> int:
	var sum := 0
	for one: Dictionary in plan.get("storeys", []):
		sum += int(one.get("n", 10))
	return sum + maxi(0, room - int(storey_plan().get("n", 10)))


func endless() -> bool:
	return bool(plan.get("endless", false))


## A slab may be stopped this many seconds early or late and still be perfect.
func window() -> float:
	if plan.has("reach"):
		return float(plan.reach)
	return (0.078 if easy else 0.045) * float(rules.get("window", 1.0)) * float(plan.get("window", 1.0))


func _open_storey() -> void:
	var now := storey_plan()
	laid = 0
	room = int(now.get("n", 10))
	_rows_here = 0
	_perfects_here = 0
	gust_from = t
	_beat_at = 0.0
	_beat_n = 0
	for twist in twists:
		twist.storey(now)
	happened.emit("storey", {"say": str(now.get("say", "")), "index": storey})


# --------------------------------------------------------------------- time

## Brings the tower to moment `when`. Everything that happens on the way
## happens at its own moment, however long the frame was.
func run_to(when: float) -> void:
	for i in 200:
		if phase == "over" or phase == "choose" or when <= t:
			return
		var next := when
		var what := ""
		if phase == "wait" and _spawn_at <= next:
			next = maxf(_spawn_at, t)
			what = "spawn"
		elif phase == "slide" and active[0].get("once", false):
			var ends: float = active[0].born + _pass_time(active[0], 0)
			if ends <= next:
				next = maxf(ends, t)
				what = "gone"
		for twist in twists:
			twist.step(next - t)
			if phase == "over":
				return
		t = next
		if what == "spawn":
			_bring()
		elif what == "gone":
			_miss(active[0], "gone")
		elif what == "":
			return


## Stops the slab at moment `when`. False when there was nothing to stop.
func tap(when: float) -> bool:
	run_to(when)
	if phase != "slide" or t - float(active[0].armed) < (GUARD if not active[0].get("quick", false) else 0.1):
		return false
	_land(active[0])
	return true


func use_hand() -> bool:
	if hands <= 0 or phase != "slide" or active[0].slow:
		return false
	var slab: Dictionary = active[0]
	slab.base = _local(slab, t)
	slab.since = t
	slab.rate = 0.5
	slab.slow = true
	hands -= 1
	stats.hands += 1
	happened.emit("hand", {})
	return true


func choose(index: int) -> void:
	if phase != "choose" or index < 0 or index >= options.size():
		return
	_chosen = options[index]
	if _chosen.has("grow"):
		stats.broad += 1
	options = []
	phase = "wait"
	_spawn_at = t + 0.25
	happened.emit("chosen", _chosen)


# ------------------------------------------------------------------ a slab

func _bring() -> void:
	var now := storey_plan()
	var every := int(now.get("offer", 0))
	if every > 0 and _chosen.is_empty() and laid % every == every - 1 and _attempt == 0:
		options = _offers(now)
		phase = "choose"
		happened.emit("choose", {})
		return
	phase = "slide"
	active.append(_make(laid, t))
	var pair := int(now.get("pair", 0))
	if pair > 0 and laid % pair == pair - 1 and laid + 1 < room:
		var upper := _make(laid + 1, t)
		upper.upper = true
		active.append(upper)
	_aim(active[0])
	happened.emit("slab", active[0])


func _offers(now: Dictionary) -> Array:
	var made := []
	for id: String in now.get("offers", ["broad", "slow"]):
		if rules.get("offers", {}).has(id):
			made.append(rules.offers[id])
	for twist in twists:
		made = twist.offers(made)
	return made


func _pick(from: Variant, index: int, fallback: Variant) -> Variant:
	if from is Array and not from.is_empty():
		return from[index % from.size()]
	return from if from != null and not from is Array else fallback


## The next slab: the storey's own numbers, what was chosen, and anything a
## twist wants to say about it.
func _make(index: int, when: float) -> Dictionary:
	var now := storey_plan()
	_rng.seed = hash([seed_number, storey, index, _attempt if not plan.get("daily", false) else 0])
	var spec := {"axis": 0 if (height + active.size()) % 2 == 1 else 1, "side": -1, "kind": str(_pick(now.get("kinds"), index, "stone")), "motion": str(_pick(now.get("motion"), index, "steady")),
		"speed": float(now.get("speed", 5.0)) + float(now.get("quicken", 0.0)) * (height if plan.get("old", false) else index), "travel": float(now.get("travel", 5.4)), "grow": 0.0, "tint": height + active.size() + 1, "mass": 1.0, "lean": 0.0, "stack": 0, "step": Vector2.ZERO}
	if now.get("motion_any", false):
		spec.motion = str(now.motion[_rng.randi() % now.motion.size()])
	if now.has("axis"):
		spec.axis = int(now.axis)
	if now.get("from", "") == "any":
		spec.side = -1 if _rng.randf() < 0.5 else 1
		if not now.has("axis"):
			spec.axis = _rng.randi() % 2
		spec.speed *= _rng.randf_range(0.85, 1.2)
		spec.travel *= _rng.randf_range(0.8, 1.12)
	elif now.get("from", "") == "turns":
		spec.side = -1 if index % 4 < 2 else 1
	if now.has("jitter"):
		spec.travel *= 1.0 + _rng.randf_range(-1.0, 1.0) * float(now.jitter)
	if now.has("steps"):
		var step: Array = _pick(now.steps, index, [0.0, 0.0])
		spec.step = Vector2(step[0], step[1])
		if absf(spec.step.x) + absf(spec.step.y) > 0.0:
			spec.axis = 0 if absf(spec.step.x) >= absf(spec.step.y) else 1
	if now.has("bells"):
		var bell := float(_pick(now.bells, index, 0.0))
		if bell != 0.0:
			spec.kind = "bell"
			spec.lean = bell
	spec.merge(_chosen, true)
	spec.speed *= float(_chosen.get("pace", 1.0)) * float(rules.get("speed", 1.0)) * (0.76 if easy and not plan.get("old", false) else 1.0)
	for twist in twists:
		twist.slab(spec, index)
	var slab := spec
	slab.born = when
	slab.armed = when
	slab.base = 0.0
	slab.since = when
	slab.rate = 1.0
	slab.slow = false
	slab.index = index
	slab.lo = -float(spec.travel)
	slab.hi = float(spec.travel)
	slab.slip = 0.75 if spec.kind == "ice" else 0.0
	slab.hold = _rng.randf_range(0.3, 0.75)
	slab.stop = _rng.randf_range(0.2, 0.34)
	_place_target(slab, now, index)
	if now.has("hurry") and not slab.has("hurry"):
		slab.hurry = float(now.hurry)
	if now.get("once", false):
		slab.once = true
	if now.has("beats"):
		_keep_time(slab, now)
	slab.motion_time = _motion_time(slab)
	return slab


## Where it should land, how big it is, and the path it takes there.
func _place_target(slab: Dictionary, now: Dictionary, index: int) -> void:
	var tall := _top.y
	if now.get("planks", false):
		# Two to a floor, side by side, and the next floor lies across them.
		var floor_n := index / 2
		_rng.seed = hash([seed_number, storey, floor_n, "plank"])
		var first := 1 if _rng.randf() < 0.5 else -1
		var side := first if index % 2 == 0 else -first
		slab.axis = floor_n % 2
		var wide := float(now.get("plank", 1.35))
		slab.size = Vector3(wide, tall, _top.z) if slab.axis == 0 else Vector3(_top.x, tall, wide)
		var off := (_top.x if slab.axis == 0 else _top.z) * 0.5 - wide * 0.5
		slab.target = Vector3(stacks[0].at.x if index % 2 == 0 else stacks[0].home.x, 0, stacks[0].at.z if index % 2 == 0 else stacks[0].home.z)
		if index % 2 == 0:
			stacks[0].home = Vector3(plan.get("piers", [[0.0, 0.0]])[0][0], stacks[0].at.y, plan.get("piers", [[0.0, 0.0]])[0][1])
			slab.target = stacks[0].home
		slab.target[slab.axis * 2] += side * off
		slab.target.y = stacks[0].at.y + tall
		slab.plank = index % 2 + 1
		slab.side = side
		slab.outline = slab.size
		slab.least = 0.5
		_one_sided(slab, side, 0.75)
		return
	if now.has("arch"):
		var courses := int(now.arch)
		if index < courses * 2:
			var pier := index % 2
			var way := 1.0 if pier == 0 else -1.0
			slab.stack = pier
			slab.axis = 0
			slab.side = -1 if pier == 0 else 1
			slab.step = Vector2(way * float(now.get("lean_in", 0.4)), 0)
			_one_sided(slab, slab.side, 0.9)
		elif index == courses * 2:
			# The keystone lies over both.
			slab.kind = "lintel"
			slab.key = true
			slab.axis = 1
			var left: Dictionary = stacks[0]
			var right: Dictionary = stacks[1]
			var from: float = left.at.x - left.size.x * 0.5
			var to: float = right.at.x + right.size.x * 0.5
			slab.size = Vector3(to - from, tall, maxf(minf(left.size.z, right.size.z), 1.6))
			slab.target = Vector3((from + to) * 0.5, maxf(left.at.y, right.at.y) + tall, (left.at.z + right.at.z) * 0.5)
			slab.outline = slab.size
			return
	var under: Dictionary = stacks[int(slab.stack)]
	var size: Vector3 = under.size
	if float(slab.grow) != 0.0:
		size.x = minf(size.x + slab.grow, _top.x + 0.3)
		size.z = minf(size.z + slab.grow, _top.z + 0.3)
	if slab.has("wide"):
		size[slab.axis * 2] = float(slab.wide)
	slab.size = size
	slab.outline = size
	slab.target = under.at + Vector3(slab.step.x, tall, slab.step.y)
	if plan.get("balance", false):
		# The spot that would bring the tower level again.
		slab.size = Vector3(_top.x, tall, _top.z)
		slab.outline = slab.size
		var most := _top.x * 0.5 - 0.45
		var ideal := clampf(-(tilt + float(slab.lean)) / float(slab.mass) - under.at.x, -most, most)
		slab.axis = 0
		slab.target = under.at + Vector3(ideal, tall, 0)


func _one_sided(slab: Dictionary, side: int, past: float) -> void:
	slab.lo = -float(slab.travel) if side < 0 else -past
	slab.hi = float(slab.travel) if side > 0 else past


## Slabs that keep time cross the tower on a beat, and pass once only.
func _keep_time(slab: Dictionary, now: Dictionary) -> void:
	var tempo := float(now.get("tempo", 1.0)) * (1.25 if easy else 1.0)
	if _beat_at <= 0.0:
		_beat_at = float(slab.born) + tempo * 2.0
	else:
		for i in 8:
			_beat_at += float(now.beats[_beat_n % now.beats.size()]) * tempo
			_beat_n += 1
			if _beat_at - float(slab.born) > 0.55:
				break
	slab.cross = _beat_at
	slab.speed = float(slab.travel) / (_beat_at - float(slab.born))
	slab.once = true


## An upper slab waits for the one under it: only then is its target known.
func _aim(slab: Dictionary) -> void:
	if slab.get("upper", false):
		var under: Dictionary = stacks[int(slab.stack)]
		var was: Vector3 = slab.target
		slab.target = under.at + Vector3(0, _top.y, 0)
		slab.outline = under.size
		slab.off = was - slab.target
		slab.quick = true
	slab.armed = t if slab.get("upper", false) else slab.born


# ------------------------------------------------------------------ the path

func _local(slab: Dictionary, when: float) -> float:
	return float(slab.base) + (when - float(slab.since)) * float(slab.rate)


func _motion_time(slab: Dictionary) -> float:
	var plain := (float(slab.hi) - float(slab.lo)) / float(slab.speed)
	match str(slab.motion):
		"swing": return plain * 1.25
		"hesitate": return plain + float(slab.hold)
		"dash": return plain * (float(slab.stop) / 0.55 + (1.0 - float(slab.stop)) / 1.45)
		"feint": return plain * (float(slab.stop) * 2.0 + 0.8)
	return plain


## How long pass number `n` takes. A hurrying slab is faster every time.
func _pass_time(slab: Dictionary, n: int) -> float:
	return float(slab.motion_time) * pow(1.0 - float(slab.get("hurry", 0.0)), mini(n, 8))


## Which pass it is on, and how far through it, from 0 to 1.
func passing(slab: Dictionary, when: float) -> Vector2:
	var left := maxf(_local(slab, when), 0.0)
	if not slab.has("hurry"):
		var each := float(slab.motion_time)
		var n := floorf(left / each)
		return Vector2(n, left / each - n)
	for n in 400:
		var each := _pass_time(slab, n)
		if left < each:
			return Vector2(n, left / each)
		left -= each
	return Vector2(400, 0)


## Metres from its resting place, along its own axis, before wind and ice.
func path(slab: Dictionary, when: float) -> float:
	var at := passing(slab, when)
	var f := at.y
	match str(slab.motion):
		"swing":
			f = 0.5 - 0.5 * cos(PI * f)
		"linger":
			var u := f * 2.0 - 1.0
			f = 0.5 + 0.5 * (0.5 * u + 0.5 * u * u * u)
		"hesitate":
			var plain := (float(slab.hi) - float(slab.lo)) / float(slab.speed)
			var time := f * float(slab.motion_time)
			var stop := float(slab.stop) * plain
			f = (time if time < stop else maxf(stop, time - float(slab.hold))) / plain
		"dash":
			var slow := float(slab.stop) / 0.55
			var whole := slow + (1.0 - float(slab.stop)) / 1.45
			f = f * whole * 0.55 if f * whole < slow else float(slab.stop) + (f * whole - slow) * 1.45
		"feint":
			var stop := float(slab.stop)
			var whole := stop * 2.0 + 0.8
			var d := f * whole
			if d < stop:
				f = d
			elif d < stop + 0.1:
				f = stop - (d - stop)
			else:
				f = stop - 0.1 + (d - stop - 0.1) * (1.1 - stop) / (stop + 0.7)
	if int(at.x) % 2 == 1:
		f = 1.0 - f
	return lerpf(slab.lo, slab.hi, f) if int(slab.side) < 0 else lerpf(slab.hi, slab.lo, f)


func heading(slab: Dictionary, when: float) -> float:
	return signf(path(slab, when + 0.002) - path(slab, when))


## How far the top of the tower is blown, along screen right.
func sway(when: float) -> float:
	var wind: Dictionary = storey_plan().get("wind", {})
	if wind.is_empty():
		return 0.0
	var every := float(wind.every)
	var part := fposmod(when - gust_from, every) - (every - float(wind.gust))
	if part <= 0.0:
		return 0.0
	return float(wind.lean) * pow(sin(PI * part / float(wind.gust)), 2.0) * (1.0 if int((when - gust_from) / every) % 2 == 0 else -1.0)


## Seconds until the next gust; 0 during one, -1 with no wind.
func gust_in(when: float) -> float:
	var wind: Dictionary = storey_plan().get("wind", {})
	if wind.is_empty():
		return -1.0
	return maxf(0.0, float(wind.every) - float(wind.gust) - fposmod(when - gust_from, float(wind.every)))


## How far off it would come to rest if it were stopped at `when`: under 0 is
## towards the low end of its axis.
func miss_at(slab: Dictionary, when: float) -> float:
	var off := path(slab, when)
	if float(slab.slip) > 0.0:
		off += float(slab.slip) * heading(slab, when)
	if slab.has("off"):
		off += slab.off[slab.axis * 2]
	if storey_plan().has("wind"):
		off -= sway(when) * (0.7071 if int(slab.axis) == 0 else -0.7071)
	return off


func reach(slab: Dictionary) -> float:
	return window() * (2.0 if slab.slow else 1.0)


## Seconds from `when` to the nearest moment it is right over its mark: over 0
## means the tap was early. INF when it isn't near one.
func timing(slab: Dictionary, when: float, most := 0.7) -> float:
	var before := miss_at(slab, when)
	if absf(before) < 0.0001:
		return 0.0
	var early := before
	var late := before
	var gap := 0.006
	var at := 0.0
	while at < most:
		var a := miss_at(slab, when + at + gap)
		if signf(a) != signf(early):
			return at + gap * absf(early) / maxf(absf(early) + absf(a), 0.0001)
		var b := miss_at(slab, when - at - gap)
		if signf(b) != signf(late) and when - at - gap >= float(slab.born):
			return -(at + gap * absf(late) / maxf(absf(late) + absf(b), 0.0001))
		early = a
		late = b
		at += gap
	return INF


## The same, with only the side when it was nowhere near.
func _early(slab: Dictionary, off: float) -> float:
	var out := timing(slab, t)
	return out if out != INF else (9.0 if off * heading(slab, t) < 0.0 else -9.0)


## The colour it has now. A slab may change colour each time it turns.
func tint_of(slab: Dictionary, when: float) -> int:
	if slab.has("tints"):
		return int(slab.tints[int(passing(slab, when).x) % slab.tints.size()])
	return int(slab.tint)


# --------------------------------------------------------------- the landing

func _land(slab: Dictionary) -> void:
	var a := int(slab.axis) * 2
	var off := miss_at(slab, t)
	var out := _early(slab, off)
	var snap := float(storey_plan().get("snap", 0.0))
	var perfect: bool = absf(off) <= snap if snap > 0.0 else absf(out) <= reach(slab)
	var kind := str(slab.kind)
	var outline: Vector3 = slab.outline
	var size: Vector3 = slab.size
	var at: Vector3 = slab.target
	var info := {"perfect": perfect, "early": out, "off": off, "cut": 0.0, "kind": kind, "tint": tint_of(slab, t), "pieces": [], "slab": slab, "way": heading(slab, t), "from": path(slab, t)}
	if perfect:
		off = 0.0
	last = info
	at[a] += off
	info.at = at
	info.size = size
	# Glass wants a perfect landing and a lintel has two pegs to cover.
	if kind == "glass" and not perfect:
		_miss(slab, "cracked")
		return
	if kind == "lintel":
		if not perfect and absf(off) > 0.42:
			_miss(slab, "pegs")
			return
		at[a] = slab.target[a]
	elif plan.get("balance", false):
		if absf(at.x - stacks[0].at.x) > stacks[0].size.x * 0.5:
			_miss(slab, "missed")
			return
		var after := tilt + float(slab.mass) * at.x + float(slab.lean)
		if absf(after) > float(plan.get("limit", 2.2)):
			info.after = after
			_miss(slab, "tipped")
			return
		tilt = after
	else:
		# Keep what lies inside the outline, cut the rest.
		var room_a: float = outline[a]
		var from := maxf(off - size[a] * 0.5, -room_a * 0.5)
		var to := minf(off + size[a] * 0.5, room_a * 0.5)
		if perfect:
			from = -minf(room_a, size[a]) * 0.5
			to = -from
		if to - from <= float(slab.get("least", 0.05 if snap > 0.0 else LEAST)):
			_miss(slab, "missed" if absf(off) >= (room_a + size[a]) * 0.5 - 0.05 else "thin")
			return
		var c := 2 - a
		var whole := size
		var high := off + size[a] * 0.5 - to
		var low := from - (off - size[a] * 0.5)
		for piece: Array in [[high, to + high * 0.5], [low, from - low * 0.5]]:
			if piece[0] > 0.02:
				var cut := whole
				cut[a] = piece[0]
				var where: Vector3 = slab.target
				where[a] += piece[1]
				info.pieces.append({"at": where, "size": cut})
				info.cut += piece[0]
		size[a] = to - from
		at[a] = slab.target[a] + (from + to) * 0.5
		size[c] = minf(size[c], outline[c])
	info.at = at
	info.size = size
	active.erase(slab)
	height += 1
	laid += 1
	_attempt = 0
	_chosen = {}
	stats.cut += info.cut
	var under: Dictionary = stacks[int(slab.stack)]
	if perfect:
		row += 1
		_perfects_here += 1
		stats.perfects += 1
		stats.best_row = maxi(stats.best_row, row)
		if row % ROW == 0:
			_rows_here += 1
			stats.rows += 1
			info.gift = _reward(slab, info)
		if slab.has("gift") and hands < HANDS:
			hands += 1
			info.gift = "hand"
	else:
		row = 0
	info.row = row
	info.height = height
	if slab.get("key", false):
		stacks = [{"at": info.at, "size": info.size}]
	elif slab.has("plank"):
		if int(slab.plank) == 2:
			under.at = Vector3(stacks[0].home.x, info.at.y, stacks[0].home.z)
	elif plan.get("flat", false):
		under.at.y = info.at.y
	else:
		under.at = info.at
		under.size = info.size
	slabs.append({"at": info.at, "size": info.size, "tint": info.tint, "kind": kind, "row": row, "lean": float(slab.lean)})
	happened.emit("landed", info)
	for twist in twists:
		twist.landed(info)
		if phase == "over":
			return
	_after(slab)


## A row of three gives width back. When there is none to give, it earns the
## mason's hand instead. Not in the old game.
func _reward(slab: Dictionary, info: Dictionary) -> String:
	if plan.get("old", false):
		return ""
	var plain: bool = not slab.has("plank") and not slab.get("key", false) and not plan.get("balance", false) and stacks.size() == 1
	if plain and (info.size.x < _top.x - 0.05 or info.size.z < _top.z - 0.05):
		info.size.x = minf(info.size.x + (0.75 if easy else WIDEN), maxf(_top.x, info.size.x))
		info.size.z = minf(info.size.z + (0.75 if easy else WIDEN), maxf(_top.z, info.size.z))
		return "wide"
	if hands < HANDS:
		hands += 1
		return "hand"
	return ""


func _after(slab: Dictionary) -> void:
	if laid >= room:
		active.clear()
		var short := unmet()
		if short != "":
			lives -= 1
			row = 0
			if lives <= 0:
				_end(false, short)
				return
			room += MORE
			happened.emit("unmet", {"why": short})
		else:
			_storey_done()
			if phase == "over":
				return
	if not active.is_empty():
		_aim(active[0])
		happened.emit("slab", active[0])
		return
	phase = "wait"
	_spawn_at = t + (float(plan.get("wait", WAIT)) if not storey_plan().has("beats") else 0.12)
	if laid == 0 and not endless():
		_spawn_at += 0.5


func _storey_done() -> void:
	if storey + 1 >= plan.storeys.size():
		_end(true, "")
		return
	storey += 1
	# The ledge squares the tower up a little.
	if stacks.size() == 1 and not plan.get("balance", false):
		stacks[0].size.x = minf(maxf(stacks[0].size.x + 0.3, _top.x * 0.45), _top.x)
		stacks[0].size.z = minf(maxf(stacks[0].size.z + 0.3, _top.z * 0.45), _top.z)
	tilt *= 0.5
	_open_storey()
	_keep_ledge()


## What this storey still asks for, in words; "" when it is met.
func unmet() -> String:
	var need: Dictionary = storey_plan().get("need", {})
	if need.has("rows") and _rows_here < int(need.rows):
		return "This storey needed %s of three perfects." % ("a row" if int(need.rows) == 1 else "%d rows" % int(need.rows))
	if need.has("perfects") and _perfects_here < int(need.perfects):
		return "This storey needed %d perfects, and has %d." % [int(need.perfects), _perfects_here]
	if need.has("wide") and narrowest() < float(need.wide) - 0.005:
		return "The top must be %.1f m wide, and is %.1f m." % [float(need.wide), narrowest()]
	for twist in twists:
		var short: String = twist.unmet()
		if short != "":
			return short
	return ""


## What the storey asks for, as a line to read while building.
func need_line() -> String:
	for twist in twists:
		var line: String = twist.line()
		if line != "":
			return line
	var need: Dictionary = storey_plan().get("need", {})
	if need.has("rows"):
		return "Rows of three: %d of %d" % [mini(_rows_here, int(need.rows)), int(need.rows)]
	if need.has("perfects"):
		return "Perfects here: %d of %d" % [mini(_perfects_here, int(need.perfects)), int(need.perfects)]
	if need.has("wide"):
		return "Top %.1f m wide, needs %.1f" % [narrowest(), float(need.wide)]
	return ""


func narrowest() -> float:
	return minf(stacks[0].size.x, stacks[0].size.z)


func _miss(slab: Dictionary, how: String) -> void:
	active.clear()
	row = 0
	_attempt += 1
	lives -= 1
	stats.misses += 1
	var gone := {"how": how, "slab": slab, "left": path(slab, t), "off": miss_at(slab, t), "early": _early(slab, miss_at(slab, t)), "way": heading(slab, t), "lives": lives}
	happened.emit("missed", gone)
	for twist in twists:
		twist.missed()
	if lives <= 0:
		_end(false, {"missed": "The last slab went past the tower.", "thin": "Too little of the slab was left to hold.", "cracked": "The glass cracked: it wants a perfect landing.", "pegs": "A peg was left bare, so the slab slid off.", "tipped": "The tower tipped too far, and the slab slid off.", "gone": "The slab went by, and that was the last try."}.get(how, "The slab fell."))
		return
	phase = "wait"
	_spawn_at = t + WAIT + 0.35


## A twist may take a try away for a reason of its own.
func lose_life(reason: String) -> void:
	lives -= 1
	happened.emit("hurt", {"why": reason})
	if lives <= 0:
		_end(false, reason)


func _end(good: bool, reason: String) -> void:
	won = good
	why = reason
	phase = "over"
	active.clear()
	happened.emit("over", {"won": good})


# ---------------------------------------------------------------- the ledge

const KEPT := ["stacks", "slabs", "lights", "flames", "height", "storey", "laid", "hands", "row", "tilt"]

func _keep_ledge() -> void:
	ledge = {"stats": stats.duplicate()}
	for name: String in KEPT:
		var value: Variant = get(name)
		ledge[name] = value.duplicate(true) if value is Array else value
	ledge.twists = twists.map(func(twist: RefCounted) -> Dictionary: return twist.keep())


func can_go_back() -> bool:
	return int(ledge.get("height", 0)) > 0


## Starts again from the last ledge, wide enough to have a chance.
func go_back() -> void:
	var goes := int(stats.goes) + 1
	for name: String in KEPT:
		var value: Variant = ledge[name]
		set(name, value.duplicate(true) if value is Array else value)
	stats = ledge.stats.duplicate()
	stats.goes = goes
	for i in twists.size():
		twists[i].back(ledge.twists[i])
	lives = int(plan.get("lives", 3))
	hands = maxi(hands, int(plan.get("hands", 0)))
	row = 0
	won = false
	why = ""
	active.clear()
	options = []
	_chosen = {}
	last = {}
	_attempt = goes * 10
	if stacks.size() == 1 and not plan.get("balance", false):
		stacks[0].size.x = maxf(stacks[0].size.x, _top.x * 0.7)
		stacks[0].size.z = maxf(stacks[0].size.z, _top.z * 0.7)
	_open_storey()
	phase = "wait"
	_spawn_at = t + 0.8


## Whether one of the plan's stars was earned.
func star(one: Dictionary) -> bool:
	if not won:
		return false
	match str(one.get("is", "")):
		"perfects": return stats.perfects >= int(one.n)
		"row": return stats.best_row >= int(one.n)
		"clean": return stats.misses <= int(one.get("n", 0)) and stats.goes == 1
		"wide": return narrowest() >= float(one.n) - 0.005
		"nohand": return stats.hands == 0 and stats.goes == 1
		"broad": return stats.broad >= int(one.n)
		"onego": return stats.goes == 1
		"tilt": return absf(tilt) <= float(one.n)
	for twist in twists:
		if twist.star(one):
			return true
	return false
