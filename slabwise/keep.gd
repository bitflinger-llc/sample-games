extends RefCounted
## What is kept between sittings: the towers built, exactly as they were built,
## their stars, the best endless heights and the settings. Whatever a save holds
## is checked field by field, and what makes no sense is dropped on its own.

const VERSION := 2
const DEFAULTS := {"sound": true, "calm": false, "easy": false, "fair": false, "ms": false}
## A tower is written as text, eight letters a slab: how wide and deep in 10 cm,
## where it lies in 5 cm (two letters each), its colour, and its row of
## perfects.
const LETTERS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
const MOST := 64

var part := "slabwise"
var built := {}                # tower id: {"shape": text, "stars": bits}
var tries := {}                # tower id: times failed since it was last built
var best := {"classic": 0, "fair": 0}
var daily := {"day": 0, "height": 0, "easy": false}
var ended := false
var flags := DEFAULTS.duplicate()
## The save was made by a newer Slabwise: play on, and never write over it.
var newer := false
var _raw: Variant = null


func open(part_name: String) -> void:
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
	for id: Variant in _dictionary(from.get("built")):
		var entry: Variant = from.built[id]
		if _name(id) and entry is Dictionary:
			built[str(id)] = {"shape": _shape(entry.get("shape")), "stars": _number(entry.get("stars"), 0, 7, 1) | 1}
	for id: Variant in _dictionary(from.get("tries")):
		if _name(id):
			tries[str(id)] = _number(from.tries[id], 0, 999, 0)
	for name: String in best:
		best[name] = _number(_dictionary(from.get("best")).get(name), 0, 100000, 0)
	var day := _dictionary(from.get("daily"))
	daily.day = _number(day.get("day"), 0, 99999999, 0)
	daily.height = _number(day.get("height"), 0, 100000, 0)
	daily.easy = day.get("easy") is bool and day.easy
	ended = from.get("ended") is bool and from.ended
	for name: String in flags:
		if _dictionary(from.get("flags")).get(name) is bool:
			flags[name] = from.flags[name]


func pack() -> Dictionary:
	return {"version": VERSION, "built": built.duplicate(true), "tries": tries.duplicate(), "best": best.duplicate(), "daily": daily.duplicate(), "ended": ended, "flags": flags.duplicate()}


func save(label: String) -> void:
	if not newer and Variations.save_slot() > 0:
		Variations.checkpoint(label)


static func write_shape(slabs: Array) -> String:
	var out := ""
	for slab: Dictionary in slabs.slice(0, MOST):
		out += LETTERS[clampi(roundi(slab.size.x / 0.1), 1, 63)] + LETTERS[clampi(roundi(slab.size.z / 0.1), 1, 63)]
		for off: float in [slab.at.x, slab.at.z]:
			var steps := clampi(roundi(off / 0.05) + 2048, 0, 4095)
			out += LETTERS[steps >> 6] + LETTERS[steps & 63]
		out += LETTERS[posmod(int(slab.tint), 60)] + LETTERS[clampi(int(slab.row), 0, 63)]
	return out


## Every slab of a written tower: {size: Vector2, at: Vector2, tint, row}.
static func read_shape(text: String) -> Array:
	var out := []
	for i in range(0, text.length() - 7, 8):
		var n := []
		for k in 8:
			n.append(maxi(LETTERS.find(text[i + k]), 0))
		out.append({"size": Vector2(n[0], n[1]) * 0.1, "at": Vector2(n[2] * 64 + n[3] - 2048, n[4] * 64 + n[5] - 2048) * 0.05, "tint": n[6], "row": n[7]})
	return out


func _shape(value: Variant) -> String:
	if not value is String or value.length() % 8 != 0 or value.length() > MOST * 8:
		return ""
	for letter: String in value:
		if not letter in LETTERS:
			return ""
	# A slab out in the air, or no wider than a hair, is no tower.
	for slab: Dictionary in read_shape(value):
		if slab.size.x < 0.05 or slab.size.y < 0.05 or absf(slab.at.x) > 14.0 or absf(slab.at.y) > 14.0:
			return ""
	return value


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
