extends Node
## Runs the days: which one it is, its goals, what the ranch owns, the cards
## and the save. The hollow tells it what happened with `did`.

const Hollow := preload("hollow.gd")
const Hud := preload("hud.gd")
const Sounds := preload("sounds.gd")
const Season := preload("season.gd")
const SAVE_VERSION := 1
const PART := "mossling-hollow"

var hollow: Hollow
var hud: Hud
var sounds: Sounds
var mode := "title"                    # title, quick or season
## The ranch, all of it that is kept: day (how far the season has come), at
## (the day being played), quiet, purse, total, herd, lands, roofs, beds,
## bought, friend, stars, seen, begun, and what today has come to.
var ranch := {}
var best := {"banked": 0, "herd": 0, "days": 0}
var _day := {}
var _left := 0.0
var _light := 1.0
var _over := false
var _banked := 0
var _storm_wait := -1.0
var _step_time := 0.0
var _spare := 0.0
var _look := 0.0
var _warned := {}
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _can_save := true
var _action := {}
var _cards: Array[Callable] = []       # shown one after another


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Hud.new()
	hud.berries = Variations.rule("berries", {})
	layer.add_child(hud)
	hud.pressed.connect(_pressed)
	sounds = Sounds.new()
	add_child(sounds)
	_restore(Variations.loaded(PART))
	Variations.save_part(PART, _kept)
	_title()


# --- The ranch -----------------------------------------------------------------------------

func _new_ranch() -> Dictionary:
	var herd := []
	for i in int(Variations.rule("season.herd_start", 3)):
		herd.append({"kind": "fern", "eaten": [], "today": false})
	return {"day": 0, "at": 0, "quiet": 0, "purse": 0, "total": 0, "herd": herd, "lands": [], "roofs": [], "beds": {}, "bought": {},
		"friend": false, "stars": {}, "seen": {"fern": true}, "begun": false, "pocket": 0, "basket": {},
		"step": 0, "done": {}, "today": {}, "left": 0.0}


func season() -> Array:
	return Variations.rule("season", [])


func owns(what: String) -> int:
	return int(ranch.get("bought", {}).get(what, 0)) if mode == "season" else 0


func befriended() -> bool:
	return bool(ranch.get("done", {}).get("gift", false))


func banked_today() -> int:
	return int(ranch.get("today", {}).get("bank", 0))


func _day_name() -> String:
	return "Quiet day %d" % (ranch.quiet + 1) if ranch.at >= season().size() else "Day %d: %s" % [ranch.at + 1, _day_at(ranch.at).title]


func _day_at(i: int) -> Dictionary:
	return season()[i] if i < season().size() else Season.quiet_day(ranch.quiet)


# --- Starting --------------------------------------------------------------------------------

func _clear() -> void:
	if hollow != null:
		hollow.queue_free()
	hollow = Hollow.new()
	hollow.game = self
	add_child(hollow)
	move_child(hollow, 0)
	_let_go()
	_over = false
	_action = {}
	_warned = {}
	_cards.clear()


func _title() -> void:
	mode = "title"
	if ranch.get("next", false):
		_next_day()
	_clear()
	hollow.quick = not ranch.begun
	hollow.build(ranch)
	if hollow.quick:
		for i in int(Variations.rule("herd.start", 3)) + 3:
			hollow._hatch(hollow._somewhere("meadow", 3.0))
	else:
		hollow.start_herd(ranch.herd)
	hud.show_play(false, false)
	hud.close()
	Variations.emit_event("world.ready", {"hollow": hollow})
	var name_: String = Variations.layers[-1].name if not Variations.layers.is_empty() else "Mossling Hollow"
	var lines := ["Feed the mosslings, gather the glints they make, and drop them in the well."]
	var buttons := []
	if not season().is_empty():
		if ranch.begun:
			buttons.append(["go", "Carry on: " + _day_name()])
		else:
			buttons.append(["new", "Start the season"])
			lines.append("The season is %d days on your own ranch, saved as you go. One day is a quick game for a score." % season().size())
	buttons.append(["quick", "One day" + (" (best %d)" % best.banked if best.banked > 0 else "")])
	buttons.append(["how", "How to play"])
	if ranch.begun:
		buttons.append(["again", "Start the season over"])
	hud.card(name_, lines, buttons)


func _begin_quick() -> void:
	mode = "quick"
	_day = {}
	_clear()
	hollow.quick = true
	hollow.build({})
	for i in int(Variations.rule("herd.start", 3)):
		hollow._hatch(hollow._somewhere("meadow", 3.0))
	_light = float(Variations.rule("day.seconds", 150.0))
	_left = _light
	_banked = 0
	hud.show_play(true, false)
	hud.show_goal("", [], [])
	hud.show_action("")
	hud.say("Carry berries to the mosslings. Bank their glints at the well before dusk", 7.0)
	Variations.emit_event("world.ready", {"hollow": hollow})


## Starts the day the ranch is at: from its morning, or from where it was left.
func _begin_day(fresh: bool) -> void:
	mode = "season"
	ranch.begun = true
	_day = _day_at(ranch.at)
	_light = float(_day.get("light", 240)) * (1.5 if ranch.get("gentle", false) else 1.0)
	if fresh:
		ranch.step = 0
		ranch.done = {}
		ranch.today = {}
		ranch.left = _light
		for one in ranch.herd:
			one.today = false
	_clear()
	hollow.quick = false
	hollow.day = _day
	hollow.build(ranch)
	hollow.start_herd(ranch.herd)
	hollow._pocket = ranch.pocket
	hollow._basket = ranch.basket.duplicate()
	for kind in hollow._basket:
		if hollow._basket[kind] > 0:
			hollow._hand = kind
	_left = clampf(ranch.left, 5.0, _light)
	ranch.step = clampi(ranch.step, 0, _day.steps.size())
	var home := int(ranch.today.get("home", 0))
	hollow.call_strays(int(_day.get("strays", 0)) - home)
	if "grove" in ranch.lands and not ranch.done.get("tamed", false):
		hollow.call_shy()
	for i in ranch.today.get("happy", []):
		if i is int and i >= 0 and i < hollow._visitors.size():
			hollow._visitors[i].happy = true
	hud.show_play(true, _has_bell())
	_begin_step()
	_show()
	Variations.emit_event("world.ready", {"hollow": hollow})
	Variations.emit_event("day.began", {"day": ranch.at + 1, "id": str(_day.id)})
	if fresh:
		_card_later(func() -> void:
			var lines := [_day.say]
			if _day.has("star"):
				lines.append({"icon": {"shape": "star", "colour": "f6b93b"}, "say": "For a star: " + _lower(_day.star.say)})
			hud.card(_day_name(), lines, [["resume", "Good morning"]]))
	_save()


func _lower(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


## The bell comes with the first day that asks for it.
func _has_bell() -> bool:
	for i in mini(ranch.day, season().size() - 1) + 1:
		for step in season()[i].steps:
			for goal in step.goals:
				if goal.do in ["ring", "gather", "shelter", "warm", "home", "visitors"]:
					return true
	return ranch.day >= season().size()


func _begin_step() -> void:
	_step_time = 0.0
	_storm_wait = -1.0
	hollow.rain(false)
	var storm: Dictionary = _day.get("storm", {})
	if not storm.is_empty() and ranch.step == int(storm.get("step", 0)):
		_storm_wait = float(storm.get("wait", 30))


# --- What happened -----------------------------------------------------------------------------

func _count(what: String, many := 1) -> void:
	ranch.today[what] = int(ranch.today.get(what, 0)) + many


func did(what: String, more := {}) -> void:
	if mode == "title":
		return
	var season_ := mode == "season"
	var kinds: Dictionary = Variations.rule("kinds", {})
	var herd := hollow.herd().size()
	match what:
		"pick":
			sounds.play("pick", 0.95 + randf() * 0.1)
			if season_:
				_count("pick")
		"full":
			_tell("full", "Your basket is full. Take the berries to the mosslings", 6.0)
		"feed":
			sounds.play("feed", 1.25 if more.loved else 1.0)
			if season_:
				_count("feed")
				if more.loved:
					_count("favourite")
					_tell("loved", "It loves that! Its glint will be worth two", 25.0)
			Variations.emit_event("mossling.fed", {"herd": herd})
		"wet":
			_tell("wet", "It won't eat in the rain. Get it under a roof first", 6.0)
		"tame":
			_count("tame")
			hud.say("It ate from your hand. It is one of yours now")
		"split":
			sounds.play("split")
			if season_:
				_count("split")
				var name_ := str(kinds.get(more.kind, {}).get("name", "mossling"))
				if ranch.seen.get(more.kind, false):
					hud.say("A young %s" % name_)
				else:
					ranch.seen[more.kind] = true
					hud.say("A young %s, the first you have seen! %s" % [name_, kinds.get(more.kind, {}).get("way", "")], 8.0)
			else:
				hud.say("A mossling split in two")
			Variations.emit_event("mossling.split", {"herd": herd})
		"left":
			hud.say("The ranch is full, so one %s sets off to see the world" % kinds.get(more.kind, {}).get("name", "mossling"))
		"glint":
			sounds.play("glint", 0.95 + randf() * 0.1)
			if season_:
				_count("glint")
		"bank":
			sounds.play("bank")
			if season_:
				ranch.purse += more.many
				ranch.total += more.many
				_count("bank", more.many)
				hud.say("%d in the well" % more.many, 2.5)
				Variations.emit_event("glints.banked", {"banked": banked_today()})
				_save()
			else:
				_banked += more.many
				hud.say("Banked. The well holds %d" % _banked)
				Variations.emit_event("glints.banked", {"banked": _banked})
		"home":
			_count("home")
			if not ranch.seen.get(more.kind, false):
				ranch.seen[more.kind] = true
			sounds.play("split")
			hud.say("Home safe")
		"dig":
			_count("dig")
		"froze":
			_tell("froze", "One got so cold it rolled into a ball. Stand by it to warm it up", 20.0)
		"thaw":
			_count("thaw")
			sounds.play("split")
		"bird":
			_tell("bird", "There's the magpie!", 12.0)
		"shoo":
			_count("shoo")
			sounds.play("no")
			hud.say("Off it goes")
		"stolen":
			hud.say("The magpie took a glint")
		"out":
			_tell("out", "A lantern has burned out", 5.0)
		"visitor":
			var happy := []
			for i in hollow._visitors.size():
				if hollow._visitors[i].happy:
					happy.append(i)
			ranch.today["happy"] = happy
			sounds.play("done")
			hud.say("%s: just what they came to see" % kinds.get(more.kind, {}).get("name", ""))


## Says something, but not over and over.
func _tell(key: String, text: String, gap: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now > float(_warned.get(key, -999.0)) + gap:
		_warned[key] = now
		hud.say(text)


# --- Goals ---------------------------------------------------------------------------------------

func value(goal: Dictionary) -> int:
	var what := str(goal.do)
	var herd := hollow.herd()
	var kinds := {}
	for m in herd:
		kinds[m.kind] = int(kinds.get(m.kind, 0)) + 1
	if what.begins_with("have:"):
		return int(kinds.get(what.trim_prefix("have:"), 0))
	if what.begins_with("open:"):
		return 1 if what.trim_prefix("open:") in ranch.lands else 0
	match what:
		"herd": return herd.size()
		"kinds": return kinds.size()
		"rare":
			var known: Dictionary = Variations.rule("kinds", {})
			return kinds.keys().filter(func(kind: String) -> bool: return known.get(kind, {}).get("from", []).size() > 2).size()
		"gather": return herd.filter(func(m: Dictionary) -> bool: return m.heat > 0.0 and hollow._flat(m.node.position, Vector3.ZERO) < 5.0).size()
		"fed": return 1 if not herd.is_empty() and herd.all(func(m: Dictionary) -> bool: return m.today) else 0
		"dry": return herd.filter(func(m: Dictionary) -> bool: return m.under).size()
		"lit": return herd.filter(func(m: Dictionary) -> bool: return m.lit).size()
		"visitors": return hollow._visitors.filter(func(v: Dictionary) -> bool: return v.happy).size()
		"build": return ranch.roofs.size()
		"plant": return ranch.beds.size()
		"buy":
			var all := 0
			for id in ranch.bought:
				all += ranch.bought[id]
			return all
	return int(ranch.today.get(what, 0))


func _goals() -> Array:
	return _day.steps[ranch.step].goals if ranch.step < _day.steps.size() else []


func _goal_done(i: int) -> bool:
	return ranch.done.get("%d:%d" % [ranch.step, i], false)


func finished() -> bool:
	return mode == "season" and ranch.step >= _day.steps.size()


func _check_goals(delta: float) -> void:
	_step_time += delta
	if _day.has("star") and not ranch.done.get("star", false) and value(_day.star) >= int(_day.star.n):
		ranch.done["star"] = true
		ranch.stars[str(_day.id)] = true
		sounds.play("done", 1.3)
		hud.say("A star for today: " + _lower(_day.star.say))
	if finished():
		return
	var goals := _goals()
	var all := true
	for i in goals.size():
		if _goal_done(i):
			continue
		var goal: Dictionary = goals[i]
		if goal.do in ["shelter", "warm"]:
			var there := value({"do": "dry" if goal.do == "shelter" else "lit"})
			if there >= int(goal.of) and (goal.do == "warm" or hollow._raining):
				_spare += delta
				if _spare >= 1.0:
					_spare -= 1.0
					_count(goal.do)
		if value(goal) >= int(goal.n):
			ranch.done["%d:%d" % [ranch.step, i]] = true
			sounds.play("done")
			Variations.emit_event("goal.reached", {"day": str(_day.id), "goal": str(goal.do)})
			if goal.do == "gift":
				ranch.friend = true
				ranch.done["gift"] = true
				hud.say("The magpie turns a glint over, and looks at you quite differently")
			if goal.do == "tame":
				ranch.done["tamed"] = true
		else:
			all = false
	if all:
		ranch.step += 1
		_begin_step()
		if finished():
			_day_done()
		_save()


func _day_done() -> void:
	if str(_day.id) != "quiet" and ranch.at == ranch.day:
		ranch.day += 1
	Variations.emit_event("goals.finished", {"day": str(_day.id)})
	var lines := []
	if _day.has("end"):
		lines.append(_day.end)
	lines.append("Everything for today is done. There is light left, if you want more glints%s." % ("" if ranch.done.get("star", false) or not _day.has("star") else ", or the star"))
	_card_later(func() -> void: hud.card("Well done", lines, [["dusk", "End the day"], ["resume", "Stay until dusk"]]))


func _show() -> void:
	if mode == "quick":
		hud.show_status({"left": _left / _light, "words": "%d" % ceili(maxf(_left, 0.0)), "held": hollow._pocket, "purse": _banked, "herd": hollow._herd.size()})
		hud.show_bag({"red": hollow.carried()}, "red", hollow.room())
		return
	hud.show_status({"left": _left / _light, "words": "%d:%02d" % [int(_left) / 60, int(_left) % 60], "held": hollow._pocket, "purse": ranch.purse, "herd": hollow.herd().size(), "night": _day.get("night", false)})
	var counts := {}
	for name_ in hollow.lands:
		if hollow.lands[name_].open:
			var kind := str(hollow.lands[name_].berry)
			counts[kind] = int(hollow._basket.get(kind, 0))
	hud.show_bag(counts, hollow._hand, hollow.room())
	var goals := []
	var list := _goals()
	for i in list.size():
		var goal: Dictionary = list[i]
		var say: String = goal.say
		if goal.do in ["shelter", "warm"]:
			say += " (%d in)" % value({"do": "dry" if goal.do == "shelter" else "lit"})
		goals.append([say, mini(value(goal), int(goal.n)), int(goal.n), _goal_done(i)])
	var tip := ""
	if finished():
		tip = "Today's work is done. End the day at the well, or in the menu."
	else:
		tip = str(_day.steps[ranch.step].get("say", ""))
		if _storm_wait > 0.0:
			tip = "%s in %d. %s" % ["Snow" if _day.storm.get("wind", false) else "Rain", ceili(_storm_wait), tip]
	hud.show_goal(tip, goals, [_day.star.say, value(_day.star), int(_day.star.n), ranch.done.get("star", false)] if _day.has("star") else [])


# --- What can be done here ------------------------------------------------------------------------

func _find_action() -> Dictionary:
	if mode != "season":
		return {}
	var me: Vector3 = hollow._keeper.position
	var near := []
	for name_ in hollow._gates:
		var gate: Node3D = hollow._gates[name_]
		if hollow._flat(me, gate.position) < 3.4:
			near.append({"do": "open", "what": name_, "at": gate.position, "cost": int(hollow.lands[name_].cost), "say": "Open %s" % hollow.lands[name_].name})
	for i in hollow._roofs:
		if not hollow._roofs[i].built and hollow.lands[hollow.land_of(hollow._roofs[i].at)].open and _asks("build") and hollow._flat(me, hollow._roofs[i].at) < 3.0:
			near.append({"do": "roof", "what": i, "at": hollow._roofs[i].at, "cost": int(Variations.rule("cost.roof", 12)), "say": "Put up a roof"})
	var hand: String = hollow._hand
	for i in hollow._beds:
		var at := hollow._spot(hollow._spots.beds[i])
		if hollow._flat(me, at) < 2.1 and int(hollow._basket.get(hand, 0)) > 0 and hollow._beds[i] != hand and _asks("plant"):
			near.append({"do": "plant", "what": i, "at": at, "cost": int(Variations.rule("cost.bed", 4)), "say": ("Plant a %s" if hollow._beds[i] == "" else "Change to %s") % _lower(str(Variations.rule("berries").get(hand, {}).get("name", hand)))})
	if _day.get("night", false) or _day.get("cold", false) or _day.get("lanterns", false):
		for i in hollow._lanterns:
			if hollow._lanterns[i].left < 15.0 and hollow._flat(me, hollow._lanterns[i].at) < 2.1:
				near.append({"do": "light", "what": i, "at": hollow._lanterns[i].at, "cost": int(Variations.rule("cost.lantern", 2)), "say": "Light the lantern"})
	if hollow._nest != null and _day.get("magpie", false) and not befriended() and hollow._flat(me, hollow._nest.position) < 2.4:
		near.append({"do": "gift", "at": hollow._nest.position, "cost": 0, "say": "Leave a glint" if hollow._pocket > 0 else "Bring glints here in your pocket"})
	var found := {}
	for one in near:
		if found.is_empty() or hollow._flat(me, one.at) < hollow._flat(me, found.at):
			found = one
	if found.is_empty() and hollow._flat(me, Vector3.ZERO) < 3.0:
		return {"do": "shop", "cost": 0, "say": "End the day" if finished() else "Spend glints"} if ranch.day > 0 or finished() else {}
	return found


## Whether a day so far has asked for this: things to build turn up with the
## day that explains them.
func _asks(what: String) -> bool:
	for i in mini(ranch.day, season().size() - 1) + 1:
		for step in season()[i].steps:
			for goal in step.goals:
				if goal.do == what:
					return true
	return false


func act() -> void:
	if _action.is_empty() or hud.card_open:
		return
	var cost := int(_action.cost)
	if ranch.purse < cost:
		sounds.play("no")
		hud.say("That takes %d glints from the well, and it holds %d" % [cost, ranch.purse])
		return
	match _action.do:
		"open":
			ranch.lands.append(_action.what)
			hollow.open_land(_action.what)
			hud.say("The gate swings open")
			hud.show_play(true, _has_bell())
		"roof":
			ranch.roofs.append(_action.what)
			hollow.build_roof(_action.what)
		"plant":
			hollow._basket[hollow._hand] -= 1
			ranch.beds[_action.what] = hollow._hand
			hollow.plant(_action.what, hollow._hand)
			hollow.next_hand()
			_count("planted")
		"light":
			hollow.light_lantern(_action.what)
			_count("light")
		"gift":
			if hollow._pocket < 1:
				sounds.play("no")
				return
			hollow._pocket -= 1
			_count("gift")
		"shop":
			if finished():
				_dusk()
			else:
				_shop()
			return
	ranch.purse -= cost
	sounds.play("done" if cost > 0 else "glint")
	_action = {}
	_save()


func bell() -> void:
	if mode != "season" or hud.card_open or not _has_bell():
		return
	var heard := hollow.ring()
	if heard < 0:
		return
	sounds.play("bell")
	_count("ring")
	hud.say("%d %s along" % [heard, "comes" if heard == 1 else "come"] if heard > 0 else "Nobody near enough to hear", 2.5)


func _hand_to(kind: String) -> void:
	if mode != "season":
		return
	if hollow._hand == kind:
		hollow._hand = "none"
		hud.say("Basket closed. Nobody is fed until you choose a berry", 3.0)
	else:
		hollow._hand = kind
	sounds.play("pick")


## Where a goal can be worked on: places, nearest first is up to the caller.
func places_for(goal: Dictionary) -> Array:
	var what := str(goal.do)
	var glints := hollow._glints.map(func(g: Node3D) -> Vector3: return g.position)
	var well := [Vector3.ZERO]
	if what.begins_with("open:"):
		var gate: Node3D = hollow._gates.get(what.trim_prefix("open:"))
		return [gate.position] if gate != null and ranch.purse >= int(hollow.lands[what.trim_prefix("open:")].cost) else []
	match what:
		"pick", "dig": return hollow._bushes.filter(func(b: Dictionary) -> bool: return b.berry.visible and hollow.lands[b.land].open).map(func(b: Dictionary) -> Vector3: return b.at)
		"feed", "fed": return hollow._herd.filter(func(m: Dictionary) -> bool: return m.wild == "" and m.fed <= 0.0 and m.heat > 0.0 and (what == "feed" or not m.today)).map(func(m: Dictionary) -> Vector3: return m.node.position)
		"glint": return glints
		"bank": return well if hollow._pocket > 0 else []
		"gather", "buy": return well
		"home":
			var following := hollow._herd.any(func(m: Dictionary) -> bool: return m.wild == "stray" and m.follow > 0.0)
			if following:
				return well
			# The tracks are the clue; the arrow waits a while before it helps.
			return hollow._herd.filter(func(m: Dictionary) -> bool: return m.wild == "stray").map(func(m: Dictionary) -> Vector3: return m.node.position) if _step_time > 50.0 else []
		"tame": return hollow._herd.filter(func(m: Dictionary) -> bool: return m.wild == "shy").map(func(m: Dictionary) -> Vector3: return m.node.position)
		"build": return hollow._roofs.values().filter(func(r: Dictionary) -> bool: return not r.built and hollow.lands[hollow.land_of(r.at)].open).map(func(r: Dictionary) -> Vector3: return r.at) if ranch.purse >= int(Variations.rule("cost.roof", 12)) else []
		"shelter": return hollow._roofs.values().filter(func(r: Dictionary) -> bool: return r.built).map(func(r: Dictionary) -> Vector3: return r.at)
		"light": return hollow._lanterns.values().filter(func(l: Dictionary) -> bool: return l.left <= 0.0 and hollow.lands[hollow.land_of(l.at)].open).map(func(l: Dictionary) -> Vector3: return l.at)
		"warm": return hollow._lanterns.values().filter(func(l: Dictionary) -> bool: return l.left > 0.0).map(func(l: Dictionary) -> Vector3: return l.at)
		"plant": return hollow._beds.keys().filter(func(i: int) -> bool: return hollow._beds[i] == "" and hollow.lands[hollow.land_of(hollow._spot(hollow._spots.beds[i]))].open).map(func(i: int) -> Vector3: return hollow._spot(hollow._spots.beds[i]))
		"shoo": return [hollow._bird.node.position] if not hollow._bird.is_empty() and hollow._bird.doing in ["coming", "looking"] else []
		"gift": return [hollow._nest.position] if hollow._nest != null and hollow._pocket > 0 else []
		"visitors": return [hollow._spot(hollow._spots.ring)]
		"thaw": return hollow._herd.filter(func(m: Dictionary) -> bool: return m.heat <= 0.0).map(func(m: Dictionary) -> Vector3: return m.node.position)
	return []


func _arrows() -> Array:
	var out := []
	var add := func(at: Vector3, colour: Color, shape: String, pin: bool) -> void:
		out.append({"at": hollow.on_screen(at + Vector3(0, 1.6, 0)), "colour": colour, "shape": shape, "pin": pin})
	if hollow._flat(hollow._keeper.position, Vector3.ZERO) > 5.0:
		add.call(Vector3.ZERO, Color("c9b8ff"), "well", false)
	var glint: Variant = hollow.nearest(hollow._glints.map(func(g: Node3D) -> Vector3: return g.position))
	if glint != null:
		add.call(glint, Color("ffd36b"), "glint", false)
	if mode == "season":
		var goals := _goals()
		for i in goals.size():
			if not _goal_done(i):
				var places := places_for(goals[i])
				var at: Variant = hollow.nearest(places)
				if at != null:
					add.call(at, Color("8fe3a5"), "flag", true)
				break
	return out


# --- Cards ------------------------------------------------------------------------------------------

func _card_later(show: Callable) -> void:
	_cards.append(show)


func _shop() -> void:
	var buttons := []
	for thing in Variations.rule("shop", []):
		var had := owns(thing.id)
		if had < thing.costs.size():
			buttons.append(["buy:" + thing.id, "%s: %d\n%s" % [thing.name, thing.costs[had], thing.say]])
	buttons.append(["back", "Back to the ranch"])
	hud.card("At the well", ["It holds %d glints." % ranch.purse] + ([] if buttons.size() > 1 else ["There is nothing left to buy."]), buttons)


func _buy(id: String) -> void:
	for thing in Variations.rule("shop", []):
		if thing.id == id and owns(id) < thing.costs.size():
			var cost := int(thing.costs[owns(id)])
			if ranch.purse < cost:
				sounds.play("no")
				hud.say("That takes %d glints, and the well holds %d" % [cost, ranch.purse])
				return
			ranch.purse -= cost
			ranch.bought[id] = owns(id) + 1
			if thing.has("at"):
				hollow.decorate(thing)
			sounds.play("done")
			hud.say("%s. %s" % [thing.name, thing.say])
			_save()


func _menu() -> void:
	var buttons := [["resume", "Back to the ranch"]]
	if mode == "season":
		if finished():
			buttons.append(["dusk", "End the day"])
		buttons.append(["book", "Book of mosslings"])
		if ranch.day > 0:
			buttons.append(["days", "Play a day again"])
		buttons.append(["gentle", "Longer days: %s" % ("on" if ranch.get("gentle", false) else "off")])
	buttons.append(["how", "How to play"])
	buttons.append(["sound", "Sound: %s" % ("on" if sounds.on else "off")])
	buttons.append(["title", "Leave" if mode == "season" else "End this day"])
	var stars := 0
	for id in ranch.stars:
		stars += 1
	hud.card("Resting", ["%s. %d stars, %d glints in all." % [_day_name(), stars, ranch.total]] if mode == "season" else ["One day at the hollow."], buttons)


func _how() -> void:
	var lines := [
		"Drag anywhere to walk, or use WASD or the arrow keys. Everything else happens by being near things.",
		"Berries grow on bushes. Carry them to a mossling with an empty dot over it. After a moment it makes a glint. Take glints to the well before dusk.",
		"After three meals a mossling becomes two.",
	]
	if not season().is_empty():
		lines.append("In the season: E or the orange button does what it says. B or the bell calls mosslings. 1 to 4, or a tap, picks the berry you feed, and picking it twice closes the basket. Z zooms, Escape rests.")
		lines.append("If dusk comes before you finish, you get another day at it, and keep everything.")
	hud.card("How to play", lines, [["back", "Back"]])


func _book() -> void:
	var kinds: Dictionary = Variations.rule("kinds", {})
	var berries: Dictionary = Variations.rule("berries", {})
	var lines := ["What a young mossling is depends on its parent's three meals."]
	for kind in kinds:
		var one: Dictionary = kinds[kind]
		if ranch.seen.get(kind, false):
			var from := []
			for berry in one.from:
				from.append(_lower(str(berries.get(berry, {}).get("name", berry))))
			var how := "two of three %s" % _many(from[0]) if from.size() == 2 else ", ".join(from)
			lines.append({"icon": {"shape": "round", "colour": one.colour}, "say": "%s: %s. Loves %s. %s" % [one.name, how, _many(_lower(str(berries.get(one.loves, {}).get("name", one.loves)))), one.way]})
		else:
			lines.append({"icon": {"shape": "round", "colour": "c9bfae"}, "say": "Not seen yet: " + ("three different meals" if one.from.size() > 2 else "two meals the same")})
	hud.card("Book of mosslings", lines, [["back", "Back"]])


func _many(berry: String) -> String:
	return berry.trim_suffix("y") + "ies" if berry.ends_with("y") else berry + "s"


func _days() -> void:
	var buttons := []
	for i in mini(ranch.day + 1, season().size()):
		buttons.append(["day:%d" % i, "%d. %s%s" % [i + 1, season()[i].title, "  ★" if ranch.stars.get(str(season()[i].id), false) else ""]])
	buttons.append(["back", "Back"])
	hud.card("Which day?", ["You keep your ranch as it is now, and today starts over when you come back to it."], buttons)


func _pressed(what: String) -> void:
	sounds.play("pick")
	match what:
		"menu": _menu()
		"zoom": hollow.zoom()
		"bell": bell()
		"act": act()
		"new":
			ranch = _new_ranch()
			_begin_day(true)
		"again": hud.card("Start over?", ["This ranch, its herd and its stars will be gone."], [["title", "Keep my ranch"], ["new", "Start over"]])
		"go": _begin_day(ranch.left <= 0.0)
		"quick": _begin_quick()
		"how": _how()
		"book": _book()
		"days": _days()
		"gentle":
			ranch["gentle"] = not ranch.get("gentle", false)
			var now := float(_day.get("light", 240)) * (1.5 if ranch.gentle else 1.0)
			_left *= now / _light
			_light = now
			_menu()
		"sound":
			sounds.on = not sounds.on
			_menu()
		"title":
			if mode == "season":
				_snap()
				_save()
			_title()
		"dusk": _dusk()
		"next":
			_next_day()
			_begin_day(true)
		"stay":
			ranch.left = _light
			_begin_day(false)
			hud.say("Another day at it. What you had done is done", 6.0)
		"back":
			if mode == "title":
				_title()
			else:
				_menu()
		_:
			if what.begins_with("hand:"):
				_hand_to(what.trim_prefix("hand:"))
			elif what.begins_with("buy:"):
				_buy(what.trim_prefix("buy:"))
			elif what.begins_with("day:"):
				_snap()
				ranch.at = int(what.trim_prefix("day:"))
				_begin_day(true)


## The light has gone: the day is counted, and nothing starts until someone
## presses a button for it.
func _dusk() -> void:
	_over = true
	_let_go()
	sounds.play("done", 0.75)
	if mode == "quick":
		var held: int = hollow._pocket
		var herd: int = hollow._herd.size()
		var better: bool = _banked > int(best.banked)
		best.banked = maxi(best.banked, _banked)
		best.herd = maxi(best.herd, herd)
		best.days += 1
		var lines := ["%d glints banked, from a herd of %d." % [_banked, herd]]
		if held > 0:
			lines.append("%d more were still in your pocket." % held)
		lines.append("Your best day yet." if better else "Your best is %d." % best.banked)
		hud.card("Dusk", lines, [["quick", "A new day"], ["title", "Leave"]])
		Variations.emit_event("day.ended", {"banked": _banked, "herd": herd})
		_save()
		return
	_snap()
	var lines := ["%d glints today, and a herd of %d." % [banked_today(), ranch.herd.size()]]
	if hollow._pocket > 0:
		lines.append("The %d in your pocket will keep until morning." % hollow._pocket)
	Variations.emit_event("day.ended", {"banked": banked_today(), "herd": ranch.herd.size()})
	if finished():
		ranch.left = 0.0
		lines.append({"icon": {"shape": "star", "colour": "f6b93b" if ranch.done.get("star", false) else "d5c9b0"}, "say": ("Star: " if ranch.done.get("star", false) else "No star this time: ") + _lower(str(_day.get("star", {}).get("say", "")))})
		var last: bool = ranch.at == season().size() - 1
		if last:
			var stars := 0
			for id in ranch.stars:
				if id != "quiet":
					stars += 1
			lines.append("That was the season: %d glints, %d kinds and %d stars of %d. The ranch goes on, a quiet day at a time." % [ranch.total, ranch.seen.size(), stars, season().size()])
			Variations.emit_event("season.ended", {"stars": stars, "kinds": ranch.seen.size()})
		# What comes next is settled now, so leaving here loses nothing.
		var buttons := [["next", "Sleep until morning"], ["title", "Leave"]]
		ranch["next"] = true
		hud.card("Dusk", lines, buttons)
	else:
		ranch.left = _light
		lines.append("Not everything got done, so tomorrow is another day at it.")
		hud.card("Dusk", lines, [["stay", "Good morning"], ["title", "Leave"]])
	_save()


# --- Saving -------------------------------------------------------------------------------------------

func _snap() -> void:
	if mode != "season" or hollow == null:
		return
	ranch.herd = hollow.herd().map(func(m: Dictionary) -> Dictionary: return {"kind": m.kind, "eaten": m.eaten.duplicate(), "today": m.today})
	ranch.pocket = hollow._pocket
	ranch.basket = hollow._basket.duplicate()
	# Glints on the grass are picked up for you: a save never loses any.
	for glint in hollow._glints:
		ranch.pocket += int(glint.get_meta("worth", 1))
	ranch.left = 0.0 if ranch.get("next", false) else maxf(_left, 5.0)


func _kept() -> Dictionary:
	return {"version": SAVE_VERSION, "ranch": ranch.duplicate(true), "best": best.duplicate(), "sound": sounds.on}


func _save() -> void:
	if not _can_save:
		return
	if mode == "season" and not _over:
		_snap()
	Variations.checkpoint(_day_name() if ranch.begun else "One day: best %d" % best.banked)


func _int(value_: Variant, low := 0, high := 1000000) -> int:
	return clampi(int(value_), low, high) if value_ is int or (value_ is float and is_finite(value_)) else low


## Takes what makes sense from a save and leaves the rest as new.
func _restore(kept: Variant) -> void:
	ranch = _new_ranch()
	if not kept is Dictionary:
		return
	if _int(kept.get("version")) > SAVE_VERSION:
		_can_save = false              # made by a newer game: never written over
		return
	if kept.get("sound") is bool:
		sounds.on = kept.sound
	var scores: Variant = kept.get("best")
	if scores is Dictionary:
		for key in best:
			best[key] = _int(scores.get(key))
	var old: Variant = kept.get("ranch")
	if not old is Dictionary or not old.get("begun") is bool or not old.begun:
		return
	var days := season().size()
	var kinds: Dictionary = Variations.rule("kinds", {})
	var berries: Dictionary = Variations.rule("berries", {})
	var all: Dictionary = Variations.rule("lands", {})
	ranch.begun = true
	ranch.day = _int(old.get("day"), 0, days)
	ranch.at = _int(old.get("at"), 0, ranch.day)
	for key in ["quiet", "purse", "total", "pocket"]:
		ranch[key] = _int(old.get(key))
	ranch["gentle"] = old.get("gentle") == true
	ranch.friend = old.get("friend") == true
	if old.get("herd") is Array:
		var herd := []
		for one in old.herd.slice(0, 40):
			if one is Dictionary and one.get("kind") is String and kinds.has(one.kind):
				herd.append({"kind": one.kind, "eaten": one.eaten.filter(func(b: Variant) -> bool: return b is String and berries.has(b)).slice(0, 2) if one.get("eaten") is Array else [], "today": one.get("today") == true})
		if herd.size() >= 1:
			ranch.herd = herd
	if old.get("lands") is Array:
		for name_ in old.lands:
			if name_ is String and all.has(name_) and name_ != "meadow" and not name_ in ranch.lands:
				ranch.lands.append(name_)
	var spots: Dictionary = Variations.rule("places", {})
	if old.get("roofs") is Array:
		for i in old.roofs:
			if i is int and i >= 0 and i < spots.get("roofs", []).size() and not i in ranch.roofs:
				ranch.roofs.append(i)
	if old.get("beds") is Dictionary:
		for i in old.beds:
			if i is int and i >= 0 and i < spots.get("beds", []).size() and old.beds[i] is String and berries.has(old.beds[i]):
				ranch.beds[i] = old.beds[i]
	if old.get("bought") is Dictionary:
		for thing in Variations.rule("shop", []):
			var many := _int(old.bought.get(thing.id), 0, thing.costs.size())
			if many > 0:
				ranch.bought[thing.id] = many
	if old.get("basket") is Dictionary:
		for kind in old.basket:
			if kind is String and berries.has(kind):
				ranch.basket[kind] = _int(old.basket[kind], 0, 20)
	for key in ["stars", "seen", "done"]:
		if old.get(key) is Dictionary:
			for id in old[key]:
				if id is String and old[key][id] is bool and (key != "seen" or kinds.has(id)):
					ranch[key][id] = old[key][id]
	if old.get("today") is Dictionary:
		for key in old.today:
			if key is String:
				ranch.today[key] = old.today[key].filter(func(i: Variant) -> bool: return i is int) if old.today[key] is Array else _int(old.today[key])
	ranch.left = clampf(float(old.left), 0.0, 900.0) if (old.get("left") is float or old.get("left") is int) and is_finite(old.left) else 0.0
	ranch.step = _int(old.get("step"), 0, _day_at(ranch.at).steps.size())
	if old.get("next") == true:
		_next_day()


func _next_day() -> void:
	ranch.erase("next")
	if ranch.at >= season().size():
		ranch.quiet += 1
	else:
		ranch.at = ranch.day
	ranch.left = 0.0
	ranch.step = 0
	ranch.done = {}
	ranch.today = {}


# --- Playing --------------------------------------------------------------------------------------------

func _let_go() -> void:
	_stick_touch = -1
	_stick = Vector2.ZERO
	if hud != null:
		hud.stick = []


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and hud != null and is_inside_tree():
		_let_go()
		if mode in ["quick", "season"] and not _over:
			_save()
			if not hud.card_open:
				_menu()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if hud.covers(event.position):
				if event.index > 0 and not hud.card_open:
					hud.tap(event.position)
			elif _stick_touch == -1 and mode != "title" and not _over:
				_stick_touch = event.index
				_stick_from = event.position
				hud.stick = [_stick_from, _stick_from]
		elif event.index == _stick_touch:
			_let_go()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick = ((event.position - _stick_from) / (60.0 * hud.u)).limit_length(1.0)
		if _stick.length() < 0.12:
			_stick = Vector2.ZERO
		hud.stick = [_stick_from, _stick_from + _stick * 60.0 * hud.u]
	elif event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if hud.card_open:
			match code:
				KEY_UP, KEY_LEFT, KEY_W, KEY_A: hud.move_pick(-1)
				KEY_DOWN, KEY_RIGHT, KEY_S, KEY_D, KEY_TAB: hud.move_pick(1)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: hud.press_pick()
				KEY_ESCAPE: hud.press_back()
		elif mode != "title":
			match code:
				KEY_ESCAPE, KEY_M: _menu()
				KEY_E, KEY_ENTER: act()
				KEY_B, KEY_SPACE: bell()
				KEY_Z: hollow.zoom()
				KEY_1, KEY_2, KEY_3, KEY_4:
					var kinds: Array = hud._bag_now.get("counts", {}).keys()
					if code - KEY_1 < kinds.size():
						_hand_to(kinds[code - KEY_1])


func _way() -> Vector2:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	return (keys + _stick).limit_length(1.0)


func _process(delta: float) -> void:
	if hollow == null:
		return
	delta = minf(delta, 0.1)
	if mode == "title":
		hollow.tick(delta, Vector2.ZERO)
		return
	if not hud.card_open and not _cards.is_empty():
		_let_go()
		(_cards.pop_front() as Callable).call()
	if hud.card_open or _over:
		hud.marks = []
		hud.arrows = []
		return
	_left -= delta
	hollow.light_hour(1.0 - _left / _light)
	hollow.tick(delta, _way())
	if mode == "season":
		if _storm_wait > 0.0:
			_storm_wait -= delta
			if _storm_wait <= 0.0:
				hollow.rain(true, _day.storm.get("wind", false))
				hud.say("The snow comes sideways" if _day.storm.get("wind", false) else "Here is the rain")
		_tend_friend(delta)
	hud.marks = hollow.marks()
	# Looking everything over ten times a second is plenty.
	_look += delta
	if _look < 0.1 and _left > 0.0:
		return
	var passed := _look
	_look = 0.0
	if mode == "season":
		_check_goals(passed)
		_action = _find_action()
		hud.show_action("" if _action.is_empty() else str(_action.say) + (": %d" % _action.cost if _action.cost > 0 else ""))
	if _left < 25.0 and hollow._pocket > 0 and not _warned.has("late"):
		_warned["late"] = 1.0
		hud.say("Nearly dusk, and you still hold %d" % hollow._pocket)
	_show()
	hud.arrows = _arrows()
	if _left <= 0.0:
		_dusk()


## Once it is your friend, the magpie leaves a glint by the well now and then.
func _tend_friend(delta: float) -> void:
	if not ranch.friend or _day.get("magpie", false):
		return
	ranch["bird"] = float(ranch.get("bird", 0.0)) + delta
	if ranch.bird > 50.0:
		ranch.bird = 0.0
		if hollow._glints.size() < 12:
			hollow.lay_glint(hollow._step_in(Vector3(3.5, 0, 0).rotated(Vector3.UP, randf() * TAU)), 1)
			_tell("friend", "The magpie has left you something by the well", 120.0)
