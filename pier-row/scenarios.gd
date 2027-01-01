extends RefCounted
## The weeks Pier Row offers, from a first short one to a long end of season.
## Each is a rule-sized Dictionary:
##   id, name, about (one line), days, purse, weather (one a day, or
##   "random"), crowd (a crowd factor a day, 1 if left out), stalls (the kinds
##   on offer, all if left out), upkeep (a factor, 1 if left out),
##   goal {kind, target, words}, stars [goal, good, great], seed.
## Goal kinds: "takings" (all days' takings), "purse" (coins at the end),
## "served" (visitors served), "sold:<kind>", "day_takings:<day>" (one day's
## takings), "profit" (the end purse less the start), "coins" (the quick
## week: no goal, just a best).

const ALL := [
	{"id": "first", "name": "First Stalls", "days": 3, "purse": 120, "weather": ["sun", "sun", "fair"],
		"stalls": ["ices", "chips"],
		"about": "A quiet start. Build, open, see who buys.",
		"goal": {"kind": "takings", "words": "Take %d coins in all"}, "stars": [250, 330, 400], "seed": 11},
	{"id": "rain", "name": "Rainy Market", "days": 4, "purse": 150, "weather": ["rain", "rain", "fair", "rain"],
		"stalls": ["ices", "chips", "hoopla"],
		"about": "Wet all week. Nobody wants an ice in the rain.",
		"goal": {"kind": "purse", "words": "Finish with %d coins"}, "stars": [300, 380, 450], "seed": 23},
	{"id": "family", "name": "Family Day Out", "days": 4, "purse": 200, "weather": ["family", "sun", "family", "family"],
		"stalls": ["ices", "chips", "hoopla"],
		"about": "Families love a game of hoopla, and they come in crowds.",
		"goal": {"kind": "served", "words": "Serve %d visitors"}, "stars": [220, 290, 350], "seed": 37},
	{"id": "kites", "name": "Kite Week", "days": 5, "purse": 220, "weather": ["fair", "wind", "wind", "sun", "wind"],
		"about": "The wind is up. Kites sell well when it blows, and not much when it doesn't.",
		"goal": {"kind": "sold:kites", "words": "Sell %d kites"}, "stars": [60, 80, 100], "seed": 41},
	{"id": "festival", "name": "Festival Day", "days": 5, "purse": 300, "weather": ["sun", "fair", "family", "sun", "fair"],
		"crowd": [1.0, 1.1, 1.3, 2.4, 1.2],
		"about": "Day 4 is the festival, with twice the crowd. Be ready to serve them.",
		"goal": {"kind": "day_takings:4", "words": "Take %d coins on festival day"}, "stars": [1000, 1350, 1650], "seed": 53},
	{"id": "season", "name": "End of Season", "days": 6, "purse": 400, "weather": ["rain", "wind", "sun", "rain", "family", "wind"],
		"upkeep": 2.0,
		"about": "Upkeep is double now. Every stall has to earn its keep.",
		"goal": {"kind": "profit", "words": "Make %d coins of profit"}, "stars": [1000, 1400, 1900], "seed": 67},
	{"id": "week", "name": "Quick Week", "days": 7, "purse": 120, "weather": "random", "quick": true,
		"about": "The classic: seven days, any weather, as many coins as you can.",
		"goal": {"kind": "coins", "words": "As many coins as you can"}, "stars": [], "seed": 0},
]
