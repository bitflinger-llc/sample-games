extends Control
## The game around the lake: which screen is up, what a press does, and what
## an outing leaves behind. The outing itself is outing.gd, the quick one
## classic.gd, what they look like lake.gd, and the words of every screen
## pages.gd.

const Species := preload("species.gd")
const Outing := preload("outing.gd")
const Classic := preload("classic.gd")
const Lake := preload("lake.gd")
const Ui := preload("ui.gd")
const Hud := preload("hud.gd")
const Pages := preload("pages.gd")
const Keep := preload("keep.gd")
const Sounds := preload("sounds.gd")

const LESSON := {"id": "lesson", "name": "The lesson", "water": "shallows", "hours": [8.0, 8.5], "seconds": 0.0, "stock": {"perch": 3, "minnow": 4, "roach": 2}, "twists": ["lesson"], "wants": [{"text": "Perch", "fish": ["perch"], "count": 1}]}
const IDLE := {"id": "idle", "water": "shallows", "hours": [7.4, 7.4], "seconds": 0.0, "stock": {"perch": 3, "roach": 3, "bream": 3, "minnow": 5, "trout": 1, "rudd": 2, "old pike": 1, "tench": 1}}

var points := 0                # of the quick outing
var campaign := {}
var outings: Array = []
var kinds := {}
var rules := {}
var keep := Keep.new()
var sim: Object
var lake: Control
var ui: Control
var hud: Control
var sounds: Node
var pages: RefCounted

var screen := "title"
var plan := {}                 # the outing being fished, or about to be
var choice := {"bait": "worm", "tackle": ""}
var result := {}               # what the last outing came to
var page := 0                  # which water, fish or chapter a screen shows
var seed_number := 0           # 0 for a new lake every time; tests set it

var _finger := -1
var _began := Vector2.ZERO     # where the finger went down: across the lake, and on the screen
var _row_keys: Array[int] = []
var _tint := {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_tint = {"sky": Color("43368a"), "water": Color("24448f"), "deep": Color("17141f"), "boat": Color("f6b93b"), "line": Color("f0ecfa"), "ink": Color("f0ecfa"), "snag": Color("9d94b8")}
	var colours: Variant = Variations.rule("colours")
	if colours is Dictionary:
		for key in colours:
			_tint[key] = Color(str(colours[key]))
	campaign = Variations.rule("campaign", {})
	outings = campaign.get("outings", [])
	_read_rules()
	keep.open(str(campaign.get("id", "reedmere")), rules.tackle, rules.baits)
	if keep.bait != "":
		choice.bait = keep.bait
	choice.tackle = keep.tackle
	var under := CanvasLayer.new()
	under.layer = -1               # under the shared finish
	add_child(under)
	lake = Lake.new()
	lake.tint = _tint
	lake.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	under.add_child(lake)
	hud = Hud.new()
	hud.lake = lake
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(hud)
	ui = Ui.new()
	ui.species = lake.species
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(ui)
	hud.ui = ui
	hud.touch = DisplayServer.is_touchscreen_available()
	sounds = Sounds.new()
	add_child(sounds)
	pages = Pages.new()
	pages.w = self
	resized.connect(_fit)
	_settings_changed(false)
	_fit()
	title()


## What an outing needs from the rules, read again for each outing so a change
## made while playing counts from the next one.
func _read_rules() -> void:
	kinds = Species.all(Variations.rule("fish"))
	var ours := {}
	for kind: Dictionary in Species.first_list():
		ours[kind.name] = true
	var listed: Variant = Variations.rule("fish")
	if listed is Array:
		for kind: Variant in listed:
			if kind is Dictionary and kind.has("name") and not ours.has(str(kind.name)) and not kind.get("legend", false) and int(kind.get("count", 1)) > 0:
				kinds[str(kind.name)].extra = true
	rules = {"moves": Variations.rule("moves", {}), "fights": Variations.rule("fights", {}), "baits": Variations.rule("baits", {}), "tackle": Variations.rule("tackle", {}),
		"twists": Variations.rule("twists", {}), "waters": Variations.rule("waters", {}), "snags": int(Variations.rule("snags", 4)),
		"line_speed": float(Variations.rule("line.speed", 0.55)), "boat_speed": float(Variations.rule("boat.speed", 420.0))}


func _fit() -> void:
	if size.x < 2.0 or size.y < 2.0 or ui == null:
		return
	ui.measure()
	hud.lay_out()
	ui.lay_out()
	lake.fit(ui.px, hud.surface * ui.px, hud.bed * ui.px)
	lake.look_at_boat(true)
	if screen != "play":
		_show()


func _show() -> void:
	var built: Dictionary = pages.build(screen)
	if built.is_empty():
		ui.clear()
	else:
		ui.change(built)


## Goes to a screen, and makes it wait for fresh hands.
func go(name: String) -> void:
	screen = name
	_finger = -1
	_row_keys.clear()
	if sim != null and sim.has_method("let_go"):
		sim.let_go()
	hud.visible = name in ["play", "pause", "choice"]
	lake.hush = not hud.visible
	ui.clear_foot = 0.0
	ui.shade = 0.0 if name == "choice" else 0.45
	if name == "play":
		ui.clear()
	else:
		ui.show_screen(pages.build(name))
	lake.refresh()


func _use(what: Object, water_name: String) -> void:
	sim = what
	lake.sim = what
	hud.sim = what
	lake.set_place(rules.waters.get(water_name, {}))
	lake.fit(ui.px, hud.surface * ui.px, hud.bed * ui.px)
	lake.look_at_boat(true)


func title() -> void:
	if sim == null or str(sim.plan.id) != "idle":
		var idle := Outing.new()
		idle.start(IDLE, kinds, rules, {}, 7)
		_use(idle, "shallows")
		if size.x > size.y:
			idle.boat_x = 800.0
	go("title")


# -------------------------------------------------------------- the campaign

func finished(id: String) -> bool:
	return keep.done.has(id)


## An outing is open when every one before it is done; a side outing, once
## `opens` of the others are.
func is_open(index: int) -> bool:
	var one: Dictionary = outings[index]
	var before := 0
	for i in outings.size():
		if outings[i].get("side", false):
			continue
		if finished(str(outings[i].id)):
			before += 1
		elif i < index and not one.get("side", false):
			return false
	return not one.get("side", false) or before >= int(one.get("opens", 0))


func next_outing() -> int:
	for i in outings.size():
		if not finished(str(outings[i].id)) and not outings[i].get("side", false):
			return i
	return -1


func done_count() -> int:
	var count := 0
	for one: Dictionary in outings:
		if finished(str(one.id)) and not one.get("side", false):
			count += 1
	return count


## The next thing to do, whatever that is.
func carry_on() -> void:
	if not keep.lesson:
		start_lesson()
		return
	if _gift_due():
		go("gift")
		return
	var next := next_outing()
	if next < 0:
		if not keep.ended:
			go("ending")
		else:
			page = 0
			go("list")
		return
	brief(next)


func _gift_due() -> bool:
	var due := 0
	for count: int in campaign.get("tackle_after", []):
		if done_count() >= count:
			due += 1
	return keep.owned.size() < mini(due, rules.tackle.size())


func brief(index: int) -> void:
	plan = outings[index]
	# The water it is on, at its hour, behind the words.
	if str(sim.plan.id) != "idle":
		title()
	sim.hour = float(plan.get("hours", [12.0])[0])
	lake.set_place(rules.waters.get(str(plan.get("water", "")), {}))
	go("brief")


func start_lesson() -> void:
	plan = LESSON
	begin()


func begin() -> void:
	_read_rules()
	var made := Outing.new()
	made.easy = keep.flags.easy or plan.id == "lesson"
	made.taps = keep.flags.taps
	made.deep = (lake.foot_y - lake.top_y) / lake.u
	made.happened.connect(_on_happened)
	var with := choice.duplicate()
	if plan.id == "lesson":
		with = {"bait": "worm", "tackle": ""}
	made.start(plan, kinds, rules, with, seed_number)
	for twist in made.twists:
		if twist.get("touch") != null:
			twist.touch = hud.touch
	_use(made, str(plan.get("water", "shallows")))
	go("play")


func begin_quick() -> void:
	_read_rules()
	points = 0
	plan = {"id": "quick"}
	var made := Classic.new()
	made.deep = (lake.foot_y - lake.top_y) / lake.u
	made.happened.connect(_on_happened)
	made.start(Species.listed(Variations.rule("fish")), seed_number)
	_use(made, "")
	hud.goal = str(keep.best) if keep.best > 0 else ""
	go("play")


func begin_free(water_name: String) -> void:
	var stock := {"shallows": {"minnow": 4, "perch": 3, "roach": 3, "bream": 3, "gudgeon": 3, "rudd": 3}, "creek": {"trout": 3, "grayling": 3, "rudd": 3, "minnow": 3, "roach": 3, "perch": 2}, "reeds": {"tench": 3, "bream": 3, "perch": 4, "roach": 3, "old pike": 1, "rudd": 2}, "pool": {"zander": 3, "eel": 3, "tench": 2, "old pike": 2, "bream": 3, "perch": 2}}
	var hours := {"shallows": [7.0, 16.0], "creek": [8.0, 17.0], "reeds": [15.5, 18.2], "pool": [17.6, 23.0]}
	plan = {"id": "free", "name": str(rules.waters[water_name].name), "water": water_name, "seconds": 0.0, "hours": hours.get(water_name, [12.0, 12.0]), "stock": stock.get(water_name, stock.shallows), "boots": 2, "free": true}
	if water_name == "creek":
		plan.flow = 170.0
		plan.twists = ["current"]
	elif water_name == "reeds":
		plan.weed = 5
		plan.twists = ["weed"]
	plan.merge(campaign.get("free", {}).get(water_name, {}), true)
	begin()


func pause() -> void:
	if screen == "play":
		go("pause")


func resume() -> void:
	if not sim.fight.is_empty() and sim.phase == "choice":
		go("choice")
	else:
		go("play")


func leave() -> void:
	keep.save("%d of %d done" % [done_count(), main_count()])
	# Out of a free trip there is something to look back on.
	if str(sim.plan.id) == "free" and not sim.landed.is_empty():
		_note_result()
		go("result")
	else:
		title()


# ----------------------------------------------------- what an outing leaves

func _on_happened(what: String, info: Dictionary) -> void:
	match what:
		"nibble":
			sounds.play("nibble", randf_range(0.9, 1.1))
		"bite":
			sounds.play("bite")
			lake.splash(sim.hook_x(), 5)
		"early", "late", "snag", "wrong":
			sounds.play("bad")
		"hooked":
			sounds.play("plop")
			Variations.emit_event("fish.hooked", {"kind": str(info.fish.name)})
		"tell", "pike", "heron":
			sounds.play("tell", 1.25 if what == "pike" else 1.0)
		"move":
			if info.move == "jump":
				sounds.play("splash")
				lake.splash(sim.hook_x(), 16)
		"answered":
			sounds.play("good" if info.good else "bad")
		"lost":
			sounds.play(str(info.get("sound", "slip")))
			lake.splash(sim.hook_x(), 8)
			if plan.id != "quick":
				Variations.emit_event("fish.lost", {"kind": str(info.fish.get("name", ""))})
		"landed":
			lake.splash(sim.boat_x, 12)
			var fish: Dictionary = info.fish
			if fish.name == "boot":
				sounds.play("bad")
			else:
				sounds.play("land", clampf(1.2 - float(fish.length) * 0.003, 0.7, 1.15))
				if plan.id != "lesson" and plan.id != "quick":
					info.fish.record = keep.write_down(fish.name, int(fish.cm))
					if plan.id == "free":
						keep.save("Free fishing: %d kinds in the book" % keep.book.size())
			points = sim.points
			Variations.emit_event("fish.landed", {"kind": str(fish.name), "points": int(info.points), "total": sim.points})
		"rival":
			sounds.play("splash", 0.8)
		"choice":
			go("choice")
		"ending":
			sounds.play("win" if info.won else "lose")
		"over":
			_over()


func _over() -> void:
	var count := 0
	if plan.id == "quick":
		count = sim.landed
	else:
		for one: Dictionary in sim.landed:
			if one.name != "boot":
				count += 1
	Variations.emit_event("outing.ended", {"points": sim.points, "landed": count})
	if plan.id == "lesson":
		keep.lesson = true
		keep.save("The lesson is done")
		go("lesson-done")
		return
	if plan.id == "quick":
		sounds.play("win")
		result = {"best": sim.points > keep.best, "was": keep.best}
		keep.best = maxi(keep.best, sim.points)
		keep.save("Quick outing: best %d" % keep.best)
		go("quick-result")
		return
	_note_result()
	var id := str(plan.id)
	if sim.won:
		var entry: Dictionary = keep.done.get(id, {"left": 0, "extra": false})
		result.first = not keep.done.has(id)
		keep.done[id] = {"left": maxi(int(entry.left), int(sim.left)), "extra": bool(entry.extra) or sim.extra_met()}
		keep.tries.erase(id)
		keep.save("%d of %d: %s" % [done_count(), main_count(), str(plan.name)])
	else:
		keep.tries[id] = int(keep.tries.get(id, 0)) + 1
		keep.save("%d of %d done" % [done_count(), main_count()])
	Variations.emit_event("order.ended", {"outing": id, "won": sim.won, "extra": sim.won and sim.extra_met()})
	go("result")


func main_count() -> int:
	return outings.filter(func(one: Dictionary) -> bool: return not one.get("side", false)).size()


func _note_result() -> void:
	var fish := 0
	var longest := {}
	var kg := 0.0
	for one: Dictionary in sim.landed:
		if one.name == "boot":
			continue
		fish += 1
		kg += one.kg
		if longest.is_empty() or one.cm > longest.cm:
			longest = one
	result = {"fish": fish, "longest": longest, "kg": kg, "progress": sim.progress(), "extra": sim.extra_met()}


func keep_fish(yes: bool) -> void:
	if screen != "choice":
		return
	sim.choose(yes)
	go("play")


func take_tackle(id: String) -> void:
	if rules.tackle.has(id) and not id in keep.owned:
		keep.owned.append(id)
		choice.tackle = id
		keep.tackle = id
		keep.save("New tackle: %s" % rules.tackle[id].name)
	carry_on()


func pick_bait(id: String) -> void:
	choice.bait = id
	keep.bait = id
	_show()


func pick_tackle(id: String) -> void:
	choice.tackle = id
	keep.tackle = id
	_show()


func flip(flag: String) -> void:
	keep.flags[flag] = not keep.flags[flag]
	_settings_changed(true)
	_show()


func _settings_changed(save: bool) -> void:
	sounds.on = keep.flags.sound
	lake.motion = 0.15 if keep.flags.calm else 1.0
	if sim != null and sim.get("easy") != null and str(sim.plan.id) != "lesson":
		sim.easy = keep.flags.easy
		sim.taps = keep.flags.taps
	if save:
		keep.save("%d of %d done" % [done_count(), main_count()])


# -------------------------------------------------------------- time, hands

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	ui.tick(delta)
	if sim == null:
		return
	if screen == "play":
		sim.step(delta)
		if screen == "play" and sim.holding and sim.phase in ["fight", "snag"]:
			sounds.reel(delta, 9.0 + 8.0 * (1.0 - float(sim.fight.get("tension", 0.5))))
		hud.queue_redraw()
	elif str(sim.plan.id) == "idle":
		sim._swim(delta)
	if screen != "pause":
		lake.tick(delta)
	lake.look_at_boat(false, delta)
	lake.paint()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and ui != null:
		ui.forget_hands()
		if screen == "play":
			pause()
		elif sim != null and sim.has_method("let_go"):
			sim.let_go()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	ui.note(event)
	if event is InputEventScreenTouch and event.pressed:
		_told_hands(true)
	elif event is InputEventKey and event.pressed and not event.echo:
		_told_hands(false)
	if screen != "play":
		ui.take(event)
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and screen == "pause" and ui.ready_to_press():
			resume()
		return
	if event is InputEventKey:
		if not event.echo:
			_key(event)
	else:
		_touch(event)


## The words on the screen name whichever the player last used.
func _told_hands(touch: bool) -> void:
	if hud.touch != touch:
		hud.touch = touch
		if sim != null:
			for twist in sim.twists:
				if twist.get("touch") != null:
					twist.touch = touch


func _key(event: InputEventKey) -> void:
	var down := event.pressed
	match event.keycode:
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			var way := -1 if event.keycode in [KEY_LEFT, KEY_A] else 1
			_row_keys.erase(way)
			if down:
				_row_keys.append(way)
			sim.row(_row_keys[-1] if not _row_keys.is_empty() else 0)
		KEY_DOWN, KEY_S:
			sim.sink(1 if down else 0)
		KEY_UP, KEY_W:
			sim.sink(-1 if down else 0)
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			sim.main_key(down)
		KEY_R:
			if down:
				sim.reel_in()
		KEY_P, KEY_ESCAPE:
			if down:
				pause()


func _touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if hud.pause_at.has_point(event.position):
				pause()
				return
			if hud.can_reel() and hud.reel_at.has_point(event.position) and sim.suitor.get("mood", "") != "bite":
				sim.reel_in()
				return
			if _finger >= 0:
				return
			_finger = event.index
			var at: Vector2 = lake.unpos(event.position)
			_began = Vector2(at.x, event.position.x)
			sim.press(at.x, at.y)
			lake.finger_line = clampf(at.y, -1.0, 1.0)
		elif event.index == _finger:
			_finger = -1
			lake.finger_line = -1.0
			sim.release()
	elif event is InputEventScreenDrag and event.index == _finger:
		var at: Vector2 = lake.unpos(event.position)
		# Measured from where it went down: the view follows the boat, and a
		# still finger must not chase it across the lake.
		sim.move(_began.x + (event.position.x - _began.y) / lake.u, at.y)
		lake.finger_line = clampf(at.y, -1.0, 1.0)
