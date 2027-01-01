extends RefCounted
## The words and buttons of every screen, as blocks for ui.gd to lay out.

const Species := preload("species.gd")
const PEARL := Color("f0ecfa")
const SOFT := Color("c9c2e6")
const GOLD := Color("ffd98a")
const GOOD := Color("8ff0d8")
const BAD := Color("ffb0be")

var w: Control                 # water.gd


func build(name: String) -> Dictionary:
	match name:
		"title": return _title()
		"brief": return _brief()
		"pause": return _pause()
		"choice": return _choice()
		"result": return _result()
		"lesson-done": return _lesson_done()
		"gift": return _gift()
		"list": return _list()
		"quick": return _quick()
		"quick-result": return _quick_result()
		"free": return _free()
		"book": return _book()
		"settings": return _settings()
		"ending": return _ending()
	return {}


func _text(text: String, size := 17, colour := PEARL, align := 0) -> Dictionary:
	return {"kind": "text", "text": text, "size": size, "colour": colour, "align": align}


func _button(text: String, act: Callable, more := {}) -> Dictionary:
	var made := {"kind": "button", "text": text, "act": act}
	made.merge(more, true)
	return made


func _gap(tall := 8.0) -> Dictionary:
	return {"kind": "gap", "h": tall}


func _to(name: String) -> Callable:
	return func() -> void: w.go(name)


func _title() -> Dictionary:
	var next: int = w.next_outing()
	var done: int = w.done_count()
	var words := ""
	var go := "Carry on"
	if not w.keep.lesson:
		words = "Row out, choose your depth, wait for the bite, and play each fish to the boat. The first trip shows you how."
		go = str(w.campaign.get("start", "Start"))
	elif next >= 0:
		words = "Next: %s\n%s" % [w.outings[next].name, w.rules.waters.get(w.outings[next].water, {}).get("name", "")]
	else:
		words = "Every order is filled. The lake is yours."
	var left := [_text(words, 17, PEARL, 1)]
	if w.keep.newer:
		left.append(_text("This save is from a newer version of the game. You can play, but nothing new will be saved.", 15, GOLD, 1))
	left.append(_text("%d of %d outings done" % [done, w.main_count()], 15, SOFT, 1))
	left.append(_gap())
	return {"title": str(w.campaign.get("game", "Reedmere")), "under": str(w.campaign.get("title", "")), "left": left, "right": [
		_button(go, w.carry_on, {"id": "go", "main": true, "h": 54.0}),
		{"kind": "row", "items": [_button("Outings", func() -> void:
			w.page = _chapter_of(maxi(next, 0))
			w.go("list")), _button("Fish book", func() -> void:
			w.page = 0
			w.go("book"))]},
		{"kind": "row", "items": [_button("Quick outing", _to("quick")), _button("Free fishing", _to("free"))]},
		{"kind": "row", "items": [_button("The lesson", w.start_lesson), _button("Settings", _to("settings"))]},
	]}


func _brief() -> Dictionary:
	var plan: Dictionary = w.plan
	var id := str(plan.id)
	var water: Dictionary = w.rules.waters.get(plan.water, {})
	var left := [_text(str(plan.get("order", "")), 18, PEARL), _text(str(plan.get("tip", "")), 16, SOFT)]
	var clue := str(plan.get("clue", ""))
	if clue != "":
		left.append(_text(clue, 16, GOOD))
	if plan.has("extra"):
		left.append(_text("Extra: " + str(plan.extra.text) + (" (done)" if w.keep.done.get(id, {}).get("extra", false) else ""), 15, GOLD))
	if int(w.keep.tries.get(id, 0)) > 0 and str(plan.get("suggest", "")) != "":
		left.append(_text("The old hands would use: %s." % str(w.rules.baits[plan.suggest].name).to_lower(), 15, GOOD))
	left.append(_gap(4.0))
	var right := []
	var plain: bool = plan.get("plain", false)
	if not plain:
		right.append(_text("Bait", 15, SOFT))
		right.append_array(_chips(w.rules.baits, w.rules.baits.keys(), w.choice.bait, w.pick_bait))
		right.append(_text(str(w.rules.baits.get(w.choice.bait, {}).get("about", "")), 15, PEARL))
	if not plain and not w.keep.owned.is_empty():
		right.append(_text("Tackle", 15, SOFT))
		var known := {"": {"name": "Plain line", "short": "Plain", "about": "Nothing special about it, good or bad."}}
		known.merge(w.rules.tackle)
		var ids := [""]
		ids.append_array(w.keep.owned)
		right.append_array(_chips(known, ids, w.choice.tackle, w.pick_tackle))
		right.append(_text(str(known.get(w.choice.tackle, {}).get("about", "")), 15, PEARL))
	right.append(_gap(4.0))
	right.append({"kind": "row", "h": 52.0, "items": [_button("Back", w.title), _button("Row out", w.begin, {"main": true})]})
	var span := float(plan.get("seconds", 0.0))
	return {"title": str(plan.name), "under": "%s. %d:%02d of light" % [str(water.get("name", "")), int(span) / 60, int(span) % 60], "left": left, "right": right, "back": w.title}


func _chips(known: Dictionary, ids: Array, on: String, pick: Callable) -> Array:
	var rows := []
	for i in range(0, ids.size(), 4):
		var row := []
		for k in 4:
			if i + k < ids.size():
				var id := str(ids[i + k])
				row.append(_button(str(known[id].get("short", known[id].name)), pick.bind(id), {"id": "pick-" + id, "on": id == on, "chip": true, "size": 16}))
			else:
				row.append({})
		rows.append({"kind": "row", "h": 46.0, "items": row})
	return rows


func _pause() -> Dictionary:
	var id := str(w.plan.id)
	var words := str(w.plan.get("order", ""))
	if id == "quick":
		words = "Hold to lower the hook and let go to reel in. Whatever the hook touches takes it."
	elif id == "lesson":
		words = "Row, sink the hook, wait for the bite, then play the fish."
	elif id == "free":
		words = "No order and no hurry. Everything you land goes in the fish book."
	var keys := "Keys: A and D row, S and W sink and lift, Space strikes and reels, R reels all the way in, P pauses."
	if id == "quick":
		keys = "Keys: A and D row, hold S or Space to lower, let go to reel in, P pauses."
	var right := [_button("Carry on", w.resume, {"main": true})]
	if id == "lesson":
		right.append(_button("Skip the lesson", func() -> void:
			w.keep.lesson = true
			w.keep.save("The lesson is done")
			w.carry_on()))
	else:
		right.append(_button("Start again", w.begin_quick if id == "quick" else w.begin))
	right.append({"kind": "row", "items": [
		_button("Easy fight", w.flip.bind("easy"), {"id": "easy", "on": w.keep.flags.easy, "size": 16}) if id != "quick" and id != "lesson" else {},
		_button("Sound", w.flip.bind("sound"), {"id": "sound", "on": w.keep.flags.sound, "size": 16})]})
	right.append(_button("End the trip" if id == "free" else "Leave the lake", w.leave))
	return {"title": "Paused", "left": [_text(words, 17), _text(keys, 15, SOFT), _gap()], "right": right, "back": w.resume}


func _choice() -> Dictionary:
	var fish: Dictionary = w.sim.fight.get("fish", {})
	if fish.is_empty():
		return {}
	var need := 0.0
	for want: Dictionary in w.sim.wants:
		if want.has("cm") and int(want.have) < int(want.count):
			need = float(want.cm)
			break
	return {"title": Species.capital(Species.one(fish.kind)), "low": true, "left": [
		{"kind": "picture", "h": 156.0, "paint": func(c: Control, rect: Rect2) -> void: _ruler(c, rect, fish, need)},
		_text("The mark is at %d cm. Is it long enough?" % int(need), 17, PEARL, 1),
		{"kind": "row", "h": 54.0, "items": [_button("Let it go", w.keep_fish.bind(false), {"id": "release"}), _button("Keep it", w.keep_fish.bind(true), {"id": "keep"})]},
	]}


## The fish on the measuring board, with the mark on it. The player reads it.
func _ruler(c: Control, rect: Rect2, fish: Dictionary, need: float) -> void:
	var px: float = c.px
	var most := maxf(need, float(fish.cm)) * 1.7
	var scale := (rect.size.x - 20.0 * px) / most
	var x := rect.position.x + 10.0 * px
	var board := Rect2(rect.position.x, rect.position.y + 6.0 * px, rect.size.x, 116.0 * px)
	c.plate(board, Color("6b4a2e"), 6.0)
	var long := float(fish.cm) * scale
	w.lake.species.draw(c, fish.kind, Vector2(x + long * 0.5, board.position.y + 54.0 * px), long, 1.0, 0.0)
	var font := ThemeDB.fallback_font
	var y := board.end.y
	for i in range(0, int(most) + 1, 5):
		var big := i % 10 == 0
		c.draw_line(Vector2(x + i * scale, y), Vector2(x + i * scale, y - (12.0 if big else 7.0) * px), Color("ffe9c2"), 1.6 * px)
		if big:
			c.draw_string(font, Vector2(x + i * scale - 20.0 * px, y + 18.0 * px), str(i), HORIZONTAL_ALIGNMENT_CENTER, 40.0 * px, int(15.0 * px), PEARL)
	var mark := x + need * scale
	c.draw_dashed_line(Vector2(mark, board.position.y - 2.0 * px), Vector2(mark, y), Color("ffffff"), 3.0 * px, 6.0 * px)


func _result() -> Dictionary:
	var plan: Dictionary = w.plan
	var id := str(plan.id)
	var free := id == "free"
	var won: bool = w.sim.won
	var left := []
	if free:
		left.append(_text("You landed %d fish, %.1f kg in all." % [w.result.fish, w.result.kg], 18))
	else:
		if not won:
			left.append(_text(w.sim.why, 18, BAD))
		for one: Dictionary in w.result.progress:
			if int(one.have) < 0:
				left.append(_text(str(one.text), 17))
			else:
				var whole := int(one.have) >= int(one.count)
				left.append(_text("%s: %d of %d%s" % [one.text, one.have, one.count, ", done" if whole else ""], 17, GOOD if whole else PEARL))
		if won:
			left.append(_text(str(plan.get("after", "The order is filled, with %d seconds of light to spare." % int(w.sim.left) if w.sim.left > 1.0 else "The order is filled.")), 16, SOFT))
			if plan.has("extra"):
				left.append(_text("Extra, %s: %s" % [str(plan.extra.text).left(1).to_lower() + str(plan.extra.text).substr(1), "done!" if w.result.extra else "not this time"], 16, GOLD if w.result.extra else SOFT))
		if w.result.fish > 0:
			left.append(_text("%d fish landed, %.1f kg." % [w.result.fish, w.result.kg], 16, SOFT))
	if not w.result.longest.is_empty():
		var one: Dictionary = w.result.longest
		left.append(_text("The longest: %s, %d cm%s" % [Species.one(w.kinds[one.name]), one.cm, ". That is your record" if int(w.keep.book.get(one.name, {}).get("cm", 0)) == int(one.cm) and int(w.keep.book[one.name].n) > 1 else ""], 16, SOFT))
	left.append(_gap())
	var right := []
	if free:
		right.append(_button("Go out again", w.begin, {"main": true}))
	elif won:
		right.append(_button("Carry on", w.carry_on, {"main": true}))
		right.append(_button("Fish it again", func() -> void: w.go("brief")))
	else:
		if int(w.keep.tries.get(id, 0)) >= 2 and not w.keep.flags.easy:
			left.append(_text("Easy fight makes fish pull less and gives you longer to answer. You can switch it off again any time.", 15, GOOD))
			right.append(_button("Try with easy fight", func() -> void:
				w.flip("easy")
				w.begin()))
		right.append(_button("Try again", w.begin, {"main": true}))
		if not plan.get("plain", false):
			right.append(_button("Change bait or tackle", func() -> void: w.go("brief")))
	right.append(_button("Back to the jetty", w.title))
	var title := "Trip over" if free else ("Well fished" if won else "Not this time")
	return {"title": title, "under": str(plan.get("name", "")), "left": left, "right": right}


func _lesson_done() -> Dictionary:
	return {"title": "You can fish", "left": [
		_text("Row, sink, wait, strike. Then hold to reel, and let go when it runs.", 18),
		_text("Not every fish runs. When one dives or shakes its head, do the opposite: hold on. The words and the arrow will tell you which.", 17, SOFT), _gap()],
		"right": [_button("To the first order", w.carry_on, {"main": true}), _button("Do the lesson again", w.start_lesson), _button("Back to the jetty", w.title)]}


func _gift() -> Dictionary:
	var left := []
	var right := []
	for id: String in w.rules.tackle:
		if not id in w.keep.owned:
			var side := left if left.size() <= right.size() else right
			side.append(_button(str(w.rules.tackle[id].name), w.take_tackle.bind(id)))
			side.append(_text(str(w.rules.tackle[id].about), 15, SOFT))
	return {"title": "Choose your tackle", "under": "The boathouse lets you keep one piece. Each is better at one thing and worse at another.", "left": left, "right": right}


func _chapter_of(index: int) -> int:
	var first := 0
	var chapters: Array = w.campaign.get("chapters", [])
	for i in chapters.size():
		first += int(chapters[i].outings)
		if index < first:
			return i
	return maxi(chapters.size() - 1, 0)


func _list() -> Dictionary:
	var chapters: Array = w.campaign.get("chapters", [])
	if chapters.is_empty():
		chapters = []
		for i in range(0, w.outings.size(), 4):
			chapters.append({"name": "Outings", "outings": mini(4, w.outings.size() - i)})
	w.page = clampi(w.page, 0, maxi(chapters.size() - 1, 0))
	var first := 0
	for i in w.page:
		first += int(chapters[i].outings)
	var left := []
	var right := []
	for i in range(first, mini(first + int(chapters[w.page].outings), w.outings.size())):
		var one: Dictionary = w.outings[i]
		var done: Variant = w.keep.done.get(str(one.id))
		var open: bool = w.is_open(i)
		left.append(_button(str(one.name), w.brief.bind(i), {"id": "outing-%d" % i, "off": not open, "on": done != null, "main": i == w.next_outing() and open}))
		var words := "Not open yet"
		if done != null:
			words = "Done" + (", with the extra: " if done.extra else ". Extra: ") + str(one.get("extra", {}).get("text", ""))
		elif open:
			words = "Ready to fish"
		elif one.get("side", false):
			words = "Opens after %d outings" % int(one.get("opens", 0))
		left.append(_text(words, 15, GOOD if done != null else SOFT))
	left.append(_gap())
	right.append({"kind": "row", "items": [_button("Earlier", func() -> void:
		w.page -= 1
		w._show(), {"off": w.page <= 0, "id": "back"}), _button("Later", func() -> void:
		w.page += 1
		w._show(), {"off": w.page >= chapters.size() - 1, "id": "on"})]})
	right.append(_button("Back to the jetty", w.title))
	return {"title": str(chapters[w.page].name), "under": "%d of %d" % [w.page + 1, chapters.size()], "left": left, "right": right, "back": w.title}


func _quick() -> Dictionary:
	var kinds: Array = Species.listed(Variations.rule("fish"))
	var shown := kinds.filter(func(kind: Dictionary) -> bool: return int(kind.count) > 0).slice(0, 6)
	var seconds := roundi(float(Variations.rule("outing.seconds", 90.0)))
	var tall := 30.0 * shown.size()
	return {"title": "One quick outing", "under": "%d seconds. %s" % [seconds, "Best: %d" % w.keep.best if w.keep.best > 0 else "No best yet"], "left": [
		_text("Hold to lower the hook, let go to reel it in. Whatever it touches takes it, so slip past the small ones to reach the big.", 17),
		{"kind": "picture", "h": tall, "paint": func(c: Control, rect: Rect2) -> void: _values(c, rect, shown)},
		_text("An old boot is worth nothing, and comes up at half speed.", 15, SOFT), _gap()],
		"right": [_button("Go out", w.begin_quick, {"main": true}), _button("Back to the jetty", w.title)], "back": w.title}


func _values(c: Control, rect: Rect2, kinds: Array) -> void:
	var px: float = c.px
	var each := rect.size.y / maxi(kinds.size(), 1)
	var font := ThemeDB.fallback_font
	for i in kinds.size():
		var kind: Dictionary = kinds[i]
		var y := rect.position.y + (i + 0.5) * each
		w.lake.species.draw(c, kind, Vector2(rect.position.x + 46.0 * px, y), clampf(float(kind.length), 30.0, 84.0) * px, 1.0, 0.0)
		c.draw_string(font, Vector2(rect.position.x + 98.0 * px, y + 6.0 * px), Species.capital(str(kind.name)), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 180.0 * px, int(17.0 * px), PEARL)
		c.draw_string(font, Vector2(rect.position.x, y + 6.0 * px), str(int(kind.points)) + " points", HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x, int(17.0 * px), GOLD)


func _quick_result() -> Dictionary:
	var left := [_text("%d points" % w.sim.points, 26, GOLD, 1), _text("%d fish landed" % w.sim.landed, 17, PEARL, 1)]
	var list := ""
	for name: String in w.sim.catches:
		list += ("\n" if list != "" else "") + "%s: %d" % [Species.capital(name), w.sim.catches[name]]
	if list != "":
		left.append(_text(list, 16, SOFT, 1))
	if w.result.best and w.sim.points > 0:
		left.append(_text("That is your best yet!" if w.result.was > 0 else "Your first score to beat.", 17, GOOD, 1))
	elif w.keep.best > 0:
		left.append(_text("Your best is %d." % w.keep.best, 16, SOFT, 1))
	left.append(_gap())
	return {"title": "The light has gone", "left": left, "right": [_button("Go out again", w.begin_quick, {"main": true}), _button("Back to the jetty", w.title)]}


func _free() -> Dictionary:
	var left := [_text("No order and no clock. Fish where you like: a water opens when you have finished an outing on it.", 17), _gap(4.0)]
	var reached := {}
	for i in w.outings.size():
		if w.finished(str(w.outings[i].id)):
			reached[w.outings[i].water] = true
	var any := false
	for name: String in w.rules.waters:
		var open := reached.has(name)
		any = any or open
		left.append(_button(str(w.rules.waters[name].name), w.begin_free.bind(name), {"off": not open, "id": "water-" + name, "h": 46.0}))
	if not any:
		left.append(_text("None is open yet. The first order opens the first.", 15, GOLD))
	var right := [_text("Bait", 15, SOFT)]
	right.append_array(_chips(w.rules.baits, w.rules.baits.keys(), w.choice.bait, w.pick_bait))
	right.append(_text(str(w.rules.baits.get(w.choice.bait, {}).get("about", "")), 15))
	right.append(_button("Back to the jetty", w.title))
	return {"title": "Free fishing", "left": left, "right": right, "back": w.title}


func _book() -> Dictionary:
	var names: Array = w.kinds.keys()
	w.page = posmod(w.page, names.size())
	var name: String = names[w.page]
	var kind: Dictionary = w.kinds[name]
	var entry: Variant = w.keep.book.get(name)
	var legend: bool = kind.get("legend", false)
	var known := entry != null
	var left := [{"kind": "picture", "h": 104.0, "paint": func(c: Control, rect: Rect2) -> void:
		c.plate(rect, Color("1d3a78"), 8.0)
		var long := minf(rect.size.x * 0.72, clampf(float(kind.length) * 2.4, 90.0, 250.0) * c.px)
		w.lake.species.draw(c, kind, rect.get_center() + Vector2(long * 0.05, 0), minf(long, rect.size.y * 2.1), 1.0, 0.0, 0.0, null if known else Color("0b1230"))}]
	if known:
		left.append(_text("%d landed. Longest: %d cm" % [entry.n, entry.cm], 17, GOLD, 1))
	else:
		left.append(_text("Not caught yet", 17, GOLD, 1))
	left.append(_text(str(kind.about), 16, PEARL, 1))
	var middle := (float(kind.depth[0]) + float(kind.depth[1])) * 0.5
	var where := "near the top" if middle < 0.3 else ("in the middle" if middle < 0.62 else ("deep down" if middle < 0.82 else "close to the bed"))
	var likes := []
	for bait: String in w.rules.baits:
		if float(kind.taste.get(bait, 0.0)) >= 0.45:
			likes.append(str(w.rules.baits[bait].name).to_lower())
	var how := {"none": "Gives no fight.", "dart": "Runs, but not for long.", "leap": "Jumps and runs.", "leaper": "Jumps, runs, and does it all again.", "heavy": "Dives, slowly and with purpose.", "weeder": "Dives for cover.", "twist": "Shakes and twists.", "hunter": "Long, hard runs.", "pike": "Everything it has, five times over.", "legend": "Nobody has seen the end of it."}
	left.append(_text("Lives %s. Likes %s. %s" % [where, " and ".join(likes) if likes.size() < 3 else ", ".join(likes.slice(0, -1)) + " and " + likes[-1], str(w.rules.fights.get(kind.fight, {}).get("words", how.get(str(kind.fight), "")))], 16, SOFT, 1))
	left.append(_gap())
	return {"title": Species.capital(name), "under": "Page %d of %d" % [w.page + 1, names.size()], "left": left, "right": [
		{"kind": "row", "items": [_button("Page before", func() -> void:
			w.page -= 1
			w._show(), {"id": "back"}), _button("Next page", func() -> void:
			w.page += 1
			w._show(), {"id": "on", "main": true})]},
		_button("Back to the jetty", w.title)], "back": w.title}


func _settings() -> Dictionary:
	var flags: Dictionary = w.keep.flags
	return {"title": "Settings", "left": [
		_button("Sound", w.flip.bind("sound"), {"id": "sound", "on": flags.sound}),
		_button("Less motion", w.flip.bind("calm"), {"id": "calm", "on": flags.calm}),
		_text("Calmer water, no bouncing marks.", 15, SOFT),
		_button("Easy fight", w.flip.bind("easy"), {"id": "easy", "on": flags.easy}),
		_text("Fish pull less, bites last longer, and the line forgives more.", 15, SOFT)],
		"right": [
		_button("Tap instead of hold", w.flip.bind("taps"), {"id": "taps", "on": flags.taps}),
		_text("Tap a depth and the hook goes there. In a fight, tap to reel and tap again to let go.", 15, SOFT),
		_gap(), _button("Back to the jetty", w.title, {"main": true})], "back": w.title}


func _ending() -> Dictionary:
	var words: Array = w.campaign.get("ending", ["The end", "Every outing is done."])
	var extras := 0
	for id: String in w.keep.done:
		if w.keep.done[id].extra:
			extras += 1
	return {"title": str(words[0]), "left": [_text(str(words[1]), 17), _text("Extras done: %d. Kinds of fish in your book: %d of %d." % [extras, w.keep.book.size(), w.kinds.size()], 16, GOLD), _gap()],
		"right": [_button("Back to the jetty", func() -> void:
			w.keep.ended = true
			w.keep.save("The season is done")
			w.title(), {"main": true})]}
