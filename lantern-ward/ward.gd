extends Control
## The ward itself: the roads, the lanterns, the gloom and the purse. It knows
## nothing of the screen. `scene.gd` draws it, `panel.gd` holds the buttons,
## and `layer.gd` says which ward is played and keeps what was won.

signal changed            # something was built, brightened or put out
signal cleared            # a wave is over and more are to come
signal ended(held: bool)
signal heard(what: String)

const Lantern := preload("lantern.gd")
## One step of the game, in seconds. Always the same, so a fast game and a
## slow phone play alike.
const STEP := 1.0 / 60.0
## Coins back for a lantern that has stood through a wave.
const BACK := 0.7
## During a wave, seconds in which a purchase can be taken back in full.
const REGRET := 6.0
const AROUND := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var about := {}                       # the ward being played, see wards.gd
var coins := 0
var lives := 0
var lives_full := 0
var wave := 0
var running := false                  # a wave is on the road
var over := false
var held := false
var clock := 0.0                      # seconds of waves played
var gentle := false
var helped := false                   # a wave was tried again
var most_lit := 0                     # the most lanterns lit during a wave
var used := {}                        # kinds of lantern lit during a wave
var rows: Array = []
var roads: Array = []                 # each an Array of square centres, start to gate
var stones := {}                      # Vector2i -> a lantern (lantern.gd), or null
var high := {}                        # Vector2i -> true where the stone is high
var kinds: Array = []                 # the lanterns that may be built here
var flashes: Array[Dictionary] = []   # {from, to, colour, left, splash}
var puffs: Array[Dictionary] = []     # {at, left, colour, coins}: gloom that just faded

var _gloom: Array[Dictionary] = []
var _queue: Array[Dictionary] = []    # {when, kind, health, speed, bounty, road}
var _since := 0.0                     # seconds since this wave was sent
var _longest := 0
var _starts: Array[int] = []          # how far along each road begins
var _bought := {}                     # Vector2i -> [{coins, when, before}] that can be taken back


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Begins a ward from its description.
func begin(ward: Dictionary, easy := false) -> void:
	about = ward
	gentle = easy
	rows = ward.get("map", [])
	kinds = []
	var known: Dictionary = Variations.rule("lanterns", {})
	for kind in ward.get("lanterns", known.keys()):
		if known.has(kind):
			kinds.append(kind)
	stones.clear()
	high.clear()
	_gloom.clear()
	_queue.clear()
	flashes.clear()
	puffs.clear()
	_bought.clear()
	used.clear()
	var starts: Array[Vector2i] = []
	for y in rows.size():
		for x in str(rows[y]).length():
			var there := mark(Vector2i(x, y))
			if there == "S":
				starts.append(Vector2i(x, y))
			elif there == "o" or there == "O":
				stones[Vector2i(x, y)] = null
				if there == "O":
					high[Vector2i(x, y)] = true
	roads.clear()
	for start in starts:
		var road := _walk(start) if starts.size() == 1 else []
		if road.is_empty():
			road = _shortest(start)
		if road.size() > 1:
			roads.append(road)
	_longest = 0
	for road in roads:
		_longest = maxi(_longest, road.size())
	_starts.clear()
	# Counted from the gate, so `along` compares gloom on different roads.
	for road in roads:
		_starts.append(_longest - road.size())
	coins = int(ward.get("purse", 30))
	lives_full = int(ward.get("lives", 10))
	if gentle:
		coins = roundi(coins * 1.3)
		lives_full *= 2
	lives = lives_full
	wave = 0
	clock = 0.0
	most_lit = 0
	running = false
	over = false
	held = false
	helped = false
	changed.emit()


func mark(at: Vector2i) -> String:
	if at.y < 0 or at.y >= rows.size() or at.x < 0 or at.x >= str(rows[at.y]).length():
		return "#"
	return str(rows[at.y])[at.x]


## Walks a single road from the start to the gate, never turning back.
func _walk(start: Vector2i) -> Array:
	var road := []
	var at := start
	var came := Vector2i(-9, -9)
	while road.size() < 400:
		road.append(Vector2(at) + Vector2(0.5, 0.5))
		if mark(at) == "G":
			return road
		var next := Vector2i(-1, -1)
		for way in AROUND:
			var to: Vector2i = at + way
			if to != came and mark(to) in [".", "G"]:
				next = to
				break
		if next.x < 0:
			return []
		came = at
		at = next
	return []


## The shortest way to a gate, for wards where roads meet.
func _shortest(start: Vector2i) -> Array:
	var from := {start: start}
	var edge := [start]
	while not edge.is_empty():
		var at: Vector2i = edge.pop_front()
		if mark(at) == "G":
			var road := []
			while true:
				road.push_front(Vector2(at) + Vector2(0.5, 0.5))
				if at == start:
					return road
				at = from[at]
		for way in AROUND:
			var to: Vector2i = at + way
			if not from.has(to) and mark(to) in [".", "G"]:
				from[to] = at
				edge.append(to)
	return []


func facts_of(kind: String) -> Dictionary:
	return (Variations.rule("lanterns", {}) as Dictionary).get(kind, {})


func gloom_facts(kind: String) -> Dictionary:
	return (Variations.rule("glooms", {}) as Dictionary).get(kind, {})


# What a lantern may use. Each takes a gloom from `glooms()`.

## Every gloom on the road, as a list a lantern can go through.
func glooms() -> Array:
	return _gloom.duplicate()


## Where a gloom is, in squares.
func place(gloom: Dictionary) -> Vector2:
	return gloom.spot


## Take health off a gloom. A shell takes the same bite out of every hit, so
## it turns aside many small ones, unless `pierce` is true. At no health left
## the gloom fades and pays its bounty.
func hurt(gloom: Dictionary, amount: float, pierce := false) -> void:
	if gloom.gone:
		return
	if gloom.brittle_left > 0.0:
		amount *= 1.0 + gloom.brittle
	if not pierce and gloom.shell > 0.0:
		amount = maxf(amount - gloom.shell, amount * 0.15)
	gloom.health -= amount
	gloom.shown = 0.12
	if gloom.health > 0.0:
		return
	gloom.gone = true
	_gloom.erase(gloom)
	var paid := int(gloom.bounty)
	coins += paid
	puffs.append({"at": gloom.spot, "left": 0.6, "coins": paid})
	heard.emit("fade")
	var facts := gloom_facts(gloom.kind)
	if facts.has("splits"):
		var count := int(facts.get("splits_into", 2))
		for i in count:
			_arrive(_one(str(facts.splits), gloom.tough), gloom.road, gloom.along - 0.18 * i)
	Variations.emit_event("gloom.faded", {"bounty": paid, "kind": gloom.kind})


## Slow a gloom by `by` (0 to 1) for some seconds. The stronger of two wins.
func slow(gloom: Dictionary, by: float, seconds: float) -> void:
	by = clampf(by, 0.0, 1.0) * (1.0 - gloom.warm)
	if by <= 0.02:
		return
	if gloom.slow <= 0.0 or by >= gloom.by:
		gloom.by = by
		gloom.slow = seconds


## For some seconds, everything that hits this gloom does `by` more harm.
func weaken(gloom: Dictionary, by: float, seconds: float) -> void:
	gloom.brittle = maxf(by, gloom.brittle if gloom.brittle_left > 0.0 else 0.0)
	gloom.brittle_left = seconds


## Draw a beam from one place to another, with a ring when it splashes.
func flash(from: Vector2, to: Vector2, colour: Color, splash := 0.0) -> void:
	flashes.append({"from": from, "to": to, "colour": colour, "left": 0.16, "splash": splash})


# --- Waves --------------------------------------------------------------------

func waves() -> int:
	return -1 if about.get("endless", false) else (about.get("waves", []) as Array).size()


func left() -> int:
	return _queue.size() + _gloom.size()


## A gloom of a kind, `tough` times as hard to put out as its line in the
## `glooms` rule says.
func _one(kind: String, tough: float) -> Dictionary:
	var facts := gloom_facts(kind)
	return {"kind": kind, "health": float(facts.get("health", 20)) * tough, "speed": float(facts.get("speed", 1.2)),
		"bounty": int(facts.get("bounty", 2)), "tough": tough}


## What wave `number` (from 1) is made of: a list of groups, each {count, kind,
## road, together, and one gloom's health, speed and bounty}. A wave is written
## as "8 mist, 3 husk@2 & 2 wisp": a comma follows on, & comes at the same
## time, @2 takes the second road. Or as [count, health, speed, bounty], with
## a kind after it if you like, or a list of those.
func groups(number: int) -> Array:
	var made := []
	var line: Variant = ""
	if about.get("endless", false):
		line = _endless(number)
	else:
		var list: Array = about.get("waves", [])
		if number < 1 or number > list.size():
			return []
		line = list[number - 1]
	if line is String:
		var tough := float(about.get("tough", 1.0)) * pow(1.0 + float(about.get("grows", 0.0)), number - 1)
		for follow in line.split(","):
			var first := true
			for part in follow.split("&"):
				var words: PackedStringArray = part.strip_edges().split(" ", false)
				if words.size() < 2:
					continue
				var name_road := words[1].split("@")
				var group := _one(name_road[0], tough)
				group.count = int(words[0])
				group.road = int(name_road[1]) - 1 if name_road.size() > 1 else 0
				group.together = not first
				first = false
				made.append(group)
	elif line is Array and not line.is_empty():
		for part in (line if line[0] is Array else [line]):
			var kind := str(part[4]) if part.size() > 4 else "mist"
			made.append({"kind": kind, "count": int(part[0]), "health": float(part[1]), "speed": float(part[2]), "bounty": int(part[3]),
				"tough": float(part[1]) / maxf(1.0, float(gloom_facts(kind).get("health", 20))), "road": int(part[5]) - 1 if part.size() > 5 else 0, "together": false})
	return made


## Waves without end: each asks for something else than the one before.
func _endless(number: int) -> String:
	var n := number + 3
	match (number - 1) % 8:
		0: return "%d mist" % (n + 3)
		1: return "%d wisp & %d mist@2" % [n, n - 1]
		2: return "%d husk" % (n / 2 + 2)
		3: return "%d motes, %d motes@2" % [n * 2, n * 2]
		4: return "%d hulk & %d wisp@2" % [1 + number / 8, n]
		5: return "%d blot, %d rime@2" % [n / 2, n / 2 + 1]
		6: return "%d husk & %d mender, %d mist@2" % [n / 2 + 1, 1 + number / 8, n]
		_: return "%d hush" % (1 + number / 24) if number % 16 == 0 else "%d rime & %d husk@2, %d motes" % [n / 2, n / 2, n]


## Sends the next wave. False when there is none, or one is still on the road.
func send() -> bool:
	if over or running or roads.is_empty() or (waves() >= 0 and wave >= waves()):
		return false
	wave += 1
	running = true
	_since = 0.0
	_bought.clear()
	_queue.clear()
	var at := 0.0
	var last := 0.0
	for group in groups(wave):
		if not group.together:
			at = last
		var gap := float(gloom_facts(group.kind).get("gap", 0.7))
		for i in int(group.count):
			_queue.append({"when": at + i * gap, "what": group, "road": clampi(group.road, 0, roads.size() - 1)})
		last = maxf(last, at + int(group.count) * gap + 0.6)
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.when < b.when)
	_count_lit()
	heard.emit("send")
	Variations.emit_event("wave.sent", {"wave": wave})
	return true


func _arrive(what: Dictionary, road: int, along := 0.0) -> void:
	var facts := gloom_facts(what.kind)
	along = maxf(along, _starts[road])
	var one := {"kind": what.kind, "road": road, "along": along, "health": what.health, "full": what.health, "speed": what.speed,
		"bounty": 0 if about.get("unpaid", false) else what.bounty, "tough": what.tough, "slow": 0.0, "by": 0.0, "shell": float(facts.get("shell", 0.0)),
		"warm": float(facts.get("warm", 0.0)), "brittle": 0.0, "brittle_left": 0.0, "shown": 0.0, "gone": false, "sheds": float(facts.get("every", 3.0)), "spot": Vector2.ZERO}
	one.spot = _place(one)
	_gloom.append(one)


## Where a gloom is, in squares, from how far along its road it has come.
func _place(gloom: Dictionary) -> Vector2:
	var road: Array = roads[gloom.road]
	var along: float = gloom.along - _starts[gloom.road]
	var index := clampi(int(along), 0, road.size() - 2)
	return road[index].lerp(road[index + 1], clampf(along - index, 0.0, 1.0))


## One sixtieth of a second.
func step() -> void:
	for flash in flashes:
		flash.left -= STEP
	while not flashes.is_empty() and flashes[0].left <= 0.0:
		flashes.pop_front()
	for puff in puffs:
		puff.left -= STEP
	while not puffs.is_empty() and puffs[0].left <= 0.0:
		puffs.pop_front()
	if over or not running:
		return
	clock += STEP
	_since += STEP
	while not _queue.is_empty() and _queue[0].when <= _since:
		var next: Dictionary = _queue.pop_front()
		_arrive(next.what, next.road, 0.0)
	for gloom in glooms():
		gloom.slow -= STEP
		gloom.brittle_left -= STEP
		gloom.shown -= STEP
		gloom.along += gloom.speed * STEP * (1.0 - gloom.by if gloom.slow > 0.0 else 1.0)
		gloom.spot = _place(gloom)
		if gloom.along >= _longest - 1:
			gloom.gone = true
			_gloom.erase(gloom)
			lives = maxi(0, lives - int(gloom_facts(gloom.kind).get("takes", 1)))
			heard.emit("gate")
			Variations.emit_event("gate.reached", {"lives": lives})
			if lives <= 0:
				_end(false)
				return
			continue
		var facts := gloom_facts(gloom.kind)
		if facts.has("mends"):
			for other in _gloom:
				if other != gloom and other.health < other.full and other.spot.distance_to(gloom.spot) <= 1.5:
					other.health = minf(other.full, other.health + float(facts.mends) * gloom.tough * STEP)
		if facts.has("sheds"):
			gloom.sheds -= STEP
			if gloom.sheds <= 0.0:
				gloom.sheds = float(facts.get("every", 3.0))
				_arrive(_one(str(facts.sheds), gloom.tough), gloom.road, gloom.along - 0.4)
	for square in stones:
		var lantern: Variant = stones[square]
		if lantern == null:
			continue
		lantern.wait -= STEP
		if lantern.wait > 0.0 or _gloom.is_empty():
			continue
		var target: Variant = lantern.aim(self)
		if target == null:
			# Nobody near: look again in a moment, not at every step.
			lantern.wait = 0.05
			continue
		lantern.wait = float(lantern.facts.get("beats", 1.0))
		lantern.strike(self, target)
	if _queue.is_empty() and _gloom.is_empty():
		running = false
		_bought.clear()
		if waves() >= 0 and wave >= waves():
			_end(true)
		else:
			heard.emit("clear")
			Variations.emit_event("wave.cleared", {"wave": wave})
			cleared.emit()


func _end(did_hold: bool) -> void:
	over = true
	held = did_hold
	running = false
	ended.emit(did_hold)


# --- Lanterns -----------------------------------------------------------------

func _make(square: Vector2i, kind: String) -> RefCounted:
	var facts := facts_of(kind)
	var lantern: RefCounted = (facts["script"] as Script).new() if facts.get("script") is Script else Lantern.new()
	lantern.kind = kind
	lantern.facts = facts
	lantern.at = Vector2(square) + Vector2(0.5, 0.5)
	return lantern


func cost(kind: String) -> int:
	return int(facts_of(kind).get("cost", 0))


## Builds on an empty stone. "" when done, or why not.
func build(square: Vector2i, kind: String) -> String:
	if over or not stones.has(square) or stones[square] != null or kind not in kinds:
		return "Nothing can be built there"
	if cost(kind) > coins:
		return "%s costs %d and you have %d" % [title(kind), cost(kind), coins]
	coins -= cost(kind)
	stones[square] = _make(square, kind)
	_remember(square, cost(kind), {})
	_settle()
	heard.emit("build")
	Variations.emit_event("lantern.built", {"lantern": kind, "level": 1})
	return ""


func title(kind: String) -> String:
	return str(facts_of(kind).get("name", kind.capitalize()))


## What the next brightening costs, or 0 when it is as bright as it gets.
func brighten_cost(square: Vector2i) -> int:
	var lantern: Variant = stones.get(square)
	if lantern == null or lantern.level > int(about.get("brighten", Variations.rule("brighten.most", 2))):
		return 0
	return cost(lantern.kind) * int(lantern.level)


## The branches to choose between at the next brightening: none until the last.
func branches(square: Vector2i) -> Array:
	var lantern: Variant = stones.get(square)
	if lantern == null or lantern.branch != "" or brighten_cost(square) == 0 or lantern.level < int(Variations.rule("brighten.most", 2)):
		return []
	return facts_of(lantern.kind).get("branches", [])


func brighten(square: Vector2i, which := 0) -> String:
	var price := brighten_cost(square)
	if over or price == 0:
		return "That lantern is as bright as it gets"
	if price > coins:
		return "Brightening it costs %d and you have %d" % [price, coins]
	var lantern: RefCounted = stones[square]
	var before := {"level": lantern.level, "facts": lantern.facts, "branch": lantern.branch}
	var choice := branches(square)
	coins -= price
	lantern.level += 1
	if not choice.is_empty():
		_take_branch(lantern, choice[clampi(which, 0, choice.size() - 1)])
	_remember(square, price, before)
	_settle()
	heard.emit("brighten")
	Variations.emit_event("lantern.built", {"lantern": lantern.kind, "level": lantern.level})
	return ""


func _take_branch(lantern: RefCounted, chosen: Dictionary) -> void:
	lantern.branch = str(chosen.get("name", ""))
	lantern.facts = lantern.facts.duplicate()
	lantern.facts.merge(chosen, true)
	lantern.facts.erase("name")


func _remember(square: Vector2i, paid: int, before: Dictionary) -> void:
	if not _bought.has(square):
		_bought[square] = []
	_bought[square].append({"coins": paid, "when": _since, "before": before})


## The last purchase on this stone, if it can still be taken back in full:
## until the next wave is sent, or for a few seconds during one.
func regret(square: Vector2i) -> int:
	var list: Array = _bought.get(square, [])
	if list.is_empty() or (running and _since - list[-1].when > REGRET):
		return 0
	return list[-1].coins


func take_back(square: Vector2i) -> bool:
	if over or regret(square) == 0:
		return false
	var last: Dictionary = _bought[square].pop_back()
	coins += last.coins
	if last.before.is_empty():
		stones[square] = null
	else:
		var lantern: RefCounted = stones[square]
		lantern.level = last.before.level
		lantern.facts = last.before.facts
		lantern.branch = last.before.branch
	_settle()
	heard.emit("back")
	return true


## Coins for putting this lantern out.
func worth(square: Vector2i) -> int:
	var lantern: Variant = stones.get(square)
	if lantern == null:
		return 0
	var spent := cost(lantern.kind)
	for level in range(1, lantern.level):
		spent += cost(lantern.kind) * level
	return int(spent * BACK)


func put_out(square: Vector2i) -> bool:
	if over or stones.get(square) == null:
		return false
	coins += worth(square)
	stones[square] = null
	_bought.erase(square)
	_settle()
	heard.emit("back")
	return true


## Works out again what high stones and beacons give each lantern.
func _settle() -> void:
	for square in stones:
		var lantern: Variant = stones[square]
		if lantern == null:
			continue
		lantern.lift = 0.7 if high.has(square) else 0.0
		lantern.boost = 0.0
		for other_square in stones:
			var other: Variant = stones[other_square]
			if other == null or other == lantern or not other.has_method("helps") or lantern.has_method("helps"):
				continue
			if other.at.distance_to(lantern.at) <= other.reach():
				lantern.boost = maxf(lantern.boost, other.helps())
				if other.facts.has("lifts"):
					lantern.lift = maxf(lantern.lift, float(other.facts.lifts) + (0.7 if high.has(square) else 0.0))
	if running:
		_count_lit()
	changed.emit()


func _count_lit() -> void:
	var lit := 0
	for square in stones:
		if stones[square] != null:
			lit += 1
			used[stones[square].kind] = true
	most_lit = maxi(most_lit, lit)


# --- Stars --------------------------------------------------------------------

## The second and third star: [words, whether it is met now].
func goals() -> Array:
	var losses := int(about.get("losses", 2))
	var made := [["Lose no more than %d of the gate's lights" % losses if losses > 0 else "Lose none of the gate's lights", lives_full - lives <= losses]]
	var goal: Dictionary = about.get("goal", {})
	if goal.has("most"):
		made.append(["Never have more than %d lanterns lit" % int(goal.most), most_lit <= int(goal.most)])
	elif goal.has("without"):
		made.append(["Light no %s lantern" % title(str(goal.without)).to_lower(), not used.has(str(goal.without))])
	elif goal.has("coins"):
		made.append(["End with %d coins or more" % int(goal.coins), coins >= int(goal.coins)])
	return made


func stars() -> int:
	if not held:
		return 0
	if gentle or helped:
		return 1
	var count := 1
	for goal in goals():
		if goal[1]:
			count += 1
	return count


# --- Keeping --------------------------------------------------------------------

## Everything needed to carry on from here. Only between waves.
func snapshot() -> Dictionary:
	var lit := []
	for square in stones:
		var lantern: Variant = stones[square]
		if lantern != null:
			lit.append([square.x, square.y, lantern.kind, lantern.level, lantern.branch])
	return {"id": about.get("id", ""), "wave": wave, "coins": coins, "lives": lives, "clock": clock, "lit": lit, "gentle": gentle,
		"helped": helped, "most_lit": most_lit, "used": used.keys()}


## Puts back what `snapshot` gave, after `begin` with the same ward. Anything
## that makes no sense is left out; false when nothing could be used.
func restore(was: Dictionary) -> bool:
	for key in ["wave", "coins", "lives"]:
		if not was.get(key) is int:
			return false
	if was.wave < 0 or (waves() >= 0 and was.wave >= waves()) or was.lives < 1:
		return false
	wave = was.wave
	coins = clampi(was.coins, 0, 99999)
	lives = clampi(was.lives, 1, lives_full)
	clock = maxf(0.0, float(was.clock)) if was.get("clock") is float else 0.0
	helped = was.get("helped") == true
	most_lit = maxi(0, was.most_lit) if was.get("most_lit") is int else 0
	if was.get("used") is Array:
		for kind in was.used:
			used[str(kind)] = true
	if was.get("lit") is Array:
		for one in was.lit:
			if not one is Array or one.size() < 5 or not one[0] is int or not one[1] is int or not one[3] is int:
				continue
			var square := Vector2i(one[0], one[1])
			var kind := str(one[2])
			if not stones.has(square) or stones[square] != null or facts_of(kind).is_empty():
				continue
			var lantern := _make(square, kind)
			lantern.level = clampi(one[3], 1, int(Variations.rule("brighten.most", 2)) + 1)
			for branch in facts_of(kind).get("branches", []):
				if str(branch.get("name", "")) == str(one[4]):
					_take_branch(lantern, branch)
			stones[square] = lantern
	_settle()
	return true
