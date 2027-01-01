extends Control
## The game around the tower: which screen is up, what a press does, and what
## a tower leaves behind. The tower itself is site.gd, what it looks like
## view.gd, and the words of every screen pages.gd.

const Site := preload("site.gd")
const View := preload("view.gd")
const Ui := preload("ui.gd")
const Hud := preload("hud.gd")
const Pages := preload("pages.gd")
const Keep := preload("keep.gd")
const Sounds := preload("sounds.gd")
const MOTIONS := ["steady", "linger", "hesitate", "swing", "feint", "ice", "wind", "any"]

var world: Node3D
var town := {}
var towers: Array = []
var keep := Keep.new()
var site: RefCounted
var view: Node
var ui: Control
var hud: Control
var sounds: Node
var pages: RefCounted
var concert: RefCounted          # a show of the town's own, while it plays

var screen := "title"
var plan := {}                 # the tower being built, or about to be
var result := {}
var page := 0                  # which street a screen shows
var drill := {"motion": 0, "pace": 1}
var seed_number := 0           # 0 for new slabs every time; tests set it
var today := 0                 # the day, as 20261231; tests set it

var _last := 0.016
var _grown := -1               # the tower to see rise in the town
var _in_town := true
var _result_in := 0.0
var _tocked := 0.0
var _gusted := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	town = Variations.rule("town", {})
	towers = town.get("towers", [])
	keep.open(str(town.get("id", "slabwise")))
	view = View.new()
	add_child(view)
	_read_colours()
	view.build(world)
	view.lay_streets(town.get("streets", [{"towers": towers.size()}]).map(func(one: Dictionary) -> int: return int(one.towers)))
	hud = Hud.new()
	hud.yard = self
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(hud)
	ui = Ui.new()
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(ui)
	hud.ui = ui
	hud.touch = DisplayServer.is_touchscreen_available()
	sounds = Sounds.new()
	add_child(sounds)
	pages = Pages.new()
	pages.w = self
	var date := Time.get_date_dict_from_system(true)
	today = int(date.year) * 10000 + int(date.month) * 100 + int(date.day)
	resized.connect(_fit)
	_settings_changed(false)
	_fit()
	title()


func _read_colours() -> void:
	view.colours.clear()
	var listed: Variant = Variations.rule("colours")
	if listed is Array:
		for one: Variant in listed:
			view.colours.append(Color(str(one)))
	if view.colours.is_empty():
		view.colours.append(Jewel.AMETHYST)


func _numbers() -> Array:
	var size: Variant = Variations.rule("slab.size")
	var out := [4.0, 0.6, 4.0]
	if size is Array and size.size() >= 3:
		for i in 3:
			out[i] = clampf(float(size[i]), 0.1, 12.0)
	return out


## The rules a tower of the town is built by. The four old numbers count here
## too, as parts of what they are in Slabwise itself.
func _rules() -> Dictionary:
	var size := _numbers()
	return {"offers": Variations.rule("offers", {}), "twists": Variations.rule("twists", {}),
		"size": Vector3(clampf(size[0] / 4.0, 0.5, 1.3), clampf(size[1], 0.3, 1.2), clampf(size[2] / 4.0, 0.5, 1.3)),
		"speed": clampf(float(Variations.rule("slab.speed", 6.0)) / 6.0, 0.5, 1.6),
		"window": clampf(float(Variations.rule("slab.snap", 0.12)) / 0.12, 0.4, 3.0)}


func _fit() -> void:
	if size.x < 2.0 or size.y < 2.0 or ui == null:
		return
	view.canvas = size
	ui.measure()
	hud.lay_out()
	ui.lay_out()
	if screen != "play":
		_show()
	_look()
	view.snap()


func _show() -> void:
	var built: Dictionary = pages.build(screen)
	if built.is_empty():
		ui.clear()
	else:
		ui.change(built)
	_look()


## Goes to a screen, and makes it wait for fresh hands.
func go(name: String) -> void:
	screen = name
	hud.visible = name in ["play", "pause", "choice"]
	ui.shade = {"pause": 0.45, "settings": 0.3, "yard": 0.3}.get(name, 0.0)
	if name == "play":
		ui.clear()
	else:
		ui.show_screen(pages.build(name))
	_in_town = name in ["title", "town", "brief", "settings", "ending", "classic", "daily", "yard"]
	_look()


## Where the camera is looking on this screen.
func _look() -> void:
	if view == null or ui == null:
		return
	if screen == "show" and concert != null:
		concert.look()
	elif _in_town:
		var street := -1
		if screen == "brief":
			street = street_of(towers.find(plan))
		elif screen == "town":
			street = page
		view.frame_town(ui.gap_at, street)
	elif screen in ["result", "endless-result"]:
		view.frame_tower(site, ui.gap_at.grow(-10.0 * ui.px))
	elif site != null:
		view.frame_play(site, hud.play_at)


# ----------------------------------------------------------------- the town

func built(id: String) -> bool:
	return keep.built.has(id)


func is_open(index: int) -> bool:
	for i in index:
		if not built(str(towers[i].id)):
			return false
	return true


func next_tower() -> int:
	for i in towers.size():
		if not built(str(towers[i].id)):
			return i
	return -1


func built_count() -> int:
	return towers.filter(func(one: Dictionary) -> bool: return built(str(one.id))).size()


func star_count() -> int:
	var count := 0
	for one: Dictionary in towers:
		var bits := int(keep.built.get(str(one.id), {}).get("stars", 0))
		count += (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)
	return count


func street_of(index: int) -> int:
	var streets: Array = town.get("streets", [])
	for i in streets.size():
		index -= int(streets[i].towers)
		if index < 0:
			return i
	return maxi(streets.size() - 1, 0)


func _lay_town() -> void:
	var list := []
	for i in towers.size():
		var id := str(towers[i].id)
		if built(id):
			list.append({"plot": i, "shape": keep.built[id].shape, "stars": keep.built[id].stars})
	view.set_town(list, _grown)
	_grown = -1
	view.mark_plot(next_tower())
	view.set_light(1.0)


func title() -> void:
	plan = {}
	concert = null
	_lay_town()
	go("title")


## The next thing to do, whatever that is.
func carry_on() -> void:
	var next := next_tower()
	if next < 0:
		_lay_town()
		if keep.ended:
			page = 0
			go("town")
		else:
			go("ending")
		return
	brief(next)


func brief(index: int) -> void:
	plan = towers[index]
	_lay_town()
	view.mark_plot(index)
	go("brief")


# --------------------------------------------------------------- the towers

func _begin(new_plan: Dictionary, with: Dictionary, assist: bool) -> void:
	plan = new_plan
	_read_colours()
	if site != null:
		view.forget(site.active)
	site = Site.new()
	site.easy = assist
	site.happened.connect(_on_happened)
	hud.fresh()
	site.start(plan, with, seed_number if seed_number > 0 else int(plan.get("seed", randi() % 1000000 + 1)))
	view.set_tower(site)
	_result_in = 0.0
	_gusted = false
	go("play")
	view.snap()


func begin() -> void:
	_begin(plan, _rules(), keep.flags.easy)


## The old game: endless, its numbers straight from the rules, one miss.
func begin_classic() -> void:
	var size := _numbers()
	var speed := maxf(float(Variations.rule("slab.speed", 6.0)), 0.5)
	var snap := float(Variations.rule("slab.snap", 0.12))
	var made := {"id": "classic", "name": "Classic tower", "endless": true, "old": true, "lives": 1, "wait": 0.0, "base": [size[0], size[2]],
		"storeys": [{"n": 1000000, "speed": speed, "quicken": float(Variations.rule("slab.quicken", 0.25)), "travel": 7.0, "snap": snap}]}
	if keep.flags.fair:
		# As long in time at every speed as the old distance is at the start.
		made.storeys[0].erase("snap")
		made.reach = maxf(snap, 0.001) / speed
	_begin(made, {"size": Vector3(1, size[1], 1)}, false)


## The same slabs for everyone, whatever they do with them: the day is the seed.
func daily_plan() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["slabwise daily", today])
	var kinds := [
		{"speed": 4.8, "from": "any", "say": "From any side"},
		{"speed": 5.0, "jitter": 0.14, "motion": ["linger", "hesitate", "steady"], "motion_any": true, "say": "Uneven steps"},
		{"speed": 4.8, "jitter": 0.14, "kinds": ["stone", "stone", "ice"], "say": "Some of it is ice"},
		{"speed": 5.0, "jitter": 0.12, "wind": {"every": 5.4, "gust": 1.8, "lean": 1.1}, "say": "A windy storey"},
		{"speed": 4.8, "jitter": 0.12, "pair": 3, "say": "Two at once, now and then"},
		{"speed": 5.0, "jitter": 0.12, "kinds": ["stone", "stone", "stone", "lintel"], "say": "Pegs to cover"}]
	var storeys := [{"n": 8, "speed": 4.6, "jitter": 0.12, "say": "One try. How high today?"}]
	for i in 4:
		var one: Dictionary = kinds.pop_at(rng.randi() % kinds.size())
		one.n = 8
		one.speed += i * 0.3
		storeys.append(one)
	storeys.append({"n": 1000000, "speed": 6.0, "quicken": 0.08, "from": "any", "say": "And on, as high as you can"})
	return {"id": "daily", "name": "Daily tower", "endless": true, "daily": true, "lives": 1, "seed": today, "base": [4.0, 4.0], "storeys": storeys}


func begin_daily() -> void:
	var was := seed_number
	seed_number = 0
	_begin(daily_plan(), _rules(), keep.flags.easy)
	seed_number = was


func begin_drill() -> void:
	var kind: String = MOTIONS[drill.motion]
	var one := {"n": 1000000, "speed": [3.6, 4.8, 6.4][drill.pace], "jitter": 0.14, "marks": true, "say": "Nothing counts here. Take your time"}
	match kind:
		"ice":
			one.kinds = ["ice"]
		"wind":
			one.wind = {"every": 5.4, "gust": 1.8, "lean": 1.2}
		"any":
			one.from = "any"
		_:
			one.motion = kind
	_begin({"id": "yard", "name": "Practice yard", "endless": true, "flat": true, "lives": 1000000, "base": [3.6, 3.6], "storeys": [one]}, _rules(), keep.flags.easy)


func again() -> void:
	match str(plan.get("id", "")):
		"classic": begin_classic()
		"daily": begin_daily()
		"yard": begin_drill()
		_: begin()


func from_ledge() -> void:
	view.forget(site.active)
	hud.fresh()
	site.go_back()
	view.set_tower(site)
	_result_in = 0.0
	go("play")
	view.snap()


func pause() -> void:
	if screen == "play":
		go("pause")


func resume() -> void:
	go("choice" if site.phase == "choose" else "play")


func leave() -> void:
	view.forget(site.active)
	site.active.clear()
	title()


func pick(index: int) -> void:
	if screen == "choice":
		site.choose(index)
		go("play")


# ------------------------------------------------------ what a tower leaves

func _on_happened(what: String, info: Dictionary) -> void:
	hud.heard(what, info)
	match what:
		"landed":
			var node: MeshInstance3D = view.landed(info)
			if info.perfect:
				sounds.note(info.row)
				if str(info.get("gift", "")) != "":
					sounds.play("gift")
			else:
				sounds.play("land", 0.92 + 0.16 * randf())
				if info.cut > 0.02:
					sounds.play("cut")
			Variations.emit_event("slab.placed", {"height": int(info.height), "perfect": bool(info.perfect), "slab": node, "world": world})
		"missed":
			view.missed(info)
			sounds.play("crack" if info.how == "cracked" else "miss")
			Variations.emit_event("slab.lost", {"height": site.height, "how": str(info.how)})
		"hand":
			sounds.play("hand")
		"hurt", "unmet":
			sounds.play("out")
		"burst":
			view.burst(info.at, info.colour, float(info.size))
			sounds.play(str(info.get("sound", "boom")), 1.3 - 0.1 * float(info.size))
		"choose":
			go("choice")
		"storey":
			if int(info.index) > 0:
				sounds.play("gift", 0.75)
		"over":
			_over(info.won)


func _over(good: bool) -> void:
	sounds.play("win" if good else "lose")
	Variations.emit_event("tower.done", {"height": site.height})
	var id := str(plan.id)
	result = {"stars": 0, "best": false, "was": 0}
	if id == "classic":
		var which := "fair" if keep.flags.fair else "classic"
		result.was = int(keep.best[which])
		result.best = site.height > result.was
		keep.best[which] = maxi(result.was, site.height)
		keep.save("Classic tower: best %d" % keep.best[which])
	elif id == "daily":
		var same: bool = int(keep.daily.day) == today
		result.was = int(keep.daily.height) if same else 0
		result.best = site.height > result.was
		if result.best or not same:
			keep.daily = {"day": today, "height": maxi(site.height, result.was), "easy": bool(site.easy)}
		keep.save("Daily tower: %d high" % keep.daily.height)
	elif good:
		var bits := 1
		for i in plan.get("stars", []).size():
			if site.star(plan.stars[i]):
				bits |= 2 << i
		result.stars = bits
		result.first = not built(id)
		result.was = int(keep.built.get(id, {}).get("stars", 0))
		# The latest tower stands in the town, unless it earned fewer stars.
		if result.first or _bits(bits) >= _bits(result.was) or str(keep.built[id].shape) == "":
			keep.built[id] = {"shape": Keep.write_shape(site.slabs), "stars": bits | int(result.was)}
			_grown = towers.find(plan)
		else:
			keep.built[id].stars = bits | int(result.was)
		keep.tries.erase(id)
		keep.save("%d of %d: %s" % [built_count(), towers.size(), str(plan.name)])
	else:
		keep.tries[id] = int(keep.tries.get(id, 0)) + 1
		keep.save("%d of %d towers" % [built_count(), towers.size()])
	Variations.emit_event("tower.ended", {"tower": id, "won": good, "height": site.height, "stars": _bits(int(result.stars))})
	_result_in = 1.5 if good else 1.1


func _bits(bits: int) -> int:
	return (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)


func flip(flag: String) -> void:
	keep.flags[flag] = not keep.flags[flag]
	_settings_changed(true)
	_show()


func _settings_changed(save: bool) -> void:
	sounds.on = keep.flags.sound
	view.calm = keep.flags.calm
	Variations.set_rule("look.calm", bool(keep.flags.calm))
	if site != null and not plan.get("old", false):
		site.easy = keep.flags.easy
	if save:
		keep.save("%d of %d towers" % [built_count(), towers.size()])


func begin_show() -> void:
	concert = town.show.new()
	concert.yard = self
	go("show")
	concert.begin()
	_look()
	view.snap()


# -------------------------------------------------------------- time, hands

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_last = delta
	ui.tick(delta)
	if screen == "play" and site != null:
		if site.phase != "over":
			site.run_to(site.t + delta)
			_listen()
		if screen == "play":
			view.draw_site(site, bool(site.storey_plan().get("marks", false)) and site.phase != "over")
			_dim(delta)
			if site.phase == "over":
				# Pull back to see all of it, then the words.
				view.frame_tower(site, hud.play_at)
				if site.won:
					_cheer(delta)
				_result_in -= delta
				if _result_in <= 0.0:
					go("endless-result" if site.endless() else "result")
			else:
				view.frame_play(site, hud.play_at)
			hud.refresh()
	elif screen == "show" and concert != null:
		concert.step(delta)
	view.tick(delta, site if not _in_town else null, screen == "play" and site.phase != "over")


var _cheer_in := 0.0

func _cheer(delta: float) -> void:
	_cheer_in -= delta
	if _cheer_in <= 0.0 and _result_in > 0.3:
		_cheer_in = 0.34
		var top: Vector3 = site.stacks[0].at
		view.burst(top + Vector3(randf_range(-3, 3), randf_range(1.5, 4), randf_range(-3, 3)), view.colour(randi() % 6), 2.0)
		sounds.play("boom", randf_range(0.9, 1.3))


## Night, the lighthouse, and whatever a twist says about the light.
func _dim(delta: float) -> void:
	var now: Dictionary = site.storey_plan()
	var want := 1.0 - float(now.get("dark", 0.0))
	for twist in site.twists:
		want = minf(want, twist.light())
	if site.phase == "over":
		want = 1.0
	view.set_light(move_toward(view._light, want, delta * 1.6))
	var hidden := false
	if now.has("blink") and site.phase == "slide" and not site.easy:
		hidden = fposmod(site.t, float(now.blink)) > float(now.blink) * 0.62
	for slab: Dictionary in site.active:
		if slab.get("node") != null:
			slab.node.transparency = 0.85 if hidden else 0.0


## The wind and the clock are heard before they are felt.
func _listen() -> void:
	var gust: float = site.gust_in(site.t)
	if gust >= 0.0:
		if gust < 0.9 and not _gusted:
			_gusted = true
			sounds.play("gust")
		elif gust > 1.2:
			_gusted = false
	if site.storey_plan().has("beats") and site._beat_at > 0.0 and site.t >= site._beat_at and _tocked != site._beat_at:
		_tocked = site._beat_at
		sounds.play("tock")


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and ui != null:
		ui.forget_hands()
		pause()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	ui.note(event)
	if event is InputEventScreenTouch and event.pressed:
		hud.touch = true
	elif event is InputEventKey and event.pressed and not event.echo:
		hud.touch = false
	if screen != "play":
		if screen == "choice" and event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_P, KEY_ESCAPE]:
				go("pause")
				return
			if event.keycode in [KEY_1, KEY_2, KEY_KP_1, KEY_KP_2] and ui.ready_to_press():
				pick(0 if event.keycode in [KEY_1, KEY_KP_1] else 1)
				return
		ui.take(event)
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and screen == "pause" and ui.ready_to_press():
			resume()
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			_key(event)
	elif event is InputEventScreenTouch and event.pressed:
		if hud.pause_at.grow(4.0 * ui.px).has_point(event.position):
			pause()
		elif hud.hand_shown() and hud.hand_at.has_point(event.position):
			hand()
		else:
			_tap()


func _key(event: InputEventKey) -> void:
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	match event.keycode:
		KEY_P, KEY_ESCAPE:
			pause()
		KEY_H, KEY_S, KEY_L:
			hand()
		KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_TAB, KEY_PRINT, KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE, KEY_BACK:
			pass
		_:
			_tap()


## A tap came somewhere between the last frame and this one, so it counts at
## the middle of the two. That is right on average at any frame rate.
func _tap() -> void:
	if site.phase != "over":
		site.tap(site.t + _last * 0.5)


func hand() -> void:
	for twist in site.twists:
		if not twist.button().is_empty():
			if site.phase != "over":
				twist.press()
			return
	site.use_hand()
