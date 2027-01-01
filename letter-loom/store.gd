extends RefCounted
## What Letter Loom keeps, in one save part. Everything read back is checked,
## and only the piece that is wrong is dropped.

const Weave := preload("res://layers/letter-loom/weave.gd")

const PART := "letter-loom"
const VERSION := 1
const SPOOL_START := 3
const SPOOL_MOST := 9
const BONUS_PER_HINT := 4

var newer := false                # the save is from a later version: never written over
var racks := {}                   # id -> {done, stars, best, cloth, now}
var last := ""                    # the rack played last
var spool := SPOOL_START          # hints in hand
var wound := 0                    # bonus words towards the next hint
var quick := {"best": 0, "words": 0, "any": false}
var daily := {}                   # {day, now, done, stars}
var sound := true
var calm_motion := false
var quick_hints := false          # a free hint is always ready

var _raw: Variant = null          # a newer save, kept as it was


func open(ids: Array) -> void:
	Variations.save_part(PART, pack)
	var data: Variant = Variations.loaded(PART)
	if data == null:
		return
	if not data is Dictionary:
		return
	if _number(data.get("v")) and data.v > VERSION:
		newer = true
		_raw = data
	read(data, ids)


func read(data: Dictionary, ids: Array) -> void:
	if data.get("racks") is Dictionary:
		for id: Variant in data.racks:
			var kept: Variant = data.racks[id]
			if not (id is String and id in ids and kept is Dictionary):
				continue
			racks[id] = {
				"done": kept.get("done") is bool and kept.done,
				"stars": int(kept.stars) if Weave.is_whole(kept.get("stars"), 0, 3) else 0,
				"best": int(kept.best) if Weave.is_whole(kept.get("best"), 0, 100000) else 0,
				"cloth": lengths(kept.get("cloth")),
				"now": kept.now.duplicate(true) if kept.get("now") is Dictionary else {},
			}
			if not racks[id].done:
				racks[id].stars = 0
	if data.get("last") is String and data.last in ids:
		last = data.last
	if Weave.is_whole(data.get("spool"), 0, SPOOL_MOST):
		spool = int(data.spool)
	if Weave.is_whole(data.get("wound"), 0, BONUS_PER_HINT - 1):
		wound = int(data.wound)
	var q: Variant = data.get("quick")
	if q is Dictionary:
		if Weave.is_whole(q.get("best"), 0, 100000):
			quick.best = int(q.best)
		if Weave.is_whole(q.get("words"), 0, 1000):
			quick.words = int(q.words)
		if q.get("any") is bool:
			quick.any = q.any
	var d: Variant = data.get("daily")
	if d is Dictionary and Weave.is_whole(d.get("day"), 1, 200000):
		daily = {"day": int(d.day), "done": d.get("done") is bool and d.done,
			"stars": int(d.stars) if Weave.is_whole(d.get("stars"), 0, 3) else 0,
			"now": d.now.duplicate(true) if d.get("now") is Dictionary else {}}
	if data.get("sound") is bool:
		sound = data.sound
	if data.get("calm_motion") is bool:
		calm_motion = data.calm_motion
	if data.get("quick_hints") is bool:
		quick_hints = data.quick_hints


## A finished cloth is kept as its threads' lengths, 1 for a bonus word.
static func lengths(value: Variant) -> String:
	var out := ""
	if value is String:
		for digit in value.left(400):
			if digit in "1234567":
				out += digit
	return out


static func _number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value))


func pack() -> Variant:
	if newer:
		return _raw
	return {"v": VERSION, "racks": racks, "last": last, "spool": spool, "wound": wound, "quick": quick,
		"daily": daily, "sound": sound, "calm_motion": calm_motion, "quick_hints": quick_hints}


func save(label: String) -> void:
	if not newer:
		Variations.checkpoint(label)


func rack(id: String) -> Dictionary:
	if not racks.has(id):
		racks[id] = {"done": false, "stars": 0, "best": 0, "cloth": "", "now": {}}
	return racks[id]


func done(id: String) -> bool:
	return racks.has(id) and racks[id].done


func stars_of(id: String) -> int:
	var bits: int = racks[id].stars if racks.has(id) else 0
	return (bits & 1) + (bits >> 1)


## A bonus word winds the spool. Gives back true when that filled it.
func wind() -> bool:
	wound += 1
	if wound < BONUS_PER_HINT:
		return false
	wound = 0
	spool = mini(spool + 1, SPOOL_MOST)
	return true
