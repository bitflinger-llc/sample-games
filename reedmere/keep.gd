extends RefCounted
## What is kept between sittings: outings done, tackle, the fish book, the best
## quick outing and the settings. Whatever a save holds is checked field by
## field, and anything that makes no sense is dropped on its own.

const VERSION := 2
const FLAGS := ["sound", "calm", "easy", "taps"]

var part := "reedmere"
var done := {}                 # outing id: {"left": seconds, "extra": bool}
var tries := {}                # outing id: times failed since it was last won
var owned: Array[String] = []
var tackle := ""
var bait := ""
var book := {}                 # fish name: {"n": landed, "cm": longest}
var best := 0
var lesson := false
var ended := false
var flags := {"sound": true, "calm": false, "easy": false, "taps": false}
## The save was made by a newer Reedmere: play on, and never write over it.
var newer := false
var _raw: Variant = null


func open(part_name: String, tackle_known: Dictionary, baits_known: Dictionary) -> void:
	part = part_name
	var held: Variant = Variations.loaded(part)
	_raw = held
	Variations.save_part(part, func() -> Variant: return _raw if newer else pack())
	if not held is Dictionary:
		return
	var from: Dictionary = held
	if _number(from.get("version"), 0, 1000000000, 0) > VERSION:
		newer = true
		return
	for id: Variant in _dictionary(from.get("done")):
		var entry: Variant = from.done[id]
		if _name(id) and entry is Dictionary:
			done[str(id)] = {"left": _number(entry.get("left"), 0, 100000, 0), "extra": entry.get("extra") is bool and entry.extra}
	for id: Variant in _dictionary(from.get("tries")):
		if _name(id):
			tries[str(id)] = _number(from.tries[id], 0, 999, 0)
	if from.get("owned") is Array:
		for id: Variant in from.owned:
			if _name(id) and tackle_known.has(str(id)) and not str(id) in owned:
				owned.append(str(id))
	if _name(from.get("tackle")) and str(from.tackle) in owned:
		tackle = str(from.tackle)
	if _name(from.get("bait")) and baits_known.has(str(from.bait)):
		bait = str(from.bait)
	for name: Variant in _dictionary(from.get("book")):
		var entry: Variant = from.book[name]
		if _name(name) and entry is Dictionary:
			var count := _number(entry.get("n"), 0, 1000000, 0)
			if count > 0:
				book[str(name)] = {"n": count, "cm": _number(entry.get("cm"), 1, 2000, 1)}
	best = _number(from.get("best"), 0, 100000000, 0)
	lesson = from.get("lesson") is bool and from.lesson
	ended = from.get("ended") is bool and from.ended
	for name: String in FLAGS:
		if from.get("flags") is Dictionary and from.flags.get(name) is bool:
			flags[name] = from.flags[name]


func pack() -> Dictionary:
	return {"version": VERSION, "done": done.duplicate(true), "tries": tries.duplicate(), "owned": owned.duplicate(), "tackle": tackle, "bait": bait,
		"book": book.duplicate(true), "best": best, "lesson": lesson, "ended": ended, "flags": flags.duplicate()}


func save(label: String) -> void:
	if not newer and Variations.save_slot() > 0:
		Variations.checkpoint(label)


## Notes a fish in the book. True when it is the longest of its kind so far,
## and not the first.
func write_down(name: String, cm: int) -> bool:
	var entry: Dictionary = book.get(name, {"n": 0, "cm": 0})
	var record: bool = int(entry.n) > 0 and cm > int(entry.cm)
	book[name] = {"n": int(entry.n) + 1, "cm": maxi(int(entry.cm), cm)}
	return record


func _dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _name(value: Variant) -> bool:
	return (value is String or value is StringName) and str(value) != "" and str(value).length() < 60


func _number(value: Variant, low: int, high: int, fallback: int) -> int:
	if not (value is int or value is float):
		return fallback
	var number := float(value)
	if is_nan(number) or is_inf(number) or number < low or number > high:
		return fallback
	return int(number)
