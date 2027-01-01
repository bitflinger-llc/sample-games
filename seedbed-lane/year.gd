extends RefCounted
## A Year on the Lane: eight gardens, two to a season, as data. A game built
## on this one can hand back its own list in the rule `year.gardens`, its own
## crops in `year.crops`, and keep the rest.
##
## A garden's `map` has one letter a plot: `.` soil, `o` rich soil, `#` stone,
## `~` a pool, `|` a fence, `*` weeds, `+` ground to buy. Its `weather` has one
## letter a day: `.` dry, `r` rain in the night before it, `h` hot, `f` frost.


## What each crop costs, takes and pays, and its one habit.
static func crops() -> Dictionary:
	return {
		"radish": {"cost": 2, "days": 2, "sells": 5, "colour": "e3386b", "look": "root", "many": "radishes", "say": "Quick money"},
		"squash": {"cost": 5, "days": 4, "sells": 16, "colour": "f6b93b", "look": "squash", "many": "squash", "say": "Steady, and worth the wait"},
		"plum": {"cost": 9, "days": 6, "sells": 34, "colour": "7b4fe0", "look": "tree", "say": "Slow, and dear at the market"},
		"cress": {"cost": 2, "days": 3, "sells": 6, "colour": "57c26a", "look": "leaf", "many": "cress", "rain": true, "say": "Grows twice as fast on a rainy night"},
		"pea": {"cost": 6, "days": 3, "sells": 7, "colour": "8fd14f", "look": "vine", "again": 2, "bears": 3, "say": "Bears three times. Pick it, and it is ripe again two nights on"},
		"bean": {"cost": 4, "days": 3, "sells": 9, "colour": "d9843b", "look": "vine", "feeds": true, "say": "Leaves rich soil: what follows it sells for half as much again"},
		"sunflower": {"cost": 5, "days": 5, "sells": 12, "colour": "ffc21f", "look": "flower", "bees": true, "say": "Once it is two nights old, its bees make the plots around it worth more"},
		"lavender": {"cost": 6, "days": 5, "sells": 19, "colour": "a98be8", "look": "spike", "many": "lavender", "dry": true, "say": "Never water it. It grows on dry nights only"},
		"pumpkin": {"cost": 10, "days": 5, "sells": 28, "colour": "f07f2a", "look": "squash", "swells": 7, "say": "Left ripe and watered, it swells: 7 more a night, for three nights"},
		"kale": {"cost": 4, "days": 3, "sells": 10, "colour": "5cc7c0", "look": "leaf", "many": "kale", "hardy": true, "sweet": 6, "say": "Frost can't hurt it. Frost makes it sweet, worth 6 more"},
		"leek": {"cost": 5, "days": 4, "sells": 15, "colour": "cfe8c0", "look": "spike", "hardy": true, "say": "Frost can't hurt it"},
	}


static func gardens() -> Array:
	return [
		{
			"id": "pell", "season": "spring", "title": "Pell's Patch", "who": "Granny Pell",
			"story": "Granny Pell's knees have had enough of digging. The patch by her gate is yours for eight days. Her soup needs radishes.",
			"new": "Neighbours leave orders at the gate. Each piece still pays you its price, and a full order adds a thank-you. A red corner above marks the day one is due.",
			"end": "\"Good soup,\" says Granny Pell. \"Tobin has a wet corner he can't do a thing with. Go and see him.\"",
			"map": ["....", "....", "...."], "days": 8, "energy": 9, "coins": 10, "weather": "..r..r..",
			"seeds": ["radish", "squash"],
			"orders": [
				{"who": "Granny Pell", "wants": {"radish": 5}, "by": 5, "pays": 8},
				{"who": "Tobin", "wants": {"squash": 4}, "by": 8, "pays": 12},
			],
			"goals": [55, 95],
		},
		{
			"id": "corner", "season": "spring", "title": "The Wet Corner", "who": "Tobin",
			"story": "There is a pool in Tobin's garden, and the ground beside it never dries. Rain is coming, too. Tobin would like something green.",
			"new": "Plots beside the pool water themselves. From here on, prices fall a little each time you sell the same crop, and climb back overnight.",
			"end": "Tobin puts a pea flower in his hat. The first swallows are back on the wire.",
			"map": [".....", ".~~..", "..~..", "....."], "days": 10, "energy": 11, "coins": 14, "weather": "..r.r..r..", "market": true,
			"seeds": ["radish", "cress", "pea", "squash"],
			"orders": [
				{"who": "Tobin", "wants": {"cress": 5}, "by": 6, "pays": 12},
				{"who": "The school", "wants": {"pea": 6}, "by": 10, "pays": 18},
				{"who": "Granny Pell", "wants": {"radish": 3, "squash": 2}, "from": 4, "by": 10, "pays": 14},
			],
			"goals": [120, 185],
		},
		{
			"id": "terrace", "season": "summer", "title": "The Long Terrace", "who": "Ines",
			"story": "Ines has grown squash on this terrace for nine years, always in the same place. \"It isn't what it was,\" she says, and kicks the soil.",
			"new": "Soil gets tired. The same crop twice in one plot sells for less. Beans leave the soil rich for whatever comes next.",
			"end": "Ines writes on the shed door: beans first. She underlines it twice.",
			"map": ["...o...", ".#...#.", "......."], "days": 12, "energy": 12, "coins": 20, "weather": "...r...r..r.", "market": true, "rotation": true,
			"seeds": ["radish", "bean", "squash", "plum"],
			"orders": [
				{"who": "Ines", "wants": {"bean": 4}, "by": 7, "pays": 14},
				{"who": "The bakery", "wants": {"squash": 4}, "by": 10, "pays": 22},
				{"who": "Tobin", "wants": {"plum": 2}, "from": 3, "by": 12, "pays": 24},
			],
			"goals": [180, 310],
		},
		{
			"id": "slope", "season": "summer", "title": "The Hot Slope", "who": "Marguerite",
			"story": "Nothing shades Marguerite's slope. On hot days you will tire early. She makes soap, and pays well for lavender.",
			"new": "Hot days leave you 4 less energy. Lavender wants no water at all. Sunflowers bring bees to the plots around them. A sprinkler waters eight plots every morning.",
			"end": "The whole lane smells of soap. Marguerite sends you home with three bars and a sunburn.",
			"map": ["......", "..#...", "......", "...#.."], "days": 12, "energy": 12, "coins": 26, "weather": "...h.rh..hh.", "market": true, "rotation": true,
			"seeds": ["radish", "squash", "sunflower", "lavender"], "tools": {"sprinkler": 18},
			"orders": [
				{"who": "Marguerite", "wants": {"lavender": 4}, "by": 9, "pays": 20},
				{"who": "The school", "wants": {"sunflower": 2}, "by": 12, "pays": 18},
				{"who": "The bakery", "wants": {"squash": 4}, "from": 4, "by": 12, "pays": 26},
			],
			"goals": [120, 220],
		},
		{
			"id": "crows", "season": "autumn", "title": "Crow Field", "who": "Old Bram",
			"story": "\"They know when it's ripe before I do,\" says Old Bram. A row of crows on the fence looks at you, then at the pumpkins.",
			"new": "From day 5, crows take up to two ripe crops a night. A scarecrow keeps them off the plots around it. Pumpkins swell if you dare to leave them.",
			"end": "The crows have moved to the church roof. Old Bram gave the scarecrow his second-best coat.",
			"map": ["......", ".**...", "...**.", "......"], "days": 12, "energy": 13, "coins": 20, "weather": "..r...r.r...", "market": true, "rotation": true, "birds": 5,
			"seeds": ["radish", "bean", "pea", "pumpkin"], "tools": {"scarecrow": 8, "sprinkler": 18},
			"orders": [
				{"who": "Old Bram", "wants": {"bean": 4, "radish": 4}, "by": 7, "pays": 18},
				{"who": "The school", "wants": {"pumpkin": 4}, "by": 12, "pays": 30},
				{"who": "Granny Pell", "wants": {"pea": 6}, "from": 4, "by": 12, "pays": 22},
			],
			"goals": [150, 300],
		},
		{
			"id": "orchard", "season": "autumn", "title": "The Orchard Yard", "who": "The Aldermans",
			"story": "The Aldermans will sell you their yard a plot at a time. The jam pans come out on day ten, and jam means plums. A great many plums.",
			"new": "Touch fenced-off ground to buy it. Compost makes any plot rich. Good boots give you 3 more energy every day.",
			"end": "Forty jars, and a purple thumbprint on every lid.",
			"map": ["..+++", "..+++", "...++", "...++"], "days": 14, "energy": 11, "coins": 32, "weather": "...r..h..r...r", "market": true, "rotation": true, "land": 5,
			"seeds": ["radish", "squash", "plum", "bean", "sunflower"], "tools": {"compost": 3, "boots": 16, "sprinkler": 18},
			"orders": [
				{"who": "The Aldermans", "wants": {"plum": 3}, "by": 10, "pays": 30},
				{"who": "The bakery", "wants": {"squash": 4}, "by": 12, "pays": 24},
				{"who": "Ines", "wants": {"plum": 2, "sunflower": 1}, "from": 5, "by": 14, "pays": 36},
			],
			"goals": [210, 340],
		},
		{
			"id": "frost", "season": "winter", "title": "First Frost", "who": "Sister Odile",
			"story": "The pond has a skin of ice this morning. Sister Odile feeds thirty people on Sundays and has never yet sent one home hungry.",
			"new": "A frost takes every tender plant that isn't under glass, ripe or not. Kale and leeks don't mind, and kale comes out sweeter. The days with frost are marked above.",
			"end": "Thirty bowls, and seconds. Sister Odile says you may have the good spoon.",
			"map": ["......", "..o...", "...o..", "......"], "days": 12, "energy": 12, "coins": 18, "weather": "...f..rf.f..", "market": true, "rotation": true,
			"seeds": ["radish", "kale", "leek", "squash"], "tools": {"frame": 3, "compost": 3},
			"orders": [
				{"who": "Sister Odile", "wants": {"kale": 6}, "by": 8, "pays": 20},
				{"who": "Tobin", "wants": {"leek": 5}, "by": 11, "pays": 22},
				{"who": "Marguerite", "wants": {"squash": 3, "radish": 3}, "from": 2, "by": 12, "pays": 30},
			],
			"goals": [160, 250],
		},
		{
			"id": "fair", "season": "winter", "title": "The Lane Fair", "who": "Everyone",
			"story": "At midwinter the whole lane puts one table down the middle of the road. This year you fill it. Everyone has asked for something.",
			"new": "You can only see the weather three days ahead. Everything you have learned grows here.",
			"end": "The table runs from Pell's gate to the pond. Someone has kept you the seat in the middle.",
			"map": ["...*...", ".~....+", "....#.+", "..*...+"], "days": 14, "energy": 14, "coins": 30, "weather": "..r..h.r.f..r.", "sees": 3, "market": true, "rotation": true, "birds": 9, "land": 5,
			"seeds": ["radish", "squash", "plum", "pea", "sunflower", "kale"], "tools": {"sprinkler": 18, "scarecrow": 8, "frame": 3, "compost": 3, "boots": 16},
			"orders": [
				{"who": "Granny Pell", "wants": {"radish": 4, "pea": 3}, "by": 8, "pays": 20},
				{"who": "The bakery", "wants": {"squash": 3}, "by": 9, "pays": 22},
				{"who": "Sister Odile", "wants": {"kale": 4}, "from": 6, "by": 12, "pays": 24},
				{"who": "Everyone", "wants": {"plum": 3, "sunflower": 1}, "from": 4, "by": 14, "pays": 40},
			],
			"goals": [220, 410],
		},
	]


## The words around the gardens.
static func words() -> Dictionary:
	return {
		"title": "Seedbed Lane",
		"year": "A Year on the Lane",
		"year_say": "Eight gardens, a season at a time",
		"done": "The year is done. Spring comes round again, and every garden is open to you.",
	}


static func tools() -> Dictionary:
	return {
		"trowel": {"name": "Trowel", "say": "Pulls up a plant, or packs away a tool. A seed planted today goes back in its packet"},
		"sprinkler": {"name": "Sprinkler", "say": "Stands on a plot and waters the eight around it every morning"},
		"scarecrow": {"name": "Scarecrow", "say": "Stands on a plot and keeps birds off the eight around it"},
		"frame": {"name": "Glass", "say": "Covers one plot, planted or not. Frost and birds can't reach it"},
		"compost": {"name": "Compost", "say": "Makes an empty plot rich. What you plant there sells for half as much again"},
		"boots": {"name": "Boots", "say": "3 more energy, today and every day"},
	}
