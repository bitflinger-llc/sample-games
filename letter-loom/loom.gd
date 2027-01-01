extends Control
## Letter Loom: the screens, and the round being played. Spell words from
## seven tiles; each one is a thread in a cloth. words.gd has the words,
## racks.gd the journey, weave.gd the rules of a rack, play.gd its screen.

const Page := preload("res://layers/letter-loom/page.gd")
const Play := preload("res://layers/letter-loom/play.gd")
const Cloth := preload("res://layers/letter-loom/cloth.gd")
const Weave := preload("res://layers/letter-loom/weave.gd")
const Racks := preload("res://layers/letter-loom/racks.gd")
const Library := preload("res://layers/letter-loom/library.gd")
const Store := preload("res://layers/letter-loom/store.gd")
const Sounds := preload("res://layers/letter-loom/sounds.gd")

const SOFT := Color("cfc6ee")
const BARRIER := 0.45             # seconds a new screen takes no input
const COLOURS := {"back": Color("17141f"), "tile": Color("c9bfff"), "accent": Color("f6b93b"), "found": Color("2ee6c5")}

var store := Store.new()
var sounds := Sounds.new()
var tint := COLOURS.duplicate()
var journey: Array = []           # rack specs in order
var chapters: Array = []          # {name, cloth, about}
var own := false                  # a child's puzzles, or a longer shortest word
var fewest := 3
var screen := ""
var detail := {}                  # what the screen was opened with
var turn := {}                    # the round on the loom, see play.gd
var page: Page
var today := 0                    # days since 1970; the tests set it

var _custom := false
var _puzzles: Array = []          # the quick round's
var _quick_at := -1
var _age := 0.0
var _armed := false
var _away := false                # the window was left; Pause is on its way
var _fingers := {}
var _built := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sounds)
	_read_rules()
	var ids := journey.map(func(rack: Dictionary) -> String: return rack.id)
	store.open(ids)
	sounds.on = store.sound
	today = Library.today()
	resized.connect(_resize)
	go("title")


func _read_rules() -> void:
	var colours: Variant = Variations.rule("colours")
	if colours is Dictionary:
		for key: String in COLOURS:
			var said := str(colours.get(key, ""))
			if Color.html_is_valid(said):
				tint[key] = Color(said)
	var least: Variant = Variations.rule("word.shortest", 3)
	if (least is int or least is float) and is_finite(least):
		fewest = clampi(int(least), 2, 7)
	var rule: Variant = Variations.rule("puzzles")
	var tidied := Library.tidy(rule, fewest)
	_custom = rule != Library.classic() and not tidied.is_empty()
	if rule != Library.classic() and tidied.is_empty():
		push_warning("letter-loom: no puzzle in the `puzzles` rule can be played, so the usual ones are used")
	_puzzles = tidied if _custom else Library.tidy(Library.classic(), fewest)
	own = _custom or fewest > 3
	if own:
		journey = Library.plain_journey(tidied if _custom else Library.tidy(Library.every_rack(), fewest))
		for i in ceili(journey.size() / 6.0):
			chapters.append({"name": "Racks %d to %d" % [i * 6 + 1, mini(i * 6 + 6, journey.size())], "cloth": "Cloth %d" % (i + 1),
				"about": "Find enough of each rack's words to open the next one."})
	else:
		journey = Racks.journey()
		chapters = Racks.CHAPTERS


# ----------------------------------------------------------------- screens

## Opens a screen. Nothing on it can be pressed until everything held has
## been let go and a moment has passed.
func go(to: String, with := {}) -> void:
	screen = to
	detail = with
	_armed = false
	_age = 0.0
	_build()


func _resize() -> void:
	if size != _built and size.x > 1.0 and size.y > 1.0:
		_build()


func _build() -> void:
	_built = size
	if page != null:
		page.hide()
		page.queue_free()
	page = Play.new() if screen == "play" else Page.new()
	add_child(page)
	page.tint = tint
	var shade := ColorRect.new()
	shade.color = Color(tint.back, 0.78)
	shade.size = size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(shade)
	if screen == "play":
		page.build(size, tint, self, turn)
		page.finished.connect(finish_rack)
		page.pause_wanted.connect(pause)
		return
	page.measure(size)
	match screen:
		"title": _title_page()
		"loom": _loom_page()
		"gallery": _gallery_page()
		"quick": _quick_page()
		"settings": _settings_page()
		"pause": _pause_page()
		"result": _result_page()
	if page.first != null:
		page.first.grab_focus.call_deferred()


## Two columns on a wide screen, one on an upright phone: [left, right] as
## Rect2 in points, for a page with the given heights.
func _columns(split := 0.48) -> Array:
	if page.upright:
		return [Rect2(12, 8, page.wide - 24, page.tall - 16), Rect2(12, 8, page.wide - 24, page.tall - 16)]
	var left := page.wide * split
	return [Rect2(12, 8, left - 20, page.tall - 16), Rect2(left + 4, 8, page.wide - left - 16, page.tall - 16)]


func _title_page() -> void:
	var cols := _columns()
	var a: Rect2 = cols[0]
	var b: Rect2 = cols[1]
	var cloth_high := minf(a.size.x / 3.0, 120.0)
	var room := page.tall - (4 * 68.0 + 34.0 if page.upright else 40.0) - (88.0 if store.newer else 0.0)
	var top := maxf(8.0, (room - cloth_high - 104.0) * 0.45)
	page.text("Letter Loom", a.position.x, top, a.size.x, 54, 42, Jewel.PEARL)
	page.text("Every word you spell is a thread", a.position.x, top + 54, a.size.x, 26, 17, SOFT)
	_sample(a.position.x + 6, top + 92, a.size.x - 12, cloth_high)
	var y := top + 92 + cloth_high + 12
	if store.newer:
		page.text("This save is from a newer version of the game. You can play, but nothing you do now is kept.", a.position.x, y, a.size.x, 84, 16, Color("ffb3c7"), HORIZONTAL_ALIGNMENT_CENTER, true)
		y += 88
	var next := next_rack()
	var rows := 4
	var high := 58.0
	var gap := 10.0
	if page.upright:
		y = maxf(y, page.tall - rows * (high + gap) - 34)
	else:
		y = (page.tall - rows * (high + gap) + gap) / 2.0
	var x := b.position.x
	var w := b.size.x
	var half := (w - gap) / 2.0
	var started := _woven() > 0 or store.last != ""
	if next >= 0:
		var where := "%s, %d of %d" % [chapters[journey[next].chapter].name, journey[next].at + 1, journey[next].of]
		page.button("%s: %s" % ["Continue" if started else "Start", where], x, y, w, high, func() -> void: open_rack(next), true)
	else:
		page.button("See the finished cloths", x, y, w, high, func() -> void: go("gallery", {"chapter": chapters.size() - 1}), true)
	y += high + gap
	page.button("The Loom", x, y, half, high, func() -> void: go("loom", {"chapter": _chapter_now()}))
	page.button("Gallery", x + half + gap, y, half, high, func() -> void: go("gallery", {"chapter": _chapter_now()}))
	y += high + gap
	if own:
		page.button("Quick round", x, y, w, high, func() -> void: go("quick"))
	else:
		page.button("Quick round", x, y, half, high, func() -> void: go("quick"))
		var ticked: bool = store.daily.get("day", 0) == today and store.daily.get("done", false)
		page.button("Daily rack%s" % (" (done)" if ticked else ""), x + half + gap, y, half, high, open_daily)
	y += high + gap
	page.button("Settings", x, y, w, high, func() -> void: go("settings", {"from": "title"}))
	if page.upright:
		page.text("Arrows and Enter work too", x, page.tall - 30, w, 22, 15, SOFT)
	else:
		page.text("Arrows and Enter work too", a.position.x, page.tall - 34, a.size.x, 22, 15, SOFT)


## The band last woven, or a first look at one.
func _sample(x: float, y: float, w: float, h: float) -> void:
	var cloth := Cloth.new()
	page.place(cloth, x, y, w, h)
	var at := journey.size() - 1
	while at > 0 and not store.done(journey[at].id):
		at -= 1
	var rack: Dictionary = journey[at]
	if store.done(rack.id):
		cloth.weave(rack.get("look", rack.chapter), rack.at, rack.of, store.rack(rack.id).cloth, 1.0)
	else:
		cloth.weave(0, 1, 5, "3454634537345", 0.8)


func _header(title: String, back: Callable, to := 0.0) -> void:
	page.button("Back", 8, 8, 76, 46, back, false, 17)
	page.text(title, 90, 8, page.wide - 180.0 if to == 0.0 else to - 90.0, 46, 26, Jewel.PEARL)


func _to_title() -> void:
	go("title")


func _loom_page() -> void:
	var c: int = detail.chapter
	var racks := journey.filter(func(rack: Dictionary) -> bool: return rack.chapter == c)
	var cols := _columns(0.4)
	var a: Rect2 = cols[0]
	var b: Rect2 = cols[1]
	_header(chapters[c].name, _to_title, 0.0 if page.upright else a.end.x)
	var y := 60.0
	page.text(chapters[c].about, a.position.x, y, a.size.x, 62 if page.upright else 84, 16, SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
	var nav := page.tall - 58.0
	if not page.upright:
		_cloth_stack(c, a.position.x + 10, 156, a.size.x - 20, nav - 172)
	y = 126.0 if page.upright else 8.0
	var gap := 7.0
	var high := minf(86.0, ((nav if page.upright else page.tall - 1.0) - y - gap * racks.size()) / racks.size())
	var open: Button = null
	for rack: Dictionary in racks:
		var i := journey.find(rack)
		var free := unlocked(i)
		var it := page.button("", b.position.x, y, b.size.x, high, open_rack.bind(i))
		it.disabled = not free
		var band := minf(high - 12, 40.0)
		var cloth := Cloth.new()
		var kept: Dictionary = store.rack(rack.id)
		page.place(cloth, b.position.x + 8, y + (high - band) / 2.0, band * 2.6, band)
		var begun: bool = not kept.now.is_empty() and not kept.done
		cloth.weave(rack.get("look", c), rack.at, rack.of, kept.cloth if kept.done else "345", 1.0 if kept.done else (0.3 if begun else 0.0))
		var left := b.position.x + band * 2.6 + 18
		var room := b.size.x - band * 2.6 - 80
		var tone := Jewel.PEARL if free else Color("a79fc4")
		page.text("Rack %d%s" % [i + 1, ", begun" if begun else ""], left, y + high / 2.0 - 23, room, 23, 18, tone, HORIZONTAL_ALIGNMENT_LEFT)
		page.text(_in_short(rack) if free else "Finish rack %d first" % i, left, y + high / 2.0 - 1, room, 22, 15, SOFT if free else tone, HORIZONTAL_ALIGNMENT_LEFT)
		var right := b.end.x - 10
		if not free:
			page.mark("lock", right - 26, y + high / 2.0 - 12, 24, tone)
		elif kept.done:
			page.mark("star" if kept.stars & 1 else "hollow", right - 46, y + high / 2.0 - 11, 22, tint.accent)
			page.mark("star" if kept.stars & 2 else "hollow", right - 22, y + high / 2.0 - 11, 22, tint.accent)
		if free and (open == null or i == detail.get("at", -1) or (not kept.done and store.done(journey[maxi(0, i - 1)].id))):
			open = it
		y += high + gap
	page.first = open
	var near := (a.size.x - 10) / 2.0
	if c > 0:
		page.button("< " + (chapters[c - 1].name if page.upright else "Previous"), 12, nav, near, 50, func() -> void: go("loom", {"chapter": c - 1}), false, 16)
	if c < chapters.size() - 1:
		page.button((chapters[c + 1].name if page.upright else "Next") + " >", 22 + near, nav, near, 50, func() -> void: go("loom", {"chapter": c + 1}), false, 16)
	if open != null:
		page.first = open
	else:
		page.first = page.get_children().filter(func(node: Node) -> bool: return node is Button and not node.disabled)[-1]


func _in_short(rack: Dictionary) -> String:
	var task: Dictionary = rack.goal[0]
	match str(task.k):
		"clue": return "%d clues" % rack.goal.size()
		"any": return "Find %d words" % task.n
		"chain": return "A chain of %d" % task.n
		"ladder": return "%s to %s" % [str(task.from).to_upper(), str(task.to).to_upper()]
		"sets": return ("%d pairs" if int(task.size) == 2 else "%d sets of three") % task.n if rack.goal.size() == 1 else "%d goals" % rack.goal.size()
	return "%d goals" % rack.goal.size()


## A whole chapter's cloth, first rack at the bottom.
func _cloth_stack(c: int, x: float, y: float, w: float, h: float) -> void:
	var racks := journey.filter(func(rack: Dictionary) -> bool: return rack.chapter == c)
	var wide := minf(w, h * 3.0 / racks.size())
	var band := wide / 3.0
	x += (w - wide) / 2.0
	y += (h - band * racks.size()) / 2.0
	page.panel(x - 7, y - 7, wide + 14, band * racks.size() + 14, Color("5a3d2e"))
	for i in racks.size():
		var rack: Dictionary = racks[i]
		var cloth := Cloth.new()
		page.place(cloth, x, y + band * (racks.size() - 1 - i), wide, band + 0.4)
		cloth.weave(rack.get("look", c), rack.at, rack.of, store.rack(rack.id).cloth, 1.0 if store.done(rack.id) else 0.0)


func _gallery_page() -> void:
	var c: int = detail.chapter
	var racks := journey.filter(func(rack: Dictionary) -> bool: return rack.chapter == c)
	_header(chapters[c].cloth, _to_title)
	var cols := _columns(0.5)
	var a: Rect2 = cols[0]
	var b: Rect2 = cols[1]
	var nav := page.tall - 58.0
	var words := 0
	var woven := 0
	var stars := 0
	var tally := {}
	for rack: Dictionary in racks:
		if store.done(rack.id):
			woven += 1
			stars += store.stars_of(rack.id)
			for digit: String in store.rack(rack.id).cloth:
				words += 1
				tally[digit] = tally.get(digit, 0) + 1
	var whole := woven == racks.size()
	var y := 62.0
	var lines := "%s\n%d of %d racks woven, %d of %d stars\n%d %s" % ["Finished!" if whole else "Still on the loom", woven, racks.size(), stars, racks.size() * 2, words, "thread" if words == 1 else "threads"]
	var key_high := 5 * 24.0
	if page.upright:
		_cloth_stack(c, a.position.x + 10, y + 6, a.size.x - 20, nav - y - 74 - 94 - 58)
		y = nav - 74 - 92 - 52
	else:
		_cloth_stack(c, a.position.x + 10, y + 8, a.size.x - 20, nav - y - 24)
	page.text(lines, b.position.x, y, b.size.x, 72, 18, Jewel.PEARL, HORIZONTAL_ALIGNMENT_CENTER, true)
	y += 78
	# What each colour of thread means.
	var kinds := [["3", "3 letters"], ["4", "4 letters"], ["5", "5 letters"], ["6", "6 letters"], ["7", "7 letters"], ["1", "Bonus"]]
	for i in kinds.size():
		var x := b.position.x + (i % 2) * b.size.x / 2.0 + 14
		var line := y + (i / 2) * 26
		page.panel(x, line + 12 - Cloth.THICK[int(kinds[i][0])] * 2.0, 26, Cloth.THICK[int(kinds[i][0])] * 4.0, Cloth.COLOURS[int(kinds[i][0])])
		page.text("%s: %d" % [kinds[i][1], tally.get(kinds[i][0], 0)], x + 34, line, b.size.x / 2.0 - 52, 24, 16, SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	y += 84
	var next := next_rack()
	if next >= 0:
		page.button("Continue weaving", b.position.x + 20, y, b.size.x - 40, 48, func() -> void: open_rack(next), true, 18)
	else:
		page.text("Every rack is woven. Thank you for weaving!", b.position.x, y, b.size.x, 44, 17, tint.accent, HORIZONTAL_ALIGNMENT_CENTER, true)
	var near := (page.wide - 34) / 2.0
	if c > 0:
		page.button("< " + chapters[c - 1].cloth, 12, nav, near, 50, func() -> void: go("gallery", {"chapter": c - 1}), false, 16)
	if c < chapters.size() - 1:
		page.button(chapters[c + 1].cloth + " >", 22 + near, nav, near, 50, func() -> void: go("gallery", {"chapter": c + 1}), false, 16)


func _quick_page() -> void:
	_header("Quick round", _to_title)
	var w := minf(page.wide - 32, 420)
	var x := (page.wide - w) / 2.0
	var y := 70.0 + maxf(0.0, page.tall - 470.0) * 0.3
	page.text("%d seconds, seven letters. Spell all you can. A word scores its length times itself, so 6 letters are worth four times 3." % int(_round_seconds()), x, y, w, 84, 18, Jewel.PEARL, HORIZONTAL_ALIGNMENT_CENTER, true)
	page.text("Best: %d points, %d words" % [store.quick.best, store.quick.words] if store.quick.best > 0 else "No best score yet", x, y + 90, w, 26, 18, tint.accent)
	y += 128
	page.button("Play", x, y, w, 60, func() -> void: start_quick(true), true, 24)
	if not _custom:
		page.button("Racks: %s" % ("any of %d" % Library.every_rack().size() if store.quick.any else "the classic three"), x, y + 70, w, 54, _swap_quick)


func _swap_quick() -> void:
	store.quick.any = not store.quick.any
	keep()
	go("quick")


func _settings_page() -> void:
	_header("Settings", _leave_settings)
	var w := minf(page.wide - 32, 420)
	var x := (page.wide - w) / 2.0
	var y := 74.0 + maxf(0.0, page.tall - 480.0) * 0.2
	page.button("Sound: %s" % ("on" if store.sound else "off"), x, y, w, 56, func() -> void:
		store.sound = not store.sound
		sounds.on = store.sound
		sounds.play("tile")
		_changed("sound"))
	page.button("Movement: %s" % ("reduced" if store.calm_motion else "full"), x, y + 66, w, 56, func() -> void:
		store.calm_motion = not store.calm_motion
		_changed("move"))
	page.button("Free hints: %s" % ("always ready" if store.quick_hints else "after %d seconds" % int(_wait())), x, y + 132, w, 56, func() -> void:
		store.quick_hints = not store.quick_hints
		_changed("hints"))
	page.text("Outside the quick round there is no clock. A free hint comes when you haven't found a word for a while; %d bonus words earn one to keep." % Store.BONUS_PER_HINT, x, y + 196, w, 84, 16, SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
	for node in page.get_children():
		if node is Button and detail.get("on", "") != "" and node.text.begins_with({"sound": "Sound", "move": "Movement", "hints": "Free"}[detail.on]):
			page.first = node


func _changed(which: String) -> void:
	keep()
	go("settings", {"from": detail.get("from", "title"), "on": which})


func _leave_settings() -> void:
	go(detail.get("from", "title"))


func _pause_page() -> void:
	var weave: Weave = turn.weave
	var w := minf(page.wide - 40, 380)
	var x := (page.wide - w) / 2.0
	var timed: bool = turn.mode == "quick"
	var rows := 5 if weave.reached and not timed else 4
	var each := minf(66.0, (page.tall - 112.0) / rows)
	var y := maxf(100.0, (page.tall - rows * each) / 2.0)
	page.text("Paused", x, y - 90, w, 44, 34, Jewel.PEARL)
	page.text("%d seconds left" % ceili(turn.left) if timed else "Your words are kept, so come back any time", x, y - 44, w, 26, 16, SOFT)
	page.button("Carry on", x, y, w, each - 8, resume, true)
	y += each
	if weave.reached and not timed:
		page.button("Finish this rack", x, y, w, each - 8, finish_rack)
		y += each
	page.button("Settings", x, y, w, each - 8, func() -> void: go("settings", {"from": "pause"}))
	y += each
	page.button("Start this rack again", x, y, w, each - 8, restart_rack)
	y += each
	page.button("Leave", x, y, w, each - 8, leave_rack)


func _result_page() -> void:
	var weave: Weave = turn.weave
	var rack: Dictionary = turn.rack
	var timed: bool = turn.mode == "quick"
	var cols := _columns(0.46)
	var a: Rect2 = cols[0]
	var b: Rect2 = cols[1]
	var y := 12.0
	var everything := weave.found.size() == weave.targets.size()
	page.text(("Every everyday word!" if everything else "Time!") if timed else "Woven!", a.position.x, y, a.size.x, 44, 34, Jewel.PEARL)
	y += 46
	var line := "%d points from %d %s" % [weave.score, weave.found.size() + weave.extra.size(), "word" if weave.found.size() + weave.extra.size() == 1 else "words"]
	page.text(line, a.position.x, y, a.size.x, 26, 19, tint.accent)
	y += 30
	if timed:
		page.text("A new best!" if detail.get("best", false) else "Best: %d points" % store.quick.best, a.position.x, y, a.size.x, 26, 17, SOFT)
		y += 34
	else:
		for i in weave.star_tasks().size():
			var won := bool(weave.stars & (1 << i))
			var before: bool = not won and turn.mode == "journey" and bool(store.rack(rack.id).stars & (1 << i))
			var says := ("%s" if won else ("Won before: %s" if before else "Missed: %s")) % weave.describe(weave.star_tasks()[i])
			var high := 30.0 if says.length() * 8.6 < a.size.x - 40 else 46.0
			page.mark("star" if won or before else "hollow", a.position.x + 6, y + (high - 24) / 2.0, 24, tint.accent)
			page.text(says, a.position.x + 38, y, a.size.x - 40, high, 16, Jewel.PEARL if won else SOFT, HORIZONTAL_ALIGNMENT_LEFT, true)
			y += high + 2
	var band := minf(a.size.x / 3.6, page.tall * 0.12 if page.upright else 90.0)
	var cloth := Cloth.new()
	page.place(cloth, a.position.x + (a.size.x - band * 3.6) / 2.0, y + 4, band * 3.6, band)
	cloth.weave(rack.get("look", rack.get("chapter", 0)), rack.get("at", 0), rack.get("of", 5), Play.threads(weave), 1.0 if not timed else maxf(0.02, Play.part(weave, true)))
	y += band + 12
	var note := _result_note()
	if note != "":
		page.text(note, a.position.x, y, a.size.x, 44, 16, Jewel.PEARL, HORIZONTAL_ALIGNMENT_CENTER, true)
		y += 46
	# The buttons, then the words in what is left.
	var foot := page.tall - 66.0
	var buttons := _result_buttons()
	var each := (b.size.x - 8.0 * (buttons.size() - 1)) / (buttons.size() + 0.5)
	var x := b.position.x
	for i in buttons.size():
		var w := each * (1.5 if i == 0 else 1.0)
		page.button(buttons[i][0], x, foot, w, 56, buttons[i][1], i == 0, 18)
		x += w + 8
	var top := y + 4 if page.upright else 12.0
	var show_all: bool = timed or detail.get("all", false)
	var missed := weave.targets.filter(func(word: String) -> bool: return not word in weave.found)
	var low := foot - 10
	if not show_all and not missed.is_empty():
		low -= 52
		var ask := page.button("Show the %d you missed" % missed.size(), b.position.x, low + 4, b.size.x, 48, func() -> void:
			var with := detail.duplicate()
			with["all"] = true
			go("result", with), false, 17)
		ask.name = "ShowMissed"
	page.panel(b.position.x, top, b.size.x, low - top)
	var scroll := ScrollContainer.new()
	scroll.name = "Words"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.place(scroll, b.position.x + 8, top + 6, b.size.x - 12, low - top - 12)
	var parts := []
	parts.append(["Found, %d of %d everyday words" % [weave.found.size(), weave.targets.size()], weave.found, tint.found])
	if not weave.extra.is_empty():
		parts.append(["Bonus words, %d" % weave.extra.size(), weave.extra, Cloth.COLOURS[1]])
	if show_all and not missed.is_empty():
		parts.insert(1, ["Missed, %d" % missed.size(), missed, Color("ffc9a3")])
	var words := ""
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = (b.size.x - 22) * page.unit
	column.add_theme_constant_override("separation", int(2 * page.unit))
	scroll.add_child(column)
	for part: Array in parts:
		words = "  ".join(page_sorted(part[1])).to_upper()
		for piece: Array in [[part[0], part[2], 16], [words if words != "" else "None", Jewel.PEARL, 16]]:
			var label := Label.new()
			label.text = piece[0]
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_font_size_override("font_size", int(piece[2] * page.unit))
			label.add_theme_color_override("font_color", piece[1])
			label.custom_minimum_size.x = column.custom_minimum_size.x
			label.mouse_filter = Control.MOUSE_FILTER_PASS
			column.add_child(label)


static func page_sorted(words: Array) -> Array:
	var out := words.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool: return a < b if a.length() == b.length() else a.length() > b.length())
	return out


func _result_note() -> String:
	match str(turn.mode):
		"daily": return "The same rack for everyone on %s. A new one comes each day." % Library.date_words(int(turn.day))
		"journey":
			var c: int = turn.rack.chapter
			if detail.get("closed", false):
				return "%s is finished!%s" % [chapters[c].cloth, " Every cloth on the loom is done." if next_rack() < 0 else ""]
			if detail.get("opened", false):
				return "Rack %d is open." % (journey.find(turn.rack) + 2)
	return ""


func _result_buttons() -> Array:
	match str(turn.mode):
		"quick":
			return [["Next rack", func() -> void: start_quick(true)], ["Again", func() -> void: start_quick(false)], ["Menu", _to_title]]
		"daily":
			return [["Menu", _to_title], ["Again", restart_rack]]
	var c: int = turn.rack.chapter
	var at := journey.find(turn.rack)
	var out := []
	if detail.get("closed", false) or at + 1 >= journey.size():
		out.append(["See the cloth", func() -> void: go("gallery", {"chapter": c})])
	else:
		out.append(["Next", func() -> void: open_rack(at + 1)])
	out.append(["Again", restart_rack])
	out.append(["Loom", func() -> void: go("loom", {"chapter": c, "at": at})])
	return out


# ---------------------------------------------------------------- progress

func unlocked(i: int) -> bool:
	return i == 0 or store.done(journey[i].id) or store.done(journey[i - 1].id)


func _woven() -> int:
	return journey.filter(func(rack: Dictionary) -> bool: return store.done(rack.id)).size()


## What Continue opens: the rack left part way, or the first one not done.
## -1 when every rack is.
func next_rack() -> int:
	for i in journey.size():
		if journey[i].id == store.last and not store.done(store.last) and unlocked(i):
			return i
	for i in journey.size():
		if not store.done(journey[i].id):
			return i
	return -1


func _chapter_now() -> int:
	var i := next_rack()
	return journey[i].chapter if i >= 0 else chapters.size() - 1


func rack_title(of_turn: Dictionary) -> String:
	if of_turn.mode == "daily":
		return "Daily rack, %s" % Library.date_words(int(of_turn.day))
	return "%s, %d of %d" % [chapters[of_turn.rack.chapter].name, of_turn.rack.at + 1, of_turn.rack.of]


func keep() -> void:
	var i := next_rack()
	store.save("%d of %d racks woven%s" % [_woven(), journey.size(), "" if i < 0 else ", now in %s" % chapters[journey[i].chapter].name])


## Keeps the words of the round on the loom.
func keep_turn() -> void:
	if turn.mode == "journey":
		store.rack(turn.rack.id).now = turn.weave.pack_state()
	elif turn.mode == "daily":
		store.daily.now = turn.weave.pack_state()
	keep()


# ------------------------------------------------------------------ rounds

func _new_turn(mode: String, rack: Dictionary, everyday: Array, bonus: Array) -> void:
	var weave := Weave.new()
	weave.setup(rack, everyday, bonus, fewest)
	var spots := range(weave.letters.length())
	for attempt in 20:
		spots.shuffle()
		# Never start with the letters in an order that spells the long word.
		var shown := "".join(range(spots.size()).map(func(at: int) -> String: return weave.letters[spots.find(at)])).to_lower()
		if not weave.is_target(shown) and not weave.is_bonus(shown) and shown != weave.letters.to_lower():
			break
	turn = {"mode": mode, "rack": rack, "weave": weave, "left": _round_seconds(), "idle": 0.0, "spelled": [], "spots": spots,
		"message": "Tap letters to spell a word, then Enter", "tone": Jewel.PEARL, "day": today}


func _words_for(rack: Dictionary) -> Array:
	return [rack.words, rack.bonus] if rack.has("words") else Library.words_of(rack.letters)


func open_rack(i: int) -> void:
	var rack: Dictionary = journey[i]
	var words := _words_for(rack)
	_new_turn("journey", rack, words[0], words[1])
	turn.weave.unpack_state(store.rack(rack.id).now)
	store.last = rack.id
	_opening()
	go("play")


func open_daily() -> void:
	var rack := Library.daily(today)
	var words := _words_for(rack)
	_new_turn("daily", rack, words[0], words[1])
	if store.daily.get("day", 0) == today:
		turn.weave.unpack_state(store.daily.now)
	else:
		store.daily = {"day": today, "now": {}, "done": false, "stars": 0}
	_opening()
	go("play")


func _opening() -> void:
	var weave: Weave = turn.weave
	if not weave.found.is_empty() or not weave.extra.is_empty():
		turn.message = "Welcome back. Your words are still on the loom"
	elif weave.rack.kind == "clue":
		turn.message = "Read the clues, tap letters, then Enter"
	elif weave.rack.kind == "chain":
		turn.message = "Begin with any word. Undo is free"
	elif not weave.ladder().is_empty():
		turn.message = "Change one letter of %s" % str(weave.chain[-1]).to_upper()


func start_quick(another: bool) -> void:
	var racks := Library.tidy(Library.every_rack(), fewest) if store.quick.any and not _custom else _puzzles
	if racks.is_empty():
		racks = _puzzles
	if store.quick.any and not _custom:
		if another or _quick_at < 0:
			var before := _quick_at
			while _quick_at == before or _quick_at < 0:
				_quick_at = randi_range(0, racks.size() - 1)
	elif another or _quick_at < 0:
		_quick_at += 1
	var puzzle: Dictionary = racks[posmod(_quick_at, racks.size())]
	_new_turn("quick", {"id": "quick", "letters": puzzle.letters, "goal": [], "stars": [], "kind": "quick", "chapter": posmod(_quick_at, 6), "look": posmod(_quick_at, 2), "at": posmod(_quick_at, 5), "of": 5}, puzzle.words, puzzle.bonus)
	turn.message = "Spell words of %d letters or more" % fewest
	go("play")


func _round_seconds() -> float:
	var said: Variant = Variations.rule("round.seconds", 90.0)
	return clampf(float(said), 10.0, 600.0) if (said is float or said is int) and is_finite(said) else 90.0


func restart_rack() -> void:
	if turn.mode == "quick":
		start_quick(false)
		return
	turn.weave.restart()
	turn.erase("warned")
	turn.spelled.clear()
	turn.idle = 0.0
	turn.message = "A fresh start. Tap letters, then Enter"
	turn.tone = Jewel.PEARL
	keep_turn()
	go("play")


func pause() -> void:
	if screen == "play":
		go("pause")
		if turn.mode != "quick":
			keep_turn()


func resume() -> void:
	go("play")


func leave_rack() -> void:
	if turn.mode == "journey":
		keep_turn()
		go("loom", {"chapter": turn.rack.chapter, "at": journey.find(turn.rack)})
	else:
		go("quick" if turn.mode == "quick" else "title")


## A word was entered.
func word_tried(word: String) -> void:
	var weave: Weave = turn.weave
	var had_goal := weave.reached
	var had_stars := weave.stars
	var before := weave.goal().map(func(task: Dictionary) -> Array: return weave.progress(task))
	var said := weave.try_word(word)
	var good: bool = said.kind in ["found", "link", "bonus"]
	if not good:
		sounds.play("no")
		page.refresh()
		page.tell(said.text, Play.WARN)
		Variations.emit_event("word.refused", {"word": word.to_lower()})
		return
	turn.idle = 0.0
	var words: String = said.text
	var tone := Play.GOOD
	var tune := "long" if word.length() >= 6 else "found"
	if said.kind == "bonus":
		tune = "bonus"
		if turn.mode != "quick" and store.wind():
			words += ". Spool full: 1 more hint"
	else:
		for i in before.size():
			var task: Dictionary = weave.goal()[i]
			var now := weave.progress(task)
			if now[0] > before[i][0] and now[0] >= now[1] and before.size() > 1:
				words += ". One goal done"
				break
	for i in weave.star_tasks().size():
		if weave.stars & ~had_stars & (1 << i) and weave.star_tasks()[i].k != "nohint":
			words = "%s. A star!" % said.text
			tune = "goal"
	if weave.reached and not had_goal:
		words = "Goal met! Finish now, or stay for the stars"
		tune = "goal"
		tone = tint.accent
	sounds.play(tune, 1.0 if tune == "goal" else 0.94 + minf(weave.found.size(), 12) * 0.012)
	if said.points > 0:
		Variations.emit_event("word.found", {"word": word.to_lower(), "score": weave.score})
	if turn.mode == "quick" and weave.found.size() == weave.targets.size():
		_end_quick()
		return
	page.refresh(false, word.to_lower())
	page.tell(words, tone)
	if turn.mode != "quick":
		keep_turn()


func finish_rack() -> void:
	var weave: Weave = turn.weave
	if not weave.reached or turn.mode == "quick":
		return
	var with := {}
	if turn.mode == "journey":
		var kept: Dictionary = store.rack(turn.rack.id)
		var first: bool = not kept.done
		kept.done = true
		kept.stars |= weave.stars
		kept.best = maxi(kept.best, weave.score)
		kept.cloth = Play.threads(weave)
		with = {"opened": first and journey.find(turn.rack) + 1 < journey.size(),
			"closed": first and journey.all(func(rack: Dictionary) -> bool: return rack.chapter != turn.rack.chapter or store.done(rack.id))}
	else:
		store.daily.done = true
		store.daily.stars = int(store.daily.get("stars", 0)) | weave.stars
	keep_turn()
	sounds.play("goal")
	go("result", with)
	Variations.emit_event("round.over", {"found": weave.found.size(), "of": weave.targets.size(), "score": weave.score})
	Variations.emit_event("rack.done", {"rack": str(turn.rack.id), "stars": (weave.stars & 1) + (weave.stars >> 1), "score": weave.score})


func _end_quick() -> void:
	var weave: Weave = turn.weave
	turn.left = 0.0
	var best: bool = weave.score > store.quick.best
	if best:
		store.quick.best = weave.score
		store.quick.words = weave.found.size() + weave.extra.size()
	keep()
	sounds.play("end")
	go("result", {"best": best})
	Variations.emit_event("round.over", {"found": weave.found.size(), "of": weave.targets.size(), "score": weave.score})


# ------------------------------------------------------------------- hints

func _wait() -> float:
	var said: Variant = Variations.rule("hints.wait", 40.0)
	return clampf(float(said), 5.0, 600.0) if (said is float or said is int) and is_finite(said) else 40.0


func hint_is_free() -> bool:
	return store.quick_hints or turn.idle >= _wait()


func hint_wait_left() -> int:
	return maxi(1, ceili(_wait() - turn.idle))


func use_hint() -> void:
	if hint_is_free():
		turn.idle = 0.0
	else:
		store.spool = maxi(0, store.spool - 1)
	Variations.emit_event("hint.used", {"left": store.spool})


# ------------------------------------------------------- what 1.1.0 offered

## Takes the last letter back.
func take_back() -> void:
	if screen == "play":
		page.take_back()


## Tries the word that is spelled.
func submit() -> void:
	if screen == "play":
		page.submit()


# ------------------------------------------------------------ time and input

func _process(delta: float) -> void:
	_age += delta
	if not _armed:
		_armed = _age >= BARRIER and _fingers.is_empty() and not Input.is_anything_pressed()
		return
	if screen != "play" or _away:
		return
	turn.idle += delta
	if turn.mode == "quick":
		turn.left -= delta
		if turn.left <= 0.0:
			_end_quick()
			return
	page.tick()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# A mouse may arrive as a finger twice; one press is one press.
			if _fingers.has(event.index):
				get_viewport().set_input_as_handled()
				return
			_fingers[event.index] = true
		else:
			_fingers.erase(event.index)
	var down: bool = event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton)
	if down and (not _armed or event.is_echo()):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed:
		if screen == "play":
			if page.key(event):
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_back()
		elif screen == "result" and event.keycode in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_words(event)
	elif screen == "play" and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		page.touch(event)


func _scroll_words(event: InputEventKey) -> void:
	var scroll: ScrollContainer = page.get_node("Words")
	var by := int(60 * page.unit) * (1 if event.keycode in [KEY_DOWN, KEY_PAGEDOWN] else -1)
	var before := scroll.scroll_vertical
	scroll.scroll_vertical += by
	if scroll.scroll_vertical != before:
		get_viewport().set_input_as_handled()


func _back() -> void:
	match screen:
		"settings": _leave_settings()
		"pause": resume()
		"loom", "gallery", "quick": _to_title()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_fingers.clear()
		if screen == "play" and not turn.is_empty() and not _away:
			# The tree can't be changed while it hands out notifications, so
			# the clock stops now and the screen follows.
			_away = true
			page.ring.forget_fingers()
			_went_away.call_deferred()


func _went_away() -> void:
	_away = false
	pause()
