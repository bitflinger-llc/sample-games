extends RefCounted
## One tangle: where its knots are, how its threads join them, and whether it
## is untangled. Knots live on a cloth 1000 across and 1000 down, whatever the
## screen's shape. Stretching a cloth never makes or undoes a crossing, so a
## tangle is judged the same on every phone and either way up.

const CLOTH := 1000.0
## Knots stay this far from the edge, from each other, and from threads that
## aren't theirs. Without these a pile of knots, or all of them in one line,
## would hide every crossing and pass for untangled.
const EDGE := 40.0
const KNOT_GAP := 70.0
const THREAD_GAP := 26.0
const STONE_THREAD := 12.0
const STONE_KNOT := 34.0

var id := ""
var title := ""
var knots: Array[Vector2] = []
var threads: Array[Vector2i] = []
## Threads of different colours may cross: 0 gold, 1 blue.
var tones: Array[int] = []
var nails := {}
## Each twin's other half, by number, both ways round.
var twins := {}
## Stones as (across, down, radius).
var stones: Array[Vector3] = []
## Crossings that may be left.
var allowed := 0
## The fewest moves known, or 0.
var best := 0
var start: Array[Vector2] = []
## A layout with nothing crossed: the picture.
var answer: Array[Vector2] = []
var patches := []


## A tangle from the `chapters` rule. See content.gd for what it holds.
static func read(from: Dictionary) -> RefCounted:
	var made = new()
	made.id = str(from.get("id", ""))
	made.title = str(from.get("name", "Tangle"))
	made.answer = _places(str(from.get("knots", "")))
	made.start = _places(str(from.get("start", "")))
	for word in str(from.get("threads", "")).split(" ", false):
		var ends: PackedStringArray = word.trim_suffix("b").split("-")
		made.threads.append(Vector2i(int(ends[0]), int(ends[1])))
		made.tones.append(1 if word.ends_with("b") else 0)
	for nail in from.get("nails", []):
		made.nails[int(nail)] = true
	for word in str(from.get("twins", "")).split(" ", false):
		var pair: PackedStringArray = word.split("-")
		made.twins[int(pair[0])] = int(pair[1])
		made.twins[int(pair[1])] = int(pair[0])
	for word in str(from.get("stones", "")).split(" ", false):
		var at := word.split(",")
		made.stones.append(Vector3(float(at[0]), float(at[1]), float(at[2])))
	for word in str(from.get("patches", "")).split(" ", false):
		var ring := []
		for knot in word.get_slice(":", 1).split("-"):
			ring.append(int(knot))
		made.patches.append([word.get_slice(":", 0), ring])
	made.allowed = int(from.get("allowed", 0))
	made.best = int(from.get("best", 0))
	made.restart()
	return made


static func _places(words: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for word in words.split(" ", false):
		out.append(Vector2(float(word.get_slice(",", 0)), float(word.get_slice(",", 1))))
	return out


## A tangle made from a seed. Knots are scattered and joined by threads that
## don't cross, every knot to the rest, and that layout is kept as the answer.
## Then the knots are shuffled onto a ring. The same numbers always give the
## same tangle.
static func from_seed(count: int, per_knot: float, seed_number: int) -> RefCounted:
	var made = new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	count = clampi(count, 5, 36)
	var gap := minf(150.0, 560.0 / sqrt(count))
	while made.answer.size() < count:
		var found := false
		for attempt in 200:
			var at := Vector2(rng.randi_range(70, 930), rng.randi_range(70, 930))
			if made.answer.all(func(other: Vector2) -> bool: return other.distance_to(at) >= gap):
				made.answer.append(at)
				found = true
				break
		if not found:
			gap *= 0.92
	var pairs := []
	for a in count:
		for b in range(a + 1, count):
			pairs.append([made.answer[a].distance_to(made.answer[b]), a, b])
	pairs.sort_custom(func(one: Array, two: Array) -> bool:
		return one[0] < two[0] if one[0] != two[0] else [one[1], one[2]] < [two[1], two[2]])
	# First what joins everything into one piece, then a second thread for each
	# knot at a loose end, then the shortest of the rest.
	var piece := range(count)
	var ends := []
	ends.resize(count)
	ends.fill(0)
	for turn in 3:
		var joining := turn == 0
		for pair in pairs:
			if not joining and made.threads.size() >= int(count * per_knot):
				break
			if turn == 1 and ends[pair[1]] > 1 and ends[pair[2]] > 1:
				continue
			if (joining and piece[pair[1]] == piece[pair[2]]) or not made._fits(pair[1], pair[2]):
				continue
			made.threads.append(Vector2i(pair[1], pair[2]))
			made.tones.append(0)
			ends[pair[1]] += 1
			ends[pair[2]] += 1
			var gone: int = piece[pair[2]]
			for i in count:
				if piece[i] == gone:
					piece[i] = piece[pair[1]]
	# Shuffle the knots onto a ring a few times, and keep the best tangle.
	var most := -1
	for attempt in 12:
		var order := range(count)
		for i in range(count - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var keep: int = order[i]
			order[i] = order[j]
			order[j] = keep
		made.knots.resize(count)
		for i in count:
			made.knots[order[i]] = (Vector2(500, 500) + Vector2.from_angle(TAU * i / count) * 430.0).round()
		var crossed: int = made.faults().left
		if crossed > most:
			most = crossed
			made.start = made.knots.duplicate()
	made.patches = made._triangles()
	made.restart()
	return made


## Whether a new thread between two knots of the answer would lie clear of
## every other thread and knot.
func _fits(a: int, b: int) -> bool:
	for thread in threads:
		if (thread.x == a and thread.y == b) or crosses(answer[a], answer[b], answer[thread.x], answer[thread.y]):
			return false
	for i in answer.size():
		if i != a and i != b and away(answer[i], answer[a], answer[b]) < THREAD_GAP + 6.0:
			return false
	return true


## The empty triangles between a made tangle's threads, to colour in.
func _triangles() -> Array:
	var joined := {}
	for thread in threads:
		joined[thread] = true
	var out := []
	for thread in threads:
		for c in range(thread.y + 1, answer.size()):
			if joined.has(Vector2i(thread.x, c)) and joined.has(Vector2i(thread.y, c)):
				var ring := PackedVector2Array([answer[thread.x], answer[thread.y], answer[c]])
				var empty := true
				for i in answer.size():
					if i != thread.x and i != thread.y and i != c and Geometry2D.is_point_in_polygon(answer[i], ring):
						empty = false
				if empty:
					out.append(["rotybgv"[out.size() % 7], [thread.x, thread.y, c]])
	return out


func restart() -> void:
	knots = start.duplicate()


## Where everything would be with a knot at `at`: its twin goes along.
func with(knot: int, at: Vector2) -> Array[Vector2]:
	var out := knots.duplicate()
	out[knot] = at
	if twins.has(knot):
		out[twins[knot]] = Vector2(CLOTH - at.x, at.y)
	return out


func put(knot: int, at: Vector2) -> void:
	knots = with(knot, at)


## Why a knot can't be left at `at`: "knot", "stone", "edge", or "" if it can.
func why_not(knot: int, at: Vector2) -> String:
	var places := with(knot, at)
	var moved := [knot]
	if twins.has(knot):
		moved.append(twins[knot])
	for i in moved:
		var here: Vector2 = places[i]
		if not Rect2(EDGE, EDGE, CLOTH - 2 * EDGE, CLOTH - 2 * EDGE).grow(0.01).has_point(here):
			return "edge"
		for j in places.size():
			if j != i and places[j].distance_to(here) < KNOT_GAP:
				return "knot"
		for stone in stones:
			if here.distance_to(Vector2(stone.x, stone.y)) < stone.z + STONE_KNOT:
				return "stone"
	return ""


## The nearest place to `at` where a knot may be left, no further than
## `reach`, or Vector2.INF.
func near(knot: int, at: Vector2, reach: float) -> Vector2:
	if why_not(knot, at) == "":
		return at
	var out := 10.0
	while out <= reach:
		for step in 16:
			var there := (at + Vector2.from_angle(TAU * step / 16.0) * out).round()
			if why_not(knot, there) == "":
				return there
		out += 10.0
	return Vector2.INF


## Everything wrong with the tangle as it lies: `cross`, the crossings, each
## [thread, thread, where]; `touch`, threads that run through a knot, each
## [thread, where]; `stone`, threads on a stone, each [thread, where]; `bad`,
## the threads in any of these; and `left`, how many must still go.
func faults(places: Array[Vector2] = knots) -> Dictionary:
	var out := {"cross": [], "touch": [], "stone": [], "bad": {}, "left": 0}
	for i in threads.size():
		var one := threads[i]
		var a := places[one.x]
		var b := places[one.y]
		for j in range(i + 1, threads.size()):
			var two := threads[j]
			if tones[i] == tones[j] and one.x != two.x and one.x != two.y and one.y != two.x and one.y != two.y \
					and crosses(a, b, places[two.x], places[two.y]):
				out.cross.append([i, j, _meet(a, b, places[two.x], places[two.y])])
				out.bad[i] = true
				out.bad[j] = true
		for k in places.size():
			if k != one.x and k != one.y and away(places[k], a, b) < THREAD_GAP:
				out.touch.append([i, places[k]])
				out.bad[i] = true
		for stone in stones:
			var middle := Vector2(stone.x, stone.y)
			if away(middle, a, b) < stone.z + STONE_THREAD:
				out.stone.append([i, Geometry2D.get_closest_point_to_segment(middle, a, b)])
				out.bad[i] = true
	out.left = maxi(0, out.cross.size() - allowed) + out.touch.size() + out.stone.size()
	return out


## Whether two threads properly cross. Threads that only touch, or lie along
## each other, always have a knot of one on the other: `touch` finds those.
static func crosses(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	return (b - a).cross(c - a) * (b - a).cross(d - a) < 0.0 and (d - c).cross(a - c) * (d - c).cross(b - c) < 0.0


static func away(point: Vector2, a: Vector2, b: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b))


static func _meet(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> Vector2:
	return a + (b - a) * ((c - a).cross(d - c) / (b - a).cross(d - c))


## A move that leads to the picture: {knot, to, gain}. Following hints always
## ends in an untangled tangle.
func hint(near_enough := 30.0) -> Dictionary:
	var now: int = faults().left
	var found := {}
	var waiting := []
	for i in knots.size():
		if nails.has(i) or knots[i].distance_to(answer[i]) < near_enough or (twins.has(i) and twins[i] < i):
			continue
		if why_not(i, answer[i]) != "":
			waiting.append(i)
			continue
		var gain: int = now - int(faults(with(i, answer[i])).left)
		if found.is_empty() or gain > found.gain:
			found = {"knot": i, "to": answer[i], "gain": gain}
	if not found.is_empty():
		return found
	if waiting.is_empty():
		# All but there, and something still touches: now every bit counts.
		return hint(8.0) if near_enough > 8.0 else {}
	# Every knot left waits for another to make room: move one out of the way.
	for i in waiting:
		for across in range(1, 13):
			for down in range(1, 13):
				var spot := Vector2(across, down) * 77.0
				if why_not(i, spot) == "" and waiting.all(func(j: int) -> bool: return answer[j].distance_to(spot) >= KNOT_GAP):
					return {"knot": i, "to": spot, "gain": now - int(faults(with(i, spot)).left)}
	return {}


## Moves for three stars: the fewest known, and a few to spare.
func goal() -> int:
	return best + ceili(best * 0.35) if best > 0 else 0
