extends RefCounted
## One outing with an order: the boat, the line, the fish, the bite and the
## fight. It draws nothing, reads no clock but the time it is given, and goes
## by small steps of its own, so it plays the same at any frame rate.
##
## Across, everything is in units (the lake is `width` of them). Down, it is in
## parts of the water, 0 at the boat to 1 at the bed; `deep` says how many
## units that is on this screen.

signal happened(what: String, info: Dictionary)

const Species := preload("species.gd")
const TICK := 1.0 / 60.0
const MOUTH := 0.46            # where a fish's mouth is, in parts of its length
const UP := 0.035              # the line counts as up above this

var width := 1600.0
var deep := 600.0
var plan := {}                 # the outing, from the campaign
var kinds := {}                # every kind of fish, by name
var rules := {}                # moves, fights, baits, tackle
var rng := RandomNumberGenerator.new()
var easy := false              # the fight assist
var taps := false              # tap instead of hold
var chatter := true            # hints while the line just waits

var phase := "fish"            # fish, fight, snag, choice, over
var won := false
var why := ""                  # what ended it, in words
var clock := 0.0
var left := 0.0                # seconds of light; -1 when there is no end
var last_light := false
var hour := 12.0

var boat_x := 800.0
var aim_x := 800.0
var d := 0.0                   # the hook
var flow := 0.0                # how far the current carries the hook at the bed, in units
var nudge := 0.0               # anything else that moves the hook aside
var tow := 0.0                 # units a second a giant drags the boat
var fishes: Array[Dictionary] = []
var suitor := {}               # the fish that is looking at the bait
var fight := {}
var twists: Array = []

var bait := "worm"
var tackle := ""
var baits_left := -1
var wants: Array[Dictionary] = []
var basket: Array[Dictionary] = []     # what was kept: {name, cm, kg}
var landed: Array[Dictionary] = []     # everything that reached the boat
var lost := 0
var wrong := 0                 # small ones kept in an outing about sizes
var points := 0

var message := ""
var tone := ""
var message_left := 0.0
var holding := false           # reeling, in a fight
var lean := 0                  # which side of the boat the hand is on, in a fight
var memory := {}               # for twists and giants to share
var twitch := 0.0              # the hook jerks at a nibble

var _finger := false
var _finger_x := 0.0
var _finger_d := 0.0
var _goal_d := -1.0            # tap mode: where the hook is going
var _coming_in := false
var _row := 0
var _was_rowing := false
var _sink := 0
var _sink_for := 0.0
var _still := 0.0
var _stir := 0.0
var _spare := 0.0
var _arrivals: Array[Dictionary] = []
var _told_row := 0.0
var _grace := 0.0
var _ending := -1.0
var _snag_left := 0.0
var _next_id := 0


func start(outing: Dictionary, all_kinds: Dictionary, all_rules: Dictionary, choice: Dictionary, seed_number := 0) -> void:
	plan = outing
	kinds = all_kinds
	rules = all_rules
	if seed_number != 0:
		rng.seed = seed_number
	else:
		rng.randomize()
	bait = str(choice.get("bait", "worm"))
	tackle = str(choice.get("tackle", ""))
	width = float(plan.get("width", 1600.0))
	left = float(plan.get("seconds", 180.0))
	if left <= 0.0:
		left = -1.0
	hour = float((plan.get("hours", [12.0, 12.0]) as Array)[0])
	baits_left = int(plan.get("baits", -1))
	boat_x = width * 0.5
	aim_x = boat_x
	flow = float(plan.get("flow", 0.0))
	for want: Dictionary in plan.get("wants", []):
		var one := want.duplicate(true)
		one.have = 0
		wants.append(one)
	for name: String in plan.get("twists", []):
		var maker: Variant = rules.twists.get(name)
		if maker != null:
			var twist: RefCounted = maker.new()
			twists.append(twist)
	for twist in twists:
		twist.begin(self)
	var stock: Dictionary = plan.get("stock", {})
	for name: String in stock:
		for i in _stock_count(name):
			fishes.append(make_fish(name, rng.randf_range(0.04, 0.96)))
	# Whatever else a game has put in the lake swims here too.
	for name: String in kinds:
		if kinds[name].get("extra", false):
			for i in 2:
				fishes.append(make_fish(name, rng.randf_range(0.04, 0.96)))
	for i in mini(int(plan.get("boots", 0)), int(rules.get("snags", 4))):
		fishes.append(_boot())


func _stock_count(name: String) -> int:
	var entry: Variant = plan.get("stock", {}).get(name, 0)
	return int(entry.n) if entry is Dictionary else int(entry)


func style(kind: Dictionary) -> Dictionary:
	var fights: Dictionary = rules.fights
	var name := str(plan.get("fights", {}).get(str(kind.name), kind.fight))
	return fights.get(name, fights.get("dart", {}))


func gear(key: String, fallback := 1.0) -> float:
	return float(rules.tackle.get(tackle, {}).get(key, fallback))


# ----------------------------------------------------------------- the fish

func make_fish(name: String, across: float) -> Dictionary:
	var kind: Dictionary = kinds[name]
	var entry: Variant = plan.get("stock", {}).get(name, {})
	var home: Array = [0.03, 0.97]
	var band: Array = kind.depth
	if entry is Dictionary:
		home = entry.get("home", home)
		band = entry.get("depth", band)
	var scale := rng.randf_range(0.74, 1.28)
	var need := _least_size(name)
	if need > 0.0:
		# There is always one of the size the order asks for, and in an order
		# about sizes there is always a small one too.
		var good := 0
		var small := 0
		for fish in fishes:
			if fish.name == name:
				if fish.cm >= need:
					good += 1
				else:
					small += 1
		var line := need / (float(kind.length) * float(kind.cm))
		if good < 2:
			scale = rng.randf_range(line * 1.03, maxf(line * 1.2, 1.28))
		elif small < 1 and plan.get("choice", false):
			scale = rng.randf_range(line * 0.76, line * 0.96)
	_next_id += 1
	var fish := {
		"id": _next_id, "name": name, "kind": kind, "scale": scale, "cm": Species.centimetres(kind, scale),
		"length": float(kind.length) * scale,
		"x": lerpf(float(home[0]), float(home[1]), across) * width,
		"d": rng.randf_range(float(band[0]), float(band[1])), "band": band, "home": home,
		"way": 1.0 if rng.randf() < 0.5 else -1.0, "pace": float(kind.speed) * rng.randf_range(0.75, 1.2),
		"beat": rng.randf() * TAU, "mood": "cruise", "t": 0.0, "wary": rng.randf_range(0.0, 1.5), "turn": rng.randf_range(3.0, 9.0), "level": 0.0, "tilt": 0.0,
	}
	fish.level = fish.d
	if str(kind.habit) == "holds":
		fish.post = fish.x
	return fish


func _boot() -> Dictionary:
	_next_id += 1
	return {"id": _next_id, "name": "boot", "kind": {"name": "boot", "length": 40.0, "points": 0, "taste": {}}, "scale": 1.0, "cm": 0, "length": 40.0,
		"x": rng.randf_range(0.05, 0.95) * width, "d": rng.randf_range(0.3, 0.9), "band": [0.3, 0.9], "home": [0.02, 0.98], "way": 1.0 if rng.randf() < 0.5 else -1.0,
		"pace": 25.0, "beat": rng.randf() * TAU, "mood": "cruise", "t": 0.0, "wary": 2.0, "turn": 20.0, "level": 0.6, "tilt": 0.0}


func _least_size(name: String) -> float:
	for want in wants:
		if want.has("cm") and name in want.get("fish", []) and int(want.have) < int(want.count):
			return float(want.cm)
	return 0.0


func hook_x() -> float:
	return boat_x + flow * d * d + nudge


func hook() -> Vector2:
	return Vector2(hook_x(), d * deep)


func at(fish: Dictionary) -> Vector2:
	return Vector2(fish.x, float(fish.d) * deep)


func mouth(fish: Dictionary) -> Vector2:
	return at(fish) + Vector2(float(fish.way) * float(fish.length) * MOUTH, 0)


## Whether a player can make this fish out. Fog and night hide some.
func visible(fish: Dictionary) -> bool:
	for twist in twists:
		if twist.hides(self, fish):
			return false
	return true


func _swim(dt: float) -> void:
	for fish in fishes:
		fish.wary = maxf(0.0, float(fish.wary) - dt)
		fish.beat = float(fish.beat) + dt * (1.6 + float(fish.pace) * 0.012)
		if is_same(fish, suitor):
			continue
		var pace := float(fish.pace)
		if fish.mood == "flee":
			pace *= 3.0
			fish.t = float(fish.t) - dt
			if fish.t <= 0.0:
				fish.mood = "cruise"
		elif fish.has("post"):
			# Holds its place in the current, and shifts to another now and then.
			var gap: float = float(fish.post) - float(fish.x)
			if absf(gap) > 24.0:
				fish.way = signf(gap)
			else:
				fish.way = -1.0 if flow >= 0.0 else 1.0
				pace = 0.0
				fish.x = float(fish.x) + sin(float(fish.beat)) * 6.0 * dt
		fish.turn = float(fish.turn) - dt
		var low: float = maxf(float(fish.home[0]) * width, 50.0)
		var high: float = minf(float(fish.home[1]) * width, width - 50.0)
		if fish.turn <= 0.0:
			fish.turn = rng.randf_range(4.0, 11.0)
			fish.level = rng.randf_range(float(fish.band[0]), float(fish.band[1]))
			if fish.has("post"):
				fish.post = rng.randf_range(low, high)
			elif rng.randf() < 0.45:
				fish.way = -float(fish.way)
		fish.x = float(fish.x) + float(fish.way) * pace * dt
		if fish.x > high and fish.way > 0.0:
			fish.way = -1.0
		elif fish.x < low and fish.way < 0.0:
			fish.way = 1.0
		fish.d = move_toward(float(fish.d), float(fish.level), 0.035 * dt)
	for i in range(_arrivals.size() - 1, -1, -1):
		_arrivals[i].t = float(_arrivals[i].t) - dt
		if _arrivals[i].t <= 0.0:
			var side := 0.0 if rng.randf() < 0.5 else 1.0
			fishes.append(_boot() if _arrivals[i].name == "boot" else make_fish(_arrivals[i].name, side))
			_arrivals.remove_at(i)


## Takes a fish out of the lake; another of its kind comes in after a while,
## so nothing an order needs ever runs out.
func remove(fish: Dictionary, back_in := 3.0) -> void:
	fishes.erase(fish)
	if back_in >= 0.0:
		_arrivals.append({"name": fish.name, "t": back_in})


func scare(fish: Dictionary, wary := 9.0) -> void:
	fish.mood = "flee"
	fish.t = 1.1
	fish.wary = wary
	fish.way = -float(fish.way)
	if fish.has("post"):
		fish.post = clampf(float(fish.x) + float(fish.way) * 260.0, 80.0, width - 80.0)
	if is_same(suitor, fish):
		suitor = {}


# ------------------------------------------------------------------- hands

## A finger, or the mouse, goes down at `x` across and `depth` down. Above the
## water is a depth under 0.
func press(x: float, depth: float) -> void:
	if phase == "over" or phase == "choice":
		return
	if _strike():
		_hold(true)
		return
	if phase == "fight" or phase == "snag":
		var side := -1 if x < _middle() else 1
		if taps and holding and side != lean and _leans():
			lean = side
			return
		lean = side
		_hold(true)
		return
	_finger = true
	_coming_in = false
	move(x, depth)


func move(x: float, depth: float) -> void:
	if phase == "fight" and holding:
		lean = -1 if x < _middle() else 1
	if not _finger or phase != "fish":
		return
	_finger_x = clampf(x, 30.0, width - 30.0)
	_finger_d = clampf(depth, 0.0, 1.0)
	if depth < 0.0:
		reel_in()
		aim_x = _finger_x
		return
	if taps:
		_goal_d = _finger_d
	# With the line out, a hand well to the side means somewhere else; nearer
	# than that it is only a thumb keeping out of the way.
	if d <= UP or absf(_finger_x - hook_x()) > 150.0:
		aim_x = _finger_x
	else:
		aim_x = boat_x


func release() -> void:
	_finger = false
	if not taps:
		_hold(false)


## Everything a hand was doing stops: at a start, a pause, or when the player
## looks away. In a fight that means the reel stops too.
func let_go() -> void:
	_finger = false
	_goal_d = -1.0
	_row = 0
	_sink = 0
	_coming_in = false
	holding = false
	aim_x = boat_x


func row(way: int) -> void:
	_row = way
	if phase == "fight" and _leans():
		# Some fish are steered: the side keys hold as well as lean.
		if way != 0:
			lean = way
		if way != 0 or not taps:
			holding = way != 0
	if way != 0:
		_goal_d = -1.0


func sink(way: int) -> void:
	_sink = way
	_sink_for = 0.0
	if way != 0:
		_goal_d = -1.0
		_coming_in = false


## The one key: strikes at a bite, reels in a fight.
func main_key(down: bool) -> void:
	if phase == "over" or phase == "choice":
		return
	if down:
		if _strike() or phase == "fight" or phase == "snag":
			_hold(true)
	elif not taps:
		_hold(false)


## Where the line hangs when nothing pulls it aside: what a hand leans from.
func _middle() -> float:
	return boat_x + flow * d * d


func _leans() -> bool:
	return fight.has("driver") and fight.driver.get("leans") == true


func reel_in() -> void:
	if phase == "fish":
		_coming_in = true
		_goal_d = -1.0
		_finger = false


func line_is_out() -> bool:
	return d > UP


func _hold(on: bool) -> void:
	if taps and on and phase in ["fight", "snag"]:
		holding = not holding
	else:
		holding = on


## A fresh press while a fish is at the bait. True when it was used up.
func _strike() -> bool:
	if phase != "fish" or suitor.is_empty():
		return false
	if suitor.mood == "bite":
		holding = false
		hooked(suitor)
		return true
	if suitor.mood == "nibble":
		say("Too soon: it was only nibbling, and it swam off", "bad")
		happened.emit("early", {})
		scare(suitor)
		return true
	return false


# -------------------------------------------------------------------- time

func step(delta: float) -> void:
	_spare += minf(delta, 0.25)
	while _spare >= TICK - 0.00001:
		_spare -= TICK
		_tick(TICK)


func _tick(dt: float) -> void:
	if phase == "over":
		return
	message_left = maxf(0.0, message_left - dt)
	twitch = maxf(0.0, twitch - dt)
	if _ending >= 0.0:
		# A moment to see the last fish come aboard.
		_ending -= dt
		_swim(dt)
		if _ending < 0.0:
			phase = "over"
			happened.emit("over", {"won": won})
		return
	if phase == "choice":
		return
	clock += dt
	var hours: Array = plan.get("hours", [12.0, 12.0])
	var span := float(plan.get("seconds", 180.0))
	if span <= 0.0:
		hour = lerpf(float(hours[0]), float(hours[1]), 0.5 - 0.5 * cos(clock * TAU / 300.0))
	else:
		hour = lerpf(float(hours[0]), float(hours[1]), clampf(1.0 - left / span, 0.0, 1.0))
	if left >= 0.0:
		left = maxf(0.0, left - dt)
		if left <= 0.0 and not _light_gone(dt):
			return
	for twist in twists:
		twist.step(self, dt)
		if _ending >= 0.0 or phase == "over":
			return
	_swim(dt)
	match phase:
		"fish":
			_work_line(dt)
			_court(dt)
		"fight":
			_fight(dt)
		"snag":
			_snag(dt)
	if _ending < 0.0:
		_check_goals()


## The light has gone. A fish on the line, or at the bait, may still be won.
func _light_gone(dt: float) -> bool:
	var busy: bool = phase == "fight" or (not suitor.is_empty() and suitor.mood in ["nibble", "bite"])
	if busy and _grace < 60.0:
		_grace += dt
		if not last_light:
			last_light = true
			say("The light has gone. Bring in this last one!", "warn", 4.0)
		return true
	for twist in twists:
		if twist.light_gone(self):
			return false
	finish(false, "The light went before the order was done.")
	return false


func finish(good: bool, reason: String) -> void:
	if _ending >= 0.0 or phase == "over":
		return
	won = good
	why = reason
	_ending = 1.3 if good else 0.7
	holding = false
	suitor = {}
	happened.emit("ending", {"won": good})


func say(text: String, how := "", seconds := 3.0) -> void:
	message = text
	tone = how
	message_left = seconds


func _work_line(dt: float) -> void:
	var was := d
	var pace := float(rules.line_speed) * gear("reel")
	if _coming_in:
		d -= pace * 1.6 * dt
		if d <= 0.0:
			_coming_in = false
	elif _sink != 0:
		_sink_for += dt
		d += _sink * pace * clampf(0.35 + _sink_for, 0.35, 1.0) * (1.0 if _sink > 0 else 1.4) * dt
	else:
		var goal := _finger_d if _finger else _goal_d
		if goal >= 0.0:
			if d <= UP and goal > UP and absf(aim_x - boat_x) > 5.0:
				pass    # rows there first
			else:
				d = move_toward(d, goal, pace * (1.0 if goal > d else 1.5) * dt)
	d = clampf(d, 0.0, 0.985)
	# The boat only rows with the line up, or nearly.
	_told_row = maxf(0.0, _told_row - dt)
	var before := boat_x
	if d <= UP:
		if _row != 0:
			aim_x = clampf(boat_x + _row * 60.0, 30.0, width - 30.0)
		elif absf(aim_x - boat_x) > 0.5 and not _finger and _goal_d < 0.0 and _was_rowing:
			aim_x = boat_x
		_was_rowing = _row != 0
		boat_x = move_toward(boat_x, aim_x, float(rules.boat_speed) * dt)
	elif (_row != 0 or absf(aim_x - boat_x) > 60.0) and _told_row <= 0.0 and not _coming_in and suitor.is_empty():
		_told_row = 5.0
		say("Reel in to row", "warn", 2.2)
	if absf(d - was) > 0.0001 or absf(boat_x - before) > 0.01:
		_still = 0.0
		_stir = 1.1
	else:
		_still += dt
		_stir = maxf(0.0, _stir - dt)


## Whether the bait is working where it is: most lie still, a spoon has to
## move, a fly only fishes near the top.
func bait_works() -> bool:
	var about: Dictionary = rules.baits.get(bait, {})
	var reach: Array = about.get("depth", [0.0, 1.0])
	if plan.get("plain", false) or d < 0.05 or d < float(reach[0]) or d > float(reach[1]):
		return false
	return _stir > 0.0 if about.get("moving", false) else _still > 0.3


func _court(dt: float) -> void:
	# A boot takes no interest in bait. It is just there.
	if d > 0.06 and suitor.is_empty():
		for fish in fishes:
			if fish.name == "boot" and fish.wary <= 0.0 and at(fish).distance_to(hook()) < 24.0:
				hooked(fish)
				return
	if suitor.is_empty():
		if not bait_works():
			return
		for fish in fishes:
			if fish.wary > 0.0 or fish.mood != "cruise" or fish.name == "boot":
				continue
			var near := mouth(fish).distance_to(hook())
			var reach := (120.0 + 50.0 * float(fish.scale)) * gear("notice")
			if near > reach:
				continue
			var like := float(fish.kind.taste.get(bait, 0.0))
			for twist in twists:
				like *= twist.wish(self, fish)
			if like > 0.0 and rng.randf() < 1.0 - exp(-like * 1.5 * dt):
				suitor = fish
				fish.mood = "look"
				fish.t = 0.45
				fish.from = d
				happened.emit("look", {"fish": fish})
				return
		return
	var fish := suitor
	fish.t = float(fish.t) - dt
	var about: Dictionary = rules.baits.get(bait, {})
	var lively: bool = about.get("moving", false)
	# Move a still bait about and it stops looking like food.
	if fish.mood in ["look", "come", "nibble"] and (d < 0.05 or (not lively and absf(d - float(fish.from)) > 0.05)):
		fish.mood = "cruise"
		fish.wary = 3.0
		suitor = {}
		return
	var target := hook()
	var gap := target - at(fish)
	if absf(gap.x) > 6.0 and fish.mood == "look":
		fish.way = signf(gap.x)
	match str(fish.mood):
		"look":
			if fish.t <= 0.0:
				fish.mood = "come"
				fish.t = 6.0
		"come":
			var goal := target - Vector2(float(fish.way) * float(fish.length) * MOUTH, 0)
			var here := at(fish).move_toward(goal, (230.0 if lively else 125.0) * dt)
			fish.x = here.x
			fish.d = clampf(here.y / deep, 0.02, 0.99)
			if here.distance_to(goal) < 5.0:
				fish.mood = "nibble"
				fish.count = maxi(1, int(fish.kind.nibbles) + int(gear("nibbles", 0.0))) if not lively else 1
				fish.t = 0.35
				fish.from = d
			elif fish.t <= 0.0:
				fish.mood = "cruise"
				fish.wary = 4.0
				suitor = {}
		"nibble":
			_stay_at_hook(fish)
			if fish.t <= 0.0:
				if fish.count > 0:
					fish.count = int(fish.count) - 1
					fish.t = rng.randf_range(0.5, 0.95)
					twitch = 0.18
					happened.emit("nibble", {"fish": fish})
				else:
					fish.mood = "bite"
					fish.t = window()
					happened.emit("bite", {"fish": fish})
		"bite":
			_stay_at_hook(fish)
			if fish.t <= 0.0:
				say("Too late: it let go", "bad")
				happened.emit("late", {})
				scare(fish)
				_use_bait()


## How long a bite can be struck, in seconds.
func window() -> float:
	return (1.05 + gear("window", 0.0)) * (1.5 if easy else 1.0)


func _stay_at_hook(fish: Dictionary) -> void:
	var goal := hook() - Vector2(float(fish.way) * float(fish.length) * MOUTH, 0)
	fish.x = goal.x
	fish.d = clampf(goal.y / deep, 0.01, 0.99)


func _use_bait() -> void:
	if baits_left > 0:
		baits_left -= 1


# --------------------------------------------------------------- the fight

func hooked(fish: Dictionary) -> void:
	fishes.erase(fish)
	suitor = {}
	phase = "fight"
	_finger = false
	_goal_d = -1.0
	_coming_in = false
	if fish.name != "boot":
		_use_bait()
	var how: Dictionary = {"power": 0.2, "tires": 0} if fish.name == "boot" else style(fish.kind)
	fight = {"fish": fish, "style": how, "tension": 0.35, "strain": 0.0, "slack": 0.0, "stamina": 1.0 if int(how.get("tires", 0)) > 0 else 0.0,
		"stage": "calm", "t": rng.randf_range(1.0, 1.8), "move": "", "bad": 0.0, "whole": 0.01, "side": 1.0 if rng.randf() < 0.5 else -1.0, "sway": 0.0, "air": 0.0, "time": 0.0, "calls": 0, "bolts": 0}
	fish.mood = "hooked"
	# A legend that got away has not got all its strength back.
	if memory.has("tired " + str(fish.name)):
		fight.stamina = minf(1.0, float(memory["tired " + str(fish.name)]) + 0.25)
	if how.has("driver"):
		fight.driver = how.driver.new()
		fight.driver.begin(self, fight)
	happened.emit("hooked", {"fish": fish})
	if fish.name == "boot":
		say("An old boot. It is worth nothing, and slow to bring up", "bad")
	elif int(how.get("tires", 0)) == 0 and not how.has("driver"):
		say("On! It is only little: just reel", "good", 2.0)
	else:
		say("On! Hold to reel, let go when it runs", "good", 2.0)


func power() -> float:
	var fish: Dictionary = fight.fish
	return float(fight.style.get("power", 0.7)) * (0.88 + 0.12 * float(fish.scale)) * (0.78 if easy else 1.0)


## Eases the pull on the line towards `goal`.
func pull(goal: float, dt: float, quick := 1.0) -> void:
	var speed := (1.45 * gear("tension") * (0.75 if easy else 1.0)) if goal > fight.tension else 1.7
	fight.tension = clampf(float(fight.tension) + (goal - float(fight.tension)) * (1.0 - exp(-speed * quick * dt)), 0.0, 1.25)


## Parts the line when it has been too tight for too long, and lets the fish
## shake free when it has been slack too long. True when the fish is gone.
func line_fails(dt: float, slack_rate := 1.0) -> bool:
	if fight.tension >= 1.0:
		fight.strain = float(fight.strain) + dt * gear("tension")
	else:
		fight.strain = maxf(0.0, float(fight.strain) - dt * 0.6)
	if fight.tension < 0.12:
		fight.slack = float(fight.slack) + dt * slack_rate
	else:
		fight.slack = maxf(0.0, float(fight.slack) - dt * 1.5)
	if fight.strain >= strain_most():
		break_off("The line parted: it was too tight for too long", "snap")
		return true
	if fight.slack >= slack_most():
		break_off("The line went slack and it shook the hook", "slip")
		return true
	return false


func strain_most() -> float:
	return 0.85 if easy else 0.45


func slack_most() -> float:
	return 4.0 if easy else 2.6


## The fish gets away.
func break_off(text: String, sound := "slip", back_in := 3.0) -> void:
	var fish: Dictionary = fight.fish
	if fish.name != "boot":
		lost += 1
		if fish.kind.get("legend", false):
			memory["tired " + str(fish.name)] = float(fight.get("stamina", 1.0))
		_arrivals.append({"name": fish.name, "t": back_in})
	_line_free()
	say(text, "bad", 3.5)
	happened.emit("lost", {"fish": fish, "sound": sound})


func _line_free() -> void:
	fight = {}
	phase = "fish"
	holding = false
	d = 0.0
	nudge = 0.0
	tow = 0.0
	_finger = false
	_coming_in = false
	aim_x = boat_x


func _fight(dt: float) -> void:
	var f := fight
	var fish: Dictionary = f.fish
	f.time = float(f.time) + dt
	fish.beat = float(fish.beat) + dt * (3.0 if f.stage == "move" else 1.8)
	if f.has("driver"):
		boat_x = clampf(boat_x + tow * dt, 30.0, width - 30.0)
		aim_x = boat_x
		f.driver.step(self, f, dt)
		if phase == "fight" and not fight.is_empty():
			_follow(fish)
		return
	fight_on(dt)


## One step of an ordinary fight. A giant that sometimes fights like other fish
## calls this from its own `step`.
func fight_on(dt: float) -> void:
	var f := fight
	var fish: Dictionary = f.fish
	var strength := power()
	var moves: Dictionary = rules.moves
	var speed := float(rules.line_speed) / 0.55 * gear("reel")
	if fish.name == "boot":
		speed *= 0.5
	f.t = float(f.t) - dt
	var slack_rate := 1.0
	if f.stage == "move":
		var move: Dictionary = moves[f.move]
		f.whole = float(f.whole) + dt
		var answered := holding == (str(move.answer) == "hold")
		if not answered:
			f.bad = float(f.bad) + dt
		var goal := float(move.reel) if holding else float(move.give)
		if goal > 1.0:
			goal = 1.0 + (goal - 1.0) * strength
		elif holding:
			goal *= lerpf(0.75, 1.05, clampf(strength, 0.0, 1.0))
		pull(goal, dt, float(move.get("quick", 1.0)))
		d = clampf(d + (float(move.held) if holding else float(move.away)) * dt, UP, 0.985)
		f.sway = clampf(float(f.sway) + float(f.side) * float(move.get("across", 0.0)) * dt * (0.4 if holding else 1.0), -215.0, 215.0)
		slack_rate = float(move.get("slack", 1.0))
		if move.get("leap", false):
			f.air = sin(clampf(1.0 - float(f.t) / maxf(float(f.lasts), 0.01), 0.0, 1.0) * PI)
		if f.t <= 0.0:
			f.air = 0.0
			_end_move(f, move)
			if fight.is_empty():
				return
	else:
		pull(0.42 + 0.28 * strength * (0.5 + 0.5 * float(f.stamina)) if holding else 0.0, dt)
		if holding:
			d = maxf(d - 0.17 * (1.25 - 0.8 * float(f.stamina)) * speed * dt, UP)
			f.sway = move_toward(float(f.sway), 0.0, 60.0 * dt)
		else:
			d = minf(d + 0.012 * dt, 0.985)
		if f.stage == "tell" and f.t <= 0.0:
			var move: Dictionary = moves[f.move]
			f.stage = "move"
			f.lasts = rng.randf_range(float(move.lasts[0]), float(move.lasts[1])) * (0.85 if easy else 1.0)
			f.t = f.lasts
			f.bad = 0.0
			f.whole = 0.0
			say(str(move.now), "warn", float(f.lasts))
			happened.emit("move", {"move": f.move})
		elif f.stage == "calm" and f.stamina > 0.0 and (f.t <= 0.0 or d <= UP + 0.02):
			if d <= UP + 0.02:
				d = UP + 0.02
				say("It sees the boat, and it isn't tired yet", "warn", 1.0)
			_choose_move(f)
	if line_fails(dt, slack_rate):
		return
	_follow(fish)
	for twist in twists:
		twist.fighting(self, f, dt)
		if fight.is_empty():
			return
	if d <= UP and f.stage == "calm" and f.stamina <= 0.0:
		land()


func _follow(fish: Dictionary) -> void:
	nudge = float(fight.get("sway", 0.0))
	fish.x = clampf(hook_x(), 20.0, width - 20.0)
	fish.d = d


func _choose_move(f: Dictionary) -> void:
	var list: Dictionary = f.style.get("moves", {})
	var notice := float(f.style.get("tell", 1.0))
	for part: Dictionary in f.style.get("phases", []):
		# A long fight changes its mind as it goes: {until, moves, says}.
		if f.stamina > float(part.until):
			list = part.moves
			notice = float(part.get("tell", 1.0))
			break
	var total := 0.0
	for name: String in list:
		if rules.moves.has(name):
			total += float(list[name])
	if total <= 0.0:
		f.stamina = 0.0
		return
	var pick := rng.randf() * total
	for name: String in list:
		if not rules.moves.has(name):
			continue
		f.move = name
		pick -= float(list[name])
		if pick <= 0.0:
			break
	var move: Dictionary = rules.moves[f.move]
	f.stage = "tell"
	f.t = float(move.tell) * notice * (1.4 if easy else 1.0)
	f.side = 1.0 if rng.randf() < 0.5 else -1.0
	if absf(boat_x + flow + float(f.side) * 300.0 - width * 0.5) > width * 0.5:
		f.side = -float(f.side)
	f.calls = int(f.calls) + 1
	say(str(move.warn), "warn", f.t)
	happened.emit("tell", {"move": f.move})


func _end_move(f: Dictionary, move: Dictionary) -> void:
	f.stage = "calm"
	var gap: Array = f.style.get("gap", [1.8, 3.0])
	f.t = rng.randf_range(float(gap[0]), float(gap[1])) * (1.15 if easy else 1.0)
	var good := float(f.bad) / maxf(float(f.whole), 0.01) < 0.45
	if good:
		f.stamina = maxf(0.0, float(f.stamina) - 1.0 / maxf(1.0, float(f.style.get("tires", 3))))
		if f.stamina < 0.02:
			f.stamina = 0.0
			say("It is tired out. Bring it in!", "good", 2.5)
		else:
			say(str(move.good), "good", 1.6)
		happened.emit("answered", {"good": true})
	else:
		say(str(move.bad), "bad", 1.8)
		happened.emit("answered", {"good": false})
	if float(move.get("dives", 0.0)) > 0.0 and d > 0.9:
		for twist in twists:
			if twist.at_the_bed(self, f):
				return


# ------------------------------------------------------------- snagged line

## The hook is caught on something that isn't alive.
func snag(text: String, seconds := 1.4) -> void:
	phase = "snag"
	holding = false
	_finger = false
	_goal_d = -1.0
	_coming_in = false
	suitor = {}
	_snag_left = seconds
	say(text, "bad", 6.0)
	happened.emit("snag", {})


func snag_part() -> float:
	return _snag_left


func _snag(dt: float) -> void:
	if holding:
		_snag_left -= dt
		twitch = 0.1
	if _snag_left <= 0.0:
		phase = "fish"
		holding = false
		d = maxf(0.0, d - 0.12)
		_still = 0.0
		say("Free again", "good", 1.6)
		happened.emit("free", {})


# ----------------------------------------------------------------- landing

## The fish is at the boat.
func land() -> void:
	var fish: Dictionary = fight.fish
	_line_free()
	if fish.name == "boot":
		landed.append({"name": "boot", "cm": 0, "kg": 0.0, "kept": false})
		_arrivals.append({"name": "boot", "t": 12.0})
		say("An old boot. Nobody will pay for that", "bad")
		happened.emit("landed", {"fish": fish, "points": 0})
		return
	points += int(fish.kind.points)
	happened.emit("landed", {"fish": fish, "points": int(fish.kind.points)})
	if plan.get("choice", false) and _wanted_kind(fish):
		phase = "choice"
		fight = {"fish": fish}
		happened.emit("choice", {"fish": fish})
		return
	_settle(fish, true)


func _wanted_kind(fish: Dictionary) -> bool:
	for want in wants:
		if int(want.have) < int(want.count) and (want.get("fish", []).is_empty() or fish.name in want.fish):
			return true
	return false


## The answer at the side of the boat, in an outing that asks.
func choose(keep: bool) -> void:
	if phase != "choice":
		return
	var fish: Dictionary = fight.fish
	fight = {}
	phase = "fish"
	aim_x = boat_x
	_settle(fish, keep)


func _settle(fish: Dictionary, keep: bool) -> void:
	var record := {"name": fish.name, "cm": fish.cm, "kg": Species.kilos(fish.cm), "kept": false}
	landed.append(record)
	var name := Species.one(fish.kind)
	var text := Species.capital(name) + ", %d cm" % fish.cm
	var spare := ""
	for want in wants:
		if not (want.get("fish", []).is_empty() or fish.name in want.fish) or fish.name in want.get("not", []):
			continue
		if int(want.have) >= int(want.count):
			spare = "you have enough of those"
			continue
		var big_enough: bool = float(fish.cm) >= float(want.get("cm", 0.0))
		if keep and big_enough:
			if want.get("each", false) and basket.any(func(b: Dictionary) -> bool: return b.name == fish.name):
				spare = "you have one already"
				continue
			want.have = int(want.have) + 1
			record.kept = true
			basket.append(record)
			break
		if plan.get("choice", false):
			if keep:
				left = maxf(0.0, left - 15.0) if left >= 0.0 else left
				say("%d cm is under the mark. The warden takes 15 seconds" % fish.cm, "bad", 4.5)
				wrong += 1
				happened.emit("wrong", {})
				_arrivals.append({"name": fish.name, "t": 2.0})
				return
			if big_enough:
				say("%d cm was over the mark, and away it goes" % fish.cm, "", 3.5)
			else:
				say(text + ": back it goes to grow. Quite right", "good", 3.0)
			happened.emit("released", {"fish": fish})
			_arrivals.append({"name": fish.name, "t": 2.0})
			return
		if not big_enough:
			spare = "under %d cm, so it doesn't count" % int(want.cm)
	_arrivals.append({"name": fish.name, "t": 3.0})
	for twist in twists:
		if twist.settled(self, fish, record):
			return
	if fish.get("record", false):
		text += ", your longest yet"
	if record.kept:
		say(text + ". Into the basket", "good")
	elif wants.is_empty():
		say(text, "good")
	else:
		say(text + ": " + (spare if spare != "" else "not in the order") + ". Back it goes", "", 3.2)


func _check_goals() -> void:
	var done := true
	var any := not wants.is_empty()
	for want in wants:
		if int(want.have) < int(want.count):
			done = false
	for twist in twists:
		var goal: Dictionary = twist.goal(self)
		if not goal.is_empty():
			any = true
			if not goal.done:
				done = false
	if any and done:
		finish(true, "")
	elif baits_left == 0 and phase == "fish" and suitor.is_empty():
		finish(false, "The baits ran out before the order was done.")


## Whether the outing's extra was managed too.
func extra_met() -> bool:
	var extra: Dictionary = plan.get("extra", {})
	match str(extra.get("type", "")):
		"":
			return false
		"clean":
			return lost == 0
		"time":
			return left >= float(extra.left)
		"baits":
			return baits_left >= int(extra.left)
		"sure":
			return wrong == 0
	for twist in twists:
		if twist.extra(self, extra):
			return true
	return false


## The order as short lines for the top of the screen: [{text, have, count}].
func progress() -> Array:
	var out := []
	for want in wants:
		out.append({"text": str(want.text), "have": int(want.have), "count": int(want.count)})
	for twist in twists:
		var goal: Dictionary = twist.goal(self)
		if not goal.is_empty():
			out.append({"text": str(goal.text), "have": int(goal.have), "count": int(goal.count)})
	return out
