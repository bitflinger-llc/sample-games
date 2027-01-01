extends RefCounted
## The hive's own journey: seven skies, what guards them, and the honey-lamps
## a kite can carry. It is all handed over as rules of Skylark Volley's, so
## nothing here moves or draws anything. Each sky's `swarms` are what layer.gd
## sends on the clock: [second, shape, how many, where, what to say].

const Shapes := preload("shapes.gd")


static func open() -> void:
	Variations.set_rule("journey", campaign())
	Variations.set_rule("shapes", Shapes.all())
	Variations.set_rule("tails", lamps())
	Variations.set_rule("art", art())
	var more: Dictionary = Variations.rule("raiders.more").duplicate(true)
	more["hornet"] = {"art": "hornet", "one": "a hornet"}
	more["guard"] = {"health": 4, "speed": 100, "sway": 0, "shots": 0.0, "points": 40, "size": 19, "colour": "2ee6c5", "art": "hornet", "one": "a hornet guard"}
	more["cell"] = {"health": 16, "speed": 50, "sway": 0, "shots": 0.0, "points": 60, "size": 27, "colour": "6f5be8", "art": "cell", "one": "a wax cell"}
	more["drone"] = {"health": 13, "speed": 100, "sway": 90, "shots": 1.7, "points": 60, "size": 25, "colour": "19a99a", "art": "drone", "one": "a drone", "fire": {"do": "fan", "n": 3, "spread": 34, "speed": 180}}
	Variations.set_rule("raiders.more", more)
	Variations.set_rule("guardians", guardians())


static func art() -> Dictionary:
	return {
		"hornet": [["pearl", [0.1, -0.3, 1.15, -1, 1, -0.25, 0.2, 0.05], true], ["base", [0, 1.35, 0.36, 0.2, 0.3, -0.7, 0, -0.95]], ["light", [0, 1.35, -0.36, 0.2, -0.3, -0.7, 0, -0.95]], ["ink", [-0.35, 0.15, 0.35, 0.15, 0.33, -0.12, -0.33, -0.12]], ["ink", [-0.2, 0.7, 0.2, 0.7, 0.29, 0.44, -0.29, 0.44]]],
		"drone": [["pearl", [0.2, -0.3, 1.3, -0.8, 1.15, 0, 0.3, 0.15], true], ["base", [0, 1.05, 0.6, 0.45, 0.55, -0.55, 0, -0.95]], ["light", [0, 1.05, -0.6, 0.45, -0.55, -0.55, 0, -0.95]], ["ink", [-0.6, 0.2, 0.6, 0.2, 0.58, -0.05, -0.58, -0.05]], ["ink", [-0.38, 0.66, 0.38, 0.66, 0.54, 0.45, -0.54, 0.45]], ["ff9db0", [0.1, -0.5, 0.36, -0.62, 0.32, -0.32], true]],
		"cell": [["base", [0, -1, 0.87, -0.5, 0.87, 0.5, 0, 1, -0.87, 0.5, -0.87, -0.5]], ["light", [0, -1, 0.87, -0.5, 0.5, -0.29, 0, -0.58, -0.5, -0.29, -0.87, -0.5]], ["deep", [0, -0.58, 0.5, -0.29, 0.5, 0.29, 0, 0.58, -0.5, 0.29, -0.5, -0.29]], ["ff9db0", [0, -0.22, 0.2, 0, 0, 0.22, -0.2, 0]]],
		"nest": [["base", [0, -1.2, 0.8, -0.8, 1.05, 0, 0.7, 0.8, 0, 1.15, -0.7, 0.8, -1.05, 0, -0.8, -0.8]], ["light", [0, -1.2, -0.8, -0.8, -1.05, 0, -0.6, -0.1, 0, -0.5]], ["dark", [1.05, 0, 0.7, 0.8, 0, 1.15, 0.1, 0.5, 0.6, 0.2]], ["deep", [0, -0.42, 0.42, -0.2, 0.42, 0.3, 0, 0.54, -0.42, 0.3, -0.42, -0.2]], ["ffb52e", [0, -0.2, 0.22, 0.05, 0, 0.32, -0.22, 0.05]]],
		"chief": [["pearl", [0.15, -0.3, 1.5, -1.05, 1.35, -0.1, 0.3, 0.15], true], ["base", [0, 1.45, 0.5, 0.3, 0.42, -0.6, 0, -0.9]], ["light", [0, 1.45, -0.5, 0.3, -0.42, -0.6, 0, -0.9]], ["ink", [-0.5, 0.25, 0.5, 0.25, 0.46, -0.05, -0.46, -0.05]], ["ink", [-0.28, 0.8, 0.28, 0.8, 0.42, 0.5, -0.42, 0.5]], ["ff6f91", [0.06, -0.5, 0.34, -0.66, 0.28, -0.3], true]],
		"hive-queen": [["pearl", [0.2, -0.35, 1.35, -1.25, 1.65, -0.5, 0.35, 0.1], true], ["light", [0.3, 0, 1.4, -0.15, 1.05, 0.35, 0.3, 0.3], true], ["base", [0, 1.7, 0.55, 0.55, 0.5, -0.45, 0, -0.8]], ["dark", [0, 1.7, -0.55, 0.55, -0.5, -0.45, 0, -0.8]], ["ink", [-0.52, 0.35, 0.52, 0.35, 0.5, 0.08, -0.5, 0.08]], ["ink", [-0.4, 0.85, 0.4, 0.85, 0.52, 0.6, -0.52, 0.6]], ["ink", [-0.16, 1.3, 0.16, 1.3, 0.28, 1.08, -0.28, 1.08]],
			["ffd98a", [-0.42, -0.72, -0.5, -1.3, -0.2, -1, 0, -1.45, 0.2, -1, 0.5, -1.3, 0.42, -0.72, 0, -0.6]], ["ff6f91", [0.08, -0.3, 0.36, -0.46, 0.3, -0.12], true]],
	}


static func lamps() -> Dictionary:
	return {
		"lure": {"name": "Lure lamp", "short": "Lure", "about": "Throw it ahead, and every hornet leaves its shape for it, for 3.6 seconds. Ready again after 12. No extra harm.", "act": Shapes.lure, "wait": 12.0, "button": "Lure"},
		"smoke": {"name": "Smoke lamp", "short": "Smoke", "about": "Hornets near you turn slow and can't sting for 4 seconds. Ready again after 14. No use against shots.", "act": Shapes.smoke, "wait": 14.0, "button": "Smoke"},
		"wax": {"name": "Wax lamp", "short": "Wax", "about": "A coat of wax takes one hit for you, then sets again in 26 seconds.", "shield": 26.0},
		"bee": {"name": "Bee lamp", "short": "Bee", "about": "A bee of light that finds its own way: 2.5 harm, once a second. Good against files, poor against wax.", "spark": 6, "harm": 2.5},
		"amber": {"name": "Amber lamp", "short": "Amber", "about": "Every fifth volley adds a splinter of 3 harm that goes through everything. Best against cells and what is behind them.", "needle": 5, "harm": 3.0},
	}


static func _swarm(form: String, many: int, x := 0.5, tell := 0.35) -> Dictionary:
	return {"do": "send", "kind": "hornet", "form": form, "many": many, "x": x, "tell": tell, "lasts": 1.6, "show": "none", "hint": ""}


static func guardians() -> Dictionary:
	return {
		"chief-scout": {"name": "Chief Scout", "size": 38, "colour": "2ee6c5", "art": "chief", "points": 400, "y": 0.22, "roam": 0.32, "rate": 1.0, "say": "Chief Scout calls the others in", "phases": [
			{"health": 200, "rest": 0.94, "attacks": [_swarm("stream", 6, 0.2), {"do": "fan", "n": 5, "spread": 66, "speed": 180, "times": 2, "every": 0.7, "tell": 0.8}, _swarm("vee", 7, 0.5), {"do": "charge", "tell": 1.2}]}]},
		"doorkeeper": {"name": "The Doorkeeper", "size": 42, "colour": "19a99a", "art": "drone", "points": 500, "y": 0.2, "roam": 0.3, "rate": 0.8, "say": "The Doorkeeper: every wall has a door", "phases": [
			{"health": 210, "rest": 0.86, "attacks": [_swarm("door", 0, 0.2), {"do": "ring", "n": 20, "gap": 46, "speed": 150, "tell": 0.8}, _swarm("door", 0, 0.8), {"do": "fan", "n": 5, "spread": 60, "speed": 180, "times": 2, "every": 0.6, "tell": 0.8}]}]},
		"paper-nest": {"name": "The Paper Nest", "size": 58, "colour": "6f5be8", "art": "nest", "points": 1000, "y": 0.22, "roam": 0.12, "rate": 0.5, "say": "The Paper Nest: break the cells round it first", "open": "The cells are gone: fire at the heart", "last": "The Paper Nest falls to pieces", "phases": [
			{"health": 130, "rest": 1.1, "armour": {"kind": "cell", "many": 4, "reach": 104, "spin": 0.5}, "attacks": [_swarm("ring", 11), {"do": "fan", "n": 5, "spread": 56, "speed": 170, "times": 3, "every": 0.6, "tell": 0.7}, _swarm("stream", 6, 0.8)]},
			{"health": 150, "rest": 0.94, "say": "New cells grow on the other side", "armour": {"kind": "cell", "many": 5, "reach": 112, "spin": -0.7}, "attacks": [_swarm("pincers", 10), {"do": "ring", "n": 20, "gap": 46, "speed": 150, "tell": 0.8}, _swarm("ring", 12), {"do": "fan", "n": 5, "spread": 60, "speed": 180, "times": 3, "every": 0.6, "tell": 0.7}]}]},
		"smoke-warden": {"name": "The Smoke Warden", "size": 44, "colour": "19a99a", "art": "drone", "points": 700, "y": 0.21, "roam": 0.32, "rate": 0.9, "say": "The Smoke Warden fans the grey", "phases": [
			{"health": 280, "rest": 0.79, "attacks": [{"do": "clouds", "tell": 0.4}, _swarm("pincers", 10), {"do": "fan", "n": 5, "spread": 64, "speed": 185, "times": 2, "every": 0.6, "tell": 0.8}, _swarm("door", 0, 0.8), {"do": "charge", "tell": 1.2}]}]},
		"brood-hall": {"name": "The Brood Comb", "size": 62, "colour": "7b4fe0", "art": "nest", "points": 1400, "y": 0.22, "roam": 0.16, "rate": 0.5, "say": "The Brood Comb: three coats of cells", "open": "The cells are gone: fire at the heart", "last": "The Brood Comb is empty", "phases": [
			{"health": 110, "rest": 0.94, "armour": {"kind": "cell", "many": 4, "reach": 108, "spin": 0.6}, "attacks": [_swarm("spiral", 12, 0.4), {"do": "fan", "n": 5, "spread": 60, "speed": 180, "tell": 0.7}]},
			{"health": 120, "rest": 0.86, "say": "A second coat", "armour": {"kind": "cell", "many": 5, "reach": 114, "spin": -0.8}, "attacks": [_swarm("ring", 13), {"do": "ring", "n": 22, "gap": 44, "speed": 155, "tell": 0.8}, _swarm("stream", 7, 0.2)]},
			{"health": 120, "rest": 0.72, "say": "The last coat, and everyone is awake", "armour": {"kind": "guard", "many": 9, "reach": 118, "spin": 1.1}, "attacks": [_swarm("door", 0, 0.2), {"do": "curtain", "wide": 210, "speed": 170, "tell": 0.9}, _swarm("pincers", 12)]}]},
		"hive-queen": {"name": "The Hive Queen", "size": 56, "colour": "2ee6c5", "art": "hive-queen", "points": 3500, "y": 0.27, "roam": 0.34, "rate": 0.95, "say": "The Hive Queen never shoots. She sends", "open": "Her guards are down: fire!", "last": "The Hive Queen bows, and the swarm goes home", "phases": [
			{"health": 190, "rest": 0.86, "dip": 0.07, "armour": {"kind": "guard", "many": 8, "reach": 104, "spin": 0.9}, "attacks": [_swarm("vee", 9, 0.35), _swarm("pincers", 12), {"do": "charge", "tell": 1.2}, _swarm("stream", 8, 0.8)]},
			{"health": 210, "rest": 0.72, "dip": 0.09, "say": "She calls her guards again", "armour": {"kind": "guard", "many": 10, "reach": 110, "spin": -1.2}, "attacks": [_swarm("ring", 14), {"do": "gust", "tell": 0.6}, _swarm("door", 0, 0.2), {"do": "charge", "tell": 1.15}, _swarm("door", 0, 0.8)]},
			{"health": 240, "rest": 0.58, "dip": 0.11, "say": "Alone now, and furious", "attacks": [_swarm("spiral", 14, 0.4), {"do": "charge", "tell": 1.1}, _swarm("ring", 14), _swarm("vee", 11, 0.6), {"do": "charge", "tell": 1.1}, _swarm("stream", 10, 0.2)]}]},
	}


static func campaign() -> Dictionary:
	return {
		"id": "skylark-volley-swarm", "game": "Skylark Volley Swarm", "title": "Into the Hive", "start": "Fly to the hive", "wear": "honey-lamp", "faces": ["hornet"],
		"classic": "Classic swarm", "classic_sub": "The first level, with hornets", "classic_words": "The first Skylark Volley with hornets on top: a swarm every twenty seconds, bigger each time, and each from another side.",
		"picks": [0, 2, 4], "second": 3,
		"ending": ["The swarm goes home", "The hornets only wanted the honey-lamps back in the comb. You hang one there for them, and the hive hums itself to sleep."],
		"regions": [
			{"name": "The Orchard Sky", "skies": 2, "hour": 22.0, "ground": "roofs"},
			{"name": "The Outer Comb", "skies": 3, "hour": 17.75, "ground": "banks"},
			{"name": "The Heart of the Hive", "skies": 2, "hour": 0.0, "ground": "spires"},
		],
		"skies": skies(),
	}


static func skies() -> Array:
	return [
		{"id": "scouts", "heat": 1.2, "name": "The Scouts", "goal": "Hornets have found the lanterns. Meet their scouts.", "tip": "An outline shows where a swarm will fly before it does. A stream follows you: lead it up and away, because flown low it finds the lanterns.",
			"aims": [{"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "boss", "text": "Untouched by Chief Scout"}, {"kind": "streak", "n": 45, "text": "45 raiders in a row, none past and no hits"}], "guardian": "chief-scout",
			"swarms": [[5, "vee", 7, 0.5, "A wedge! Shoot the leader"], [12, "vee", 7, 0.25, "Another, on the left"], [20, "stream", 6, 0.2, "A stream: it follows you. Lead it away"], [31, "vee", 9, 0.7, "A wedge on the right"], [38, "stream", 7, 0.8, "A stream from the right"], [49, "vee", 7, 0.3, "Wedges, left and right"], [50, "vee", 7, 0.75, "Wedges, left and right"], [59, "stream", 9, 0.2, "A long stream"]],
			"flights": [[1, "gnat", 4, 0.5, "file"], [9, "gnat", 4, 0.7], [16, "drone", 1, 0.5, "file", "perch"], [23, "drone", 1, 0.7, "file", "perch"], [26, "gnat", 7, 0.5, "vee"], [35, "wasp", 3, 0.4, "row"], [44, "drone", 2, 0.5, "row", "perch"], [55, "gnat", 8, 0.2, "pair"], [60, "drone", 2, 0.5, "row", "perch"], [66, "wasp", 5, 0.5, "row"]]},
		{"id": "walls-of-wings", "heat": 1.28, "name": "Walls of Wings", "goal": "Find the door in every wall.", "tip": "A wall comes from the side, too wide to fly round. The green line runs through its door: be level with it.",
			"aims": [{"kind": "hits", "n": 1, "text": "Hit no more than once"}, {"kind": "boss", "text": "Untouched by the Doorkeeper"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}], "guardian": "doorkeeper",
			"swarms": [[4, "door", 0, 0.2, "A wall: get level with the door"], [13, "door", 0, 0.8, "From the right"], [21, "pincers", 10, 0.5, "Pincers: leave the place where they meet"], [31, "door", 0, 0.2, "A wall on the left"], [35, "door", 0, 0.8, "And one on the right"], [45, "pincers", 12, 0.5, "Pincers!"], [54, "vee", 9, 0.4, "A wedge"], [62, "door", 0, 0.2, "Two walls, one after the other"], [65, "door", 0, 0.2, "Two walls, one after the other"]],
			"flights": [[1, "gnat", 5, 0.4, "stair"], [9, "gnat", 5, 0.7, "row"], [17, "drone", 1, 0.3, "file", "perch"], [23, "archer", 1, 0.6, "file", "perch"], [26, "moth", 6, 0.5, "row"], [34, "wasp", 3, 0.5, "row"], [40, "drone", 2, 0.5, "row", "perch"], [47, "archer", 2, 0.5, "row", "perch"], [50, "gnat", 7, 0.5, "row"], [58, "wasp", 4, 0.5, "stair"], [66, "drone", 2, 0.5, "row", "perch"], [71, "moth", 6, 0.5, "row"]]},
		{"id": "paper-nest", "heat": 1.32, "name": "The Paper Nest", "goal": "Break the first nest: cells first, then the heart.", "tip": "A ring closes where you are. Its gap is marked in green: go through while it is wide. You can also shoot a way out of the top.",
			"aims": [{"kind": "boss", "text": "Untouched by the Paper Nest"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "lines", "n": 5, "text": "5 lines of fire at the end"}], "guardian": "paper-nest",
			"swarms": [[5, "ring", 11, 0.5, "A ring: out through the gap"], [15, "stream", 7, 0.8, "A stream"], [25, "ring", 12, 0.5, "A ring"], [34, "door", 0, 0.2, "A wall"], [43, "ring", 12, 0.5, "A ring, and a wedge behind it"], [46, "vee", 9, 0.5, "A ring, and a wedge behind it"]],
			"flights": [[1, "gnat", 6, 0.5, "row"], [5, "drone", 1, 0.5, "file", "perch"], [10, "wasp", 4, 0.5, "row"], [20, "drone", 3, 0.5, "row", "perch"], [28, "wasp", 3, 0.6, "row"], [31, "gnat", 7, 0.3, "file", "swoop"], [38, "archer", 2, 0.5, "row", "perch"], [40, "moth", 6, 0.5, "row"], [45, "drone", 2, 0.3, "pair", "perch"], [51, "drone", 2, 0.5, "row", "perch"], [54, "lancer", 3, 0.5, "row", "dive"]]},
		{"id": "honey-run", "heat": 1.3, "name": "The Honey Run", "goal": "Catch 30 drops of honey before the hornets do.", "tip": "The honey falls where the swarm flies. A lure or some smoke buys you the time to fetch it.",
			"need": 30, "gather": "Honey", "aims": [{"kind": "seeds", "n": 52, "text": "52 drops of honey"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "hits", "n": 1, "text": "Hit no more than once"}],
			"swarms": [[4, "stream", 7, 0.2, "A stream: honey or hornets?"], [14, "spiral", 12, 0.4, "A spiral: the middle is quiet"], [27, "pincers", 12, 0.5, "Pincers!"], [36, "stream", 8, 0.8, "A stream"], [45, "spiral", 14, 0.6, "A spiral"], [58, "ring", 13, 0.5, "A ring"], [67, "stream", 8, 0.2, "Streams from both sides"], [69, "stream", 8, 0.8, "Streams from both sides"], [80, "spiral", 14, 0.4, "One more spiral"]],
			"flights": [[1, "seeds", 7, 0.5], [7, "seeds", 7, 0.3], [11, "gnat", 5, 0.7], [13, "drone", 2, 0.5, "row", "perch"], [16, "seeds", 8, 0.6], [22, "wasp", 3, 0.3, "row"], [26, "seeds", 7, 0.7, "rain"], [33, "drone", 1, 0.5, "file", "perch"], [38, "seeds", 8, 0.35], [42, "archer", 2, 0.5, "row", "perch"], [46, "seeds", 7, 0.6], [52, "captain", "chief-scout"], [54, "seeds", 7, 0.4, "rain"], [57, "drone", 2, 0.3, "pair", "perch"], [62, "gnat", 7, 0.5, "vee"], [64, "seeds", 8, 0.7], [70, "wasp", 4, 0.5, "row"], [72, "seeds", 7, 0.3], [78, "drone", 2, 0.5, "row", "perch"], [83, "seeds", 9, 0.5, "rain"]]},
		{"id": "grey-comb", "heat": 1.3, "name": "Smoke in the Comb", "goal": "Get through the smoke. Somebody is fanning it.", "tip": "Outlines show through the smoke, hornets don't. Trust the outline.",
			"aims": [{"kind": "boss", "text": "Untouched by the Smoke Warden"}, {"kind": "hits", "n": 1, "text": "Hit no more than once"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}], "guardian": "smoke-warden",
			"swarms": [[6, "vee", 9, 0.3, "A wedge, somewhere in there"], [14, "door", 0, 0.8, "A wall"], [23, "ring", 12, 0.5, "A ring"], [33, "pincers", 12, 0.5, "Pincers!"], [42, "vee", 9, 0.65, "Wedges"], [44, "vee", 9, 0.3, "Wedges"], [53, "stream", 9, 0.2, "A stream"], [63, "door", 0, 0.2, "A wall, and a ring after it"], [67, "ring", 13, 0.5, "A wall, and a ring after it"]],
			"flights": [[0.5, "cloud", 0.3, 0.5, 230], [2, "gnat", 6, 0.3, "stair"], [6, "drone", 1, 0.6, "file", "perch"], [10, "cloud", 0.7, 0.5, 230], [11, "wasp", 4, 0.6, "row"], [19, "lancer", 3, 0.5, "row", "dive"], [24, "cloud", 0.4, 0.6, 230], [28, "drone", 2, 0.5, "row", "perch"], [33, "wasp", 3, 0.5, "row"], [38, "cloud", 0.7, 0.5], [39, "gnat", 7, 0.5, "row"], [44, "drone", 2, 0.5, "row", "perch"], [49, "cloud", 0.3, 0.5, 240], [50, "archer", 1, 0.4, "file", "perch"], [58, "wasp", 4, 0.5, "vee"], [64, "archer", 2, 0.5, "row", "perch"], [71, "cloud", 0.5, 0.7], [72, "moth", 6, 0.5, "row"]]},
		{"id": "brood-hall", "heat": 1.15, "name": "The Brood Hall", "goal": "Thread the wax walls in the dark, and empty the brood comb.", "tip": "It is dark in the hive. Wax walls stop every shot. Keep three lanterns lit behind you, or the way home is lost.",
			"dark": true, "guard": 3, "aims": [{"kind": "gates", "n": 6, "text": "Through all six wax walls"}, {"kind": "boss", "text": "Untouched by the Brood Comb"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}], "guardian": "brood-hall",
			"swarms": [[8, "stream", 7, 0.2, "A stream in the dark"], [18, "ring", 13, 0.5, "A ring"], [30, "spiral", 14, 0.6, "A spiral"], [44, "pincers", 12, 0.5, "Pincers!"], [53, "vee", 11, 0.5, "A wedge"], [64, "stream", 9, 0.8, "A stream"]],
			"flights": [[0.5, "glow", 0.5], [2, "gate", 0.4, 260], [6, "gnat", 6, 0.6, "row"], [9, "drone", 1, 0.4, "file", "perch"], [13, "gate", 0.68, 250], [15, "glow", 0.3], [23, "drone", 2, 0.5, "row", "perch"], [26, "gate", 0.35, 240], [31, "archer", 2, 0.5, "row", "perch"], [37, "glow", 0.7], [38, "gate", 0.6, 240], [39, "shade", 5, 0.5, "row"], [46, "drone", 2, 0.5, "row", "perch"], [49, "gate", 0.35, 240], [57, "glow", 0.4], [58, "gate", 0.7, 230], [60, "lancer", 3, 0.5, "row", "dive"], [65, "archer", 1, 0.5, "file", "perch"], [70, "shade", 5, 0.5, "vee"]]},
		{"id": "hive-queen", "heat": 1.2, "name": "The Hive Queen", "goal": "Reach the queen, and make her listen.", "tip": "She never shoots. Everything she does is a shape you have met. Watch the outline, not the queen.",
			"aims": [{"kind": "boss", "text": "Untouched by the Hive Queen"}, {"kind": "hits", "n": 2, "text": "Hit no more than twice"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}], "guardian": "hive-queen",
			"swarms": [[5, "vee", 9, 0.3, "Wedges"], [7, "vee", 9, 0.7, "Wedges"], [15, "door", 0, 0.2, "A wall"], [18, "door", 0, 0.8, "And another"], [27, "ring", 14, 0.5, "A ring"], [36, "stream", 9, 0.2, "Streams from both sides"], [38, "stream", 8, 0.8, "Streams from both sides"], [50, "spiral", 14, 0.4, "A spiral"], [61, "pincers", 14, 0.5, "Pincers!"]],
			"flights": [[1, "gnat", 7, 0.5, "row"], [6, "archer", 1, 0.5, "file", "perch"], [11, "drone", 2, 0.5, "row", "perch"], [18, "wasp", 3, 0.5, "row"], [23, "lancer", 3, 0.5, "row", "dive"], [27, "drone", 2, 0.5, "row", "perch"], [32, "wasp", 4, 0.5, "row"], [40, "drone", 2, 0.3, "pair", "perch"], [45, "heart", 0.5], [46, "archer", 2, 0.5, "row", "perch"], [57, "moth", 6, 0.5, "row"], [60, "archer", 2, 0.5, "row", "perch"], [66, "gnat", 9, 0.5, "vee"]]},
	]
