extends RefCounted
## Reads one job of the `tour` rule: sets a kiln up for it, says what it asks
## for in words, and knows when it is done. Nothing here draws.

const Kiln := preload("res://layers/kiln-drop/kiln.gd")

const KINDS := ["rows", "cells", "at_once", "chain", "marked", "slag", "empty", "fit"]


## The jobs in a tour that can be played, in order: {id, kiln, job, data}. A
## child may write its own tour, so a job that makes no sense is left out.
static func listed(tour: Array, shape_count: int) -> Array:
	var out := []
	var ids := {}
	for k in tour.size():
		if not tour[k] is Dictionary or not tour[k].get("jobs") is Array:
			continue
		for j in tour[k].jobs.size():
			var job: Variant = tour[k].jobs[j]
			var wrong := problem(job, shape_count)
			if wrong == "" and ids.has(str(job.id)):
				wrong = "two jobs share an id"
			if wrong != "":
				push_warning("tour: kiln %d, job %d left out: %s" % [k + 1, j + 1, wrong])
				continue
			ids[str(job.id)] = true
			out.append({"id": str(job.id), "kiln": k, "job": j, "data": job})
	return out


static func problem(job: Variant, shape_count: int) -> String:
	if not job is Dictionary or str(job.get("id", "")) == "":
		return "it needs an id"
	if not job.get("goal") in KINDS:
		return "no goal called %s" % job.get("goal")
	if not job.get("live", false):
		if not job.get("map") is Array or job.map.is_empty() or str(job.map[0]).length() < 4:
			return "it needs a map"
		for row in job.map:
			if str(row).length() != str(job.map[0]).length():
				return "its map's rows are not all as long"
		if str(job.get("pieces", "")).strip_edges() == "":
			return "it has no pieces"
		for word in str(job.pieces).split(" ", false):
			if int(word.get_slice(":", 0).trim_suffix("~")) >= shape_count:
				return "there is no shape %s" % word
	return ""


## A kiln ready for `job`. `size` is the well's own size, for a live firing.
static func kiln_for(job: Dictionary, size: Vector2i, rules: Dictionary, start: int) -> Kiln:
	var kiln: Kiln = Kiln.new()
	var live: bool = job.get("live", false)
	var map: Array = job.get("map", [])
	if not live:
		size = Vector2i(str(map[0]).length(), map.size())
	kiln.setup(size.x, size.y, rules)
	kiln.can_hold = bool(job.get("hold", live and not kiln.groups))
	kiln.clears = job.goal != "fit"
	kiln.endless = live
	kiln.wet_every = int(job.get("wet_every", 0))
	kiln.seed_with(start)
	for y in map.size():
		for x in mini(size.x, str(map[y]).length()):
			var to: int = size.y - map.size() + y
			if to >= 0:
				kiln.grid[to][x] = cell_value(str(map[y])[x], kiln.colours)
	if not live:
		for word in str(job.pieces).split(" ", false):
			kiln.queue.append(_piece(word, kiln))
	kiln.begin()
	return kiln


## . empty   # clay   x marked clay   B brick   S slag   o to be filled
## 1 to 9 a colour   a to i the same colour, marked
static func cell_value(letter: String, colours: int) -> int:
	match letter:
		"#": return colours - 1
		"x": return 100 + colours - 1
		"B": return 200 + colours - 1
		"S": return 300
	if letter >= "1" and letter <= "9":
		return (int(letter) - 1) % colours
	if letter >= "a" and letter <= "i":
		return 100 + (letter.unicode_at(0) - 97) % colours
	return -1


static func _piece(word: String, kiln: Kiln) -> Dictionary:
	var wet := word.ends_with("~")
	word = word.trim_suffix("~")
	var pick := int(word.get_slice(":", 0))
	var tints := []
	var said := word.get_slice(":", 1) if ":" in word else ""
	for i in kiln.shapes[pick].size():
		tints.append((int(said[i]) - 1) % kiln.colours if i < said.length() else pick % kiln.colours)
	return {"s": pick, "t": tints, "wet": wet}


## The cells a pot asks for, that hold nothing yet at the start.
static func target(job: Dictionary) -> Dictionary:
	var out := {}
	if job.goal == "fit":
		for y in job.map.size():
			for x in str(job.map[y]).length():
				if str(job.map[y])[x] != ".":
					out[Vector2i(x, y)] = true
	return out


static func amount(job: Dictionary) -> int:
	return maxi(1, int(job.get("count", 1)))


static func times(job: Dictionary) -> int:
	return maxi(1, int(job.get("times", 1)))


## How far along: [done, wanted].
static func progress(job: Dictionary, kiln: Kiln, wanted: Dictionary, at_start: int) -> Array:
	match job.goal:
		"rows": return [mini(kiln.rows_cleared, amount(job)), amount(job)]
		"cells": return [mini(kiln.cells_cleared, amount(job)), amount(job)]
		"at_once", "chain":
			var hits := 0
			for sizes in kiln.drops:
				if sizes[0 if job.goal == "at_once" else 1] >= amount(job):
					hits += 1
			return [mini(hits, times(job)), times(job)]
		"marked", "slag", "empty": return [maxi(0, at_start - left(job, kiln)), at_start]
	var filled := 0
	for cell in wanted:
		if kiln.grid[cell.y][cell.x] != -1:
			filled += 1
	return [filled, wanted.size()]


## Cells still in the way of the goal.
static func left(job: Dictionary, kiln: Kiln) -> int:
	match job.goal:
		"marked": return kiln.count_kind(1) + kiln.count_kind(2)
		"slag": return kiln.count_kind(3)
		"empty": return kiln.count_kind(-1)
	return 0


static func outside(kiln: Kiln, wanted: Dictionary) -> bool:
	for y in kiln.rows:
		for x in kiln.cols:
			if kiln.grid[y][x] != -1 and not wanted.has(Vector2i(x, y)):
				return true
	return false


static func won(job: Dictionary, kiln: Kiln, wanted: Dictionary) -> bool:
	match job.goal:
		"marked", "slag", "empty": return left(job, kiln) == 0
		"fit": return progress(job, kiln, wanted, 0)[0] == wanted.size() and not outside(kiln, wanted)
	var far := progress(job, kiln, wanted, 0)
	return far[0] >= far[1]


static func words(job: Dictionary, groups: bool) -> String:
	var n := amount(job)
	match job.goal:
		"rows": return "Fire %d %s" % [n, "row" if n == 1 else "rows"]
		"cells": return "Clear %d %s" % [n, "gems" if groups else "tiles"]
		"at_once": return "Fire %d rows with one drop%s" % [n, _often(times(job))]
		"chain": return "Make a chain of %d%s" % [n, _often(times(job))]
		"marked": return "Clear every %s" % ("gem with a ring" if groups else "cracked tile and brick" if _has(job, "B") else "cracked tile")
		"slag": return "Break all the slag"
		"empty": return "Empty the kiln"
	return "Fill the pot, and nothing outside it"


static func _often(count: int) -> String:
	return "" if count == 1 else ", %d times" % count


static func _has(job: Dictionary, letter: String) -> bool:
	for row in job.get("map", []):
		if letter in str(row):
			return true
	return false
