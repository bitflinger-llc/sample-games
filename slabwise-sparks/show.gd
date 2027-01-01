extends RefCounted
## The show over the town, made of how the player built it: each tower has a
## verse, and every perfect landing in it goes up again in its own colour, as
## big and as high in note as its row was long.

const VERSE := 2.6
const Keep := preload("res://layers/slabwise/keep.gd")

var yard: Control              # Slabwise's yard.gd
var caption := ""
var plan: Array = []           # {when, at, colour, size, note, words}
var over := false

var _time := 0.0
var _next := 0


func begin() -> void:
	var start := 0.8
	var stars := 0
	for i in yard.towers.size():
		var id := str(yard.towers[i].id)
		if not yard.built(id):
			continue
		stars += yard._bits(int(yard.keep.built[id].stars))
		var perfect := Keep.read_shape(str(yard.keep.built[id].shape)).filter(func(slab: Dictionary) -> bool: return slab.row > 0)
		plan.append({"when": start, "words": "%s: %d perfect" % [yard.towers[i].name, perfect.size()]})
		# At most a dozen to a verse, the longest rows first, in the order they were built.
		var chosen := perfect.duplicate()
		chosen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.row > b.row)
		chosen = chosen.slice(0, 12)
		var shown := perfect.filter(func(slab: Dictionary) -> bool: return slab in chosen).slice(0, 12)
		for k in shown.size():
			var part := float(k) / maxi(shown.size(), 1)
			plan.append({"when": start + 0.25 + part * (VERSE - 0.6), "at": yard.view.TOWN + yard.view.plot(i) + Vector3((part - 0.5) * 3.0, 3.4 + fmod(k * 1.7, 2.4), (0.5 - part) * 3.0), "colour": yard.view.colour(shown[k].tint).lightened(0.15), "size": clampf(shown[k].row, 1, 4), "note": shown[k].row})
		start += VERSE
	plan.append({"when": start, "words": "And all together: %d stars" % stars})
	for k in clampi(stars, 3, 27):
		plan.append({"when": start + 0.3 + k * 0.11, "at": yard.view.TOWN + Vector3(sin(k * 2.4) * 3.6, 4.5 + fmod(k * 1.3, 4.0), -sin(k * 2.4) * 3.6), "colour": yard.view.colour(k).lightened(0.15), "size": 2 + k % 3, "note": k % 9 + 1})
	plan.append({"when": start + 5.0, "words": "Good night"})
	yard.view.mark_plot(-1)


func look() -> void:
	yard.view.frame_town(yard.ui.gap_at)


func step(delta: float) -> void:
	_time += delta
	yard.view.set_light(move_toward(yard.view._light, 0.45, delta))
	while _next < plan.size() and _time >= float(plan[_next].when):
		var one: Dictionary = plan[_next]
		_next += 1
		if one.has("words"):
			caption = one.words
			over = _next >= plan.size()
			yard._show()
		else:
			yard.view.burst(one.at, one.colour, one.size, 0.55)
			yard.sounds.note(one.note)
			yard.sounds.play("boom", 1.5 - 0.12 * float(one.size))
