extends RefCounted
## One open day on the pier, worked out a small fixed step at a time. The
## screen draws it as it goes; Skip runs the same steps at once, so a day
## comes out the same however fast it is watched.
##
## Each visitor walks the pier from left to right and, at the middle of every
## stall, decides whether to buy, until they have bought what they came for
## (one thing, or now and then two). A stall serves so many a day: once it has,
## it is sold out and the rest who want to buy there are missed sales.

const STEP := 1.0 / 60.0
const ARRIVING := 20.0        # seconds over which the day's visitors arrive
const BAND_PACE := 0.055      # pier widths a second, a marching band
const WANTS_TWO := 0.35       # the share of visitors who buy twice, not once
const WEATHER_CROWD := {"sun": 1.2, "fair": 1.0, "rain": 0.7, "wind": 0.9, "family": 1.3}

var stalls: Dictionary        # the `stalls` rule
var plots: Array              # null or {kind, serve, sign}
var weather := "fair"
var crowd_factor := 1.0
var variety := 0.12
var base := 14
var crowd_most := 180

var time := 0.0
var spawns: Array = []        # {at, pace, look, group} not yet on the pier
var walkers: Array = []       # {x, done, pace, look, group}
var groups: Array = []        # bookings: {at, count, why, band, stop, stop_for, boost, started, x, held}
var report: Array = []        # per plot: {kind, passed, wanted, sold, missed, takings, restocked, restock_cost}
var left: Array = []          # per plot: how many it can still serve today
var sales: Array = []         # {plot, amount} since the screen last looked
var notes: Array = []         # words to show, since the screen last looked
var visitors := 0             # everyone who came today
var arrived := 0
var done := false
var _rng := RandomNumberGenerator.new()


## What a stall is, with every field it may leave out filled in.
static func facts(all: Dictionary, kind: String) -> Dictionary:
	var given: Dictionary = all.get(kind, {})
	return {
		"cost": int(given.get("cost", 50)),
		"price": int(given.get("price", 3)),
		"buys": float(given.get("buys", 0.3)),
		"draw": int(given.get("draw", 4)),
		"colour": str(given.get("colour", "f0ecfa")),
		"serve": int(given.get("serve", 20)),
		"upkeep": int(given.get("upkeep", 0)),
		"likes": given.get("likes", {}) if given.get("likes", {}) is Dictionary else {},
		"name": str(given.get("name", kind.capitalize())),
		"look": str(given.get("look", kind)),
	}


## How many a stall serves in a day, with `serve` upgrades (0 to 2).
static func capacity(stall: Dictionary, serve: int) -> int:
	return int(round(stall.serve * (1.0 + 0.6 * serve)))


## How many more visitors a stall brings, with `sign` upgrades.
static func pull(stall: Dictionary, sign: int) -> float:
	return stall.draw * (1.0 + 0.5 * sign)


## What a stall's weather does to buying there: 1 is no change.
static func liking(stall: Dictionary, weather_: String) -> float:
	return float(stall.likes.get(weather_, 1.0))


## Whether a plot gets the variety bonus: the stalls either side are of
## other kinds (or there are none).
static func varied(plots_: Array, index: int) -> bool:
	var here: Variant = plots_[index]
	if here == null:
		return false
	for side in [index - 1, index + 1]:
		if side >= 0 and side < plots_.size() and plots_[side] != null and plots_[side].kind == here.kind:
			return false
	return true


## The chance, 0 to 1, that a visitor walking past buys at this plot today.
static func chance(all: Dictionary, plots_: Array, index: int, weather_: String, variety_: float) -> float:
	var plot: Dictionary = plots_[index]
	var stall := facts(all, plot.kind)
	var c: float = stall.buys * liking(stall, weather_) + 0.08 * int(plot.get("sign", 0))
	if varied(plots_, index):
		c += variety_
	return clampf(c, 0.0, 0.95)


## How many visitors come on a day with these stalls, before bookings.
static func crowd(all: Dictionary, plots_: Array, base_: int, weather_: String, factor: float, most: int) -> int:
	var count := float(base_)
	for plot: Variant in plots_:
		if plot != null:
			count += pull(facts(all, plot.kind), int(plot.get("sign", 0)))
	return mini(int(round(count * float(WEATHER_CROWD.get(weather_, 1.0)) * factor)), most)


## Where a plot's middle is, 0 to 1 along the pier.
func plot_x(index: int) -> float:
	return 0.05 + 0.9 * (index + 0.5) / float(plots.size())


## Sets the day up: who comes, when, and how fast they walk. `bookings` are
## crowds booked for today: {at, count, why, band, stop}.
func begin(seed_: int, bookings: Array) -> void:
	_rng.seed = seed_
	time = 0.0
	done = false
	walkers.clear()
	spawns.clear()
	sales.clear()
	notes.clear()
	report.clear()
	left.clear()
	for i in plots.size():
		var plot: Variant = plots[i]
		report.append({"kind": "" if plot == null else str(plot.kind), "passed": 0, "wanted": 0, "sold": 0, "missed": 0,
			"takings": 0, "restocked": false, "restock_cost": 0})
		left.append(0 if plot == null else capacity(facts(stalls, plot.kind), int(plot.get("serve", 0))))
	var count := crowd(stalls, plots, base, weather, crowd_factor, crowd_most)
	for i in count:
		_add(ARRIVING * (i + _rng.randf_range(0.0, 0.8)) / maxf(1.0, count), -1)
	groups.clear()
	for booking: Dictionary in bookings:
		var group := {"at": float(booking.get("at", 5.0)), "count": clampi(int(booking.get("count", 0)), 0, 200),
			"why": str(booking.get("why", "")), "band": bool(booking.get("band", false)), "stop": int(booking.get("stop", -1)),
			"stop_for": float(booking.get("stop_for", 4.0)), "boost": float(booking.get("boost", 0.25)), "started": false, "x": -0.06, "held": 0.0}
		groups.append(group)
	visitors = spawns.size() + groups.reduce(func(sum: int, g: Dictionary) -> int: return sum + int(g.count), 0)
	arrived = 0


func _add(at: float, group: int, pace := -1.0) -> void:
	spawns.append({"at": at, "pace": pace if pace > 0.0 else _rng.randf_range(0.16, 0.24), "look": _rng.randi_range(0, 5), "group": group, "wants": _wants()})


## How many things a visitor will buy today: one, or now and then two.
func _wants() -> int:
	return 2 if _rng.randf() < WANTS_TWO else 1


## More visitors now, as `crowd.arrived` asks: they arrive over a few seconds.
func arrive(count: int) -> void:
	for i in clampi(count, 0, 200):
		_add(time + 0.15 * i, -1)
	visitors += clampi(count, 0, 200)


## One small step of the day.
func step() -> void:
	if done:
		return
	time += STEP
	for g in groups.size():
		var group: Dictionary = groups[g]
		if not group.started and time >= group.at:
			group.started = true
			if group.why != "":
				notes.append(group.why)
			for k in group.count:
				# The band's crowd walks in step behind it, bunched together.
				spawns.append({"at": time + 0.03 * k, "pace": BAND_PACE if group.band else _rng.randf_range(0.16, 0.24),
					"look": _rng.randi_range(0, 5), "group": g, "behind": 0.012 * k, "wants": _wants()})
		if group.band and group.started:
			_march(group)
	var i := 0
	while i < spawns.size():
		if spawns[i].at <= time:
			var s: Dictionary = spawns[i]
			walkers.append({"x": -0.02, "done": 0, "pace": s.pace, "look": s.look, "group": s.group, "behind": s.get("behind", 0.0), "wants": s.wants})
			arrived += 1
			spawns.remove_at(i)
		else:
			i += 1
	var w := 0
	while w < walkers.size():
		var walker: Dictionary = walkers[w]
		var g := int(walker.group)
		if g >= 0 and groups[g].band:
			# In the band's crowd: keep in step behind it.
			walker.x = minf(walker.x + walker.pace * STEP * 3.0, float(groups[g].x) - 0.03 - float(walker.behind))
			if groups[g].held <= 0.0 and float(groups[g].x) > 1.2:
				walker.x += walker.pace * STEP
		else:
			walker.x += walker.pace * STEP
		while walker.done < plots.size() and walker.x > plot_x(walker.done):
			_decide(walker, int(walker.done))
			walker.done += 1
		if walker.x > 1.03:
			walkers.remove_at(w)
		else:
			w += 1
	if spawns.is_empty() and walkers.is_empty() and time >= ARRIVING and groups.all(func(one: Dictionary) -> bool: return one.started and (not one.band or float(one.x) > 1.2)):
		done = true


func _march(group: Dictionary) -> void:
	if group.held > 0.0:
		group.held -= STEP
		return
	var before: float = group.x
	group.x += BAND_PACE * STEP
	var stop: int = group.stop
	if stop >= 0 and stop < plots.size() and before < plot_x(stop) and group.x >= plot_x(stop):
		group.held = group.stop_for
		notes.append("The band stops to play by plot %d" % (stop + 1))


func _decide(walker: Dictionary, index: int) -> void:
	var plot: Variant = plots[index]
	# The dice are thrown for every plot, built or not, so building one stall
	# doesn't change what everyone does at the others.
	var roll := _rng.randf()
	if plot == null or walker.wants <= 0:
		return
	var r: Dictionary = report[index]
	r.passed += 1
	var c := chance(stalls, plots, index, weather, variety)
	var g := int(walker.group)
	if g >= 0 and groups[g].band and groups[g].stop >= 0:
		var near := absi(index - int(groups[g].stop))
		if near == 0:
			c = clampf(c + float(groups[g].boost), 0.0, 0.95)
		elif near == 1:
			c = clampf(c + float(groups[g].boost) * 0.4, 0.0, 0.95)
	if roll >= c:
		return
	r.wanted += 1
	if left[index] <= 0:
		r.missed += 1
		return
	left[index] -= 1
	walker.wants -= 1
	var paid: int = facts(stalls, plot.kind).price
	r.sold += 1
	r.takings += paid
	sales.append({"plot": index, "amount": paid})


## Runs the rest of the day at once.
func finish() -> void:
	var guard := 0
	while not done and guard < 60 * 600:
		step()
		guard += 1
	done = true


## Whether a stall has sold out and can be restocked today.
func can_restock(index: int) -> bool:
	return plots[index] != null and left[index] <= 0 and not report[index].restocked and not done


## What restocking costs: a quarter of what half a day's stock sells for.
func restock_cost(index: int) -> int:
	var stall := facts(stalls, plots[index].kind)
	return int(ceil(stall.price * capacity(stall, int(plots[index].get("serve", 0))) * 0.5 * 0.5))


## Fills a sold-out stall half up again. Gives back what it cost.
func restock(index: int) -> int:
	if not can_restock(index):
		return 0
	var stall := facts(stalls, plots[index].kind)
	var cost := restock_cost(index)
	left[index] = int(ceil(capacity(stall, int(plots[index].get("serve", 0))) * 0.5))
	report[index].restocked = true
	report[index].restock_cost = cost
	return cost


func takings() -> int:
	return report.reduce(func(sum: int, r: Dictionary) -> int: return sum + int(r.takings), 0)


func served() -> int:
	return report.reduce(func(sum: int, r: Dictionary) -> int: return sum + int(r.sold), 0)


func missed() -> int:
	return report.reduce(func(sum: int, r: Dictionary) -> int: return sum + int(r.missed), 0)
