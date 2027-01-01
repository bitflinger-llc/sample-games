extends RefCounted
## The Skylark's Journey as data: ten skies, who flies in them, who guards
## them, and what a kite can wear. All of it is handed out as rules, so a game
## built on this one can bring a journey of its own.
##
## A sky's timetable is Skylark Volley's own, `[second, raider, how many, x]`,
## with two more for how they fly together (file, row, vee, stair, pair, rain)
## and which way they come (weave, straight, dive, swoop, perch, chase, and
## left, right or rise from the other edges). Some lines are not raiders:
##   [s, "say", words]             [s, "until", what, words]  waits for the player
##   [s, "wind", way, seconds]     [s, "gate", x, width, slide]
##   [s, "seeds", many, x, form]   [s, "bolt", [x, x]]
##   [s, "cloud", x, width, tall]  [s, "captain", name]
##   [s, "heart", x]               [s, "glow", x]


## The classic level's raiders and timetable, as they have always been. Only the
## wasp's colour is new: it was the kite's own yellow.
static func first_raiders() -> Dictionary:
	return {
		"gnat": {"health": 2, "speed": 150, "sway": 60, "shots": 0.0, "points": 10, "size": 16, "colour": "e3386b"},
		"wasp": {"health": 5, "speed": 100, "sway": 140, "shots": 2.2, "points": 30, "size": 22, "colour": "c84fd8"},
		"barge": {"health": 22, "speed": 45, "sway": 20, "shots": 0.9, "points": 120, "size": 40, "colour": "2f6bea"},
		"queen": {"health": 140, "speed": 18, "sway": 260, "shots": 0.35, "points": 1000, "size": 64, "colour": "7b4fe0"},
	}


static func first_flights() -> Array:
	return [
		[1, "gnat", 5, 0.3], [4, "gnat", 5, 0.7], [8, "wasp", 3, 0.5], [12, "gnat", 8, 0.2], [14, "wasp", 3, 0.8],
		[19, "barge", 1, 0.5], [22, "gnat", 8, 0.6], [26, "wasp", 5, 0.3], [30, "barge", 2, 0.4], [34, "gnat", 10, 0.5],
		[40, "queen", 1, 0.5],
	]


## The journey's own raiders, and what it adds to the four above.
static func raiders() -> Dictionary:
	return {
		"gnat": {"art": "gnat", "one": "a gnat"},
		"wasp": {"art": "wasp", "one": "a wasp", "fire": {"do": "aim", "speed": 200}},
		"barge": {"art": "barge", "one": "a barge", "ease": 2.1, "fire": {"do": "fan", "n": 3, "spread": 44, "speed": 170}},
		"queen": {"art": "queen", "one": "the queen"},
		"moth": {"health": 3, "speed": 88, "sway": 230, "shots": 0.0, "points": 20, "size": 18, "colour": "b9a5ff", "art": "moth", "one": "a moth"},
		"lancer": {"health": 4, "speed": 115, "sway": 0, "shots": 0.0, "points": 40, "size": 20, "colour": "ff6f91", "art": "lancer", "one": "a lancer"},
		"archer": {"health": 11, "speed": 95, "sway": 70, "shots": 2.7, "points": 70, "size": 27, "colour": "c84fd8", "art": "archer", "one": "an archer", "fire": {"do": "fan", "n": 3, "spread": 36, "speed": 185}},
		"drummer": {"health": 15, "speed": 90, "sway": 40, "shots": 2.9, "points": 90, "size": 30, "colour": "4f8dff", "art": "drummer", "one": "a drummer", "fire": {"do": "ring", "n": 12, "speed": 140}},
		"hook": {"health": 5, "speed": 66, "sway": 0, "shots": 0.0, "points": 40, "size": 20, "colour": "e3386b", "art": "hook", "one": "a hooked raider"},
		"fin": {"health": 3, "speed": 135, "sway": 60, "shots": 0.0, "points": 20, "size": 18, "colour": "2ee6c5", "art": "fin", "one": "a mirrorfin"},
		"shade": {"health": 6, "speed": 85, "sway": 110, "shots": 2.4, "points": 30, "size": 21, "colour": "8f7bd8", "art": "shade", "one": "a shade", "fire": {"do": "fan", "n": 3, "spread": 46, "speed": 180}},
	}


static func guardians() -> Dictionary:
	return {
		# Captains: one part to the bar, met on the way.
		"captain-gnat": {"name": "Captain Gnat", "size": 40, "colour": "e3386b", "art": "captain", "points": 300, "y": 0.22, "roam": 0.26, "rate": 0.8, "say": "Captain Gnat! It has a health bar: keep under it", "phases": [
			{"health": 95, "rest": 1.3, "attacks": [{"do": "fan", "n": 3, "spread": 50, "speed": 160, "tell": 0.9}, {"do": "call", "flights": [["gnat", 4, 0.5, "row"]], "tell": 0.6}]}]},
		"captain-wasp": {"name": "Captain Wasp", "size": 42, "colour": "c84fd8", "art": "captain", "points": 350, "y": 0.21, "roam": 0.3, "rate": 0.9, "phases": [
			{"health": 170, "rest": 1.0, "attacks": [{"do": "fan", "n": 5, "spread": 74, "speed": 175, "times": 2, "every": 0.7, "tell": 0.8}, {"do": "ring", "n": 20, "gap": 46, "speed": 150, "tell": 0.8}, {"do": "charge", "tell": 1.25}]}]},
		"iron-barge": {"name": "The Iron Barge", "size": 56, "colour": "2f6bea", "art": "barge", "points": 400, "y": 0.2, "roam": 0.2, "rate": 0.5, "phases": [
			{"health": 260, "rest": 1.0, "attacks": [{"do": "curtain", "wide": 220, "speed": 165, "tell": 0.9}, {"do": "fan", "n": 5, "spread": 60, "speed": 170, "times": 3, "every": 0.55, "tell": 0.8}]}]},
		"captain-shade": {"name": "Captain Shade", "size": 40, "colour": "8f7bd8", "art": "shade", "points": 450, "y": 0.22, "roam": 0.32, "rate": 0.9, "phases": [
			{"health": 260, "rest": 0.9, "attacks": [{"do": "charge", "tell": 1.25}, {"do": "ring", "n": 22, "gap": 42, "speed": 150, "times": 2, "every": 0.9, "tell": 0.8}, {"do": "call", "flights": [["shade", 4, 0.5, "row"]], "tell": 0.6}, {"do": "fan", "n": 7, "spread": 84, "speed": 175, "times": 3, "every": 0.6, "tell": 0.8}]}]},
		"twin": {"name": "The Twin", "size": 38, "colour": "2ee6c5", "art": "twin", "points": 600, "y": 0.21, "roam": 0.34, "rate": 1.0, "say": "The Twin flies as you fly, upside down", "phases": [
			{"health": 180, "rest": 0.9, "attacks": [{"do": "fan", "n": 5, "spread": 60, "speed": 185, "times": 2, "every": 0.6, "tell": 0.8}, {"do": "rise", "wide": 230, "speed": 140, "tell": 1.1}, {"do": "charge", "tell": 1.25}]},
			{"health": 180, "rest": 0.8, "say": "It draws on the water", "attacks": [{"do": "rise", "wide": 220, "speed": 150, "times": 2, "every": 1.7, "tell": 1.1}, {"do": "ring", "n": 24, "gap": 40, "speed": 155, "times": 2, "every": 0.8, "tell": 0.8}, {"do": "call", "flights": [["fin", 4, 0.3, "file", "left"], ["fin", 4, 0.5, "file", "right"]], "tell": 0.6}]}]},
		# Guardians: at the end, with two or three parts.
		"duskmoth": {"name": "The Duskmoth", "size": 54, "colour": "9a7bff", "art": "duskmoth", "points": 800, "y": 0.22, "roam": 0.3, "rate": 0.7, "say": "The Duskmoth guards the way", "last": "The Duskmoth folds its wings", "phases": [
			{"health": 170, "rest": 1.1, "attacks": [{"do": "fan", "n": 5, "spread": 70, "speed": 165, "tell": 0.9}, {"do": "gust", "tell": 0.9}, {"do": "ring", "n": 18, "gap": 50, "speed": 145, "tell": 0.9}]},
			{"health": 200, "rest": 0.9, "say": "Its wings beat faster", "attacks": [{"do": "ring", "n": 20, "gap": 46, "speed": 150, "times": 2, "every": 0.9, "tell": 0.8}, {"do": "gust", "tell": 0.8}, {"do": "fan", "n": 5, "spread": 64, "speed": 175, "times": 2, "every": 0.7, "tell": 0.8}, {"do": "call", "flights": [["moth", 5, 0.5, "row"]], "tell": 0.6}]}]},
		"ray": {"name": "The Cloud Ray", "size": 56, "colour": "4f8dff", "art": "ray", "points": 1000, "y": 0.2, "roam": 0.33, "rate": 0.8, "say": "The Cloud Ray glides out of the bank", "last": "The Cloud Ray sinks into the grey", "phases": [
			{"health": 210, "rest": 1.0, "attacks": [{"do": "charge", "tell": 1.3}, {"do": "fan", "n": 5, "spread": 60, "speed": 175, "times": 2, "every": 0.7, "tell": 0.8}, {"do": "curtain", "wide": 220, "speed": 165, "tell": 0.9}]},
			{"health": 210, "rest": 0.9, "say": "It pulls the clouds round itself", "attacks": [{"do": "clouds", "tell": 0.5}, {"do": "curtain", "wide": 210, "speed": 170, "times": 2, "every": 1.3, "tell": 0.9}, {"do": "charge", "tell": 1.25}, {"do": "ring", "n": 22, "gap": 44, "speed": 150, "tell": 0.8}]}]},
		"gatekeeper": {"name": "The Gatekeeper", "size": 54, "colour": "7b4fe0", "art": "gatekeeper", "points": 1200, "y": 0.2, "roam": 0.22, "rate": 0.6, "say": "The Gatekeeper bars the last gate", "last": "The gate stands open", "phases": [
			{"health": 220, "rest": 1.0, "attacks": [{"do": "walls", "wide": 230, "times": 1, "tell": 0.7}, {"do": "fan", "n": 5, "spread": 56, "speed": 180, "times": 2, "every": 0.6, "tell": 0.8}, {"do": "beam", "cover": 0.6, "lasts": 2.7, "tell": 1.4}]},
			{"health": 240, "rest": 0.9, "say": "It shuts gate after gate", "attacks": [{"do": "walls", "wide": 220, "times": 2, "every": 2.6, "tell": 0.7}, {"do": "beam", "cover": 0.64, "lasts": 2.6, "tell": 1.3}, {"do": "ring", "n": 22, "gap": 44, "speed": 155, "times": 2, "every": 0.8, "tell": 0.8}]}]},
		"drum": {"name": "The Thunder Drum", "size": 58, "colour": "2f6bea", "art": "drum", "points": 1500, "y": 0.21, "roam": 0.24, "rate": 0.6, "say": "The Thunder Drum: watch the marked columns", "last": "The storm runs out of breath", "phases": [
			{"health": 210, "rest": 1.0, "attacks": [{"do": "bolts", "form": "near", "times": 3, "every": 0.8, "tell": 0.5}, {"do": "ring", "n": 22, "gap": 44, "speed": 150, "times": 2, "every": 0.9, "tell": 0.8}]},
			{"health": 210, "rest": 0.9, "say": "It drums a march across the sky", "attacks": [{"do": "bolts", "form": "march", "times": 6, "every": 0.5, "wide": 80, "tell": 0.6}, {"do": "fan", "n": 7, "spread": 80, "speed": 175, "times": 2, "every": 0.7, "tell": 0.8}, {"do": "beam", "cover": 0.62, "lasts": 2.6, "tell": 1.3}]},
			{"health": 200, "rest": 0.8, "say": "Both hands now", "attacks": [{"do": "bolts", "form": "comb", "times": 2, "every": 1.7, "tell": 0.6}, {"do": "spiral", "arms": 3, "every": 0.17, "turn": 0.9, "speed": 140, "lasts": 3.0, "tell": 0.8}, {"do": "bolts", "form": "near", "times": 3, "every": 0.7, "tell": 0.5}]}]},
		"raider-queen": {"name": "The Raider Queen", "size": 64, "colour": "7b4fe0", "art": "queen", "points": 3000, "y": 0.21, "roam": 0.28, "rate": 0.7, "say": "The Raider Queen, at the top of the sky", "last": "The Queen's crown falls, and every lantern shines", "phases": [
			{"health": 250, "rest": 0.9, "attacks": [{"do": "fan", "n": 7, "spread": 78, "speed": 180, "times": 2, "every": 0.65, "tell": 0.8}, {"do": "curtain", "wide": 210, "speed": 175, "times": 2, "every": 1.3, "tell": 0.9}, {"do": "call", "flights": [["lancer", 3, 0.5, "row", "dive"]], "tell": 0.6}]},
			{"health": 250, "rest": 0.85, "say": "She calls up her beam", "attacks": [{"do": "beam", "cover": 0.64, "lasts": 2.5, "tell": 1.3}, {"do": "ring", "n": 24, "gap": 42, "speed": 155, "times": 3, "every": 0.8, "tell": 0.8}, {"do": "charge", "tell": 1.25}]},
			{"health": 260, "rest": 0.75, "say": "The crown burns: this is all she has", "attacks": [{"do": "spiral", "arms": 4, "every": 0.17, "turn": 0.8, "speed": 145, "lasts": 3.4, "tell": 0.8}, {"do": "bolts", "form": "near", "times": 3, "every": 0.75, "tell": 0.5}, {"do": "walls", "wide": 220, "times": 1, "tell": 0.7}, {"do": "fan", "n": 7, "spread": 70, "speed": 185, "times": 3, "every": 0.6, "tell": 0.8}]}]},
	}


static func kites() -> Dictionary:
	return {
		"steady": {"name": "Steady kite", "short": "Steady", "about": "4 hearts. Normal speed and harm.", "hearts": 4, "speed": 1.0, "harm": 1.0, "body": 13.0, "after": 0},
		"swift": {"name": "Swift kite", "short": "Swift", "about": "3 hearts. 45% faster, and a fifth smaller to hit. 5% less harm.", "hearts": 3, "speed": 1.45, "harm": 0.95, "body": 10.5, "after": 3},
		"stout": {"name": "Stout kite", "short": "Stout", "about": "5 hearts. 15% more harm. 45% slower, and a little bigger to hit.", "hearts": 5, "speed": 0.55, "harm": 1.15, "body": 15.0, "after": 6},
	}


static func tails() -> Dictionary:
	return {
		"fan": {"name": "Fan tail", "short": "Fan", "about": "Two side shots with every second volley. Covers the edges; up to 6 more harm a second if both hit.", "side": 2, "harm": 1.0},
		"shell": {"name": "Shell tail", "short": "Shell", "about": "Takes one hit for you, then grows back in 28 seconds. No extra harm.", "shield": 28.0},
		"spark": {"name": "Spark tail", "short": "Spark", "about": "A spark that finds its own way: 2.5 harm, once a second. Never misses, never hurries.", "spark": 6, "harm": 2.5},
		"bell": {"name": "Bell tail", "short": "Bell", "about": "Ring it to clear the shots near you. Ready again after 11 seconds. No extra harm.", "act": "bell", "wait": 11.0, "reach": 270.0, "button": "Bell"},
		"needle": {"name": "Needle tail", "short": "Needle", "about": "Every fifth volley adds a needle of 3 harm that goes through everything. Best on a file, or a guardian: 4 a second to each.", "needle": 5, "harm": 3.0},
		"comet": {"name": "Comet tail", "short": "Comet", "about": "The tail itself burns what it touches: 16 harm a second, but you have to be that close.", "ribbon": 16.0},
	}


static func campaign() -> Dictionary:
	return {
		"id": "skylark-volley", "game": "Skylark Volley", "title": "The Skylark's Journey", "start": "Start the journey", "art": "lanterns",
		"picks": [1, 3, 5, 7, 8], "second": 4,
		"ending": ["Every lantern lit", "The Queen's raiders are gone, and the skylark's kite is home. From the valley to the top of the sky, somebody has lit a lantern in every window."],
		"regions": [
			{"name": "The Lantern Vale", "skies": 3, "hour": 22.0, "ground": "roofs"},
			{"name": "The Cloud Stair", "skies": 2, "hour": 17.75, "ground": "banks"},
			{"name": "The Deep Night", "skies": 3, "hour": 0.0, "ground": "peaks"},
			{"name": "The Top of the Sky", "skies": 2, "hour": 6.45, "ground": "spires"},
		],
		"skies": skies(),
	}


static func skies() -> Array:
	return [
		{"id": "first-flight", "name": "First Flight", "goal": "Learn to fly, and keep the raiders off the lanterns.", "tip": "Below the sky hangs a row of village lanterns. A raider that gets past puts one out, and so does a whole row. With all eight out, the sky is lost.",
			"aims": [{"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "boss", "text": "Untouched by the captain"}, {"kind": "lines", "n": 4, "text": "4 lines of fire at the end"}],
			"flights": [
				[0.4, "until", "move", "Drag anywhere: the kite goes where your finger goes. Or use the arrow keys"], [0.6, "say", "It fires by itself. Get under the raiders"], [1.2, "gnat", 3, 0.5],
				[3.4, "until", "down", "Stay under one until it bursts"], [5, "gnat", 5, 0.3], [9, "gnat", 5, 0.7], [13, "say", "A green ring is good. A charm adds a line of fire and lights a lantern again"], [15, "gnat", 4, 0.5, "row"],
				[19, "gnat", 4, 0.3, "stair"], [23, "gnat", 4, 0.7, "stair"], [28, "say", "Wasps shoot. Watch the red shots, not the wasps"], [28.5, "wasp", 2, 0.5, "row"], [34, "gnat", 5, 0.5, "vee"], [39, "wasp", 3, 0.5, "row"], [44, "gnat", 6, 0.3, "pair"],
				[50, "captain", "captain-gnat"], [52, "gnat", 6, 0.2, "file", "swoop"], [56, "wasp", 3, 0.3], [60, "gnat", 7, 0.5, "row"], [65, "barge", 1, 0.5], [70, "gnat", 7, 0.8, "file", "swoop"], [74, "wasp", 4, 0.5, "vee"], [79, "gnat", 9, 0.5, "rain"], [84, "gnat", 7, 0.5, "vee"]]},
		{"id": "weathercock", "name": "The Weathercock", "goal": "Fly through the gusts and meet the Duskmoth.", "tip": "Arrows cross the sky a second before the wind does. Lean into it, or let it carry you.",
			"aims": [{"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "boss", "text": "Untouched by the Duskmoth"}, {"kind": "streak", "n": 60, "text": "60 raiders in a row, none past and no hits"}],
			"guardian": "duskmoth",
			"flights": [
				[1, "gnat", 6, 0.3, "stair"], [5, "say", "Wind from the left: look for the arrows"], [5.5, "wind", 1, 3.0], [6, "gnat", 5, 0.7], [11, "wasp", 3, 0.5, "row"], [15, "wind", -1, 3.0], [16, "gnat", 7, 0.5, "vee"], [21, "moth", 4, 0.5, "row"], [26, "wind", 1, 3.5], [27, "wasp", 3, 0.2], [31, "moth", 5, 0.5, "rain"],
				[36, "wind", -1, 2.5], [37, "gnat", 8, 0.2, "pair"], [41, "archer", 2, 0.5, "row", "perch"], [45, "barge", 1, 0.4], [47, "wind", 1, 4.0], [48, "moth", 5, 0.4, "stair"], [53, "wasp", 4, 0.5, "row"], [55, "archer", 1, 0.5, "file", "perch"], [58, "wind", -1, 3.0], [59, "gnat", 7, 0.8, "file", "swoop"], [64, "moth", 6, 0.5, "row"], [67, "archer", 2, 0.3, "pair", "perch"], [69, "wind", 1, 2.0], [71.5, "wind", -1, 2.5], [72, "gnat", 9, 0.5, "vee"], [78, "wasp", 5, 0.5, "rain"], [83, "barge", 1, 0.6], [86, "gnat", 7, 0.5, "row"], [90, "wind", -1, 3.0], [91, "wasp", 4, 0.7, "stair"], [95, "moth", 6, 0.5, "rain"], [99, "wind", 1, 3.0], [100, "barge", 2, 0.3, "pair"]]},
		{"id": "slow-balloon", "name": "The Slow Balloon", "goal": "Bring the lantern balloon home. It has 6 patches.", "tip": "Hooked raiders fly for the balloon and take no notice of you. Nothing else can hurt it.",
			"balloon": 6, "aims": [{"kind": "balloon", "n": 6, "text": "The balloon never touched"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "hits", "n": 1, "text": "Hit no more than once"}],
			"flights": [
				[1, "say", "Hooked raiders want the balloon. Get them first"], [2, "hook", 2, 0.3, "row", "chase"], [7, "hook", 3, 0.7, "row", "chase"], [11, "gnat", 6, 0.3, "stair"], [15, "hook", 3, 0.2, "file", "chase"], [18, "hook", 3, 0.8, "file", "chase"], [23, "wasp", 3, 0.5, "row"], [26, "hook", 4, 0.5, "rain", "chase"], [32, "gnat", 7, 0.5, "vee"], [35, "hook", 4, 0.1, "pair", "chase"],
				[41, "captain", "captain-wasp"], [42, "hook", 3, 0.5, "row", "chase"], [47, "archer", 1, 0.3, "file", "perch"], [49, "hook", 3, 0.85, "file", "chase"], [54, "moth", 5, 0.5, "row"], [57, "hook", 4, 0.15, "pair", "chase"], [63, "archer", 2, 0.5, "row", "perch"], [65, "hook", 3, 0.5, "row", "chase"], [71, "gnat", 8, 0.2, "pair"], [74, "hook", 5, 0.5, "rain", "chase"], [81, "barge", 1, 0.5], [83, "hook", 4, 0.1, "pair", "chase"], [89, "hook", 5, 0.5, "row", "chase"], [94, "archer", 2, 0.5, "row", "perch"], [96, "hook", 4, 0.1, "pair", "chase"], [101, "hook", 6, 0.5, "rain", "chase"], [106, "wasp", 5, 0.5, "row"]]},
		{"id": "cloud-banks", "heat": 1.05, "name": "The Cloud Banks", "goal": "Find a way through the clouds to the Cloud Ray.", "tip": "Clouds hide raiders and shots until they are near. Stay where you can see, or fire into the grey first.",
			"aims": [{"kind": "boss", "text": "Untouched by the Cloud Ray"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "streak", "n": 60, "text": "60 raiders in a row, none past and no hits"}],
			"guardian": "ray",
			"flights": [
				[0.5, "cloud", 0.25, 0.42], [2, "gnat", 6, 0.3], [6, "say", "They are in there. Fire into it"], [7, "cloud", 0.75, 0.5], [9, "gnat", 6, 0.7, "stair"], [14, "lancer", 2, 0.5, "row", "dive"], [16, "say", "A lancer looks, then dives. Move when it looks"], [19, "cloud", 0.5, 0.6], [20, "wasp", 3, 0.5, "row"], [25, "gnat", 7, 0.5, "vee"], [29, "lancer", 3, 0.5, "row", "dive"], [33, "cloud", 0.2, 0.4], [34, "archer", 1, 0.2, "file", "perch"], [38, "cloud", 0.8, 0.4], [39, "moth", 5, 0.7, "stair"],
				[45, "captain", "iron-barge"], [46, "cloud", 0.35, 0.5, 240], [47, "wasp", 4, 0.35, "row"], [52, "lancer", 3, 0.5, "stair", "dive"], [56, "cloud", 0.7, 0.55, 240], [57, "gnat", 8, 0.7, "file", "swoop"], [62, "archer", 2, 0.3, "pair", "perch"], [67, "cloud", 0.5, 0.7, 220], [68, "gnat", 7, 0.5, "row"], [72, "lancer", 3, 0.2, "stair", "dive"], [76, "wasp", 4, 0.8, "stair"], [81, "moth", 6, 0.5, "row"], [86, "cloud", 0.3, 0.5, 240], [87, "archer", 2, 0.35, "row", "perch"], [92, "lancer", 4, 0.5, "row", "dive"], [97, "cloud", 0.7, 0.5], [98, "wasp", 5, 0.6, "row"]]},
		{"id": "star-seeds", "heat": 1.08, "name": "Star Seeds", "goal": "Catch 30 falling star seeds.", "tip": "Seeds fall between the volleys. Leave a few raiders for later if the seeds are elsewhere: they can't be caught twice.",
			"need": 30, "aims": [{"kind": "seeds", "n": 60, "text": "60 seeds in the basket"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "hits", "n": 1, "text": "Hit no more than once"}],
			"flights": [
				[0.5, "seeds", 6, 0.5], [3, "gnat", 5, 0.2], [6, "seeds", 7, 0.7], [8, "wasp", 3, 0.3, "row"], [12, "seeds", 6, 0.25], [14, "moth", 5, 0.6, "row"], [18, "seeds", 7, 0.5, "rain"], [20, "archer", 1, 0.7, "file", "perch"], [25, "seeds", 6, 0.8], [27, "gnat", 7, 0.3, "file", "swoop"], [31, "seeds", 6, 0.2], [32, "drummer", 1, 0.5, "file", "perch"], [38, "wasp", 4, 0.5, "vee"], [40, "seeds", 7, 0.6],
				[45, "captain", "captain-wasp"], [46, "seeds", 6, 0.4], [48, "gnat", 8, 0.2, "pair"], [52, "seeds", 7, 0.8], [54, "lancer", 3, 0.5, "row", "dive"], [58, "seeds", 6, 0.3, "rain"], [60, "drummer", 2, 0.3, "pair", "perch"], [66, "seeds", 7, 0.6], [68, "moth", 6, 0.4, "stair"], [73, "seeds", 6, 0.3], [75, "wasp", 4, 0.5, "row"], [80, "seeds", 8, 0.5, "rain"], [82, "gnat", 9, 0.5, "vee"], [87, "seeds", 8, 0.4], [89, "drummer", 2, 0.3, "pair", "perch"], [95, "seeds", 8, 0.7, "rain"], [96, "lancer", 4, 0.5, "row", "dive"], [101, "wasp", 5, 0.5, "vee"]]},
		{"id": "nine-gates", "heat": 1.08, "name": "The Nine Gates", "goal": "Thread the gates and get past their keeper.", "tip": "The walls stop every shot, yours too. Touching one costs a heart: look for the gap with the two lamps.",
			"aims": [{"kind": "gates", "n": 9, "text": "Through all nine gates"}, {"kind": "boss", "text": "Untouched by the Gatekeeper"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}],
			"guardian": "gatekeeper",
			"flights": [
				[1, "gate", 0.5, 300], [4, "gnat", 6, 0.3, "stair"], [9, "gate", 0.25, 260], [12, "wasp", 3, 0.6, "row"], [18, "gate", 0.72, 250], [21, "lancer", 2, 0.5, "row", "dive"], [26, "gate", 0.45, 240, 0.12], [27, "say", "This one slides"], [30, "gnat", 7, 0.5, "vee"], [35, "archer", 1, 0.5, "file", "perch"], [38, "gate", 0.7, 240],
				[45, "captain", "iron-barge"], [47, "gate", 0.3, 230, 0.12], [51, "wasp", 4, 0.5, "row"], [56, "gate", 0.65, 230], [59.5, "gate", 0.3, 230], [64, "moth", 6, 0.5, "row"], [68, "drummer", 1, 0.5, "file", "perch"], [74, "gate", 0.5, 220, 0.2], [78, "lancer", 3, 0.5, "row", "dive"], [82, "gnat", 8, 0.2, "pair"], [86, "archer", 2, 0.3, "pair", "perch"], [91, "moth", 6, 0.5, "row"], [96, "wasp", 5, 0.5, "row"]]},
		{"id": "lamp-black", "heat": 1.08, "name": "Lamp Black", "goal": "Keep at least 4 lanterns lit in the dark.", "tip": "You see by your own glow. Beyond it there are only eyes, shots, and the two lamps at the gap of a wall. A lamp in a green ring makes you brighter.",
			"dark": true, "guard": 4, "aims": [{"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}, {"kind": "boss", "text": "Untouched by Captain Shade"}, {"kind": "hits", "n": 1, "text": "Hit no more than once"}],
			"flights": [
				[0.5, "glow", 0.5], [2, "shade", 3, 0.3, "row"], [6, "gnat", 6, 0.7, "stair"], [11, "shade", 4, 0.5, "row"], [15, "glow", 0.25], [16, "moth", 5, 0.4, "row"], [20.5, "gate", 0.35, 260], [21, "lancer", 2, 0.6, "row", "dive"], [25, "shade", 4, 0.5, "vee"], [30, "archer", 2, 0.5, "row", "perch"], [32, "glow", 0.75], [33, "gnat", 8, 0.2, "pair"], [39, "shade", 5, 0.5, "row"],
				[45, "captain", "captain-shade"], [46, "glow", 0.5], [47, "gnat", 7, 0.8, "file", "swoop"], [51, "shade", 4, 0.3, "stair"], [56, "lancer", 3, 0.5, "row", "dive"], [60, "glow", 0.3], [61, "drummer", 2, 0.3, "pair", "perch"], [63, "moth", 5, 0.6, "stair"], [65, "gate", 0.65, 250], [69, "shade", 5, 0.5, "row"], [74, "archer", 2, 0.3, "pair", "perch"], [77, "glow", 0.7], [79, "gnat", 9, 0.5, "vee"], [84, "shade", 5, 0.5, "rain"], [88, "gate", 0.35, 250], [89, "lancer", 3, 0.5, "row", "dive"], [93, "glow", 0.5], [94, "archer", 2, 0.3, "pair", "perch"], [99, "shade", 6, 0.5, "row"], [104, "gnat", 10, 0.5, "vee"]]},
		{"id": "drum-storm", "heat": 1.12, "name": "The Drum Storm", "goal": "Ride out the lightning and silence the drum.", "tip": "A column is marked a second before the lightning. It strikes raiders too: let them be under it, and not you.",
			"aims": [{"kind": "bolts", "n": 10, "text": "10 raiders struck by lightning"}, {"kind": "boss", "text": "Untouched by the Thunder Drum"}, {"kind": "lamps", "n": 7, "text": "7 lanterns lit at the end"}],
			"guardian": "drum",
			"flights": [
				[1, "bolt", [0.3]], [2, "gnat", 6, 0.7], [4, "bolt", [0.7]], [7, "wasp", 3, 0.3, "file"], [8.5, "bolt", [0.3, 0.6]], [12, "gnat", 7, 0.5, "row"], [12.8, "bolt", [0.2, 0.5, 0.8]], [17, "moth", 5, 0.5, "row"], [18.5, "bolt", [0.4]], [20, "bolt", [0.6]], [23, "drummer", 1, 0.5, "file", "perch"], [25, "bolt", [0.25, 0.75]], [28, "gnat", 8, 0.2, "pair"], [29.2, "bolt", [0.2, 0.8]], [32, "wind", 1, 2.5], [34, "lancer", 3, 0.5, "row", "dive"], [36, "bolt", [0.15, 0.5]],
				[42, "captain", "captain-wasp"], [43, "wasp", 4, 0.5, "row"], [44.5, "bolt", [0.35, 0.65]], [48, "bolt", [0.15, 0.5, 0.85]], [49, "gnat", 7, 0.8, "file", "swoop"], [53, "archer", 2, 0.3, "pair", "perch"], [55, "bolt", [0.3]], [56, "bolt", [0.5]], [57, "bolt", [0.7]], [61, "wind", -1, 2.5], [62, "gnat", 9, 0.5, "row"], [63.2, "bolt", [0.2, 0.4, 0.6]], [67, "moth", 6, 0.5, "row"], [68.5, "bolt", [0.3, 0.7]], [72, "drummer", 2, 0.3, "pair", "perch"], [74, "bolt", [0.5]], [76, "bolt", [0.2, 0.8]], [80, "gnat", 9, 0.5, "vee"], [81.5, "bolt", [0.35, 0.5, 0.65]], [86, "bolt", [0.2, 0.5, 0.8]], [88, "archer", 2, 0.3, "pair", "perch"], [90, "bolt", [0.35, 0.65]], [93, "wasp", 5, 0.5, "row"], [94.3, "bolt", [0.3, 0.5, 0.7]], [98, "gnat", 9, 0.5, "row"], [99.3, "bolt", [0.15, 0.4, 0.85]]]},
		{"id": "mirror-lake", "heat": 1.15, "name": "The Mirror Lake", "goal": "Hold the middle: they come from every side.", "tip": "Your reflection fires downwards. An arrow at the edge shows where the next ones come in.",
			"mirror": true, "aims": [{"kind": "boss", "text": "Untouched by the Twin"}, {"kind": "hits", "n": 1, "text": "Hit no more than once"}, {"kind": "streak", "n": 70, "text": "70 raiders in a row, none past and no hits"}],
			"guardian": "twin", "opening": "Your reflection fires downwards",
			"flights": [
				[1, "fin", 5, 0.3, "file", "rise"], [5, "gnat", 5, 0.7], [9, "fin", 5, 0.3, "file", "left"], [13, "fin", 5, 0.4, "file", "right"], [17, "wasp", 3, 0.5, "row"], [20, "fin", 5, 0.5, "row", "rise"], [25, "fin", 4, 0.25, "stair", "left"], [26, "gnat", 5, 0.8, "stair"], [31, "archer", 1, 0.5, "file", "perch"], [33, "fin", 6, 0.2, "pair", "rise"], [38, "fin", 5, 0.5, "file", "left"], [39, "fin", 5, 0.3, "file", "right"],
				[45, "heart", 0.5], [46, "lancer", 3, 0.5, "row", "dive"], [50, "fin", 7, 0.5, "vee", "rise"], [55, "drummer", 1, 0.5, "file", "perch"], [57, "fin", 5, 0.4, "stair", "right"], [62, "wasp", 4, 0.5, "row"], [64, "fin", 5, 0.5, "row", "rise"], [69, "fin", 5, 0.2, "file", "left"], [70, "fin", 5, 0.45, "file", "right"], [71, "gnat", 5, 0.5], [77, "fin", 8, 0.5, "rain", "rise"], [82, "archer", 2, 0.3, "pair", "perch"], [87, "fin", 5, 0.3, "stair", "left"], [88, "fin", 5, 0.5, "stair", "right"], [93, "lancer", 3, 0.5, "row", "dive"], [97, "fin", 8, 0.5, "row", "rise"], [99, "wasp", 4, 0.5, "row"]]},
		{"id": "long-climb", "heat": 1.2, "name": "The Long Climb", "goal": "Everything the sky has, and the Queen at the top.", "tip": "Wind, cloud, gates, lightning. You have met them all. Wear what you trust.",
			"aims": [{"kind": "boss", "text": "Untouched by the Queen"}, {"kind": "hits", "n": 3, "text": "Hit no more than three times"}, {"kind": "lamps", "n": 8, "text": "All 8 lanterns lit at the end"}],
			"guardian": "raider-queen",
			"flights": [
				[1, "wind", 1, 2.5], [2, "gnat", 7, 0.4, "stair"], [6, "wasp", 4, 0.5, "row"], [10, "wind", -1, 3.0], [11, "moth", 6, 0.5, "row"], [16, "lancer", 3, 0.5, "row", "dive"], [20, "cloud", 0.4, 0.6, 230], [21, "wasp", 4, 0.4, "row"], [25, "cloud", 0.75, 0.45], [26, "archer", 1, 0.7, "file", "perch"], [28, "gnat", 8, 0.2, "pair"], [33, "seeds", 7, 0.5], [34, "gate", 0.35, 240], [37, "gate", 0.7, 240], [42, "heart", 0.5],
				[43, "captain", "iron-barge"], [44, "bolt", [0.3, 0.7]], [46, "gnat", 8, 0.5, "row"], [47.2, "bolt", [0.2, 0.5, 0.8]], [51, "drummer", 1, 0.5, "file", "perch"], [53, "bolt", [0.4]], [54, "bolt", [0.6]], [57, "fin", 5, 0.3, "file", "left"], [58, "fin", 5, 0.45, "file", "right"], [63, "wasp", 5, 0.5, "vee"], [67, "gate", 0.5, 230, 0.15], [70, "lancer", 4, 0.5, "row", "dive"], [75, "wind", 1, 2.5], [76, "archer", 2, 0.3, "pair", "perch"], [82, "heart", 0.5], [83, "gnat", 10, 0.5, "rain"], [88, "moth", 6, 0.5, "row"], [93, "cloud", 0.5, 0.7, 230], [94, "wasp", 5, 0.5, "row"], [98, "bolt", [0.25, 0.5, 0.75]], [101, "drummer", 2, 0.3, "pair", "perch"], [106, "wind", -1, 2.5], [107, "lancer", 4, 0.5, "row", "dive"]]},
	]
