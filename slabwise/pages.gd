extends RefCounted
## The words and buttons of every screen, as blocks for ui.gd to lay out.

const PEARL := Color("f0ecfa")
const SOFT := Color("c9c2e6")
const GOLD := Color("ffd98a")
const GOOD := Color("8ff0d8")
const BAD := Color("ffb0be")
const DRILLS := {"steady": ["Steady", "An even pace, over and back."], "linger": ["Lingering", "Slows down in the middle."], "hesitate": ["Thinking", "Stops for a moment, then goes."], "swing": ["Swinging", "Like a pendulum: fastest in the middle."], "feint": ["Feinting", "Turns back once before it comes."], "ice": ["Ice", "Slides on after you stop it. Tap early."], "wind": ["Wind", "The tower leans in every gust."], "any": ["Any side", "From anywhere, at any pace."]}

var w: Control                 # yard.gd


func build(name: String) -> Dictionary:
	match name:
		"title": return _title()
		"town": return _town()
		"brief": return _brief()
		"pause": return _pause()
		"choice": return _choice()
		"result": return _result()
		"endless-result": return _endless_result()
		"classic": return _classic()
		"daily": return _daily()
		"yard": return _yard()
		"settings": return _settings()
		"ending": return _ending()
		"show": return _show()
	return {}


func _text(text: String, size := 17, colour := PEARL, align := 0) -> Dictionary:
	return {"kind": "text", "text": text, "size": size, "colour": colour, "align": align}


func _star(text: String, on: bool) -> Dictionary:
	return {"kind": "text", "text": text, "size": 17, "colour": GOLD if on else SOFT, "align": 0, "star": on}


func _button(text: String, act: Callable, more := {}) -> Dictionary:
	var made := {"kind": "button", "text": text, "act": act}
	made.merge(more, true)
	return made


func _gap(tall := 8.0) -> Dictionary:
	return {"kind": "gap", "h": tall}


func _to(name: String) -> Callable:
	return func() -> void: w.go(name)


func _place() -> String:
	return str(w.town.get("place", "town"))


func _title() -> Dictionary:
	var next: int = w.next_tower()
	var done: int = w.built_count()
	var go := {"id": "go", "main": true, "h": 64.0}
	var words := str(w.town.get("start", "Start"))
	if done == 0 and next >= 0:
		go.sub = str(w.towers[next].name)
	elif next >= 0:
		words = "Carry on"
		go.sub = "%d of %d: %s" % [next + 1, w.towers.size(), w.towers[next].name]
	else:
		words = "Build one again"
		go.sub = "%d of %d stars" % [w.star_count(), w.towers.size() * 3]
	var right := []
	if w.keep.newer:
		right.append(_text("This save is from a newer version. You can play, but nothing new will be saved.", 15, GOLD, 1))
	right.append(_button(words, w.carry_on, go))
	right.append({"kind": "row", "items": [_button("The " + _place(), func() -> void:
		w.page = w.street_of(maxi(next, 0))
		w.go("town")), _button("Practice", _to("yard"))]})
	right.append({"kind": "row", "items": [_button("Classic tower", _to("classic")), _button("Daily tower", _to("daily"))]})
	if w.town.has("show"):
		right.append({"kind": "row", "items": [_button("The show", w.begin_show, {"off": done == 0}), _button("Settings", _to("settings"))]})
	else:
		right.append(_button("Settings", _to("settings")))
	return {"open": true, "bare": true, "title": str(w.town.get("game", "Slabwise")), "under": str(w.town.get("title", "")), "right": right}


func _town() -> Dictionary:
	var streets: Array = w.town.get("streets", [])
	w.page = clampi(w.page, 0, maxi(streets.size() - 1, 0))
	var first := 0
	for i in w.page:
		first += int(streets[i].towers)
	var left := []
	for i in range(first, mini(first + int(streets[w.page].towers), w.towers.size())):
		var one: Dictionary = w.towers[i]
		var id := str(one.id)
		var words := "Not open yet"
		if w.built(id):
			var n: int = w._bits(int(w.keep.built[id].stars))
			words = "Built, with %d of 3 stars" % n
		elif w.is_open(i):
			words = "Ready to build"
		left.append(_button(str(one.name), w.brief.bind(i), {"id": "tower-%d" % i, "off": not w.is_open(i), "main": i == w.next_tower(), "sub": words, "h": 58.0}))
	if not w.ui.upright and left.size() > 3:
		left = [{"kind": "row", "items": left.slice(0, 2)}, {"kind": "row", "items": left.slice(2)}]
	left.append({"kind": "row", "items": [_button("Before", func() -> void:
		w.page -= 1
		w._show(), {"off": w.page <= 0, "id": "back"}), _button("Next", func() -> void:
		w.page += 1
		w._show(), {"off": w.page >= streets.size() - 1, "id": "on"}), _button("Title", w.title)]})
	return {"open": true, "title": str(streets[w.page].name), "under": "Street %d of %d. %d of %d stars in all" % [w.page + 1, streets.size(), w.star_count(), w.towers.size() * 3], "left": left, "back": w.title}


func _brief() -> Dictionary:
	var plan: Dictionary = w.plan
	var bits := int(w.keep.built.get(str(plan.id), {}).get("stars", 0))
	var count := 0
	for one: Dictionary in plan.storeys:
		count += int(one.n)
	var left := [_text(str(plan.get("order", "")), 17), _text(str(plan.get("tip", "")), 16, GOOD), _star("Build all %d slabs" % count, bits & 1 > 0)]
	for i in plan.get("stars", []).size():
		left.append(_star(str(plan.stars[i].text), bits & (2 << i) > 0))
	left.append(_gap(4.0))
	return {"open": true, "title": str(plan.name), "left": left, "right": [
		_button("Build", w.begin, {"main": true, "h": 54.0}),
		{"kind": "row", "items": [_button("Assist", w.flip.bind("easy"), {"id": "easy", "on": w.keep.flags.easy}), _button("Back", w.title)]}], "back": w.title}


func _pause() -> Dictionary:
	var id := str(w.plan.id)
	var words := str(w.plan.get("order", ""))
	if id == "classic":
		words = "One miss ends it. Every slab is a little quicker than the last."
	elif id == "daily":
		words = "One try, and the same slabs for everyone today."
	elif id == "yard":
		words = "Nothing counts here."
	var keys := "Keys: Space stops the slab, H presses the button in the corner when there is one, P pauses."
	var right := [_button("Carry on", w.resume, {"main": true})]
	right.append(_button("Start again", w.again))
	var row := [_button("Sound", w.flip.bind("sound"), {"id": "sound", "on": w.keep.flags.sound, "size": 16})]
	if id != "classic" and id != "daily":
		row.append(_button("Assist", w.flip.bind("easy"), {"id": "easy", "on": w.keep.flags.easy, "size": 16}))
	right.append({"kind": "row", "items": row})
	right.append(_button("Leave the yard" if id == "yard" else "Leave this tower", w.leave))
	return {"title": "Paused", "under": str(w.plan.get("name", "")), "left": [_text(words, 17), _text(keys, 15, SOFT), _gap()], "right": right, "back": w.resume}


func _choice() -> Dictionary:
	var row := []
	for i in w.site.options.size():
		var one: Dictionary = w.site.options[i]
		row.append(_button(str(one.name), w.pick.bind(i), {"id": "pick-%d" % i, "sub": str(one.get("sub", ""))}))
	return {"low": true, "left": [_text("Which slab comes next?", 18, GOLD, 1), {"kind": "row", "items": row}]}


func _result() -> Dictionary:
	var plan: Dictionary = w.plan
	var id := str(plan.id)
	var won: bool = w.site.won
	var stats: Dictionary = w.site.stats
	var left := []
	var right := []
	if won:
		left.append(_star("Built, all %d slabs of it" % w.site.height, true))
		for i in plan.get("stars", []).size():
			var on: bool = int(w.result.stars) & (2 << i) > 0
			left.append(_star("%s%s" % [plan.stars[i].text, "" if on else ": " + _short(plan.stars[i])], on))
		left.append(_text("%d perfect, %d in a row at best. %s" % [stats.perfects, stats.best_row, "None lost." if stats.misses == 0 else ("One slab lost." if stats.misses == 1 else "%d slabs lost." % stats.misses)], 15, SOFT))
		right.append(_button("Carry on", w.carry_on, {"main": true}))
		right.append({"kind": "row", "items": [_button("Build again", w.begin), _button("Title", w.title)]})
	else:
		left.append(_text(w.site.why, 17, BAD))
		left.append(_text("You reached %d of %d, with %d perfect." % [w.site.height, w.site.total(), stats.perfects], 16))
		if int(w.keep.tries.get(id, 0)) >= 2 and not w.keep.flags.easy:
			left.append(_text("The assist slows the slabs and nearly doubles the perfect mark. Everything still counts.", 15, GOOD))
			right.append(_button("Try with the assist", func() -> void:
				w.flip("easy")
				if w.site.can_go_back():
					w.from_ledge()
				else:
					w.begin()))
		if w.site.can_go_back():
			right.append(_button("From the last ledge", w.from_ledge, {"main": true, "sub": "%d slabs up, with all your tries" % int(w.site.ledge.height)}))
			right.append({"kind": "row", "items": [_button("Start again", w.begin), _button("Title", w.title)]})
		else:
			right.append(_button("Try again", w.begin, {"main": true}))
			right.append(_button("Title", w.title))
	return {"open": true, "title": str(plan.name) if won else "It stopped here", "under": "Built!" if won else str(plan.name), "left": left + [_gap(4.0)], "right": right}


## Why a star was missed, in a word or two.
func _short(one: Dictionary) -> String:
	var stats: Dictionary = w.site.stats
	match str(one.get("is", "")):
		"perfects": return "you made %d" % stats.perfects
		"row": return "best was %d" % stats.best_row
		"wide": return "it is %.1f m" % w.site.narrowest()
		"broad": return "you landed %d" % stats.broad
		"tilt": return "it leans %.1f" % absf(w.site.tilt)
		"lanterns", "ledges", "rocket", "ahead": return "not quite"
	if stats.goes > 1:
		return "you went back to a ledge"
	return "not this time"


func _classic() -> Dictionary:
	var fair: bool = w.keep.flags.fair
	var speed := float(Variations.rule("slab.speed", 6.0))
	var snap := float(Variations.rule("slab.snap", 0.12))
	return {"open": true, "title": "Classic tower", "under": "Best: %d. Best with fair timing: %d" % [w.keep.best.classic, w.keep.best.fair], "left": [
		_text("The old game, with its old numbers: no end, no tries, one miss. Each slab is quicker than the last.", 17),
		_text("A perfect here is a landing within %d cm, so it gets harder as the slabs speed up. Fair timing keeps it at %d thousandths of a second, early or late, at every speed." % [roundi(snap * 100.0), roundi(snap / maxf(speed, 0.5) * 1000.0)], 15, SOFT), _gap(4.0)],
		"right": [_button("Build", w.begin_classic, {"main": true, "h": 54.0}), {"kind": "row", "items": [_button("Fair timing", w.flip.bind("fair"), {"id": "fair", "on": fair, "size": 16}), _button("Title", w.title)]}], "back": w.title}


func _date(day: int) -> String:
	return "%d %s %d" % [day % 100, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][clampi(day / 100 % 100 - 1, 0, 11)], day / 10000]


func _daily() -> Dictionary:
	var today: bool = int(w.keep.daily.day) == w.today
	var words := "Not built yet today"
	if today and w.keep.daily.height > 0:
		words = "Today's best: %d%s" % [w.keep.daily.height, ", with the assist" if w.keep.daily.easy else ""]
	return {"open": true, "title": "Daily tower", "under": _date(w.today), "left": [
		_text("One tower a day, and everyone gets the same slabs. Five storeys of different kinds, then on for as long as you last. One miss ends it.", 17), _text(words, 17, GOLD), _gap(4.0)],
		"right": [_button("Build", w.begin_daily, {"main": true, "h": 54.0}), {"kind": "row", "items": [_button("Assist", w.flip.bind("easy"), {"id": "easy", "on": w.keep.flags.easy}), _button("Title", w.title)]}], "back": w.title}


func _endless_result() -> Dictionary:
	var id := str(w.plan.id)
	var stats: Dictionary = w.site.stats
	var left := [_text("%d high" % w.site.height, 26, GOLD, 1)]
	if w.result.best and w.site.height > 0:
		left.append(_text("Your best yet!" if w.result.was > 0 else "A first height to beat.", 17, GOOD, 1))
	elif w.result.was > 0:
		left.append(_text("Your best is %d." % w.result.was, 16, SOFT, 1))
	left.append(_text("%d perfect, %d in a row at best." % [stats.perfects, stats.best_row], 16, SOFT, 1))
	left.append(_gap(4.0))
	return {"open": true, "title": "Classic tower" if id == "classic" else "Daily tower", "left": left, "right": [_button("Build again", w.again, {"main": true}), _button("Title", w.title)]}


func _yard() -> Dictionary:
	var ids: Array = w.MOTIONS
	var left := [_text("How should they come?", 15, SOFT)]
	for i in range(0, ids.size(), 2):
		var row := []
		for k in 2:
			row.append(_button(DRILLS[ids[i + k]][0], _pick_drill.bind("motion", i + k), {"id": "motion-%d" % (i + k), "on": w.drill.motion == i + k, "size": 16}))
		left.append({"kind": "row", "h": 46.0, "items": row})
	left.append(_text(DRILLS[ids[w.drill.motion]][1], 16))
	var paces := []
	for i in 3:
		paces.append(_button(["Slow", "Middling", "Fast"][i], _pick_drill.bind("pace", i), {"id": "pace-%d" % i, "on": w.drill.pace == i, "size": 16, "chip": true}))
	return {"title": "Practice yard", "under": "No tries, no end. It tells you how early or late you were.", "left": left, "right": [
		{"kind": "row", "h": 46.0, "items": paces}, _gap(4.0), _button("Practise", w.begin_drill, {"main": true}), _button("Title", w.title)], "back": w.title}


func _pick_drill(what: String, index: int) -> void:
	w.drill[what] = index
	w._show()


func _settings() -> Dictionary:
	var flags: Dictionary = w.keep.flags
	return {"title": "Settings", "left": [
		_button("Sound", w.flip.bind("sound"), {"id": "sound", "on": flags.sound}),
		_button("Less motion", w.flip.bind("calm"), {"id": "calm", "on": flags.calm}),
		_text("No shaking or spinning, and fewer sparks.", 15, SOFT)],
		"right": [
		_button("Assist", w.flip.bind("easy"), {"id": "easy", "on": flags.easy}),
		_text("Slower slabs and nearly double the perfect mark, everywhere but in the Classic tower.", 15, SOFT),
		_button("Show the timing", w.flip.bind("ms"), {"id": "ms", "on": flags.ms}),
		_text("Says how early or late you were, in thousandths of a second.", 15, SOFT),
		_gap(), _button("Title", w.title, {"main": true})], "back": w.title}


func _ending() -> Dictionary:
	var words: Array = w.town.get("ending", ["The end", "Every tower is built."])
	var right := []
	if w.town.has("show"):
		right.append(_button("Start the show", func() -> void:
			_ended()
			w.begin_show(), {"main": true}))
		right.append(_button("Title", func() -> void:
			_ended()
			w.title()))
	else:
		right.append(_button("Title", func() -> void:
			_ended()
			w.title(), {"main": true}))
	return {"open": true, "title": str(words[0]), "left": [_text(str(words[1]), 17), _text("%d of %d stars" % [w.star_count(), w.towers.size() * 3], 17, GOLD), _gap(4.0)], "right": right}


func _ended() -> void:
	w.keep.ended = true
	w.keep.save("%d of %d towers" % [w.built_count(), w.towers.size()])


func _show() -> Dictionary:
	var left := [_text(str(w.concert.caption), 18, GOLD, 1)] if w.concert != null and str(w.concert.caption) != "" else [_text("Look up", 18, GOLD, 1)]
	return {"open": true, "left": left + [_button("Title", w.title, {"main": w.concert != null and w.concert.over})], "back": w.title}
