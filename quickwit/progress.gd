extends RefCounted
## What the player keeps: shows won, questions seen, the second look pile,
## what they know, and the settings. Everything read from a save is checked,
## and only the parts that make no sense are dropped.

const VERSION := 2
const SETTINGS := {"sound": true, "calm": false, "clock": false, "auto": false}

var shows := {}                 # id -> {stars, best, points, tries, fails}
var seen := {}                  # question id -> true
var missed: Array = []          # question ids, oldest first
var know := {}                  # subject -> [asked, right]
var quick := {"best": 0, "right": 0, "rounds": 0}
var settings := SETTINGS.duplicate()
var playing := {}               # the round being played, as round.gd kept() gives it
var newer := false              # the save is from a later version: leave it be


## Reads a save made by any version. `bank` says which ids exist.
func read(from: Variant, bank: RefCounted) -> void:
	if not from is Dictionary:
		return
	var version: Variant = from.get("version")
	newer = (version is int or version is float) and version > VERSION
	var show_ids: Array = bank.shows.map(func(show: Dictionary) -> String: return show.id)
	for id: String in show_ids:
		var kept: Variant = _from(from, "shows", id)
		if kept is Dictionary:
			var best := whole(kept.get("best"), 0, 1000)
			shows[id] = {
				"stars": whole(kept.get("stars"), 0, 7),
				"best": best,
				"points": whole(kept.get("points"), 0, 1000000),
				"tries": whole(kept.get("tries"), 0, 1000000),
				"fails": whole(kept.get("fails"), 0, 1000000),
			}
			if shows[id].stars & 1 == 0:
				shows[id].stars = 0  # aims only count in a show that was passed
	for id: Variant in _list(from.get("seen")):
		if id is String and bank.items.has(id):
			seen[id] = true
	for id: Variant in _list(from.get("seen_again")):
		if id is String and seen.has(id):
			seen[id] = 2  # questions.gd AGAIN
	for id: Variant in _list(from.get("missed")):
		if id is String and bank.items.has(id) and not missed.has(id):
			missed.append(id)
	for subject: String in bank.subjects:
		var pair: Variant = _from(from, "know", subject)
		if pair is Array and pair.size() == 2:
			var asked := whole(pair[0], 0, 1000000)
			know[subject] = [asked, mini(whole(pair[1], 0, 1000000), asked)]
	for key: String in quick:
		quick[key] = whole(_from(from, "quick", key), 0, 1000000000)
	for key: String in settings:
		if _from(from, "settings", key) is bool:
			settings[key] = from.settings[key]
	# Checked when it is played again: what doesn't fit then is dropped.
	if from.get("playing") is Dictionary and from.playing.get("show") is Dictionary:
		playing = from.playing.duplicate(true)


func write() -> Dictionary:
	return {"version": VERSION, "shows": shows.duplicate(true), "seen": seen.keys(),
		"seen_again": seen.keys().filter(func(id: String) -> bool: return seen[id] is int), "missed": missed.duplicate(),
		"know": know.duplicate(true), "quick": quick.duplicate(), "settings": settings.duplicate(), "playing": playing.duplicate(true)}


static func _from(from: Dictionary, part: String, key: String) -> Variant:
	return from[part].get(key) if from.get(part) is Dictionary else null


static func _list(value: Variant) -> Array:
	return Array(value).slice(0, 5000) if value is Array or value is PackedStringArray else []


## A whole number between two others, or the lowest when it isn't one.
static func whole(value: Variant, low: int, high: int) -> int:
	if value is int:
		return clampi(value, low, high)
	if value is float and is_finite(value):
		return int(clampf(value, low, high))
	return low


func stars(id: String) -> int:
	var bits: int = shows.get(id, {}).get("stars", 0)
	return (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)


func won(id: String) -> bool:
	return shows.get(id, {}).get("stars", 0) & 1 == 1


func all_stars() -> int:
	var sum := 0
	for id: String in shows:
		sum += stars(id)
	return sum


## Whether a show may be played: the one before it was passed, or tried three
## times without luck. The last show also needs most of the others passed.
func is_open(at: int, tour: Array) -> bool:
	if at <= 0:
		return true
	if at == tour.size() - 1 and tour.size() > 4 and passed_before(at, tour) < needed(tour):
		return false
	var before: String = tour[at - 1].id
	return won(before) or shows.get(before, {}).get("fails", 0) >= 3


func passed_before(at: int, tour: Array) -> int:
	return tour.slice(0, at).filter(func(show: Dictionary) -> bool: return won(show.id)).size()


## How many shows the final asks for: all but a fifth of them.
static func needed(tour: Array) -> int:
	return (tour.size() - 1) - (tour.size() - 1) / 5


## The show to play next: the first open one not passed yet, then the first
## with a star missing, or -1 when every star is won.
func next_show(tour: Array) -> int:
	for i in tour.size():
		if not won(tour[i].id) and is_open(i, tour):
			return i
	for i in tour.size():
		if stars(tour[i].id) < 1 + tour[i].aims.size():
			return i
	return -1


func answered(entry: Dictionary) -> void:
	var item: Dictionary = entry.item
	var subject: String = item.get("subject", "")
	if subject != "":
		var pair: Array = know.get(subject, [0, 0])
		know[subject] = [pair[0] + 1, pair[1] + (1 if entry.right else 0)]
	if entry.id == "":
		return
	if entry.right:
		missed.erase(entry.id)
	elif not missed.has(entry.id):
		missed.append(entry.id)


## Keeps a show that was played to the end. Says which stars are new.
func ended(round_: RefCounted) -> Array:
	var id: String = round_.show.id
	var had: Dictionary = shows.get(id, {"stars": 0, "best": 0, "points": 0, "tries": 0, "fails": 0})
	var bits := 0
	if round_.passed():
		bits = 1
		for i in round_.show.aims.size():
			if round_.met(round_.show.aims[i]):
				bits |= 2 << i
	var new_stars := [0, 1, 2].map(func(i: int) -> bool: return bits >> i & 1 == 1 and had.stars >> i & 1 == 0)
	shows[id] = {"stars": had.stars | bits, "best": maxi(had.best, round_.score), "points": maxi(had.points, round_.points),
		"tries": had.tries + 1, "fails": 0 if round_.passed() else had.fails + 1}
	return new_stars
