extends RefCounted
## One garden, from the first morning to the last: the plots, the purse, the
## weather and the orders. It draws nothing and hears no input, so a season
## can be played by a test, kept in a save and carried on.
##
## A garden is a Dictionary (see year.gd). The quick season is a garden too,
## made from the rules `field.size`, `season.days` and the rest.

signal told(event_name: String, payload: Dictionary)

const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const RUNNER_PAYS := 4
## Each sale of a crop takes this much off its price until it recovers.
const PRICE_STEP := 0.08
const PRICE_FLOOR := 0.4
const HOT_COSTS := 4
const SWELLS_MOST := 3

var garden := {}
var plots: Array[Dictionary] = []
var across := 0
var down := 0
var coins := 0
var day := 1
var days := 12
var energy := 0
var strength := 0                 # what a morning gives, before heat
var orders: Array[Dictionary] = []
var sold := {}                    # crop to how far its price has fallen, in steps
var tally := {}                   # crop to [picked, coins]
var bonus := 0
var spent := 0
var started := 0
var over := false
var lost := 0                     # to birds and frost
var left_ripe := 0
var left_growing := 0
var morning := ""                 # what the night did, for the player
var rain_next := false            # the quick season rolls one night ahead
var rng := RandomNumberGenerator.new()


func begin(with: Dictionary, rain_seed := 0) -> void:
	garden = with
	var rows: Array = garden.map
	down = rows.size()
	across = str(rows[0]).length()
	plots.clear()
	for row in rows:
		for letter in str(row):
			var kind: String = {"#": "stone", "~": "pond", "*": "weeds", "+": "locked", "|": "fence"}.get(letter, "soil")
			plots.append({"kind": kind, "crop": "", "age": 0, "wet": false, "last": "", "rich": letter == "o", "good": 0, "bore": 0, "put": 0, "runner": false, "tool": "", "frame": false, "sweet": false, "swell": 0})
	coins = int(garden.coins)
	started = coins
	days = maxi(1, int(garden.days))
	strength = maxi(1, int(garden.energy))
	day = 1
	energy = strength
	orders.clear()
	for order in garden.get("orders", []):
		orders.append({"got": {}, "state": "open"})
	sold = {}
	tally = {}
	bonus = 0
	spent = 0
	lost = 0
	over = false
	morning = str(garden.get("first", "Choose a seed, then touch a plot"))
	rng.seed = rain_seed
	_roll()
	_water_by_itself()


# --- Looking things up -------------------------------------------------------

func classic() -> bool:
	return garden.get("classic", false)


## The quick season reads its crops from the rule each time, so a game built
## on this one may change them while it is played.
func crops() -> Dictionary:
	return Variations.rule("crops") if classic() else garden.crops


func crop(crop_name: String) -> Dictionary:
	var found: Variant = crops().get(crop_name, {})
	return found if found is Dictionary else {}


func takes(crop_name: String) -> int:
	return maxi(1, int(crop(crop_name).get("days", 1)))


func called(crop_name: String, many := 1) -> String:
	if many == 1:
		return crop_name
	return str(crop(crop_name).get("many", crop_name + "s"))


func cell(index: int) -> Vector2i:
	return Vector2i(index % across, index / across)


func at(spot: Vector2i) -> int:
	if spot.x < 0 or spot.y < 0 or spot.x >= across or spot.y >= down:
		return -1
	return spot.y * across + spot.x


func beside(index: int, corners := false) -> Array[int]:
	var found: Array[int] = []
	for y in range(-1, 2):
		for x in range(-1, 2):
			if (x == 0 and y == 0) or (not corners and x != 0 and y != 0):
				continue
			var other := at(cell(index) + Vector2i(x, y))
			if other >= 0:
				found.append(other)
	return found


func ripe(index: int) -> bool:
	var plot := plots[index]
	return plot.crop != "" and plot.age >= takes(plot.crop)


func growing(index: int) -> bool:
	return plots[index].crop != "" and not ripe(index)


## A growing plot that will not grow tonight unless it is watered. On the last
## day there is no tonight.
func thirsty(index: int) -> bool:
	return day < days and growing(index) and not plots[index].wet and not crop(plots[index].crop).get("dry", false)


func nights_left() -> int:
	return days - day


func weather(on_day: int) -> String:
	if on_day < 1 or on_day > days:
		return ""
	if classic():
		return ("rain" if rain_next else "sun") if on_day == day + 1 else ""
	var letters: String = garden.get("weather", "")
	if on_day > letters.length():
		return "sun"
	return {"r": "rain", "h": "hot", "f": "frost"}.get(letters[on_day - 1], "sun")


## The weather of a day as far as the player has been told it.
func forecast(on_day: int) -> String:
	if on_day > day + int(garden.get("sees", 99)):
		return ""
	return weather(on_day)


## Whether a seed put in now could still be picked on the last day, if it is
## looked after. Weather not yet forecast gets the benefit of the doubt.
func can_ripen(crop_name: String, index := -1) -> bool:
	var kind := crop(crop_name)
	var grows := 0
	for night in range(day, days):
		if kind.get("dry", false):
			var wet: bool = forecast(night) == "rain" if night > day else index >= 0 and plots[index].wet
			grows += 0 if wet else 1
		else:
			grows += 1
			if kind.get("rain", false) and forecast(night + 1) in ["rain", ""]:
				grows += 1
	return grows >= takes(crop_name)


## The frost that would catch this seed before it is ripe, or 0.
func frost_ahead(crop_name: String) -> int:
	if crop(crop_name).get("hardy", false):
		return 0
	for on_day in range(day + 1, mini(days, day + takes(crop_name)) + 1):
		if forecast(on_day) == "frost":
			return on_day
	return 0


## What the market pays for one now, before what the plot adds.
func price(crop_name: String) -> int:
	var full := float(crop(crop_name).get("sells", 0))
	if garden.get("market", false):
		full *= maxf(PRICE_FLOOR, 1.0 - PRICE_STEP * float(sold.get(crop_name, 0)))
	return maxi(0, roundi(full))


## What the crop in a plot would sell for today, and why.
func worth(index: int) -> Dictionary:
	var plot := plots[index]
	var kind := crop(plot.crop)
	var why: Array[String] = []
	var pays := float(price(plot.crop))
	if kind.get("swells", 0) > 0 and plot.swell > 0:
		pays += int(kind.swells) * int(plot.swell)
		why.append("grown big")
	if plot.sweet and kind.get("sweet", 0) > 0:
		pays += int(kind.sweet)
		why.append("sweet from frost")
	var parts := 1.0
	if plot.good > 0:
		parts += 0.5
		why.append("rich soil")
	elif plot.good < 0:
		parts -= 0.4
		why.append("tired soil")
	for other in beside(index, true):
		if crop(plots[other].crop).get("bees", false) and not kind.get("bees", false) and plots[other].age >= 2:
			parts += 0.3
			why.append("bees")
			break
	if kind.get("pool", false):
		for other in beside(index):
			if plots[other].kind == "pond":
				parts += 0.4
				why.append("by the pool")
				break
	if crowded(index):
		parts -= 0.5
		why.append("crowded")
	return {"coins": maxi(1, roundi(pays * parts)) if pays > 0.0 else 0, "why": why}


func crowded(index: int) -> bool:
	if not garden.get("runners", false) or not crop(plots[index].crop).get("runs", false):
		return false
	var same := 0
	for other in beside(index):
		if plots[other].crop == plots[index].crop:
			same += 1
	return same >= 3


func guarded(index: int) -> bool:
	for other in beside(index, true):
		if plots[other].tool == "scarecrow":
			return true
	return false


func order(index: int) -> Dictionary:
	return garden.orders[index]


func shown(index: int) -> bool:
	return day >= int(order(index).get("from", 1))


## How many of a crop the open orders still want.
func wanted(crop_name: String) -> int:
	var count := 0
	for i in orders.size():
		if orders[i].state == "open" and shown(i):
			count += maxi(0, int(order(i).wants.get(crop_name, 0)) - int(orders[i].got.get(crop_name, 0)))
	return count


# --- A day's work ------------------------------------------------------------

## What a touch on a plot would do with this in hand: "pick", "water", "plant",
## "clear", "buy", "place", "lift" or "" for nothing.
func job(index: int, hand: String) -> String:
	var plot := plots[index]
	if plot.kind == "weeds":
		return "clear"
	if plot.kind == "locked":
		return "buy"
	if plot.kind != "soil":
		return ""
	if hand == "tool:trowel":
		return "lift" if plot.crop != "" or plot.tool != "" else ""
	if ripe(index):
		return "pick"
	if hand == "tool:frame" and not plot.frame and plot.tool == "":
		return "place"
	if plot.tool != "":
		return ""
	if thirsty(index):
		return "water"
	if plot.crop != "":
		return ""
	if hand.begins_with("tool:"):
		return "place"
	return "plant"


## Does the one job a plot wants. {did, say}: `did` is "" when nothing was done.
func work(index: int, hand: String) -> Dictionary:
	if over:
		return _no("The season is over")
	var what := job(index, hand)
	var plot := plots[index]
	match what:
		"":
			return _no(look(index, hand))
		"buy":
			var asks := int(garden.get("land", 10))
			if coins < asks:
				return _no("This ground costs %d coins" % asks)
			coins -= asks
			spent += asks
			plot.kind = "soil"
			return _did("buy", "New ground, for %d coins" % asks)
		"place":
			return _place(index, hand.trim_prefix("tool:"))
		"lift":
			return _lift(index)
	var needs := 2 if what == "clear" else 1
	if energy < needs:
		return _no("You are worn out. End the day" if energy == 0 else "Pulling weeds takes 2 energy")
	match what:
		"clear":
			energy -= 2
			plot.kind = "soil"
			return _did("clear", "Weeds pulled. There is a plot under them")
		"pick":
			return _pick(index)
		"plant":
			return _plant(index, hand.trim_prefix("seed:"))
	energy -= 1
	plot.wet = true
	return _did("water", "Watered")


func _plant(index: int, seed_name: String) -> Dictionary:
	var kind := crop(seed_name)
	if kind.is_empty():
		return _no("Choose a seed first")
	var plot := plots[index]
	var cost := int(kind.get("cost", 0))
	if not can_ripen(seed_name, index):
		return _no("Too late for a %s: it needs %d nights and %s left" % [seed_name, takes(seed_name), _count(nights_left(), "night is", "nights are")])
	if kind.get("fence", false) and not _by_fence(index):
		return _no("A %s has to stand beside a fence" % seed_name)
	if cost > coins:
		return _no("A %s seed costs %d coins" % [seed_name, cost])
	energy -= 1
	coins -= cost
	spent += cost
	plot.good = 1 if plot.rich else (-1 if garden.get("rotation", false) and plot.last == seed_name else 0)
	plot.rich = false
	_put(plot, seed_name)
	plot.put = day
	told.emit("crop.planted", {"crop": seed_name, "plot": cell(index)})
	var say := "Planted a %s. Water it" % seed_name
	if kind.get("dry", false):
		say = "Planted %s. Leave it dry" % seed_name
	elif plot.wet:
		say = "Planted a %s in wet soil" % seed_name
	if plot.good < 0:
		say += ". The soil is tired of %s" % called(seed_name, 2)
	elif plot.good > 0:
		say += ". Rich soil: it will sell for half as much again"
	return _did("plant", say)


func _put(plot: Dictionary, seed_name: String) -> void:
	plot.crop = seed_name
	plot.age = 0
	plot.bore = 0
	plot.put = 0
	plot.swell = 0
	plot.sweet = false
	plot.runner = false


func _clear(plot: Dictionary) -> void:
	_put(plot, "")
	plot.good = 0


func _by_fence(index: int) -> bool:
	for other in beside(index):
		if plots[other].kind == "fence":
			return true
	return false


func _pick(index: int) -> Dictionary:
	var plot := plots[index]
	var name_: String = plot.crop
	var kind := crop(name_)
	var pays: int = worth(index).coins
	energy -= 1
	coins += pays
	var count: Array = tally.get(name_, [0, 0])
	tally[name_] = [count[0] + 1, count[1] + pays]
	var say := "Sold a %s for %d" % [name_, pays]
	var filled := ""
	var went := false
	for i in orders.size():
		var got: Dictionary = orders[i].got
		var wants: Dictionary = order(i).wants
		if orders[i].state != "open" or not shown(i) or int(got.get(name_, 0)) >= int(wants.get(name_, 0)):
			continue
		got[name_] = int(got.get(name_, 0)) + 1
		went = true
		say = "%s takes a %s for %d" % [order(i).who, name_, pays]
		if _filled(i):
			orders[i].state = "done"
			coins += int(order(i).pays)
			bonus += int(order(i).pays)
			filled = "%s has it all, and adds %d" % [order(i).who, int(order(i).pays)]
			say = filled
		break
	# What goes to a neighbour never reaches the market.
	if not went:
		sold[name_] = float(sold.get(name_, 0)) + 1.0
	told.emit("crop.picked", {"crop": name_, "coins": pays})
	if filled != "":
		told.emit("order.filled", {"who": filled.get_slice(" has it", 0)})
	plot.bore += 1
	if plot.bore < int(kind.get("bears", 1)):
		plot.age = maxi(0, takes(name_) - maxi(1, int(kind.get("again", 1))))
		plot.sweet = false
		plot.swell = 0
	else:
		_clear(plot)
		plot.last = name_
		plot.rich = kind.get("feeds", false)
	var out := _did("order" if filled != "" else "pick", say)
	out.coins = pays
	return out


func _filled(index: int) -> bool:
	for name_ in order(index).wants:
		if int(orders[index].got.get(name_, 0)) < int(order(index).wants[name_]):
			return false
	return true


func _place(index: int, tool_name: String) -> Dictionary:
	var plot := plots[index]
	var cost := tool_cost(tool_name)
	if coins < cost:
		return _no("That costs %d coins" % cost)
	if tool_name == "compost" and plot.rich:
		return _no("This soil is rich already")
	coins -= cost
	spent += cost
	match tool_name:
		"compost":
			plot.rich = true
			return _did("place", "Rich soil. What you plant here sells for half as much again")
		"frame":
			plot.frame = true
			return _did("place", "Under glass. Frost can't touch this plot")
	plot.tool = tool_name
	plot.put = day
	if tool_name == "sprinkler":
		for other in beside(index, true):
			_wet(other)
		return _did("place", "It waters the plots around it, now and every morning")
	return _did("place", "Birds stay away from the plots around it")


func tool_cost(tool_name: String) -> int:
	return int(garden.get("tools", {}).get(tool_name, 0))


## Good boots: more to give every day from now on.
func buy_boots() -> Dictionary:
	var cost := tool_cost("boots")
	if coins < cost:
		return _no("Good boots cost %d coins" % cost)
	if booted():
		return _no("You have good boots already")
	coins -= cost
	spent += cost
	strength += 3
	energy += 3
	return _did("place", "Good boots: 3 more energy, today and every day")


func booted() -> bool:
	return strength > int(garden.energy)


func _lift(index: int) -> Dictionary:
	var plot := plots[index]
	if plot.tool != "":
		var back := tool_cost(plot.tool) if plot.put == day else tool_cost(plot.tool) / 2
		coins += back
		spent -= back
		plot.tool = ""
		return _did("lift", "Packed away. %s back" % _count(back, "coin", "coins"))
	var name_: String = plot.crop
	if plot.put == day and plot.age == 0 and not plot.runner:
		# A slip of the finger: the seed goes back in the packet.
		var cost := int(crop(name_).get("cost", 0))
		coins += cost
		spent -= cost
		energy += 1
		plot.rich = plot.good > 0
		_clear(plot)
		return _did("lift", "Back in the packet")
	if energy <= 0:
		return _no("You are worn out. End the day")
	energy -= 1
	var runner: bool = plot.runner and plot.age < takes(name_)
	_clear(plot)
	if runner:
		coins += RUNNER_PAYS
		return _did("pick", "Potted the runner and sold it for %d" % RUNNER_PAYS)
	return _did("lift", "Pulled up the %s" % name_)


# --- The night ---------------------------------------------------------------

## What would be wasted by going to bed now. Empty when nothing would.
func unfinished() -> Array[String]:
	var found: Array[String] = []
	var dry := 0
	var ready := 0
	var birds := 0
	for i in plots.size():
		if thirsty(i):
			dry += 1
		elif ripe(i):
			ready += 1
			if birds_about() and not guarded(i):
				birds += 1
	var last := day >= days
	if ready > 0 and last:
		found.append("%s ripe, and this is the last day. What stays in the ground is lost." % _count(ready, "plot is", "plots are"))
	elif ready > 0 and energy > 0:
		found.append("%s ripe." % _count(ready, "plot is", "plots are"))
	if birds > 0 and not last and energy > 0:
		found.append("Birds may take what is ripe tonight.")
	if dry > 0 and not last and energy > 0:
		found.append("%s dry and won't grow tonight." % _count(dry, "plant is", "plants are"))
	if not last and energy > 0 and weather(day + 1) == "frost" and forecast(day + 1) != "":
		var tender := 0
		for i in plots.size():
			if plots[i].crop != "" and not plots[i].frame and not crop(plots[i].crop).get("hardy", false):
				tender += 1
		if tender > 0:
			found.append("Frost tonight will take %s." % _count(tender, "tender plant", "tender plants"))
	return found


func birds_about() -> bool:
	return int(garden.get("birds", 0)) > 0 and day >= int(garden.birds)


func sleep() -> void:
	if over:
		return
	if day >= days:
		# The market shuts at dusk on the last day, so nothing grows after it.
		over = true
		for i in plots.size():
			if ripe(i):
				left_ripe += 1
			elif growing(i):
				left_growing += 1
		for own in orders:
			if own.state == "open":
				own.state = "late"
		told.emit("season.ended", {"coins": coins})
		return
	var news: Array[String] = []
	var next := weather(day + 1)
	_birds(news)
	var bearing: Array[int] = []
	for i in plots.size():
		var plot := plots[i]
		if plot.crop == "":
			plot.wet = false
			continue
		var kind := crop(plot.crop)
		if plot.wet and plot.bore > 0 and kind.get("runs", false):
			bearing.append(i)
		if ripe(i):
			if plot.wet and kind.get("swells", 0) > 0:
				plot.swell = mini(SWELLS_MOST, plot.swell + 1)
		elif kind.get("dry", false) != plot.wet:
			plot.age += 1
			if kind.get("rain", false) and next == "rain":
				plot.age += 1
		plot.wet = false
	if garden.get("runners", false):
		_run(bearing, news)
	for name_ in sold:
		sold[name_] = maxf(0.0, sold[name_] - 1.0)
	day += 1
	energy = strength
	match next:
		"rain":
			for plot in plots:
				plot.wet = plot.crop != ""
			news.push_front("It rained in the night. What is planted is wet, new seeds are not")
		"hot":
			energy = maxi(1, strength - HOT_COSTS)
			news.push_front("A hot day: %d less energy" % HOT_COSTS)
		"frost":
			_freeze(news)
		_:
			news.push_front("A dry morning")
	_water_by_itself()
	for i in orders.size():
		if orders[i].state == "open" and day > int(order(i).by):
			orders[i].state = "late"
			news.append("%s's order has run out" % order(i).who)
		elif orders[i].state == "open" and day > 1 and int(order(i).get("from", 1)) == day:
			news.append("%s has an order for you" % order(i).who)
	if day == days:
		news.append("Last day: pick everything ripe before you end it")
	_roll()
	morning = ". ".join(news)
	told.emit("day.began", {"day": day, "rained": next == "rain"})


func _roll() -> void:
	if classic() and day < days:
		rain_next = rng.randf() < float(Variations.rule("rain.chance", 0.25))


func _wet(index: int) -> void:
	# Pipes and pools leave alone what wants to be dry.
	if plots[index].kind == "soil" and not crop(plots[index].crop).get("dry", false):
		plots[index].wet = true


func _water_by_itself() -> void:
	for i in plots.size():
		if plots[i].tool == "sprinkler":
			for other in beside(i, true):
				_wet(other)
		elif plots[i].kind == "pond":
			for other in beside(i):
				_wet(other)


## Birds take two ripe crops a night, the dearest first, away from scarecrows.
func _birds(news: Array[String]) -> void:
	if not birds_about():
		return
	var open: Array[int] = []
	for i in plots.size():
		if ripe(i) and not guarded(i) and not plots[i].frame:
			open.append(i)
	open.sort_custom(func(a: int, b: int) -> bool:
		var first: int = worth(a).coins
		var second: int = worth(b).coins
		return a < b if first == second else first > second)
	for i in open.slice(0, 2):
		plots[i].last = plots[i].crop
		_clear(plots[i])
		lost += 1
	if not open.is_empty():
		news.append("Birds took %s" % _count(mini(2, open.size()), "ripe crop", "ripe crops"))


func _freeze(news: Array[String]) -> void:
	var gone := 0
	for plot in plots:
		if plot.crop == "":
			continue
		var kind := crop(plot.crop)
		if kind.get("hardy", false):
			plot.sweet = kind.get("sweet", 0) > 0
		elif not plot.frame:
			plot.last = plot.crop
			_clear(plot)
			gone += 1
	lost += gone
	news.push_front("Frost. It took %s" % _count(gone, "tender plant", "tender plants") if gone > 0 else "Frost, and nothing was lost")


## Each strawberry that has borne, and was watered, sends one runner into an
## empty plot beside it.
func _run(bearing: Array[int], news: Array[String]) -> void:
	var made := 0
	for i in bearing:
		for side in SIDES:
			var other := at(cell(i) + side)
			if other < 0 or plots[other].kind != "soil" or plots[other].crop != "" or plots[other].tool != "":
				continue
			_put(plots[other], plots[i].crop)
			plots[other].runner = true
			plots[other].good = 1 if plots[other].rich else 0
			plots[other].rich = false
			made += 1
			break
	if made > 0:
		news.append(_count(made, "new runner has", "new runners have") + " taken root")


# --- Words -------------------------------------------------------------------

func _count(many: int, one: String, more: String) -> String:
	return "%d %s" % [many, one if many == 1 else more]


func _no(say: String) -> Dictionary:
	return {"did": "", "say": say}


func _did(did: String, say: String) -> Dictionary:
	return {"did": did, "say": say}


## A plot in words.
func look(index: int, hand := "") -> String:
	var plot := plots[index]
	match plot.kind:
		"stone": return "Stone. Nothing grows here"
		"pond": return "A pool. The plots beside it are always wet"
		"fence": return "A fence for canes to climb"
		"weeds": return "Weeds. Pulling them takes 2 energy"
		"locked": return "More ground, for %d coins" % int(garden.get("land", 10))
	match plot.tool:
		"sprinkler": return "A sprinkler. It waters the plots around it every morning"
		"scarecrow": return "A scarecrow. Birds leave the plots around it alone"
	if plot.crop == "":
		var soil := "Wet soil" if plot.wet else "Dry soil"
		if plot.rich:
			soil = "Rich soil. What grows here sells for half as much again"
		elif garden.get("rotation", false) and plot.last != "":
			soil += ", tired of %s" % called(plot.last, 2)
		return soil if hand != "tool:trowel" else "Nothing to pull up here"
	var kind := crop(plot.crop)
	var value := worth(index)
	var why: String = "" if value.why.is_empty() else " (%s)" % ", ".join(value.why)
	if ripe(index):
		return "A ripe %s, worth %d%s" % [plot.crop, value.coins, why]
	var more: int = takes(plot.crop) - int(plot.age)
	var state := "watered" if plot.wet else "dry"
	if kind.get("dry", false):
		state = "too wet to grow tonight" if plot.wet else "dry, as it likes"
	if more > nights_left() and not kind.get("rain", false):
		return "%s: %s to go, and only %d left. It won't be ripe in time" % [str(plot.crop).capitalize(), _count(more, "night", "nights"), nights_left()]
	return "%s: %s to go, %s. Worth %d%s" % [str(plot.crop).capitalize(), _count(more, "night", "nights"), state, value.coins, why]


## A seed in words, for the line under the field.
func about(crop_name: String) -> String:
	var kind := crop(crop_name)
	var say := "%s: %d to plant, sells for %d, %s" % [crop_name.capitalize(), int(kind.get("cost", 0)), price(crop_name), _count(takes(crop_name), "night", "nights")]
	if kind.has("say") and not classic():
		say += ". " + str(kind.say)
	if not can_ripen(crop_name):
		say = "%s: too late, it needs %s" % [crop_name.capitalize(), _count(takes(crop_name), "night", "nights")]
	elif frost_ahead(crop_name) > 0:
		say += ". Frost on day %d would take it" % frost_ahead(crop_name)
	return say


# --- Keeping it --------------------------------------------------------------

func kept() -> Dictionary:
	var rows := []
	for plot in plots:
		rows.append([plot.kind, plot.crop, plot.age, plot.wet, plot.last, plot.rich, plot.good, plot.bore, plot.put, plot.runner, plot.tool, plot.frame, plot.sweet, plot.swell])
	return {"plots": rows, "coins": coins, "day": day, "energy": energy, "strength": strength, "orders": orders.duplicate(true), "sold": sold.duplicate(), "tally": tally.duplicate(true), "bonus": bonus, "spent": spent, "started": started, "lost": lost, "morning": morning, "rain_next": rain_next, "rng": str(rng.state), "seed": str(rng.seed)}


## Puts a kept garden back. False, with nothing to trust, when it is not one
## this garden could have made.
func restore(from: Variant) -> bool:
	if not from is Dictionary or not from.get("plots") is Array or from.plots.size() != plots.size():
		return false
	for key in ["coins", "day", "energy", "strength", "bonus", "spent", "started", "lost"]:
		if not _whole(from.get(key), 0, 1000000 if key in ["coins", "bonus", "spent", "started"] else 999):
			return false
	if from.day < 1 or from.day > days or from.energy > from.strength + 3 or not from.strength in [strength, strength + 3]:
		return false
	var kinds := {"soil": true}
	var rows: Array[Dictionary] = []
	for i in plots.size():
		var row: Variant = from.plots[i]
		if not row is Array or row.size() != 14:
			return false
		for text in [0, 1, 4, 10]:
			if not row[text] is String:
				return false
		for number in [2, 6, 7, 8, 13]:
			if not _whole(row[number], -1 if number == 6 else 0, 999):
				return false
		for flag in [3, 5, 9, 11, 12]:
			if not row[flag] is bool:
				return false
		# Weeds can be pulled and ground bought. Nothing else changes kind.
		if row[0] != plots[i].kind and not (row[0] == "soil" and plots[i].kind in ["weeds", "locked"]):
			return false
		if (row[1] != "" and (crop(row[1]).is_empty() or row[0] != "soil")) or not row[10] in ["", "sprinkler", "scarecrow"]:
			return false
		rows.append({"kind": row[0], "crop": row[1], "age": row[2], "wet": row[3], "last": row[4], "rich": row[5], "good": row[6], "bore": row[7], "put": row[8], "runner": row[9], "tool": row[10], "frame": row[11], "sweet": row[12], "swell": mini(row[13], SWELLS_MOST)})
	if not from.get("orders") is Array or from.orders.size() != orders.size():
		return false
	var own: Array[Dictionary] = []
	for i in orders.size():
		var one: Variant = from.orders[i]
		if not one is Dictionary or not one.get("got") is Dictionary or not one.get("state") in ["open", "done", "late"]:
			return false
		for name_ in one.got:
			if not order(i).wants.has(name_) or not _whole(one.got[name_], 0, int(order(i).wants[name_])):
				return false
		own.append({"got": one.got.duplicate(), "state": one.state})
	var prices := {}
	var counts := {}
	if from.get("sold") is Dictionary:
		for name_ in from.sold:
			if name_ is String and (from.sold[name_] is float or from.sold[name_] is int) and is_finite(from.sold[name_]):
				prices[name_] = clampf(from.sold[name_], 0.0, 999.0)
	if from.get("tally") is Dictionary:
		for name_ in from.tally:
			var count: Variant = from.tally[name_]
			if name_ is String and count is Array and count.size() == 2 and _whole(count[0], 0, 9999) and _whole(count[1], 0, 999999):
				counts[name_] = count.duplicate()
	plots = rows
	orders = own
	sold = prices
	tally = counts
	for key in ["coins", "day", "energy", "strength", "bonus", "spent", "started", "lost"]:
		set(key, from[key])
	morning = from.morning if from.get("morning") is String else ""
	rain_next = from.rain_next if from.get("rain_next") is bool else false
	if from.get("seed") is String and from.seed.is_valid_int():
		rng.seed = from.seed.to_int()
	if from.get("rng") is String and from.rng.is_valid_int():
		rng.state = from.rng.to_int()
	return true


func _whole(value: Variant, least: int, most: int) -> bool:
	return value is int and value >= least and value <= most


## Stars, each earned on its own: the purse, every order, and a fine purse.
func stars() -> Array[bool]:
	var all := true
	for own in orders:
		all = all and own.state == "done"
	var goals: Array = garden.get("goals", [0, 0])
	return [coins >= int(goals[0]), all, coins >= int(goals[1])]
