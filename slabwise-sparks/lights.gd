extends RefCounted
## What is different about the festival's towers. Each class is one of
## Slabwise's twists: it hears every landing and says what a storey still needs.

const Twist := preload("res://layers/slabwise/twist.gd")
const NAMES := ["ruby", "citrine", "emerald", "aqua", "sapphire", "amethyst"]
const TINTS := ["e3386b", "f6b93b", "12a87e", "2ee6c5", "2f6bea", "7b4fe0"]
const FLAME := "ffb84a"


## A lantern on the wall for every perfect, in the slab's own colour.
class Lanterns extends Twist:
	func landed(info: Dictionary) -> void:
		if info.perfect and site.lights.size() < 60:
			hang(site, info, Color(TINTS[posmod(int(info.tint), 6)]).lightened(0.35), 1 if site.height % 2 == 0 else 0)

	static func hang(on: RefCounted, info: Dictionary, colour: Color, face: int) -> void:
		var at: Vector3 = info.at
		at[face * 2] += info.size[face * 2] * 0.5 + 0.12
		on.lights.append({"at": at, "colour": colour, "size": 0.42})


## A flame that a perfect feeds and other landings starve.
class Flame extends Twist:
	var most := 0
	var left := 0
	var lost := 0

	func storey(plan: Dictionary) -> void:
		most = int(plan.get("flame", 0)) + (1 if site.easy and plan.has("flame") else 0)
		left = most
		_show()

	func _show() -> void:
		if most > 0:
			site.flames = [{"colour": Color(FLAME), "strength": float(left) / most}]
		elif site.plan.twists.has("fuse") == false or not site.storey_plan().has("fuse"):
			site.flames = []

	func landed(info: Dictionary) -> void:
		if most == 0:
			return
		left = most if info.perfect else left - 1
		_starved()

	func missed() -> void:
		if most > 0:
			left = maxi(left - 1, 1)
			_show()

	func _starved() -> void:
		if left <= 0:
			left = most
			lost += 1
			site.lose_life("The flame went out. You light it again.")
		_show()

	func line() -> String:
		if most == 0:
			return ""
		return "The flame is high" if left == most else ("The flame is low: it needs a perfect" if left == 1 else "The flame is sinking")

	func star(one: Dictionary) -> bool:
		return one["is"] == "kept" and lost == 0 and site.stats.goes == 1

	func keep() -> Dictionary:
		return {"lost": lost}

	func back(kept: Dictionary) -> void:
		lost = kept.lost


## A row of paper lanterns that asks for one colour after another.
class Asks extends Twist:
	var colours: Array = []
	var need := 0
	var have := 0
	var all := 0
	var turn := 0

	func storey(plan: Dictionary) -> void:
		colours = plan.get("asks", [])
		need = int(plan.get("lanterns", 0))
		have = 0
		turn = 0

	func asked() -> int:
		return int(colours[turn % colours.size()])

	func slab(spec: Dictionary, index: int) -> void:
		if colours.is_empty():
			return
		var from := hash([site.seed_number, site.storey, index]) % colours.size()
		spec.tints = range(colours.size()).map(func(i: int) -> int: return int(colours[(from + i) % colours.size()]))
		spec.tint = spec.tints[0]
		spec.want = asked()
		spec.hurry = 0.05 if site.easy else 0.1

	func landed(info: Dictionary) -> void:
		if colours.is_empty() or int(info.tint) != asked():
			return
		have += 2 if info.perfect else 1
		all += 2 if info.perfect else 1
		turn += 1
		Lanterns.hang(site, info, Color(TINTS[int(info.tint)]).lightened(0.35), 0)
		site.happened.emit("burst", {"at": info.at + Vector3(0, 1.5, 0), "colour": Color(TINTS[int(info.tint)]), "size": 1.0, "sound": "flame", "say": "Two lanterns lit!" if info.perfect else "A lantern lit"})

	func line() -> String:
		if colours.is_empty():
			return ""
		var now := "Asks for %s. Lit %d of %d" % [NAMES[asked()], mini(have, need), need]
		if not site.active.is_empty():
			now += ". Now %s" % NAMES[site.tint_of(site.active[0], site.t)]
		return now

	func unmet() -> String:
		return "" if colours.is_empty() or have >= need else "The row needed %d lanterns, and has %d." % [need, have]

	func star(one: Dictionary) -> bool:
		return one["is"] == "lanterns" and all >= int(one.n)

	func keep() -> Dictionary:
		return {"all": all}

	func back(kept: Dictionary) -> void:
		all = kept.all


## Perfects in a row charge a rocket; the player says when it goes.
class Rockets extends Twist:
	const SIZES := ["", "small", "middling", "big", "giant"]
	var programme: Array = []
	var charge := 0
	var biggest := 0

	func storey(plan: Dictionary) -> void:
		programme = plan.get("programme", []).duplicate()
		charge = 0

	func landed(info: Dictionary) -> void:
		if not site.storey_plan().has("programme"):
			return
		if info.perfect:
			charge = mini(charge + 1, 4)
		else:
			charge = 0

	func missed() -> void:
		charge = 0

	func button() -> Dictionary:
		if not site.storey_plan().has("programme"):
			return {}
		return {"text": "Launch", "under": "No charge" if charge == 0 else str(SIZES[charge]).capitalize(), "on": charge > 0}

	func press() -> void:
		if charge == 0:
			return
		var best := -1
		for i in programme.size():
			if int(programme[i]) <= charge and (best < 0 or int(programme[i]) > int(programme[best])):
				best = i
		var words := "Up it goes! The crowd had enough of those"
		if best >= 0:
			words = "Up it goes: %s, just as they asked" % SIZES[int(programme[best])]
			programme.remove_at(best)
		biggest = maxi(biggest, charge)
		var top: Vector3 = site.stacks[0].at
		for i in charge:
			site.happened.emit("burst", {"at": top + Vector3(i * 2.2 - (charge - 1) * 1.1, 3.0 + i % 2 * 1.4, -(i * 2.2 - (charge - 1) * 1.1)), "colour": Color(TINTS[(site.height + i * 2) % 6]).lightened(0.2), "size": 1.0 + charge * 0.8, "say": words})
		charge = 0

	func line() -> String:
		if not site.storey_plan().has("programme"):
			return ""
		if programme.is_empty():
			return "The programme is done"
		return "To launch: " + ", ".join(programme.map(func(n: int) -> String: return SIZES[n]))

	func unmet() -> String:
		# What is charged when the storey ends goes up by itself.
		if charge > 0 and not programme.is_empty():
			press()
		return "" if programme.is_empty() else "The programme isn't finished: %s to go." % ", ".join(programme.map(func(n: int) -> String: return SIZES[n]))

	func star(one: Dictionary) -> bool:
		return one["is"] == "rocket" and biggest >= int(one.n)

	func keep() -> Dictionary:
		return {"biggest": biggest}

	func back(kept: Dictionary) -> void:
		biggest = kept.biggest


## Sparks light the ledges that cutting leaves behind.
class Ledges extends Twist:
	const WIDE := 0.3
	const DEEP := 6
	var need := 0
	var have := 0
	var all := 0
	var dark: Array = []           # ledges not lit yet: {at, height, light}

	func storey(plan: Dictionary) -> void:
		need = int(plan.get("ledges", 0))
		have = 0

	func landed(info: Dictionary) -> void:
		if info.perfect:
			var lit := 0
			for one: Dictionary in dark:
				if site.height - int(one.height) <= DEEP:
					site.lights[int(one.light)] = {"at": one.at, "colour": Color("ffd98a"), "size": 0.42}
					lit += 1
			dark.clear()
			have += lit
			all += lit
			site.lights = site.lights.duplicate()
			if lit > 0:
				site.happened.emit("burst", {"at": info.at + Vector3(0, 1, 0), "colour": Color(FLAME), "size": 1.5, "sound": "flame", "say": "%s lit" % ("A ledge" if lit == 1 else "%d ledges" % lit)})
		elif info.cut >= WIDE:
			# The ledge is on the slab below, on the side the cut left bare.
			var a := int(info.slab.axis) * 2
			var side := -signf(info.pieces[0].at[a] - info.at[a])
			var at: Vector3 = info.at
			at[a] += side * (info.size[a] + info.cut) * 0.5
			at.y -= info.size.y * 0.5 - 0.16
			dark.append({"at": at, "height": site.height, "light": site.lights.size()})
			site.lights.append({"at": at, "colour": Color("6f5fc4"), "size": 0.3})

	func line() -> String:
		return "Ledges lit: %d of %d. Waiting: %d" % [mini(have, need), need, dark.size()]

	func unmet() -> String:
		return "" if have >= need else "This storey needed %d ledges lit, and has %d." % [need, have]

	func star(one: Dictionary) -> bool:
		return one["is"] == "ledges" and all >= int(one.n)

	func keep() -> Dictionary:
		return {"all": all, "dark": dark.duplicate(true)}

	func back(kept: Dictionary) -> void:
		all = kept.all
		dark = kept.dark.duplicate(true)


## The only light is what the last perfect threw.
class Dark extends Twist:
	var bright := 1.0
	var blind := 0

	func storey(_plan: Dictionary) -> void:
		bright = 1.0

	func landed(info: Dictionary) -> void:
		if bright <= 0.05 and not info.perfect:
			blind += 1
		bright = 1.0 if info.perfect else maxf(bright - (0.3 if site.easy else 0.42), 0.0)

	func light() -> float:
		return bright

	func line() -> String:
		return "Your sparks are bright" if bright > 0.9 else ("The light is fading" if bright > 0.05 else "Dark. Only a perfect brings light")

	func star(one: Dictionary) -> bool:
		return one["is"] == "dark" and blind <= int(one.n)

	func keep() -> Dictionary:
		return {"blind": blind}

	func back(kept: Dictionary) -> void:
		blind = kept.blind


## Two flames, and a slab feeds the one of its own colour.
class TwoFlames extends Twist:
	const PAIR := [0, 2]
	var most := 5
	var left := [5, 5]
	var lost := 0

	func storey(plan: Dictionary) -> void:
		most = int(plan.get("two", 5)) + (2 if site.easy else 0)
		left = [most, most]
		_show()

	func _show() -> void:
		site.flames = []
		for i in 2:
			site.flames.append({"colour": Color(TINTS[PAIR[i]]).lightened(0.25), "strength": float(left[i]) / most})

	func slab(spec: Dictionary, index: int) -> void:
		var first := hash([site.seed_number, site.storey, index]) % 2
		spec.tints = [PAIR[first], PAIR[1 - first]]
		spec.tint = spec.tints[0]
		spec.want = PAIR[0 if left[0] <= left[1] else 1]
		spec.hurry = 0.04 if site.easy else 0.08

	func landed(info: Dictionary) -> void:
		var fed := PAIR.find(int(info.tint))
		for i in 2:
			left[i] -= 1
		if fed >= 0:
			left[fed] = most if info.perfect else left[fed] + 1
		for i in 2:
			if left[i] <= 0:
				left = [most, most]
				lost += 1
				site.lose_life("The %s flame went out. You light both again." % ("red" if i == 0 else "green"))
				break
		_show()

	func line() -> String:
		var now := "Red %d, green %d" % [left[0], left[1]]
		if not site.active.is_empty():
			now += ". This slab feeds %s" % ("red" if site.tint_of(site.active[0], site.t) == PAIR[0] else "green")
		return now

	func star(one: Dictionary) -> bool:
		return one["is"] == "kept" and lost == 0 and site.stats.goes == 1

	func keep() -> Dictionary:
		return {"lost": lost}

	func back(kept: Dictionary) -> void:
		lost = kept.lost


## A fuse that climbs the tower behind the player.
class Fuse extends Twist:
	const START := 5.0
	const BACK := 1.3
	var rate := 0.0
	var gap := START               # slabs between it and the top

	func storey(plan: Dictionary) -> void:
		rate = float(plan.get("fuse", 0.0)) * (0.75 if site.easy else 1.0)
		gap = maxf(gap, START)
		_show()

	func _show() -> void:
		if rate <= 0.0:
			return
		var top: Dictionary = site.stacks[0]
		site.flames = [{"colour": Color("ff6a4d"), "strength": 0.8, "at": Vector3(top.at.x + top.size.x * 0.5 + 0.25, top.at.y - gap * top.size.y, top.at.z + top.size.z * 0.5 + 0.25)}]

	func step(delta: float) -> void:
		if rate <= 0.0 or site.height == 0:
			return
		gap -= rate * delta
		if gap <= 0.0:
			gap = START
			site.lose_life("The fuse caught up with you. It starts again lower down.")
		_show()

	func landed(info: Dictionary) -> void:
		if rate > 0.0:
			gap = minf(gap + 1.0 + (BACK if info.perfect else 0.0) * (0.6 if gap > 6.0 else 1.0), 12.0)

	func line() -> String:
		return "" if rate <= 0.0 else "The fuse is %d %s below" % [ceili(gap), "slab" if ceili(gap) == 1 else "slabs"]

	func star(one: Dictionary) -> bool:
		return one["is"] == "ahead" and gap >= float(one.n)
