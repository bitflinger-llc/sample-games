extends Control
## Everything on the screen: the lane, the list of gardens, the field with its
## seeds and orders, and the cards over them. It draws what the farm says and
## turns touches and keys into work. What is kept is kept here.
##
## Touch a seed, then a plot: an empty plot is planted, a dry one watered, a
## ripe one picked. Drag to do the same job on more plots. Keys: arrows walk
## the field, Enter works a plot, 1 to 9 choose a seed, W waters, P picks,
## space ends the day, Escape opens the menu.

const Art := preload("art.gd")
const Farm := preload("farm.gd")
const Sounds := preload("sounds.gd")

const PART := "seedbed-lane"
const VERSION := 1
## A new screen ignores touches this long, so one tap can't answer two things.
const FRESH := 0.4
const NIGHT := 0.6
const QUICK := "quick"

var farm: Farm                        # the garden being played, or null
var place := ""                       # its id, or QUICK
var screen := "home"                  # home, year, play
var done := {}                        # garden id to {stars: [3 bools], best}
var quick := {"best": 0, "played": 0}
var ask := true
var hand := ""                        # "seed:radish", "tool:trowel"
var note := ""

var _tint := {}
var _sounds: Sounds
var _newer := false                   # the save is from a later version: leave it be
var _hits := []                       # [Rect2, id], in the order drawn
var _spots := {}                      # plot rects by index
var _card := {}                       # {rows, buttons}, empty when closed
var _since := 0.0                     # since the screen or card last changed
var _night := 0.0
var _time := 0.0
var _drawn := 0.0
var _keys := false                    # the last thing used was a key
var _focus := 0
var _cursor := 0
var _finger := -1
var _stroke := ""                     # the job a drag repeats
var _stroked := {}
var _pops := []                       # [words, plot, age]
var _u := 1.0
var _font: Font


func open(kept: Variant) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_paint(Variations.rule("colours"))
	_sounds = Sounds.new()
	add_child(_sounds)
	_read(kept)
	Variations.save_part(PART, _kept)
	resized.connect(queue_redraw)
	Variations.rule_changed.connect(func(key: String, value: Variant) -> void:
		if key == "colours":
			_paint(value))


func _paint(colours: Dictionary) -> void:
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	# What only tells you something sits on a darker plate than what you touch.
	_tint.plate = _tint.back.lerp(_tint.button, 0.3)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	_night = maxf(0.0, _night - delta)
	for pop in _pops:
		pop[2] += delta
	_pops = _pops.filter(func(pop: Array) -> bool: return pop[2] < 1.1)
	# Plants sway slowly: a dozen pictures a second is plenty when all is still.
	if _night > 0.0 or not _pops.is_empty() or _time - _drawn > 0.08:
		_drawn = _time
		queue_redraw()


# --- The gardens -------------------------------------------------------------

func gardens() -> Array:
	return Variations.rule("year.gardens", [])


func words(key: String) -> String:
	return str(Variations.rule("year.words", {}).get(key, ""))


## A garden ready to play: its crops, with any a child added to `crops`.
func garden(id: String) -> Dictionary:
	if id == QUICK:
		return _quick_garden()
	for one in gardens():
		if one.id == id:
			var ready: Dictionary = one.duplicate(true)
			var all: Dictionary = Variations.rule("year.crops").duplicate(true)
			var plain: Dictionary = Variations.rule("crops")
			for name_ in plain:
				if not all.has(name_):
					all[name_] = plain[name_].duplicate(true)
					ready.seeds.append(name_)
			ready.crops = all
			return ready
	return {}


func _quick_garden() -> Dictionary:
	var grid: Array = Variations.rule("field.size")
	var rows := []
	for i in maxi(1, int(grid[1])):
		rows.append(".".repeat(maxi(1, int(grid[0]))))
	return {"id": QUICK, "classic": true, "title": "Quick Season", "season": "", "map": rows, "days": int(Variations.rule("season.days", 12)), "energy": int(Variations.rule("day.energy", 14)), "coins": int(Variations.rule("purse.start", 12))}


func seeds() -> Array:
	return farm.crops().keys() if farm.classic() else farm.garden.seeds


func tools() -> Array:
	if farm.classic():
		return []
	return ["trowel"] + farm.garden.get("tools", {}).keys()


func opened(index: int) -> bool:
	return index == 0 or done.has(gardens()[index - 1].id)


func _start(id: String) -> void:
	var what := garden(id)
	if what.is_empty():
		return
	farm = _new_farm()
	# Coins still rising from the last garden name its plots, not this one's.
	_pops = []
	# The first quick season has the weather it always had, the next another.
	farm.begin(what, int(Variations.rule("seed", 3)) + int(quick.played))
	place = id
	hand = "seed:" + str(seeds()[0])
	_cursor = 0
	note = farm.morning
	_show("play")
	_save()
	if id != QUICK:
		_open_story()


func _new_farm() -> Farm:
	var made := Farm.new()
	made.told.connect(func(event_name: String, payload: Dictionary) -> void:
		Variations.emit_event(event_name, payload))
	return made


func _show(what: String) -> void:
	screen = what
	_card = {}
	_since = 0.0
	# On the list of gardens the keys start at the newest one, after Back.
	_focus = clampi(done.size() + 1, 1, gardens().size()) if what == "year" else 0
	_finger = -1
	queue_redraw()


# --- Cards -------------------------------------------------------------------

## rows: {text, size, bold}, {star, text}, {crop, text}, {line}.
func _open_card(rows: Array, buttons: Array, focus := 0) -> void:
	_card = {"rows": rows, "buttons": buttons}
	_since = 0.0
	_focus = focus
	_finger = -1
	queue_redraw()


func _open_story() -> void:
	var it: Dictionary = farm.garden
	var rows := [{"text": it.title, "size": 26}, {"text": "%s. %d days, %s" % [str(it.season).capitalize(), farm.days, it.who], "size": 14}, {"text": it.get("story", ""), "size": 17}]
	if it.id == gardens()[0].id:
		rows.append({"text": "Touch a seed, then a plot to plant it. Touch it again to water it. Watered plants grow in the night. Touch a ripe one to sell it.", "size": 15, "mark": true})
	rows.append({"text": it.get("new", ""), "size": 15, "mark": true})
	var had: Array = done.get(it.id, {"stars": [false, false, false]}).stars
	rows.append({"star": had[0], "text": "%d coins in the purse at the end" % int(it.goals[0])})
	rows.append({"star": had[1], "text": "Every order filled"})
	rows.append({"star": had[2], "text": "%d coins in the purse at the end" % int(it.goals[1])})
	_open_card(rows, [["Start digging" if farm.day == 1 else "Back to work", "close"]])


func _open_menu() -> void:
	var rows := [{"text": farm.garden.title, "size": 24}, {"text": "Day %d of %d" % [farm.day, farm.days], "size": 15}]
	if Variations.save_slot() > 0 and not _newer:
		rows.append({"text": "Your garden is kept as you go. You can stop at any time.", "size": 14})
	if _keys:
		rows.append({"text": "Keys: arrows and Enter work a plot, 1 to 9 choose, W waters, P picks, space ends the day.", "size": 14})
	var buttons := [["Back to work", "close"]]
	if not farm.classic():
		buttons.append(["The orders and stars", "story"])
	buttons.append(["Start this garden again", "restart"])
	buttons.append(["Ask before a wasteful night: " + ("yes" if ask else "no"), "ask"])
	buttons.append(["Sound: " + ("on" if _sounds.on else "off"), "sound"])
	buttons.append(["Leave for the lane", "home"])
	_open_card(rows, buttons)


func _open_end() -> void:
	var rows := []
	var buttons := []
	var net: int = farm.coins - farm.started
	if farm.classic():
		var best := int(quick.best)
		quick.played = int(quick.played) + 1
		quick.best = maxi(best, farm.coins)
		rows.append({"text": "The season is over", "size": 26})
		rows.append({"text": "%d coins in your purse" % farm.coins + (". Your best yet" if farm.coins > best and best > 0 else ""), "size": 19})
		if best > 0 and farm.coins <= best:
			rows.append({"text": "Your best is %d" % best, "size": 14})
		buttons = [["Another season", "again"], ["Back to the lane", "home"]]
	else:
		var stars: Array[bool] = farm.stars()
		var before: Dictionary = done.get(place, {"stars": [false, false, false], "best": 0})
		var kept: Array = []
		for i in 3:
			kept.append(stars[i] or before.stars[i])
		done[place] = {"stars": kept, "best": maxi(int(before.best), farm.coins)}
		rows.append({"text": farm.garden.title, "size": 26})
		rows.append({"text": farm.garden.get("end", ""), "size": 17})
		rows.append({"star": stars[0], "text": "%d coins in the purse: you have %d" % [int(farm.garden.goals[0]), farm.coins]})
		rows.append({"star": stars[1], "text": "Every order filled"})
		rows.append({"star": stars[2], "text": "%d coins in the purse" % int(farm.garden.goals[1])})
		Variations.emit_event("garden.finished", {"garden": place, "stars": stars.count(true), "coins": farm.coins})
		var index := _index(place)
		if index + 1 < gardens().size():
			buttons.append(["Next: " + str(gardens()[index + 1].title), "go:" + str(gardens()[index + 1].id)])
		else:
			rows.append({"text": words("done"), "size": 15, "mark": true})
		buttons.append(["Play this garden again", "again"])
		buttons.append(["See every garden", "year"])
	for name_ in farm.tally:
		rows.append({"crop": name_, "text": "%d %s, %d coins" % [farm.tally[name_][0], farm.called(name_, farm.tally[name_][0]), farm.tally[name_][1]]})
	var sums := "Thank-yous %d. " % farm.bonus if farm.bonus > 0 else ""
	sums += "Seeds and tools %d. You %s %d." % [farm.spent, "earned" if net >= 0 else "lost", absi(net)]
	var wasted := farm.left_ripe + farm.left_growing
	if wasted > 0:
		sums += " %d left in the ground." % wasted
	if farm.lost > 0:
		sums += " %d lost to birds or frost." % farm.lost
	rows.append({"text": sums, "size": 14})
	_open_card(rows, buttons)
	_sounds.play("done")
	_save()


func _index(id: String) -> int:
	for i in gardens().size():
		if gardens()[i].id == id:
			return i
	return -1


# --- What a press does -------------------------------------------------------

func press(id: String) -> void:
	queue_redraw()
	if id.begins_with("go:"):
		_ask_start(id.trim_prefix("go:"))
		return
	if id.begins_with("sure:"):
		_start(id.trim_prefix("sure:"))
		return
	if id.begins_with("plot:"):
		_cursor = int(id.trim_prefix("plot:"))
		_work(_cursor)
		return
	if id.begins_with("seed:") or id.begins_with("tool:"):
		_choose(id)
		return
	match id:
		"close":
			_card = {}
			_since = 0.0
		"continue": _show("play")
		"year": _show("year")
		"home":
			_show("home")
			_save()
		"menu": _open_menu()
		"story": _open_story()
		"again": _start(place)
		"restart": _open_card([{"text": "Start %s again?" % farm.garden.title, "size": 22}, {"text": "This one, on day %d, will be gone." % farm.day, "size": 16}], [["Keep playing", "close"], ["Start again", "sure:" + place]])
		"ask":
			ask = not ask
			_save()
			_open_menu()
		"sound":
			_sounds.on = not _sounds.on
			_save()
			if screen == "play":
				_open_menu()
		"boots":
			_card = {}
			_since = 0.0
			_say(farm.buy_boots())
			_save()
		"water", "pick": _all(id)
		"sleep": _to_bed()
		"sleep!":
			_card = {}
			_sleep()


func _ask_start(id: String) -> void:
	if farm != null and not farm.over and farm.day > 1:
		_open_card([{"text": "%s is still growing" % farm.garden.title, "size": 22}, {"text": "You are on day %d of %d. Starting another garden gives this one up." % [farm.day, farm.days], "size": 16}], [["Carry on with it", "continue"], ["Give it up", "sure:" + id]])
	else:
		_start(id)


func _choose(id: String) -> void:
	hand = id
	if id == "tool:boots":
		hand = "seed:" + str(seeds()[0])
		if farm.booted():
			note = "You have good boots already"
		else:
			_open_card([{"text": "Good boots", "size": 22}, {"text": "3 more energy, today and every day, for %d coins. You have %d." % [farm.tool_cost("boots"), farm.coins], "size": 16}], [["Not now", "close"], ["Buy them", "boots"]])
	elif id.begins_with("tool:"):
		var name_ := id.trim_prefix("tool:")
		var it: Dictionary = Variations.rule("year.tools", {}).get(name_, {})
		note = "%s%s. %s" % [it.get("name", name_), "" if name_ == "trowel" else ", %d coins" % farm.tool_cost(name_), it.get("say", "")]
	else:
		note = farm.about(id.trim_prefix("seed:"))


func _work(index: int) -> void:
	var out: Dictionary = farm.work(index, hand)
	_say(out)
	if out.did == "":
		return
	if out.has("coins"):
		_pops.append(["+%d" % out.coins, index, 0.0])
	if out.did == "lift":
		# Back to the seeds: a second touch should not pull up a neighbour.
		hand = "seed:" + str(seeds()[0])
	_save()


func _say(out: Dictionary) -> void:
	note = out.say
	_sounds.play({"": "no", "buy": "place", "clear": "plant", "lift": "plant"}.get(out.did, out.did))


## The same job on every plot that wants it, as far as today's energy goes.
func _all(what: String) -> void:
	var count := 0
	var earned := 0
	for i in farm.plots.size():
		var fits: bool = farm.thirsty(i) if what == "water" else farm.ripe(i)
		if not fits or farm.energy <= 0:
			continue
		var out: Dictionary = farm.work(i, "")
		if out.did == "":
			continue
		count += 1
		if out.has("coins"):
			earned += out.coins
			_pops.append(["+%d" % out.coins, i, 0.0])
		if out.did == "order":
			_sounds.play("order")
	if count == 0:
		note = "You are worn out. End the day" if farm.energy <= 0 else ("Nothing is dry" if what == "water" else "Nothing is ripe")
		_sounds.play("no")
		return
	note = "Watered %d" % count if what == "water" else "Picked %d for %d coins" % [count, earned]
	_sounds.play(what)
	_save()


func _to_bed() -> void:
	if _night > 0.0 or farm.over:
		return
	var left: Array[String] = farm.unfinished()
	if ask and not left.is_empty():
		var rows := [{"text": "End the season now?" if farm.day >= farm.days else "End day %d now?" % farm.day, "size": 23}]
		for line in left:
			rows.append({"text": line, "size": 17})
		if farm.energy > 0:
			rows.append({"text": "You have %d energy left." % farm.energy, "size": 15})
		_open_card(rows, [["Keep working", "close"], ["End it anyway", "sleep!"]])
	else:
		_sleep()


func _sleep() -> void:
	farm.sleep()
	_night = NIGHT
	_since = 0.0
	_finger = -1
	if farm.over:
		_open_end()
		return
	note = farm.morning
	_sounds.play("night")
	_save()


# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			_key(event.keycode)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_keys = false
			_touch(event.position, event.index)
		elif event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger and _card.is_empty() and screen == "play":
		for index in _spots:
			if _spots[index].has_point(event.position) and not _stroked.has(index):
				_stroked[index] = true
				if farm.job(index, hand) == _stroke and _stroke != "":
					_cursor = index
					_work(index)


func _touch(at: Vector2, finger: int) -> void:
	if _since < FRESH:
		return
	# The last drawn is on top.
	for i in range(_hits.size() - 1, -1, -1):
		if _hits[i][0].has_point(at):
			var id: String = _hits[i][1]
			if id.begins_with("plot:"):
				var index := int(id.trim_prefix("plot:"))
				_stroke = farm.job(index, hand)
				# Dragging is for the jobs you repeat, not for pulling things up.
				if not _stroke in ["plant", "water", "pick"]:
					_stroke = ""
				_stroked = {index: true}
				_finger = finger
			press(id)
			return


func _key(code: Key) -> void:
	_keys = true
	queue_redraw()
	if _since < FRESH:
		return
	if screen != "play" or not _card.is_empty():
		var count := _hits.size()
		if count == 0:
			return
		match code:
			KEY_DOWN, KEY_RIGHT, KEY_TAB: _focus = (_focus + 1) % count
			KEY_UP, KEY_LEFT: _focus = (_focus + count - 1) % count
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: press(_hits[_focus % count][1])
			KEY_ESCAPE:
				if not _card.is_empty() and not farm.over:
					press("close")
				elif screen == "year":
					press("home")
		return
	match code:
		KEY_LEFT: _step(Vector2i.LEFT)
		KEY_RIGHT: _step(Vector2i.RIGHT)
		KEY_UP: _step(Vector2i.UP)
		KEY_DOWN: _step(Vector2i.DOWN)
		KEY_ENTER, KEY_KP_ENTER, KEY_E: press("plot:%d" % _cursor)
		KEY_SPACE: press("sleep")
		KEY_W: press("water")
		KEY_P: press("pick")
		KEY_ESCAPE: press("menu")
		KEY_TAB:
			var all := _tray()
			press(all[(all.find(hand) + 1) % all.size()])
		_:
			var all := _tray()
			if code >= KEY_1 and code <= KEY_9 and code - KEY_1 < all.size():
				press(all[code - KEY_1])


func _tray() -> Array:
	return seeds().map(func(one: String) -> String: return "seed:" + one) + tools().map(func(one: String) -> String: return "tool:" + one)


func _step(way: Vector2i) -> void:
	var next: int = farm.at(farm.cell(_cursor) + way)
	if next >= 0:
		_cursor = next
		note = farm.look(_cursor, hand)


# --- Keeping it --------------------------------------------------------------

func _save() -> void:
	if _newer or Variations.save_slot() == 0:
		return
	var label := words("title")
	if farm != null and not farm.over:
		label = "%s, day %d" % [farm.garden.title, farm.day]
	elif not done.is_empty():
		label = "%d of %d gardens" % [done.size(), gardens().size()]
	Variations.checkpoint(label)


func _kept() -> Dictionary:
	return {"version": VERSION, "done": done.duplicate(true), "quick": quick.duplicate(), "ask": ask, "sound": _sounds.on, "place": place if farm != null and not farm.over else "", "farm": farm.kept() if farm != null and not farm.over else {}, "hand": hand}


## Takes what makes sense from a save, and leaves the rest.
func _read(kept: Variant) -> void:
	if not kept is Dictionary:
		return
	if not kept.get("version") is int or kept.version > VERSION:
		_newer = true
		return
	if kept.get("done") is Dictionary:
		for one in gardens():
			var was: Variant = kept.done.get(one.id)
			if was is Dictionary and was.get("stars") is Array and was.stars.size() == 3 and was.get("best") is int:
				done[one.id] = {"stars": was.stars.map(func(on: Variant) -> bool: return on is bool and on), "best": maxi(0, was.best)}
	if kept.get("quick") is Dictionary:
		for key in quick:
			if kept.quick.get(key) is int:
				quick[key] = clampi(kept.quick[key], 0, 1000000)
	ask = kept.ask if kept.get("ask") is bool else true
	_sounds.on = kept.sound if kept.get("sound") is bool else true
	if not kept.get("place") is String or kept.place == "":
		return
	var what := garden(kept.place)
	if what.is_empty():
		return
	var again := _new_farm()
	again.begin(what)
	if again.restore(kept.get("farm")):
		farm = again
		_pops = []
		place = kept.place
		note = farm.morning
		hand = "seed:" + str(seeds()[0])
		if kept.get("hand") is String and kept.hand in _tray():
			hand = kept.hand


# --- Drawing -----------------------------------------------------------------

func _draw() -> void:
	_hits = []
	_spots = {}
	var shape := size.x / maxf(size.y, 1.0)
	# A phone held upright is measured against a desk's width, so everything on
	# it has to be drawn far larger. A phone on its side is a little larger too.
	# The height bounds it too, or a tablet would have no room for the field.
	if shape < 1.2:
		_u = minf(size.x / (427.0 if shape < 0.8 else 640.0), size.y / 760.0)
	else:
		_u = minf(size.y / (440.0 if shape > 1.9 else 560.0), size.x / 1000.0)
	match screen:
		"home": _draw_home()
		"year": _draw_year()
		"play": _draw_play()
	if not _card.is_empty():
		_hits = []
		_draw_card()
	if _keys and (screen != "play" or not _card.is_empty()) and not _hits.is_empty():
		draw_rect(_hits[_focus % _hits.size()][0].grow(3 * _u), _tint.ink, false, 4 * _u)
	if _night > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.07, 0.2, 0.85 * _night / NIGHT))


func _tall() -> bool:
	return size.x < size.y * 1.2


## Words in a box, middle high, made smaller until they fit.
func _label(box: Rect2, say: String, big: float, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var letters := roundi(big * _u)
	var wide := _font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	if wide > box.size.x:
		letters = maxi(6, floori(letters * box.size.x / wide))
	# Letters are whole pixels wide, so the sum above can come out a little long.
	while letters > 6 and _font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > box.size.x:
		letters -= 1
	draw_string(_font, Vector2(box.position.x, box.position.y + box.size.y / 2.0 + letters * 0.36), say, align, box.size.x, letters, colour)


func _high(say: String, big: float, wide: float) -> float:
	return _font.get_multiline_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, wide, roundi(big * _u)).y


func _lines(at: Vector2, say: String, big: float, wide: float, colour: Color, most := -1) -> void:
	var letters := roundi(big * _u)
	draw_multiline_string(_font, at + Vector2(0, _font.get_ascent(letters)), say, HORIZONTAL_ALIGNMENT_LEFT, wide, letters, most, colour)


func _box(box: Rect2, colour: Color, edge := Color.TRANSPARENT, thick := 2.0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(roundi(9 * _u))
	if edge.a > 0.0:
		style.border_color = edge
		style.set_border_width_all(maxi(1, roundi(thick * _u)))
	style.anti_aliasing = true
	draw_style_box(style, box)


func _button(box: Rect2, say: String, id: String, main := false, big := 17.0) -> void:
	_box(box, _tint.ink if main else _tint.button)
	_label(box.grow_individual(-8 * _u, 0, -8 * _u, 0), say, big, _tint.button if main else _tint.ink, HORIZONTAL_ALIGNMENT_CENTER)
	_hits.append([box, id])


func _draw_home() -> void:
	var kinds: Array = []
	for one in gardens():
		kinds.append(Variations.rule("year.crops").get(one.seeds[-1], {}))
	var wide := minf(size.x - 40 * _u, 380 * _u)
	var x := (size.x - wide) / 2.0
	var rows := []
	if farm != null and not farm.over:
		rows.append(["Carry on: %s, day %d" % [farm.garden.title, farm.day], "continue"])
	if not gardens().is_empty():
		rows.append([words("year"), "year"])
	rows.append(["Quick Season: %d days%s" % [int(Variations.rule("season.days", 12)), ". Best %d" % int(quick.best) if quick.best > 0 else ""], "go:" + QUICK])
	rows.append(["Sound: " + ("on" if _sounds.on else "off"), "sound"])
	var high := 50 * _u
	var y := size.y - (high + 8 * _u) * rows.size() - 12 * _u
	if not _tall():
		# Side by side, so the lane shows above them.
		y = size.y - high - 14 * _u
		wide = (size.x - 28 * _u - 10 * _u * (rows.size() - 1)) / rows.size()
		x = 14 * _u
	Art.lane(self, Rect2(Vector2.ZERO, size), y - 6 * _u, mini(done.size(), gardens().size()), gardens().size(), _time, kinds, _tint)
	_label(Rect2(0, 14 * _u, size.x, 50 * _u), words("title"), 38, _tint.ink, HORIZONTAL_ALIGNMENT_CENTER)
	for i in rows.size():
		var box := Rect2(x, y + i * (high + 8 * _u), wide, high) if _tall() else Rect2(x + i * (wide + 10 * _u), y, wide, high)
		_button(box, rows[i][0], rows[i][1], i == 0)
	if _newer:
		var box := Rect2((size.x - minf(size.x - 20 * _u, 560 * _u)) / 2.0, 66 * _u, minf(size.x - 20 * _u, 560 * _u), 44 * _u)
		_box(box, _tint.plate)
		_label(box.grow(-8 * _u), "This save is from a newer version. You can play, but nothing will be kept.", 14, _tint.ink, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_year() -> void:
	var pad := 10 * _u
	var all := gardens()
	_button(Rect2(pad, pad, 92 * _u, 46 * _u), "Back", "home")
	_label(Rect2(pad * 2 + 92 * _u, pad, size.x - pad * 3 - 92 * _u, 26 * _u), words("year"), 23, _tint.ink)
	var stars := 0
	for id in done:
		stars += done[id].stars.count(true)
	_label(Rect2(pad * 2 + 92 * _u, pad + 26 * _u, size.x - pad * 3 - 92 * _u, 20 * _u), "%s. %d of %d stars" % [words("year_say"), stars, all.size() * 3], 14, _tint.ink)
	var across := 2 if _tall() else 4
	var rows := ceili(all.size() / float(across))
	var top := pad * 2 + 46 * _u
	var each := Vector2((size.x - pad * (across + 1)) / across, minf((size.y - top - pad * rows) / rows, 190 * _u))
	for i in all.size():
		var one: Dictionary = all[i]
		var box := Rect2(Vector2(pad + (i % across) * (each.x + pad), top + (i / across) * (each.y + pad)), each)
		var free := opened(i)
		_box(box, _tint.button if free else Color(_tint.plate, 0.9))
		draw_rect(Rect2(box.position + Vector2(0, 9 * _u), Vector2(5 * _u, box.size.y - 18 * _u)), Color(Art.season(one.season), 1.0 if free else 0.45))
		var inner := box.grow_individual(-13 * _u, -9 * _u, -9 * _u, -9 * _u)
		_label(Rect2(inner.position, Vector2(inner.size.x, 16 * _u)), str(one.season).capitalize(), 13, Art.season(one.season).lightened(0.25))
		_label(Rect2(inner.position + Vector2(0, 17 * _u), Vector2(inner.size.x, 24 * _u)), one.title, 19, _tint.ink)
		if free:
			var room := inner.size.y - 72 * _u
			var s := minf(room, 60 * _u)
			var list: Array = one.seeds
			var step := minf(s * 0.8, inner.size.x / list.size())
			for n in list.size():
				Art.crop(self, Variations.rule("year.crops").get(list[n], {}), Vector2(inner.position.x + step * (n + 0.5), inner.position.y + 44 * _u + room / 2.0), minf(s, step * 1.35), 1.0, _tint.leaf)
			var was: Dictionary = done.get(one.id, {"stars": [false, false, false], "best": 0})
			for n in 3:
				Art.star(self, Vector2(inner.position.x + (11 + n * 25) * _u, inner.end.y - 11 * _u), 10 * _u, was.stars[n], _tint.ink)
			if was.best > 0:
				_label(Rect2(inner.position.x + 80 * _u, inner.end.y - 22 * _u, inner.size.x - 80 * _u, 22 * _u), "best %d" % was.best, 14, _tint.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			_hits.append([box, "go:" + str(one.id)])
		else:
			_lines(inner.position + Vector2(0, 46 * _u), "Opens after %s" % all[i - 1].title, 14, inner.size.x, Color(_tint.ink, 0.8))


func _draw_play() -> void:
	var pad := 8 * _u
	var full := size.x - pad * 2
	var shown: Array[int] = []
	for i in farm.orders.size():
		if farm.shown(i):
			shown.append(i)
	var names := seeds()
	var tray := tools()
	var menu := Rect2(size.x - pad - 62 * _u, pad, 62 * _u, 42 * _u)
	if _tall():
		_draw_pills(Rect2(pad, pad, menu.position.x - pad * 2, 42 * _u))
		_draw_days(Rect2(pad, pad + 48 * _u, full, 36 * _u))
		var y := pad + 90 * _u
		y = _draw_orders(Rect2(pad, y, full, 30 * _u), shown)
		var across := clampi(names.size(), 1, 2 if names.size() in [2, 4] else 3)
		var rows := ceili(names.size() / float(across))
		var card := minf(60 * _u, size.y * 0.24 / rows)
		var act := Rect2(pad, size.y - pad - 54 * _u, full, 54 * _u)
		var bag := Rect2(pad, act.position.y - pad - (56 * _u if not tray.is_empty() else -pad), full, 56 * _u if not tray.is_empty() else 0.0)
		var seeds_at := Rect2(pad, bag.position.y - pad - rows * (card + pad) + pad, full, rows * (card + pad) - pad)
		var say := Rect2(pad, seeds_at.position.y - pad - 46 * _u, full, 46 * _u)
		_draw_field(Rect2(pad, y + pad * 0.5, full, say.position.y - y - pad * 1.5))
		_draw_note(say)
		_draw_seeds(seeds_at, names, across, card)
		_draw_tools(bag, tray)
		_draw_actions(act)
	else:
		var side := clampf(size.x * 0.36, 300 * _u, 400 * _u)
		var left := size.x - side - pad * 3
		var right := size.x - pad - side
		_draw_pills(Rect2(pad, pad, 268 * _u, 42 * _u))
		_draw_days(Rect2(pad * 2 + 268 * _u, pad + 3 * _u, menu.position.x - pad * 3 - 268 * _u, 36 * _u))
		var y := pad * 2 + 42 * _u
		var say := Rect2(pad, size.y - pad - 46 * _u, left, 46 * _u)
		_draw_field(Rect2(pad, y, left, say.position.y - y - pad))
		_draw_note(say)
		y = _draw_orders(Rect2(right, y, side, 26 * _u), shown)
		var act := Rect2(right, size.y - pad - 54 * _u, side, 54 * _u)
		var bag := Rect2(right, act.position.y - pad - 56 * _u, side, 56 * _u)
		var below := bag.position.y if not tray.is_empty() else act.position.y
		var across := 2 if names.size() <= 4 else 3
		var rows := ceili(names.size() / float(across))
		var card := minf(66 * _u, (below - pad - y - pad * 0.5) / rows - pad)
		_draw_seeds(Rect2(right, below - rows * (card + pad), side, 0), names, across, card)
		_draw_tools(bag, tray)
		_draw_actions(act)
	_button(menu, "Menu", "menu", false, 15)


func _draw_pills(row: Rect2) -> void:
	var each := (row.size.x - 12 * _u) / 3.0
	var words_ := ["Day %d/%d" % [farm.day, farm.days], str(farm.coins), str(farm.energy)]
	for i in 3:
		var box := Rect2(row.position + Vector2(i * (each + 6 * _u), 0), Vector2(each, row.size.y))
		_box(box, _tint.plate)
		var middle := box.position + Vector2(17 * _u, box.size.y / 2.0)
		if i == 1:
			draw_circle(middle, 10 * _u, Jewel.CITRINE.darkened(0.25))
			draw_circle(middle, 7 * _u, Art.GOLD)
			_label(Rect2(box.position + Vector2(32 * _u, 0), Vector2(each - 36 * _u, box.size.y)), words_[i], 21, _tint.ink)
		elif i == 2:
			# A bar as well as a number: how much of the day is left.
			var part := clampf(farm.energy / float(maxi(1, farm.strength)), 0.0, 1.0)
			draw_colored_polygon(PackedVector2Array([middle + Vector2(3, -11) * _u, middle + Vector2(-7, 2) * _u, middle + Vector2(-1, 2) * _u, middle + Vector2(-3, 11) * _u, middle + Vector2(7, -2) * _u, middle + Vector2(1, -2) * _u]), Color("ff9a3d"))
			_label(Rect2(box.position + Vector2(30 * _u, -4 * _u), Vector2(each - 34 * _u, box.size.y)), words_[i], 20, _tint.ink)
			draw_rect(Rect2(box.position + Vector2(30 * _u, box.size.y - 11 * _u), Vector2(each - 38 * _u, 5 * _u)), Color(_tint.ink, 0.2))
			draw_rect(Rect2(box.position + Vector2(30 * _u, box.size.y - 11 * _u), Vector2((each - 38 * _u) * part, 5 * _u)), Color("ff9a3d"))
		else:
			_label(box.grow(-6 * _u), words_[i], 18, _tint.ink, HORIZONTAL_ALIGNMENT_CENTER)


## The season, a box a day: what is known of the weather, and which days an
## order is due.
func _draw_days(row: Rect2) -> void:
	var each := minf(row.size.x / farm.days, 60 * _u)
	var due := {}
	for i in farm.orders.size():
		if farm.shown(i) and farm.orders[i].state == "open":
			due[int(farm.order(i).by)] = true
	for i in farm.days:
		var on_day: int = i + 1
		var box := Rect2(row.position + Vector2(i * each, 0), Vector2(each - 2 * _u, row.size.y))
		var past: bool = on_day < farm.day
		_box(box, Color(_tint.plate, 0.5 if past else 1.0), _tint.ink if on_day == farm.day else Color.TRANSPARENT, 2.5)
		_label(Rect2(box.position + Vector2(0, 1 * _u), Vector2(box.size.x, 14 * _u)), str(on_day), 12, Color(_tint.ink, 0.5 if past else 1.0), HORIZONTAL_ALIGNMENT_CENTER)
		if not past:
			var what: String = farm.forecast(on_day)
			if on_day == farm.day and farm.classic():
				what = ""
			Art.weather(self, what, box.position + Vector2(box.size.x / 2.0, 24 * _u), minf(8 * _u, box.size.x * 0.4))
		if due.has(on_day):
			draw_colored_polygon(PackedVector2Array([box.position + Vector2(box.size.x - 9 * _u, 0), box.position + Vector2(box.size.x, 0), box.position + Vector2(box.size.x, 9 * _u)]), Jewel.RUBY)


func _draw_orders(row: Rect2, shown: Array[int]) -> float:
	var y := row.position.y
	for i in shown:
		var it: Dictionary = farm.order(i)
		var own: Dictionary = farm.orders[i]
		var box := Rect2(row.position.x, y, row.size.x, row.size.y)
		var on: bool = own.state == "open"
		_box(box, _tint.plate.lerp(_tint.leaf, 0.5) if own.state == "done" else Color(_tint.plate, 1.0 if on else 0.6))
		_label(Rect2(box.position + Vector2(7 * _u, 0), Vector2(88 * _u, box.size.y)), it.who, 14, _tint.ink)
		var end := "done, +%d" % int(it.pays) if own.state == "done" else ("too late" if not on else "by day %d, +%d" % [int(it.by), int(it.pays)])
		var tail := 94 * _u
		_label(Rect2(box.end.x - tail - 6 * _u, y, tail, box.size.y), end, 13, _tint.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		if on:
			var x := box.position.x + 100 * _u
			var each: float = (box.end.x - tail - 8 * _u - x) / it.wants.size()
			for name_ in it.wants:
				var s := minf(28 * _u, each * 0.45)
				Art.crop(self, farm.crop(name_), Vector2(x + s / 2.0, y + box.size.y / 2.0), s, 1.0, _tint.leaf)
				_label(Rect2(x + s, y, each - s - 3 * _u, box.size.y), "%d/%d" % [int(own.got.get(name_, 0)), int(it.wants[name_])], 15, _tint.ink)
				x += each
		y += row.size.y + 4 * _u
	return y


func _draw_note(box: Rect2) -> void:
	_box(box, _tint.plate)
	var inner := box.grow_individual(-9 * _u, -3 * _u, -9 * _u, -3 * _u)
	var big := 15.0
	while big > 9.0 and _high(note, big, inner.size.x) > inner.size.y:
		big -= 0.5
	_lines(Vector2(inner.position.x, inner.position.y + maxf(0.0, (inner.size.y - _high(note, big, inner.size.x)) / 2.0)), note, big, inner.size.x, _tint.ink)


func _draw_seeds(row: Rect2, names: Array, across: int, high: float) -> void:
	var pad := 8 * _u
	var wide := (row.size.x - pad * (across - 1)) / across
	for i in names.size():
		var name_: String = names[i]
		var kind: Dictionary = farm.crop(name_)
		var box := Rect2(row.position + Vector2((i % across) * (wide + pad), (i / across) * (high + pad)), Vector2(wide, high))
		var late: bool = not farm.can_ripen(name_)
		var poor: bool = int(kind.get("cost", 0)) > farm.coins
		var mine := hand == "seed:" + name_
		_box(box, _tint.plate if late or poor else _tint.button, _tint.ink if mine else Color.TRANSPARENT, 3.0)
		var s := minf(high * 0.86, wide * 0.36)
		Art.crop(self, kind, box.position + Vector2(s * 0.56, high * 0.5), s, 1.0, _tint.leaf)
		var x := s * 1.08
		var line := Vector2(wide - x - 5 * _u, high * 0.3)
		# The nights it takes, as a moon and a number, across from the cost.
		var tag := Rect2(box.end.x - 33 * _u, box.position.y + high * 0.5 - 9 * _u, 30 * _u, 18 * _u)
		_label(Rect2(box.position + Vector2(x, high * 0.05), line), name_.capitalize(), 16, _tint.ink)
		draw_circle(tag.position + Vector2(7, 9) * _u, 6 * _u, Art.GOLD)
		draw_circle(tag.position + Vector2(10, 7) * _u, 5 * _u, _tint.plate if late or poor else _tint.button)
		_label(Rect2(tag.position + Vector2(15 * _u, 0), Vector2(13 * _u, tag.size.y)), str(farm.takes(name_)), 14, _tint.ink)
		var sells: int = farm.price(name_)
		var fell: bool = sells < int(kind.get("sells", 0))
		_label(Rect2(box.position + Vector2(x, high * 0.35), Vector2(tag.position.x - box.position.x - x, line.y)), "Costs %d" % int(kind.get("cost", 0)), 13.5, Color("ff93ad") if poor else _tint.ink)
		_label(Rect2(box.position + Vector2(x, high * 0.64), line), "Too late" if late else "Sells %d%s" % [sells, " (low)" if fell else ""], 13.5, _tint.ink)
		if _keys and i < 9:
			_label(Rect2(box.position + Vector2(4, 2) * _u, Vector2(12, 14) * _u), str(i + 1), 12, _tint.ink)
		_hits.append([box, "seed:" + name_])


func _draw_tools(row: Rect2, tray: Array) -> void:
	if tray.is_empty():
		return
	var pad := 6 * _u
	var wide := minf((row.size.x - pad * (tray.size() - 1)) / tray.size(), 92 * _u)
	for i in tray.size():
		var name_: String = tray[i]
		var box := Rect2(row.position + Vector2(i * (wide + pad), 0), Vector2(wide, row.size.y))
		var cost: int = farm.tool_cost(name_)
		var off: bool = cost > farm.coins or (name_ == "boots" and farm.booted())
		var mine := hand == "tool:" + name_
		_box(box, _tint.plate if off else _tint.button, _tint.ink if mine else Color.TRANSPARENT, 3.0)
		Art.tool(self, name_, box.position + Vector2(wide * (0.36 if cost > 0 else 0.5), row.size.y * 0.36), minf(row.size.y * 0.6, wide * 0.62))
		if cost > 0:
			_label(Rect2(box.position + Vector2(wide * 0.62, row.size.y * 0.1), Vector2(wide * 0.34, row.size.y * 0.4)), str(cost), 15, Color("ff93ad") if cost > farm.coins else _tint.ink, HORIZONTAL_ALIGNMENT_CENTER)
		var it: Dictionary = Variations.rule("year.tools", {}).get(name_, {})
		_label(Rect2(box.position + Vector2(3 * _u, row.size.y * 0.66), Vector2(wide - 6 * _u, row.size.y * 0.32)), str(it.get("name", name_)), 12.5, _tint.ink, HORIZONTAL_ALIGNMENT_CENTER)
		_hits.append([box, "tool:" + name_])


func _draw_actions(row: Rect2) -> void:
	var dry := 0
	var ready := 0
	for i in farm.plots.size():
		dry += 1 if farm.thirsty(i) else 0
		ready += 1 if farm.ripe(i) else 0
	var pad := 8 * _u
	var wide := (row.size.x - pad * 2) / 3.0
	var both := [["Water", dry, "water"], ["Pick", ready, "pick"]]
	for i in 2:
		var box := Rect2(row.position + Vector2(i * (wide + pad), 0), Vector2(wide, row.size.y))
		var count: int = both[i][1]
		var can := mini(count, farm.energy)
		if count > 0 and can == 0:
			_box(box, Color(_tint.plate, 0.85))
			_label(box, "Worn out", 14, Color(_tint.ink, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
		elif count > 0:
			_button(box, "%s all %d" % [both[i][0], count] if can == count else "%s %d of %d" % [both[i][0], can, count], both[i][2], false, 16)
		else:
			_box(box, Color(_tint.plate, 0.85))
			_label(box, "None dry" if i == 0 else "None ripe", 14, Color(_tint.ink, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_button(Rect2(row.position + Vector2(2 * (wide + pad), 0), Vector2(wide, row.size.y)), "End season" if farm.day >= farm.days else "End day", "sleep", true, 17)


func _draw_field(area: Rect2) -> void:
	var cell := minf(area.size.x / farm.across, area.size.y / farm.down)
	var from := area.position + (area.size - Vector2(cell * farm.across, cell * farm.down)) / 2.0
	for i in farm.plots.size():
		_spots[i] = Rect2(from + Vector2(farm.cell(i)) * cell, Vector2(cell, cell)).grow(-cell * 0.035)
		_hits.append([_spots[i], "plot:%d" % i])
		_draw_ground(i, _spots[i])
	for i in farm.plots.size():
		_draw_plant(i, _spots[i])
	if _keys and _card.is_empty():
		draw_rect(_spots[_cursor], _tint.ink, false, 6 * _u)
		draw_rect(_spots[_cursor].grow(-3 * _u), _tint.back, false, 2.5 * _u)
	for pop in _pops:
		if not _spots.has(pop[1]):
			continue
		var box: Rect2 = _spots[pop[1]]
		box.position.y -= cell * 0.6 * pop[2]
		var fade := clampf(2.2 - pop[2] * 2.0, 0.0, 1.0)
		var letters := roundi(cell * 0.34)
		draw_string_outline(_font, box.position + Vector2(0, cell * 0.45), pop[0], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, letters, roundi(letters * 0.3), Color(_tint.back, fade))
		draw_string(_font, box.position + Vector2(0, cell * 0.45), pop[0], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, letters, Color(Art.GOLD.lightened(0.3), fade))


func _draw_ground(index: int, box: Rect2) -> void:
	var plot: Dictionary = farm.plots[index]
	var s := box.size.x
	var middle := box.get_center()
	match plot.kind:
		"stone":
			Art.oval(self, middle + Vector2(0, s * 0.12), s * 0.36, s * 0.22, Color("6a6190"))
			Art.oval(self, middle + Vector2(-s * 0.06, 0), s * 0.26, s * 0.18, Color("8a81b0"))
		"pond":
			_box(box, Color("1690a6"))
			for i in 2:
				var y := s * (0.35 + 0.3 * i) + sin(_time * 1.4 + index + i) * s * 0.03
				draw_line(box.position + Vector2(s * (0.2 + 0.2 * i), y), box.position + Vector2(s * (0.5 + 0.2 * i), y), Color(1, 1, 1, 0.5), s * 0.035)
		"fence":
			for x in [0.18, 0.5, 0.82]:
				draw_line(box.position + Vector2(x, 0.16) * s, box.position + Vector2(x, 0.9) * s, Art.WOOD, s * 0.1)
			for y in [0.38, 0.66]:
				draw_line(box.position + Vector2(0.02, y) * s, box.position + Vector2(0.98, y) * s, Art.WOOD.lightened(0.18), s * 0.09)
		"weeds":
			_box(box, _tint.soil.lerp(_tint.leaf, 0.45))
			for i in 6:
				var foot := box.position + Vector2(0.2 + (i % 3) * 0.3, 0.5 + (i / 3) * 0.36) * s
				for turn in [-0.5, 0.0, 0.5]:
					Art.leaf(self, foot, foot + Vector2(0, -s * 0.3).rotated(turn), s * 0.03, _tint.leaf.darkened(0.25))
		"locked":
			_box(box, Color(_tint.back, 0.5), Color(_tint.ink, 0.35), 1.5)
			draw_circle(middle - Vector2(s * 0.18, 0), s * 0.11, Jewel.CITRINE.darkened(0.25))
			_label(Rect2(middle - Vector2(0.02, 0.2) * s, Vector2(0.4, 0.4) * s), str(int(farm.garden.get("land", 10))), s * 0.3 / _u, _tint.ink)
		_:
			_box(box, _tint.wet if plot.wet else _tint.soil)
			var line: Color = (_tint.wet if plot.wet else _tint.soil).darkened(0.16)
			for y in [0.24, 0.5, 0.76]:
				draw_line(box.position + Vector2(0.1, y) * s, box.position + Vector2(0.9, y) * s, line, s * 0.035)
			if plot.rich or plot.good > 0:
				for spot in [[0.15, 0.13], [0.5, 0.1], [0.86, 0.15], [0.12, 0.88], [0.88, 0.86]]:
					draw_circle(box.position + Vector2(spot[0], spot[1]) * s, s * 0.035, Art.GOLD)


func _draw_plant(index: int, box: Rect2) -> void:
	var plot: Dictionary = farm.plots[index]
	var s := box.size.x
	var middle := box.get_center()
	if plot.tool != "":
		Art.tool(self, plot.tool, middle, s * 0.95, _time)
	if plot.crop != "":
		var ripe: bool = farm.ripe(index)
		var grown := clampf(plot.age / float(farm.takes(plot.crop)), 0.0, 1.0)
		var lift := absf(sin(_time * 2.4 + index)) * s * 0.03 if ripe else 0.0
		if ripe:
			draw_arc(middle + Vector2(0, s * 0.02), s * 0.44, 0.0, TAU, 28, Art.GOLD, s * 0.045, true)
		Art.crop(self, farm.crop(plot.crop), middle - Vector2(0, lift - s * 0.04), s, grown, _tint.leaf, sin(_time * 1.6 + index * 1.3), 1.0 + 0.22 * plot.swell)
		if not ripe:
			# A stick with the crop's colour, and the nights still to go.
			var stick := box.position + Vector2(0.13, 0.12) * s
			draw_line(stick, stick + Vector2(0, s * 0.2), Art.WOOD, s * 0.03)
			draw_rect(Rect2(stick - Vector2(0.075, 0.05) * s, Vector2(0.15, 0.12) * s), Color(str(farm.crop(plot.crop).get("colour", "ffffff"))))
			var tag := box.position + Vector2(0.84, 0.83) * s
			draw_circle(tag, s * 0.13, Color(_tint.back, 0.92))
			_label(Rect2(tag - Vector2(0.12, 0.12) * s, Vector2(0.24, 0.24) * s), str(farm.takes(plot.crop) - int(plot.age)), s * 0.2 / _u, _tint.ink, HORIZONTAL_ALIGNMENT_CENTER)
		if farm.thirsty(index):
			var spot := box.position + Vector2(0.84, 0.17) * s
			draw_circle(spot, s * 0.13, Color(_tint.back, 0.92))
			Art.drop(self, spot, s * 0.085, Art.WATER)
		if farm.crowded(index):
			var plate := Rect2(box.position + Vector2(0.04, 0.77) * s, Vector2(0.64, 0.2) * s)
			draw_rect(plate, Jewel.RUBY.darkened(0.2))
			_label(plate.grow(-s * 0.02), "crowded", s * 0.16 / _u, Art.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		if farm.crop(plot.crop).get("bees", false) and plot.age >= 2:
			for i in 2:
				var on := middle + Vector2(cos(_time * 1.7 + i * PI), sin(_time * 2.3 + i * 2.0) * 0.5) * s * 0.42 - Vector2(0, s * 0.12)
				Art.oval(self, on, s * 0.045, s * 0.03, Art.GOLD)
				Art.oval(self, on - Vector2(0, s * 0.03), s * 0.03, s * 0.02, Color(1, 1, 1, 0.8))
	if plot.frame:
		draw_rect(box.grow(-s * 0.04), Color(0.8, 0.95, 1.0, 0.18))
		draw_rect(box.grow(-s * 0.04), Color(Art.WHITE, 0.9), false, s * 0.04)
		draw_line(box.position + Vector2(0.12, 0.3) * s, box.position + Vector2(0.3, 0.12) * s, Color(1, 1, 1, 0.8), s * 0.03)


func _draw_card() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(_tint.back, 0.7))
	var kept := _u
	var wide := minf(size.x - 24 * _u, 520 * _u)
	var high := _card_high(wide)
	# Made smaller until all of it is on the screen, buttons and all.
	while high > size.y - 16 * _u and _u > kept * 0.45:
		_u *= 0.96
		wide = minf(size.x - 24 * kept, 560 * kept)
		high = _card_high(wide)
	var box := Rect2((size.x - wide) / 2.0, (size.y - high) / 2.0, wide, high)
	_box(box, _tint.plate, Jewel.AMETHYST, 2.0)
	var pad := 16 * _u
	var y := box.position.y + pad
	var inner := wide - pad * 2
	var x := box.position.x + pad
	for row in _card.rows:
		var tall := _row_high(row, inner)
		if row.has("mark"):
			_box(Rect2(x, y, inner, tall), _tint.plate.lerp(_tint.button, 0.5))
			_lines(Vector2(x + 9 * _u, y + 6 * _u), row.text, row.size, inner - 18 * _u, _tint.ink)
		elif row.has("star"):
			Art.star(self, Vector2(x + 13 * _u, y + tall / 2.0), 11 * _u, row.star, _tint.ink)
			_label(Rect2(x + 32 * _u, y, inner - 32 * _u, tall), row.text, 16, _tint.ink)
		elif row.has("crop"):
			Art.crop(self, farm.crop(row.crop), Vector2(x + 13 * _u, y + tall / 2.0), 28 * _u, 1.0, _tint.leaf)
			_label(Rect2(x + 32 * _u, y, inner - 32 * _u, tall), row.text, 15, _tint.ink)
		else:
			_lines(Vector2(x, y), row.text, row.size, inner, _tint.ink)
		y += tall + 7 * _u
	y += 5 * _u
	for i in _card.buttons.size():
		_button(Rect2(x, y, inner, 46 * _u), _card.buttons[i][0], _card.buttons[i][1], i == 0)
		y += 53 * _u
	_u = kept


func _row_high(row: Dictionary, inner: float) -> float:
	if row.has("mark"):
		return _high(row.text, row.size, inner - 18 * _u) + 12 * _u
	if row.has("star") or row.has("crop"):
		return 26 * _u
	return _high(row.text, row.size, inner)


func _card_high(wide: float) -> float:
	var high := 16 * _u * 2 + 5 * _u - 7 * _u
	for row in _card.rows:
		high += _row_high(row, wide - 32 * _u) + 7 * _u
	return high + 53 * _u * _card.buttons.size()
