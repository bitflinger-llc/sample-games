extends Control
## The game around a flight: which screen is up, what a press does, and what a
## flight leaves behind. The flight itself is flight.gd, what guardians do
## attacks.gd, the journey's skies journey.gd, what it all looks like view.gd,
## and the words of every screen pages.gd.

const Flight := preload("flight.gd")
const View := preload("view.gd")
const Hud := preload("hud.gd")
const Ui := preload("ui.gd")
const Pages := preload("pages.gd")
const Keep := preload("keep.gd")
const Sounds := preload("sounds.gd")
const Journey := preload("journey.gd")

var points: int:
	get: return sim.points if sim != null else 0
var lives: int:
	get: return sim.lives if sim != null else 0
var campaign := {}
var skies: Array = []
var rules := {}
var keep := Keep.new()
var sim: RefCounted
var view: Control
var hud: Control
var ui: Control
var sounds: Node
var pages: RefCounted

var screen := "title"
var plan := {}                 # the sky being flown, or about to be
var result := {}
var page := 0
var level_changed := false     # a game built on this one brought its own level
var game_name := "Skylark Volley"
var seed_number := 0           # 0 for a new flight every time; tests set it

var _finger := -1
var _fingers := {}
var _after := 0.0
var _place := {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var tint := {"sky": Color("17141f"), "star": Color("c9bfff"), "kite": Color("f6b93b"), "shot": Color("f9d280"), "their_shot": Color("e3386b"), "charm": Color("12a87e"), "ink": Color("f0ecfa")}
	var colours: Variant = Variations.rule("colours")
	if colours is Dictionary:
		for key: Variant in colours:
			tint[key] = Color.from_string(str(colours[key]), Color("f0ecfa"))
	campaign = Variations.rule("journey", {})
	skies = campaign.get("skies", [])
	rules = {"more": Variations.rule("raiders.more", {}), "guardians": Variations.rule("guardians", {}), "kites": Variations.rule("kites", {}), "tails": Variations.rule("tails", {}), "shapes": Variations.rule("shapes", {})}
	var own: bool = str(campaign.get("id", "")) != "skylark-volley"
	level_changed = not own and (Variations.rule("flights") != Journey.first_flights() or Variations.rule("raiders") != Journey.first_raiders())
	game_name = str(campaign.get("game", "Skylark Volley"))
	if level_changed:
		for layer: Dictionary in Variations.layers:
			if layer.manifest.get("parent") is String:
				game_name = str(layer.name)
	keep.open(str(campaign.get("id", "skylark-volley")), skies, rules.tails, rules.kites)
	if not rules.kites.has(keep.kite) or not kite_open(keep.kite):
		keep.kite = str(rules.kites.keys()[0]) if not rules.kites.is_empty() else ""
	if keep.worn.size() > slots():
		keep.worn = keep.worn.slice(0, slots())
	var under := CanvasLayer.new()
	under.layer = -1               # under the shared finish
	add_child(under)
	view = View.new()
	view.tint = tint
	view.art.extra = Variations.rule("art", {})
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	under.add_child(view)
	hud = Hud.new()
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(hud)
	ui = Ui.new()
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(ui)
	hud.ui = ui
	hud.at_kite = func() -> Vector2: return view.pos(sim.kite)
	hud.touch = DisplayServer.is_touchscreen_available()
	sounds = Sounds.new()
	add_child(sounds)
	pages = Pages.new()
	pages.w = self
	resized.connect(_fit)
	_settings_changed(false)
	_fit()
	title()


func _exit_tree() -> void:
	Jewel.set_backdrop_hour(Jewel.NIGHT)


func _fit() -> void:
	if size.x < 2.0 or size.y < 2.0 or ui == null:
		return
	ui.measure()
	hud.lay_out()
	view.px = ui.px
	view.area = size
	if view.idle and sim != null:
		_behind()
	view.fit()
	if screen == "play":
		_let_go()
	else:
		_show()


func _show() -> void:
	ui.change(pages.build(screen))


## Goes to a screen, and makes it wait for fresh hands.
func go(name: String) -> void:
	screen = name
	_let_go()
	hud.visible = name in ["play", "pause"]
	view.idle = not name in ["play", "pause", "result", "down", "classic-result"]
	ui.shade = 0.5 if name in ["pause", "result", "down", "classic-result"] else 0.0
	if name == "play":
		ui.clear()
	else:
		ui.show_screen(pages.build(name))


func _let_go() -> void:
	_finger = -1
	if sim != null:
		sim.keys = Vector2.ZERO


# ------------------------------------------------------------------- the journey

func title() -> void:
	_behind()
	go("title")


## The quiet sky behind the menus.
func _behind() -> void:
	var idle := Flight.new()
	idle.start({"id": "idle", "flights": [], "aims": []}, rules, {"kite": keep.kite, "tails": Array(keep.worn)}, size, 7)
	idle.kite = Vector2(idle.W * 0.5, idle.H * 0.8)
	_use(idle, region_of(maxi(next_sky(), 0)))


func _use(flight: RefCounted, region: Dictionary) -> void:
	sim = flight
	sim.send_event = Variations.emit_event
	sim.cue = sounds.play
	hud.sim = flight
	view.ground = str(region.get("ground", "roofs"))
	Jewel.set_backdrop_hour(float(region.get("hour", Jewel.NIGHT)))
	view.use(flight)
	_after = 0.0


func region_of(index: int) -> Dictionary:
	var first := 0
	for region: Dictionary in campaign.get("regions", []):
		first += int(region.skies)
		if index < first:
			return region
	return {}


func done_count() -> int:
	return keep.done.size()


func is_open(index: int) -> bool:
	return index == 0 or keep.done.has(str(skies[index - 1].id)) or keep.done.has(str(skies[index].id))


## The first sky not yet flown, or -1.
func next_sky() -> int:
	for i in skies.size():
		if not keep.done.has(str(skies[i].id)):
			return i
	return -1


func kite_open(id: String) -> bool:
	return rules.kites.has(id) and done_count() >= int(rules.kites[id].get("after", 0))


func slots() -> int:
	return 2 if done_count() >= int(campaign.get("second", 4)) else 1


## The tails to choose from now, or none.
func offer() -> Array:
	var due := 0
	for after: Variant in campaign.get("picks", []):
		due += int(done_count() >= int(after))
	if keep.tails.size() >= due:
		return []
	return rules.tails.keys().filter(func(id: String) -> bool: return not id in keep.tails).slice(0, 3)


func take_tail(id: String) -> void:
	if id in keep.tails or not rules.tails.has(id):
		return
	keep.tails.append(id)
	if keep.worn.size() < slots():
		keep.worn.append(id)
	keep.save("A new tail")
	carry_on()


func wear(id: String) -> void:
	if id in keep.worn:
		keep.worn.erase(id)
	elif id in keep.tails:
		if keep.worn.size() >= slots():
			keep.worn.pop_front()
		# Only one tail can be on the button.
		if rules.tails[id].has("act"):
			keep.worn.assign(keep.worn.filter(func(other: String) -> bool: return not rules.tails[other].has("act")))
		keep.worn.append(id)
	keep.save("Your kite")
	_show()


func pick_kite(id: String) -> void:
	if kite_open(id):
		keep.kite = id
		sim.opts.kite = id
		keep.save("Your kite")
		_show()


## On to whatever is next.
func carry_on() -> void:
	if not offer().is_empty():
		_behind()
		go("pick")
	elif next_sky() >= 0:
		brief(next_sky())
	elif not keep.ended:
		_behind()
		go("ending")
	else:
		title()


func brief(index: int) -> void:
	plan = skies[index]
	page = index
	_behind()
	_use(sim, region_of(index))
	go("brief")


## Whether a lost flight through this sky can be taken up again from its checkpoint.
func can_resume() -> bool:
	return str(keep.place.get("sky", "")) == str(plan.get("id", "-")) and int(keep.place.row) <= (plan.flights as Array).size()


func begin(from_place := false) -> void:
	var from: Dictionary = keep.place.duplicate() if from_place and can_resume() else {}
	var flags: Dictionary = keep.flags
	var flight := Flight.new()
	flight.start(plan, rules, {"kite": keep.kite, "tails": Array(keep.worn), "gentle": flags.gentle, "slow": flags.slow and flags.gentle, "bold": flags.bold}, size, seed_number, from)
	_use(flight, region_of(page))
	_place = from.duplicate()
	hud.ready_in = 0.0
	go("play")


func begin_classic() -> void:
	plan = {"id": "classic", "classic": true, "flights": _classic_flights()}
	var flight := Flight.new()
	flight.start(plan, rules, {}, size, seed_number)
	_use(flight, {})
	hud.ready_in = 0.0
	go("play")


## The timetable as the rule gives it, without lines that make no sense.
func _classic_flights() -> Array:
	var out := []
	var listed: Variant = Variations.rule("flights")
	if listed is Array:
		for row: Variant in listed:
			if row is Array and row.size() >= 4 and (row[0] is int or row[0] is float) and (row[2] is int or row[2] is float) and (row[3] is int or row[3] is float):
				out.append(row)
	return out


func flip(name: String) -> void:
	keep.flags[name] = not keep.flags[name]
	if name == "gentle" and keep.flags.gentle:
		keep.flags.bold = false
	elif name == "bold" and keep.flags.bold:
		keep.flags.gentle = false
	_settings_changed(true)
	_show()


func _settings_changed(save: bool) -> void:
	sounds.on = keep.flags.sound
	view.calm = keep.flags.calm
	if save:
		keep.save("Settings")


func pause() -> void:
	if screen == "play" and not sim.over:
		go("pause")


func resume() -> void:
	hud.ready_in = 0.9
	go("play")


func again() -> void:
	if sim.classic:
		begin_classic()
	else:
		begin()


func leave() -> void:
	title()


## A flight is over: what it came to, kept at once.
func _settle() -> void:
	if sim.classic:
		result = {"was": keep.classic, "best": sim.points > keep.classic}
		if result.best:
			keep.classic = sim.points
			keep.save("Classic flight: %d points" % sim.points)
		go("classic-result")
		return
	var id := str(plan.id)
	if not sim.won:
		keep.tries[id] = int(keep.tries.get(id, 0)) + 1
		keep.save("%s, not yet" % plan.name)
		result = {"why": sim.why}
		Variations.emit_event("sky.ended", {"sky": id, "won": false, "stars": 0})
		go("down")
		return
	var had: Dictionary = keep.done.get(id, {"stars": [], "best": 0, "bold": false})
	var first: bool = not keep.done.has(id)
	var aims: Array = sim.aims()
	var stars: Array = had.stars.duplicate()
	var fresh := []
	for aim: Dictionary in aims:
		if aim.met and not aim.id in stars:
			stars.append(aim.id)
			fresh.append(aim.id)
	result = {"aims": aims, "first": first, "had": had.stars, "fresh": fresh, "was": had.best, "best": sim.points > int(had.best), "stars": stars, "opened": ""}
	var before := done_count()
	keep.done[id] = {"stars": stars, "best": maxi(int(had.best), sim.points), "bold": had.bold or keep.flags.bold}
	keep.tries.erase(id)
	if str(keep.place.get("sky", "")) == id:
		keep.place = {}
	for name: String in rules.kites:
		var after := int(rules.kites[name].get("after", 0))
		if after > before and after <= done_count():
			result.opened = str(rules.kites[name].name)
	result.slot = before < int(campaign.get("second", 4)) and done_count() >= int(campaign.get("second", 4))
	keep.save("%s: %d of %d skies" % [plan.name, done_count(), skies.size()])
	Variations.emit_event("sky.ended", {"sky": id, "won": true, "stars": stars.size()})
	go("result")


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	ui.tick(delta)
	if screen == "play":
		if hud.ready_in > 0.0:
			hud.ready_in -= delta
		elif not sim.over:
			sim.keys = _keys()
			sim.advance(delta)
			if sim.place != _place and not sim.place.is_empty() and not sim.classic:
				_place = sim.place.duplicate()
				keep.place = _place.duplicate()
				keep.place.sky = str(plan.id)
				keep.save("%s, halfway" % plan.name if not _place.boss else "%s, at the guardian" % plan.name)
		if sim.over:
			_after += delta
			if _after > (1.5 if sim.won else 1.1):
				_settle()
	if screen != "pause":
		view.tick(delta)


func _keys() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and ui != null and is_inside_tree():
		ui.forget_hands()
		_fingers.clear()
		_let_go()
		pause()


func _unhandled_input(event: InputEvent) -> void:
	if ui == null:
		return
	ui.note(event)
	if screen != "play":
		if event is InputEventScreenTouch and not event.pressed:
			_fingers.erase(event.index)
		ui.take(event)
		return
	if event is InputEventKey:
		hud.touch = false
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE, KEY_P:
					pause()
				KEY_SPACE, KEY_B:
					if hud.ready_in <= 0.0:
						sim.use_tail()
	elif event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag and event.index == _finger and hud.ready_in <= 0.0:
		# The kite moves as far as the finger does, wherever the finger is.
		sim.pushed(event.relative / view.u * 1.2)


func _touch(event: InputEventScreenTouch) -> void:
	if DisplayServer.is_touchscreen_available():
		hud.touch = true
	if not event.pressed:
		_fingers.erase(event.index)
		if event.index == _finger:
			_finger = -1
		return
	_fingers[event.index] = true
	if hud.pause_at.grow(6.0 * ui.px).has_point(event.position):
		pause()
	elif sim.has_button() and (hud.act_at.grow(6.0 * ui.px).has_point(event.position) or _finger >= 0 and event.index != _finger):
		# The button, or a second finger anywhere.
		if hud.ready_in <= 0.0:
			sim.use_tail()
	elif _finger < 0:
		_finger = event.index
