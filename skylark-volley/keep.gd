extends RefCounted
## What is kept between sittings: skies flown and their stars, tails and kites,
## the best classic flight, the last checkpoint and the settings. Whatever a
## save holds is checked field by field, and anything that makes no sense is
## dropped on its own.

const VERSION := 2
const FLAGS := ["sound", "calm", "gentle", "slow", "bold"]
const PLACE := {"row": 200, "t": 1000, "lines": 5, "lamps": 255, "points": 10000000, "downed": 5000, "streak": 5000, "best_streak": 5000, "hits": 500, "seeds": 999, "seeds_seen": 999, "gates": 99, "gates_seen": 99, "bolted": 999, "boss_hits": 500, "past": 5000, "balloon": 99}

var part := "skylark-volley"
var done := {}                 # sky id: {"stars": [aim ids], "best": points, "bold": bool}
var tries := {}                # sky id: times lost since it was last won
var tails: Array[String] = []  # owned
var worn: Array[String] = []
var kite := ""
var classic := 0
var place := {}                # {"sky": id, ...}: where to take up a lost sky
var ended := false
var flags := {"sound": true, "calm": false, "gentle": false, "slow": false, "bold": false}
## The save was made by a newer Skylark Volley: play on, and never write over it.
var newer := false
var _raw: Variant = null


func open(part_name: String, skies: Array, tails_known: Dictionary, kites_known: Dictionary) -> void:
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
	var aims := {}
	for sky: Dictionary in skies:
		aims[str(sky.id)] = (sky.get("aims", []) as Array).map(func(aim: Dictionary) -> String: return str(aim.kind))
	for id: Variant in _dictionary(from.get("done")):
		var entry: Variant = from.done[id]
		if _name(id) and aims.has(str(id)) and entry is Dictionary:
			var stars := []
			for star: Variant in entry.get("stars") if entry.get("stars") is Array else []:
				if _name(star) and str(star) in aims[str(id)] and not str(star) in stars:
					stars.append(str(star))
			done[str(id)] = {"stars": stars, "best": _number(entry.get("best"), 0, 100000000, 0), "bold": entry.get("bold") is bool and entry.bold}
	for id: Variant in _dictionary(from.get("tries")):
		if _name(id) and aims.has(str(id)):
			tries[str(id)] = _number(from.tries[id], 0, 999, 0)
	_names(from.get("tails"), tails, func(id: String) -> bool: return tails_known.has(id))
	_names(from.get("worn"), worn, func(id: String) -> bool: return id in tails)
	worn = worn.slice(0, 2)
	if _name(from.get("kite")) and kites_known.has(str(from.kite)):
		kite = str(from.kite)
	classic = _number(from.get("classic"), 0, 100000000, 0)
	ended = from.get("ended") is bool and from.ended
	for name: String in FLAGS:
		if from.get("flags") is Dictionary and from.flags.get(name) is bool:
			flags[name] = from.flags[name]
	if flags.bold and flags.gentle:
		flags.bold = false
	var there: Variant = from.get("place")
	if there is Dictionary and _name(there.get("sky")) and aims.has(str(there.sky)):
		var good := {"sky": str(there.sky), "boss": there.get("boss") is bool and there.boss}
		for name: String in PLACE:
			var value := _number(there.get(name), 0, PLACE[name], -1)
			if value < 0:
				return
			good[name] = value
		place = good


func pack() -> Dictionary:
	return {"version": VERSION, "done": done.duplicate(true), "tries": tries.duplicate(), "tails": Array(tails), "worn": Array(worn), "kite": kite, "classic": classic,
		"place": place.duplicate(), "ended": ended, "flags": flags.duplicate()}


func save(label: String) -> void:
	if not newer and Variations.save_slot() > 0:
		Variations.checkpoint(label)


func stars() -> int:
	var all := 0
	for id: String in done:
		all += done[id].stars.size()
	return all


func _names(from: Variant, into: Array[String], good: Callable) -> void:
	if from is Array:
		for id: Variant in from:
			if _name(id) and good.call(str(id)) and not str(id) in into:
				into.append(str(id))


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
