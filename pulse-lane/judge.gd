extends RefCounted
## Judges taps against a chart's notes by time alone. A tap takes the nearest
## note of its kind (hop or duck) still waiting, if it is near enough; a note
## that passes unanswered is a miss, so nothing is ever skipped silently.

const PERFECT := 0.045
const GOOD := 0.09
const OK := 0.14
const POINTS := {"perfect": 100, "good": 70, "early": 40, "late": 40, "miss": 0}

var notes: Array = []          # {t, step, kind, result, off}
var widen := 1.0               # assist: windows this much wider
var counts := {}
var combo := 0
var best_combo := 0
var points := 0
var strays := 0


func setup(list: Array) -> void:
	notes = []
	for n: Dictionary in list:
		notes.append({"t": float(n.t), "step": int(n.step), "kind": str(n.kind), "result": "", "off": 0.0})
	counts = {"perfect": 0, "good": 0, "early": 0, "late": 0, "miss": 0}
	combo = 0
	best_combo = 0
	points = 0
	strays = 0


## A tap of `kind` at song time `t`. Returns the judged note's {index,
## result, off} or {} when no note was near (a stray tap: it costs nothing).
func tap(kind: String, t: float) -> Dictionary:
	var best := -1
	var nearest := INF
	for i in notes.size():
		var n: Dictionary = notes[i]
		if n.result != "" or n.kind != kind:
			continue
		var d := absf(t - float(n.t))
		if d <= OK * widen and d < nearest:
			nearest = d
			best = i
		elif float(n.t) > t + OK * widen:
			break
	if best < 0:
		strays += 1
		return {}
	var off: float = t - float(notes[best].t)
	var result := "perfect"
	if absf(off) > GOOD * widen:
		result = "early" if off < 0.0 else "late"
	elif absf(off) > PERFECT * widen:
		result = "good"
	_mark(best, result, off)
	return {"index": best, "result": result, "off": off}


## Every note whose window has closed by `t` without a tap is a miss.
func advance(t: float) -> Array:
	var missed := []
	for i in notes.size():
		var n: Dictionary = notes[i]
		if float(n.t) - OK * widen > t:
			break
		if n.result == "" and t > float(n.t) + OK * widen:
			_mark(i, "miss", 0.0)
			missed.append(i)
	return missed


func _mark(i: int, result: String, off: float) -> void:
	notes[i].result = result
	notes[i].off = off
	counts[result] += 1
	points += POINTS[result]
	if result == "miss":
		combo = 0
	else:
		combo += 1
		best_combo = maxi(best_combo, combo)


## For a practice loop: the notes from `from` to `to` wait again.
func reopen(from: float, to: float) -> void:
	for n: Dictionary in notes:
		if float(n.t) >= from - 0.001 and float(n.t) < to - 0.001 and n.result != "":
			counts[n.result] -= 1
			points -= POINTS[n.result]
			n.result = ""
			n.off = 0.0
	combo = 0


func judged() -> int:
	return notes.reduce(func(sum: int, n: Dictionary) -> int: return sum + (1 if n.result != "" else 0), 0)


func hits() -> int:
	return judged() - int(counts.get("miss", 0))


## 0 to 1: every note perfect is 1.
func accuracy(among := -1) -> float:
	var count := notes.size() if among < 0 else among
	return float(points) / (count * 100.0) if count > 0 else 0.0


static func medal(accuracy_: float) -> String:
	if accuracy_ >= 0.92:
		return "gold"
	if accuracy_ >= 0.8:
		return "silver"
	if accuracy_ >= 0.6:
		return "bronze"
	return ""
