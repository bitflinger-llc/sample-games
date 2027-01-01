extends RefCounted
## The Reedmere Season, as data: the waters, the baits, the tackle, how fish
## fight, and the twelve outings. layer.gd puts each of these in a rule, so a
## game built on this one can change or replace any of them.

static func waters() -> Dictionary:
	return {
		"shallows": {"name": "The Sunny Shallows", "about": "Warm, clear and full of small lives.", "dress": "lilies", "water": "2f7fc4", "deep": "1b3a78", "bed": "b98a4e", "far": "3a2f7a"},
		"creek": {"name": "Miller's Creek", "about": "The water runs here, and takes your line with it.", "dress": "stones", "water": "1fa6b8", "deep": "0c4d86", "bed": "7a6bb0", "far": "2f3a7a"},
		"reeds": {"name": "The Reedbeds", "about": "Tall stems, long shadows, and shapes between them.", "dress": "reeds", "water": "5a4aa8", "deep": "231a4a", "bed": "4a3a5c", "far": "3a1f58"},
		"pool": {"name": "The Deep Pool", "about": "Nobody has found the bottom twice in the same place.", "dress": "cliffs", "water": "28407e", "deep": "0e1230", "bed": "39345e", "far": "191a44"},
	}


static func baits() -> Dictionary:
	return {
		"worm": {"name": "Worm", "about": "Nearly everything eats worms, so the wrong fish often gets there first."},
		"bread": {"name": "Bread", "about": "Roach, bream and old carp love it. Hunters pass it by."},
		"fly": {"name": "Fly", "about": "Only works in the top half. Trout, rudd and grayling look up for it.", "depth": [0.0, 0.6]},
		"spoon": {"name": "Spoon", "about": "A silver one. Keep it moving up and down. Only hunters chase it: perch, zander, pike.", "moving": true},
	}


static func tackle() -> Dictionary:
	return {
		"fine": {"name": "Fine line", "short": "Fine", "about": "Fish notice your bait from further off, but the line tightens faster.", "notice": 1.35, "tension": 1.22},
		"strong": {"name": "Strong line", "short": "Strong", "about": "Takes far more pull, but wary fish see it: they must be close to bite.", "notice": 0.72, "tension": 0.76},
		"quick": {"name": "Quick reel", "short": "Quick", "about": "Everything comes up faster, and pulls a little harder on the line.", "reel": 1.3, "tension": 1.12},
		"float": {"name": "Red float", "short": "Float", "about": "Names the fish that is nibbling and holds the bite longer. Fish nibble once more first.", "window": 0.5, "nibbles": 1, "names": true},
	}


## What a hooked fish may do. `warn` is said before it, for `tell` seconds, and
## `now` during it. `answer` is what the player should do: "give" (let go) or
## "hold". `reel` and `give` are where the pull on the line heads while holding
## and while letting go: over 1 the line parts. `held` and `away` are how fast
## it goes down then.
static func moves() -> Dictionary:
	return {
		"run": {"arrow": "side", "warn": "It is about to run: let go!", "now": "Let it run!", "good": "That run tired it", "bad": "You held against the run", "tell": 0.9, "lasts": [1.2, 1.9], "answer": "give", "reel": 1.65, "give": 0.42, "held": 0.0, "away": 0.06, "across": 190.0},
		"jump": {"arrow": "up", "warn": "It is coming up to jump: let go!", "now": "Let go!", "good": "It jumped, and you gave it line", "bad": "Too tight for a jump", "tell": 0.85, "lasts": [0.75, 0.95], "answer": "give", "reel": 2.6, "give": 0.3, "held": -0.05, "away": -0.16, "across": 60.0, "quick": 1.5, "leap": true},
		"dive": {"arrow": "down", "warn": "It is going to dive: hold it!", "now": "Hold on!", "good": "You turned the dive", "bad": "You let it dive", "tell": 0.9, "lasts": [1.2, 1.9], "answer": "hold", "reel": 0.94, "give": 0.16, "held": 0.02, "away": 0.27, "dives": 1.0},
		"shake": {"arrow": "shake", "warn": "It is going to shake: keep it tight!", "now": "Hold on, keep it tight!", "good": "It could not shake the hook", "bad": "Too slack for a shake", "tell": 0.85, "lasts": [1.0, 1.6], "answer": "hold", "reel": 0.74, "give": 0.03, "held": -0.02, "away": 0.03, "slack": 2.6},
	}


## How each kind of fish fights: `power` is how hard it pulls, `tires` how many
## of its moves must be answered well before it comes in, `moves` how often it
## picks each one, `gap` the seconds between them. `phases` may give different
## `moves` while its strength is still over `until`, and `tell` makes the
## warnings shorter.
static func fights() -> Dictionary:
	return {
		"none": {"power": 0.25, "tires": 0, "moves": {}},
		"dart": {"power": 0.7, "tires": 2, "gap": [1.7, 2.7], "moves": {"run": 1.0}},
		"leap": {"power": 0.7, "tires": 2, "gap": [1.7, 2.7], "moves": {"jump": 2.0, "run": 1.0}},
		"leaper": {"power": 0.9, "tires": 3, "gap": [1.6, 2.6], "moves": {"jump": 2.0, "run": 2.0}},
		"heavy": {"power": 0.95, "tires": 3, "gap": [1.9, 3.0], "moves": {"dive": 2.0, "run": 2.0}},
		"weeder": {"power": 1.0, "tires": 4, "gap": [1.6, 2.6], "moves": {"dive": 1.0, "run": 1.2}},
		"twist": {"power": 0.85, "tires": 3, "gap": [1.5, 2.4], "moves": {"shake": 1.5, "run": 1.4, "dive": 0.4}},
		"hunter": {"power": 1.05, "tires": 4, "gap": [1.6, 2.5], "moves": {"run": 3.0, "jump": 1.0}},
		"pike": {"power": 1.15, "tires": 5, "gap": [1.6, 2.6], "moves": {"run": 3.0, "dive": 1.0, "jump": 1.0}},
		"legend": {"power": 1.15, "tires": 30, "gap": [1.5, 2.5], "moves": {"run": 1.0, "dive": 1.0, "jump": 1.0, "shake": 1.0}, "tell": 0.8, "phases": [
			{"until": 0.65, "moves": {"dive": 1.0}, "tell": 1.0},
			{"until": 0.3, "moves": {"run": 1.0, "dive": 1.0}, "tell": 0.9},
		]},
	}


## Every outing: `water` and `hours` for where and when, `seconds` of light, the
## `stock` of fish, the order as `wants`, any `twists`, and the words.
static func campaign() -> Dictionary:
	return {
		"id": "reedmere",
		"title": "The Reedmere Season",
		"start": "Start the season",
		"tackle_after": [3, 6, 9],
		"chapters": [
			{"name": "Spring: the Sunny Shallows", "outings": 3}, {"name": "Summer: Miller's Creek", "outings": 3},
			{"name": "Autumn: the Reedbeds", "outings": 3}, {"name": "Winter: the Deep Pool", "outings": 3},
		],
		"ending": ["The season is over", "Old Mossback looked at you for a long moment, then sank out of the lamplight. The jetty has a new notch in it, at a height nobody will believe. The lake is yours to fish whenever you like, and the free waters are all open."],
		"outings": [
			{"id": "breakfast", "name": "Breakfast for five", "water": "shallows", "hours": [7.0, 9.0], "seconds": 200.0,
				"stock": {"perch": 5, "roach": 4, "bream": 2, "minnow": 5, "gudgeon": 3}, "boots": 1, "suggest": "worm",
				"wants": [{"text": "Fish of 15 cm or more", "count": 5, "cm": 15}],
				"order": "Bring back five fish of 15 cm or more. Minnows and gudgeon are too small for the pan.",
				"tip": "See a small one coming to your bait? Move the hook and it loses interest.",
				"extra": {"type": "clean", "text": "Lose no fish"}},
			{"id": "basket", "name": "A mixed basket", "water": "shallows", "hours": [9.0, 11.0], "seconds": 250.0,
				"stock": {"perch": 4, "roach": 4, "gudgeon": 4, "bream": 3, "rudd": 3, "minnow": 4}, "boots": 2, "suggest": "worm",
				"wants": [{"text": "Perch", "fish": ["perch"], "count": 2}, {"text": "Roach", "fish": ["roach"], "count": 1}, {"text": "Gudgeon", "fish": ["gudgeon"], "count": 2}, {"text": "Bream", "fish": ["bream"], "count": 1}],
				"order": "Two perch, two gudgeon, one roach and one bream. Each lives at its own depth.",
				"tip": "Gudgeon are down on the bed, roach up in the middle, bream between.",
				"extra": {"type": "time", "left": 60, "text": "Finish with a minute of light left"}},
			{"id": "small-ones", "name": "Let the small ones go", "water": "shallows", "hours": [14.0, 16.5], "seconds": 260.0,
				"stock": {"bream": 6, "roach": 2, "perch": 2}, "boots": 1, "suggest": "bread", "choice": true,
				"wants": [{"text": "Bream of 45 cm or more", "fish": ["bream"], "count": 4, "cm": 45}],
				"order": "Four bream of 45 cm or more. Measure each one at the boat: keep it, or let it go.",
				"tip": "Keep one under the mark and the warden puts it back and takes 15 seconds.",
				"extra": {"type": "sure", "text": "Never keep a small one"}},
			{"id": "creek", "name": "The running creek", "water": "creek", "hours": [7.0, 9.5], "seconds": 280.0, "flow": 230.0,
				"stock": {"trout": 4, "grayling": 4, "minnow": 3, "roach": 2}, "boots": 1, "suggest": "fly", "twists": ["current"],
				"wants": [{"text": "Trout", "fish": ["trout"], "count": 4}, {"text": "Grayling", "fish": ["grayling"], "count": 3}],
				"order": "Four trout and three grayling. The current carries your line, more the deeper it goes.",
				"tip": "The dotted line shows where the hook will drift. Row upstream of the fish.",
				"extra": {"type": "clean", "text": "Lose no fish"}},
			{"id": "six-baits", "name": "Six baits", "water": "creek", "hours": [11.0, 13.5], "seconds": 240.0, "flow": 150.0, "baits": 6,
				"stock": {"rudd": 4, "trout": 3, "grayling": 3, "minnow": 5}, "suggest": "fly", "twists": ["current"],
				"wants": [{"text": "Fish of 26 cm or more", "count": 4, "cm": 26}],
				"order": "The bait tin blew into the creek. Four fish of 26 cm or more, with the six baits left.",
				"tip": "Every bite costs a bait, landed or lost. Move away from a fish you don't want.",
				"extra": {"type": "baits", "left": 2, "text": "Come home with two baits left"}},
			{"id": "shoal", "name": "Follow the shoal", "water": "creek", "hours": [15.5, 18.0], "seconds": 260.0, "flow": 110.0,
				"stock": {"roach": 8, "trout": 1, "minnow": 2}, "boots": 1, "suggest": "bread", "twists": ["current", "shoal"], "shoal": "roach",
				"wants": [{"text": "Roach", "fish": ["roach"], "count": 6}],
				"order": "Six roach. They only feed together, under the sunbeam, and they rise as the light goes.",
				"tip": "Each time you take one, the shoal takes fright and moves along.",
				"extra": {"type": "time", "left": 50, "text": "Finish with 50 seconds of light left"}},
			{"id": "shapes", "name": "Shapes at dusk", "water": "reeds", "hours": [17.3, 18.1], "seconds": 240.0,
				"stock": {"tench": 4, "bream": 3, "roach": 3, "perch": 3}, "suggest": "worm", "twists": ["weed"], "weed": 6, "silhouettes": true,
				"wants": [{"text": "Tench", "fish": ["tench"], "count": 4}],
				"order": "Four tench. In this light you only see shapes: a tench is round, with a square tail.",
				"tip": "The weed holds a hook that touches it, and a fish that dives into weed is gone.",
				"extra": {"type": "clean", "text": "Lose no fish"}},
			{"id": "guard", "name": "The pike's nest", "water": "reeds", "hours": [16.6, 17.8], "seconds": 240.0,
				"stock": {"perch": {"n": 7, "home": [0.34, 0.66], "depth": [0.4, 0.62]}, "rudd": 3, "roach": 2}, "suggest": "worm", "twists": ["guard"],
				"wants": [{"text": "Perch", "fish": ["perch"], "count": 6}],
				"order": "Six perch, from around a pike guarding her nest. Leave her alone and she will leave you alone.",
				"tip": "When she turns to look, lift your hook out of her patch. Three bites through and she wins.",
				"extra": {"type": "unbitten", "text": "Never let her reach your line"}},
			{"id": "heron", "name": "The heron", "water": "reeds", "hours": [16.0, 17.6], "seconds": 280.0,
				"stock": {"bream": 3, "perch": 4, "roach": 4}, "boots": 1, "suggest": "worm", "twists": ["heron"],
				"wants": [{"text": "Fish of 20 cm or more", "count": 5, "cm": 20}],
				"order": "Five fish of 20 cm or more, with a heron on the bank that would like them too.",
				"tip": "It takes fish that linger near the top. Tire them out deep, then bring them up in one go.",
				"extra": {"type": "unrobbed", "text": "Give the heron nothing"}},
			{"id": "lamp", "name": "By lamplight", "water": "pool", "hours": [21.0, 23.0], "seconds": 260.0, "dark": 0.93,
				"stock": {"eel": 4, "tench": 3, "bream": 2, "roach": 3}, "boots": 2, "suggest": "worm", "twists": ["lamp"],
				"wants": [{"text": "Eel", "fish": ["eel"], "count": 3}, {"text": "Tench", "fish": ["tench"], "count": 3}],
				"order": "Three eels and three tench, at night. You see only what your lamps can reach.",
				"tip": "One lamp is on the boat, one on the line. Rings on the water mean something big below.",
				"extra": {"type": "clean", "text": "Lose no fish"}},
			{"id": "cup", "name": "The Reedmere Cup", "water": "pool", "hours": [17.0, 18.4], "seconds": 220.0,
				"stock": {"zander": 5, "bream": 3, "perch": 2, "roach": 4, "old pike": 1}, "suggest": "spoon", "twists": ["rival"], "rival": "Odda Tandy",
				"order": "Outweigh Odda Tandy before the light goes. Everything you land counts, by weight.",
				"tip": "Tandy's flag shows where she fishes next. Hook a fish near it first and she finds nothing.",
				"after": "Odda Tandy counted her fish again, then yours, then shook your hand.",
				"extra": {"type": "spoil", "count": 3, "text": "Beat her to three of her spots"}},
			{"id": "mossback", "name": "Old Mossback", "water": "pool", "hours": [20.5, 23.5], "seconds": 360.0, "dark": 0.85,
				"stock": {"Old Mossback": 1, "roach": 3, "tench": 2, "eel": 1}, "suggest": "", "twists": ["lamp", "lairs"], "lairs": "Old Mossback",
				"wants": [{"text": "Old Mossback", "fish": ["Old Mossback"], "count": 1}],
				"order": "He is down there. Find where the bubbles rise, offer him what he likes, and hold on.",
				"tip": "His page in the fish book says what he eats. If he gets away he comes back a little tired, so try again.",
				"after": "He weighed more than the boat was built for. You let him go, naturally.",
				"extra": {"type": "clean", "text": "Lose no fish, him least of all"}},
		],
	}
