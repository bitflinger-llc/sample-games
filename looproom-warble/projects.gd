extends RefCounted
## Looproom Warble's projects, played by Looproom's own code. Rows 0 to 2
## warble, 3 to 5 are plucks, 6 claps and 7 is the kick.

const LIST := [
	{"id": "siren", "name": "A ship in the fog", "bpm": 70.0,
		"about": "Tap Dials. How fast a warble wobbles and how far it bends are yours to set. Slow and far makes a horn across the water.",
		"goals": [
			{"say": "Wobble speed 4 or less", "kind": "dial", "key": "warble.speed", "high": 4.0},
			{"say": "Wobble depth 0.06 or more", "kind": "dial", "key": "warble.depth", "low": 0.06},
			{"say": "Between 1 and 4 warbles, with room round them", "kind": "count", "rows": [0, 1, 2], "least": 1, "most": 4},
			{"say": "Listen three times round", "kind": "heard", "turns": 3},
		]},
	{"id": "claps", "name": "Clap back", "bpm": 100.0, "echo": true,
		"about": "Tap Hear it, clap along if you like, then put the claps down. The squares stay hidden until you find them.",
		"goals": [
			{"say": "Four claps", "kind": "echo", "rows": [6], "lines": ["x...x.x...x....."]},
			{"say": "Off the beat", "kind": "echo", "rows": [6], "lines": ["..x..x..x...x..."]},
			{"say": "Feet and hands", "kind": "echo", "rows": [6, 7], "lines": ["....x..x....x...", "x.....x.x......."]},
			{"say": "A crowd", "kind": "echo", "rows": [6, 7], "lines": ["....x.x...x.x.xx", "x..x....x......."]},
		]},
	{"id": "bee", "name": "A bee in a jar", "bpm": 120.0,
		"about": "Now the other way: a wobble so fast that it buzzes, and hardly bends at all.",
		"goals": [
			{"say": "Wobble speed 14 or more", "kind": "dial", "key": "warble.speed", "low": 14.0},
			{"say": "Wobble depth 0.03 or less, but not 0", "kind": "dial", "key": "warble.depth", "low": 0.001, "high": 0.03},
			{"say": "A bee never rests: at least 10 warbles", "kind": "count", "rows": [0, 1, 2], "least": 10},
			{"say": "Some soft and some loud, as it comes and goes", "kind": "levels", "rows": [0, 1, 2], "soft": 3, "loud": 2},
			{"say": "Hear it twice round", "kind": "heard", "turns": 2},
		]},
	{"id": "two", "name": "Two singers", "bpm": 88.0,
		"about": "Two warbles at once make a choir. Where they part, you hear which is which.",
		"pattern": ["", "", "", "", "", "x.......x.......", "....x.......x...", "x.......x......."],
		"goals": [
			{"say": "At least 3 steps where two or more warble together", "kind": "together", "rows": [0, 1, 2], "least": 3},
			{"say": "All three warble rows sing", "kind": "kinds", "rows": [0, 1, 2], "least": 3},
			{"say": "Every beat has a warble", "kind": "on", "rows": [0, 1, 2], "steps": [0, 4, 8, 12]},
			{"say": "Hear them twice round", "kind": "heard", "turns": 2},
		]},
	{"id": "echo-warble", "name": "Copy the warble", "bpm": 80.0, "echo": true,
		"about": "Tap a row's name to hear its note. Then find the tune that played.",
		"goals": [
			{"say": "Three warbles", "kind": "echo", "rows": [0, 1, 2], "lines": ["........x.......", "....x...........", "x..............."]},
			{"say": "Down and up", "kind": "echo", "rows": [0, 1, 2], "lines": ["x...........x...", "....x...........", "........x......."]},
			{"say": "Warbles over plucks", "kind": "echo", "rows": [1, 2, 4, 5], "lines": ["......x.........", "..x...........x.", "x...............", "........x......."]},
		]},
	{"id": "straight", "name": "Hold it steady", "bpm": 96.0,
		"about": "With no depth a warble is a plain, steady whistle. Write a tune with it first. Then turn the depth up a little and hear it come alive.",
		"goals": [
			{"say": "Never two warbles at once", "kind": "single", "rows": [0, 1, 2]},
			{"say": "At least 5 warbles", "kind": "count", "rows": [0, 1, 2], "least": 5},
			{"say": "A clap on beats 2 and 4", "kind": "on", "rows": [6], "steps": [4, 12]},
			{"say": "Depth between 0.01 and 0.04", "kind": "dial", "key": "warble.depth", "low": 0.01, "high": 0.04},
			{"say": "Hear it twice round", "kind": "heard", "turns": 2},
		]},
	{"id": "low", "name": "The thing in the cellar", "bpm": 72.0, "start": true,
		"about": "Tap a row's name and take it down, far down. A low warble is a monster turning over.",
		"goals": [
			{"say": "Move at least 2 rows to another pitch", "kind": "notes", "least": 2},
			{"say": "Give a pluck row the warble, or a warble row another voice", "kind": "voices", "least": 1},
			{"say": "Turn at least 1 row up or down", "kind": "mix", "least": 1},
			{"say": "Between 6 and 16 notes in all", "kind": "count", "least": 6, "most": 16},
			{"say": "Hear it go round twice, with the light on", "kind": "heard", "turns": 2},
		]},
	{"id": "show", "name": "The haunted house", "bpm": 90.0,
		"about": "A song in rooms: the gate, the hall, the cellar and out again. Each pattern is a room.",
		"goals": [
			{"say": "A song of 6 or more, from at least 3 patterns", "kind": "chain", "least": 6, "kinds": 3},
			{"say": "It opens with fewer notes than its busiest room", "kind": "opens"},
			{"say": "Pattern B has at least 3 warbles", "kind": "count", "pattern": 1, "rows": [0, 1, 2], "least": 3},
			{"say": "Pattern C has at least 3 claps", "kind": "count", "pattern": 2, "rows": [6], "least": 3},
			{"say": "Walk through it from start to end", "kind": "song"},
		]},
]
