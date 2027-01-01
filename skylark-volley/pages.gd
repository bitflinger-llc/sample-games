extends RefCounted
## The words and buttons of every screen, as blocks for ui.gd to lay out.

const PEARL := Color("f0ecfa")
const SOFT := Color("cfc8ee")
const GOLD := Color("ffd98a")
const GOOD := Color("8ff0d8")
const BAD := Color("ffb0be")

var w: Control                 # sky.gd


func build(name: String) -> Dictionary:
	match name:
		"title": return _title()
		"brief": return _brief()
		"kit": return _kit()
		"pause": return _pause()
		"result": return _result()
		"down": return _down()
		"pick": return _pick()
		"list": return _list()
		"classic": return _classic()
		"classic-result": return _classic_result()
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


## What this journey calls the things a kite can wear.
func _tail() -> String:
	return str(w.campaign.get("wear", "tail"))


func _to(name: String) -> Callable:
	return func() -> void: w.go(name)


static func number(value: int) -> String:
	var text := str(value)
	var out := ""
	for i in text.length():
		if i > 0 and (text.length() - i) % 3 == 0:
			out += ","
		out += text[i]
	return out


func _title() -> Dictionary:
	var next: int = w.next_sky()
	var many: int = w.skies.size()
	var left := [{"kind": "picture", "h": 190.0 if w.ui.upright else 150.0, "paint": _emblem}]
	if w.keep.newer:
		left.append(_text("This save is from a newer version of the game. You can play, but nothing new will be saved.", 15, GOLD, 1))
	elif w.done_count() > 0:
		left.append(_text("%d of %d skies, %d of %d stars" % [w.done_count(), many, w.keep.stars(), many * 3], 16, SOFT, 1))
	else:
		left.append(_text("Your kite fires by itself. You do the flying." if not w.level_changed else "Clear the level, or fly the whole journey.", 16, SOFT, 1))
	var journey := str(w.campaign.get("title", "The journey"))
	var go := str(w.campaign.get("start", "Start the journey"))
	var sub := ""
	if next >= 0 and (w.done_count() > 0 or not w.keep.tries.is_empty()):
		go = "Carry on"
		sub = "Sky %d: %s" % [next + 1, w.skies[next].name]
	elif next >= 0:
		sub = "Sky 1: %s" % w.skies[0].name
	else:
		go = "Every sky is clear"
		sub = "Go back for the stars"
	var first := _button(go, w.carry_on if next >= 0 or not w.offer().is_empty() or not w.keep.ended else _open_list, {"id": "go", "sub": sub, "main": true, "h": 66.0})
	var classic := _button(str(w.campaign.get("classic", "Classic flight")), _to("classic"), {"id": "classic", "sub": "Best: %s" % number(w.keep.classic) if w.keep.classic > 0 else str(w.campaign.get("classic_sub", "The first level, as it was")), "h": 62.0})
	if w.level_changed:
		first = _button("Fly the level", _to("classic"), {"id": "classic", "sub": "Best: %s" % number(w.keep.classic) if w.keep.classic > 0 else w.game_name, "main": true, "h": 66.0})
		classic = _button(journey, w.carry_on if next >= 0 else _open_list, {"id": "go", "sub": sub, "h": 62.0})
	return {"title": w.game_name, "big": 38 if w.game_name.length() < 17 else 30, "open": true, "under": journey if not w.level_changed else "", "left": left, "right": [first, classic,
		{"kind": "row", "items": [_button("Skies", _open_list), _button("Settings", _to("settings"))]},
		_text("Arrows and Enter work too", 15, SOFT, 1)]}


func _open_list() -> void:
	w.page = maxi(w.next_sky(), 0)
	if w.next_sky() < 0:
		w.page = w.skies.size() - 1
	w.page = _region_at(w.page)
	w.go("list")


func _emblem(c: Control, rect: Rect2) -> void:
	var px: float = c.px
	var middle := rect.get_center()
	var reach := minf(rect.size.y * 0.42, 84.0 * px)
	var colour: Color = w.view.tint.kite
	var line := PackedVector2Array()
	for i in 24:
		var part := i / 23.0
		line.append(middle + Vector2(sin(part * 6.0) * 26.0 * px * part - part * 60.0 * px, reach * 0.75 + part * reach * 0.55))
	c.draw_polyline(line, Color("ffd98a"), 3.0 * px)
	for at: Vector2 in [Vector2(-1.75, -0.3), Vector2(1.7, -0.45), Vector2(1.35, 0.62), Vector2(-1.35, 0.55)]:
		var name: String = ["gnat", "wasp", "barge", "moth"][int(absf(at.x * 7.0 + at.y * 3.0)) % 4]
		var facts: Dictionary = Variations.rule("raiders").get(name, Variations.rule("raiders.more", {}).get(name, {"colour": "e3386b"}))
		if w.campaign.has("faces"):
			name = str(w.campaign.faces[0])
			facts = Variations.rule("raiders").get(name, facts)
		c.draw_mesh(w.view.art.shape(str(Variations.rule("raiders.more", {}).get(name, {}).get("art", facts.get("art", name))), Color(str(facts.get("colour", "e3386b")))), null, Transform2D(at.x * 0.12, Vector2.ONE * 19.0 * px, 0.0, middle + at * 78.0 * px))
	c.draw_mesh(w.view.art.shape("kite", colour, Color("fff6e0")), null, Transform2D(0.16, Vector2(0.8, 0.72) * reach, 0.0, middle))
	c.draw_line(middle + Vector2(0.14, -0.84).rotated(0.05) * reach, middle + Vector2(-0.12, 0.78) * reach, Color("a8691a", 0.7), 2.0 * px)


func _brief() -> Dictionary:
	var plan: Dictionary = w.plan
	var had: Dictionary = w.keep.done.get(str(plan.id), {})
	var left := [_text(str(plan.goal), 18, PEARL), _text(str(plan.tip), 16, SOFT), _gap(2.0), _text("Stars", 15, GOLD)]
	for aim: Dictionary in plan.get("aims", []):
		left.append({"kind": "picture", "h": 22.0, "paint": _aim_line.bind(str(aim.text), str(aim.kind) in had.get("stars", []))})
	left.append(_gap(4.0))
	var right := []
	if _can_change():
		var wears: Array = Array(w.keep.worn).map(func(id: String) -> String: return str(w.rules.tails[id].short))
		right.append(_button("Kite and %ss" % _tail(), _to("kit"), {"id": "kit", "sub": str(w.rules.kites[w.keep.kite].name) + (", " + " and ".join(wears) if not wears.is_empty() else ", no %s" % _tail())}))
	if w.can_resume():
		right.append(_button("Fly on from the %s" % ("guardian" if w.keep.place.boss else "checkpoint"), w.begin.bind(true), {"id": "resume", "main": true}))
		right.append({"kind": "row", "h": 52.0, "items": [_button("Back", w.title), _button("From the start", w.begin, {"id": "fly"})]})
	else:
		right.append({"kind": "row", "h": 54.0, "items": [_button("Back", w.title), _button("Fly", w.begin, {"id": "fly", "main": true})]})
	var index: int = w.skies.find(plan)
	var mode := ", bold flight" if w.keep.flags.bold else (", gentle flight" if w.keep.flags.gentle else "")
	return {"title": str(plan.name), "under": "Sky %d of %d, %s%s" % [index + 1, w.skies.size(), str(w.region_of(index).get("name", "")), mode], "left": left, "right": right, "back": w.title}


func _open_kites() -> Array:
	return w.rules.kites.keys().filter(func(id: String) -> bool: return w.kite_open(id))


func _can_change() -> bool:
	return not w.keep.tails.is_empty() or _open_kites().size() > 1


## What the kite is and wears, with the numbers.
func _kit() -> Dictionary:
	var left := []
	var right := []
	if _open_kites().size() > 1:
		left.append(_row_of(_open_kites(), w.rules.kites, [w.keep.kite], w.pick_kite, "kite-"))
	left.append(_text(str(w.rules.kites[w.keep.kite].about), 16, PEARL))
	left.append(_gap(4.0))
	if not w.keep.tails.is_empty():
		right.append(_text("%s: wear %s" % [_tail().left(1).to_upper() + _tail().substr(1) + "s", "one" if w.slots() == 1 else "up to two"], 15, GOLD))
		for i in range(0, w.keep.tails.size(), 3):
			right.append(_row_of(Array(w.keep.tails).slice(i, i + 3), w.rules.tails, Array(w.keep.worn), w.wear, "tail-", 3))
		for id: String in w.keep.worn:
			right.append(_text(str(w.rules.tails[id].about), 15, PEARL))
		if w.keep.worn.is_empty():
			right.append(_text("No %s on: tap one to wear it." % _tail(), 15, SOFT))
	right.append(_button("Done", _to("brief"), {"main": true}))
	return {"title": "Kite and %ss" % _tail(), "left": left, "right": right, "back": _to("brief")}


func _aim_line(c: Control, rect: Rect2, text: String, won: bool) -> void:
	var px: float = c.px
	c.star(rect.position + Vector2(10.0 * px, rect.size.y * 0.5), 9.0 * px, won)
	var font := ThemeDB.fallback_font
	var points: int = c.fitting(text, rect.size.x - 28.0 * px, int(16.0 * px))
	c.draw_string(font, rect.position + Vector2(28.0 * px, rect.size.y * 0.5 + points * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0 * px, points, PEARL)


func _row_of(ids: Array, known: Dictionary, on: Array, pick: Callable, head: String, least := 0) -> Dictionary:
	var row := []
	for id: String in ids:
		row.append(_button(str(known[id].get("short", known[id].name)), pick.bind(id), {"id": head + id, "on": id in on, "chip": true, "size": 16}))
	while row.size() < least:
		row.append({})
	return {"kind": "row", "h": 46.0, "items": row}


func _pause() -> Dictionary:
	var classic: bool = w.sim.classic
	var words := "Drag to fly. The kite fires by itself. Shoot down everything on the timetable." if classic else str(w.plan.goal)
	var keys := "Keys: arrows or WASD fly, P pauses"
	if w.sim.has_button():
		keys += ", Space uses your %s. On a touch screen: the round button, or a second finger" % _tail()
	var right := [_button("Fly on", w.resume, {"main": true}), _button("Start again", w.again)]
	var row := [_button("Sound", w.flip.bind("sound"), {"id": "sound", "on": w.keep.flags.sound, "size": 16}), _button("Less motion", w.flip.bind("calm"), {"id": "calm", "on": w.keep.flags.calm, "size": 16})]
	right.append({"kind": "row", "items": row})
	right.append(_button("Leave the sky", w.leave))
	var left := [_text(words, 17), _text(keys + ".", 15, SOFT)]
	if not classic:
		for aim: Dictionary in w.sim.aims():
			left.append(_text("%s: %s" % [aim.text, aim.now], 15, GOOD if aim.met else SOFT))
	left.append(_gap())
	return {"title": "Paused", "left": left, "right": right, "back": w.resume}


func _result() -> Dictionary:
	var left := [{"kind": "picture", "h": 58.0, "paint": func(c: Control, rect: Rect2) -> void:
		for i in 3:
			c.star(rect.get_center() + Vector2((i - 1) * 62.0, 4.0 if i != 1 else -3.0) * c.px, 25.0 * c.px, i < w.result.stars.size())}]
	for aim: Dictionary in w.result.aims:
		var held: bool = aim.id in w.result.had
		var words := "won" if aim.met and not held else ("still yours" if held else "not this time")
		left.append(_text("%s: %s, %s" % [aim.text, aim.now, words], 16, GOOD if aim.met else (GOLD if held else SOFT)))
	left.append(_text("%s points%s" % [number(w.sim.points), ". Your best yet!" if w.result.best and int(w.result.was) > 0 else ("" if int(w.result.was) == 0 else ". Best: %s" % number(w.result.was))], 18, GOLD))
	if w.result.opened != "":
		left.append(_text("New: the %s. You can change kites before any sky." % str(w.result.opened).to_lower(), 16, GOOD))
	if w.result.slot:
		left.append(_text("Your kite can now wear two %ss at once." % _tail(), 16, GOOD))
	left.append(_gap())
	return {"title": "The sky is clear", "under": str(w.plan.name), "left": left, "right": [
		_button("Carry on", w.carry_on, {"main": true}), {"kind": "row", "items": [_button("Fly it again", w.brief.bind(w.skies.find(w.plan))), _button("Home", w.title)]}]}


func _down() -> Dictionary:
	var id := str(w.plan.id)
	var title := "The kite is down" if w.sim.lives <= 0 else "The sky is lost"
	var left := [_text(str(w.result.why) + ".", 18, BAD)]
	if w.sim.lives <= 0:
		left.append(_text("That was the last heart.", 16, SOFT))
	for aim: Dictionary in w.sim.aims():
		left.append(_text("%s: %s" % [aim.text, aim.now], 15, SOFT))
	var right := []
	var later: bool = w.can_resume()
	if int(w.keep.tries.get(id, 0)) >= 2 and not w.keep.flags.gentle:
		left.append(_text("Gentle flight slows their shots by a quarter and adds two hearts. Stars still count, and you can switch it off at any time.", 15, GOOD))
		right.append(_button("Go on with gentle flight", func() -> void:
			w.keep.flags.gentle = true
			w.keep.flags.bold = false
			w.keep.save("Settings")
			w.begin(later), {"id": "gentle"}))
	left.append(_gap())
	if later:
		right.append(_button("Fly on from the %s" % ("guardian" if w.keep.place.boss else "checkpoint"), w.begin.bind(true), {"id": "resume", "main": true}))
		right.append(_button("From the start", w.begin, {"id": "fly"}))
	else:
		right.append(_button("Try again", w.begin, {"id": "fly", "main": true}))
	right.append({"kind": "row", "items": [_button("Sky page", w.brief.bind(w.skies.find(w.plan)), {"id": "change"}), _button("Home", w.title)]})
	return {"title": title, "under": str(w.plan.name), "left": left, "right": right}


func _pick() -> Dictionary:
	var left := []
	var right := []
	var offer: Array = w.offer()
	for i in offer.size():
		var tail: Dictionary = w.rules.tails[offer[i]]
		var side := left if i < 2 else right
		side.append(_button(str(tail.name), w.take_tail.bind(offer[i]), {"id": "take-" + str(offer[i])}))
		side.append(_text(str(tail.about), 15, SOFT))
		side.append(_gap(4.0))
	return {"title": "Choose a %s" % _tail(), "under": "It is yours for the rest of the journey. You can change what you wear before any sky." if offer.size() > 1 else "The last one.", "left": left, "right": right}


func _region_at(index: int) -> int:
	var first := 0
	var regions: Array = w.campaign.get("regions", [])
	for i in regions.size():
		first += int(regions[i].skies)
		if index < first:
			return i
	return maxi(regions.size() - 1, 0)


func _list() -> Dictionary:
	var regions: Array = w.campaign.get("regions", [])
	w.page = clampi(w.page, 0, maxi(regions.size() - 1, 0))
	var first := 0
	for i in w.page:
		first += int(regions[i].skies)
	var left := []
	for i in range(first, mini(first + int(regions[w.page].skies), w.skies.size())):
		var one: Dictionary = w.skies[i]
		var done: Dictionary = w.keep.done.get(str(one.id), {})
		var open: bool = w.is_open(i)
		var words := "Clear the sky before this one"
		if not done.is_empty():
			words = "Best: %s%s" % [number(done.best), ", flown bold" if done.bold else ""]
		elif open:
			words = "Ready to fly"
		left.append(_button("%d  %s" % [i + 1, one.name], w.brief.bind(i), {"id": "sky-%d" % i, "sub": words, "off": not open, "stars": (done.get("stars", []) as Array).size(), "main": i == w.next_sky() and open, "h": 64.0}))
	left.append(_gap())
	return {"title": str(regions[w.page].name), "under": "%d of %d. %d stars so far" % [w.page + 1, regions.size(), w.keep.stars()], "left": left, "right": [
		{"kind": "row", "items": [_button("Lower", _turn.bind(-1), {"off": w.page <= 0, "id": "back"}), _button("Higher", _turn.bind(1), {"off": w.page >= regions.size() - 1, "id": "on"})]}, _button("Home", w.title)], "back": w.title}


func _turn(by: int) -> void:
	w.page += by
	w._show()


func _classic() -> Dictionary:
	var lives := int(Variations.rule("kite.lives", 3))
	return {"title": w.game_name if w.level_changed else str(w.campaign.get("classic", "Classic flight")), "under": "Best: %s" % number(w.keep.classic) if w.keep.classic > 0 else "One level, about a minute and a half", "left": [
		_text(str(w.campaign.get("classic_words", "The first Skylark Volley: one timetable of raiders, and the queen at the end of it.")) if not w.level_changed else "One timetable of raiders. The level is won when the last of them is gone.", 17),
		_text("%d %s. A hit costs a life and a line of fire. A green charm, from every %s raider, adds a line, up to five. Raiders that pass cost nothing here." % [lives, "life" if lives == 1 else "lives", _nth(int(Variations.rule("charm.every", 8)))], 16, SOFT), _gap()],
		"right": [_button("Fly", w.begin_classic, {"id": "fly", "main": true}), _button("Home", w.title)], "back": w.title}


func _nth(n: int) -> String:
	if n <= 1:
		return "single"
	var end := "th"
	if n % 100 < 11 or n % 100 > 13:
		end = {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, end]


func _classic_result() -> Dictionary:
	var left := [_text("%s points" % number(w.sim.points), 26, GOLD, 1)]
	if not w.sim.won:
		left.append(_text(w.sim.why + ", and that was the last life.", 17, BAD, 1))
	left.append(_text("%s shot down" % w.sim.count_of(w.sim.downed, "raider"), 17, PEARL, 1))
	if w.result.best:
		left.append(_text("That is your best yet!" if int(w.result.was) > 0 else "Your first score to beat.", 17, GOOD, 1))
	elif int(w.result.was) > 0:
		left.append(_text("Your best is %s." % number(w.result.was), 16, SOFT, 1))
	left.append(_gap())
	return {"title": "The sky is clear" if w.sim.won else "The kite is down", "left": left, "right": [_button("Fly again", w.begin_classic, {"id": "fly", "main": true}), _button("Home", w.title)]}


func _settings() -> Dictionary:
	var flags: Dictionary = w.keep.flags
	return {"title": "Settings", "left": [
		_button("Gentle flight", w.flip.bind("gentle"), {"id": "gentle", "on": flags.gentle}),
		_text("Two more hearts, and their shots fly a quarter slower. Stars still count.", 15, SOFT),
		_button("Slow time near a shot", w.flip.bind("slow"), {"id": "slow", "on": flags.slow, "off": not flags.gentle}),
		_text("With gentle flight: the sky slows while a shot is close, and you don't.", 15, SOFT),
		_button("Bold flight", w.flip.bind("bold"), {"id": "bold", "on": flags.bold}),
		_text("Two hearts fewer, faster shots, and half as many points again.", 15, SOFT)],
		"right": [{"kind": "row", "items": [_button("Sound", w.flip.bind("sound"), {"id": "sound", "on": flags.sound}), _button("Less motion", w.flip.bind("calm"), {"id": "calm", "on": flags.calm, "size": 16})]},
		_gap(), _button("Home", w.title, {"main": true})], "back": w.title}


func _ending() -> Dictionary:
	var words: Array = w.campaign.get("ending", ["The end", "Every sky is clear."])
	var all: int = w.skies.size() * 3
	return {"title": str(words[0]), "left": [_text(str(words[1]), 17), _text("%d of %d stars. %s" % [w.keep.stars(), all, "That is all of them." if w.keep.stars() >= all else "The rest are waiting under Skies."], 17, GOLD),
		_text("Bold flight, in Settings, is for a kite that has seen it all.", 16, SOFT), _gap()],
		"right": [_button("Home", func() -> void:
			w.keep.ended = true
			w.keep.save("The journey is done")
			w.title(), {"main": true})]}
