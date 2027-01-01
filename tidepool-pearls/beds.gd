extends RefCounted
## The pearl beds: Tidepool Pearls' own pools. Two new things in them: pearls
## that sink (bring them to the bottom of the pool to gather them) and pearl
## shells, the sixth kind, that make a match worth more (see layer.gd).
## Pools with "kinds": 6 have pearl shells in them; see Tidepool Trio's
## pools.gd for the map letters and goals.

const ABOUT := "The pearl beds: sink pearls to the bottom of each pool to gather them, and line up pearl shells, which double what a match is worth. Every pool has three medals: the goal, Thrifty and High tide."
const FINALE := "Every pearl bed is done. They all stay open, and the High tide medals wait."

const BEDS := [
	{"id": "first-pearl", "shore": "The shallows", "name": "First pearl", "kinds": 4, "moves": 14,
		"about": "A pearl doesn't match. It sinks when the shells under it clear. Bring it to the bottom of the pool and it's yours.",
		"map": ["...o...", ".......", ".......", ".......", ".......", ".......", "......."],
		"goals": {"pearls": 1}, "high": 1100},
	{"id": "three-pearls", "shore": "The shallows", "name": "Three pearls", "kinds": 4, "moves": 20,
		"about": "The tide brings pearls in one after another. Clear under each one.",
		"size": [7, 7], "pearls": 3, "pearls_at_once": 1, "goals": {"pearls": 3}, "high": 1700},
	{"id": "lustre", "shore": "The shallows", "name": "Lustre", "kinds": 6, "moves": 20,
		"about": "Pearl shells, the rings, are in this pool. Every pearl shell in a match doubles what it's worth.",
		"size": [7, 7], "goals": {"points": 1800}, "high": 3200},
	{"id": "sandy-bed", "shore": "The shallows", "name": "Sandy bed", "kinds": 4, "moves": 22,
		"about": "Pearls and sand. Clearing low does both jobs.",
		"map": ["..o.o..", ".......", ".......", ".......", ".......", "sssssss", "......."],
		"goals": {"pearls": 2, "sand": true}, "high": 1900},
	{"id": "two-columns", "shore": "The deep", "name": "Two ways down", "kinds": 5, "moves": 22,
		"about": "The pool narrows. A pearl only reaches the bottom down a column that goes all the way.",
		"map": ["...o...", ".......", ".......", "##...##", "##...##", "#.....#", "......."],
		"pearls": 3, "pearls_at_once": 1, "goals": {"pearls": 3}, "high": 2000},
	{"id": "held-fast", "shore": "The deep", "name": "Held fast", "kinds": 5, "moves": 24,
		"about": "Barnacles stop a pearl sinking. Knock them off to open the way.",
		"map": ["o.....o", ".......", ".......", "b.b.b.b", ".......", ".......", "......."],
		"goals": {"pearls": 2, "barnacles": true}, "high": 2200},
	{"id": "ring-gather", "shore": "The deep", "name": "Gather the rings", "kinds": 6, "moves": 24,
		"about": "Gather pearl shells. Each match with them is worth double, so High tide is in reach too.",
		"size": [7, 7], "goals": {"collect": {5: 14}}, "high": 3600},
	{"id": "under-rock", "shore": "The deep", "name": "Under the rocks", "kinds": 5, "moves": 24,
		"about": "A pearl sits on a rock. Crack the rock and the pearl falls.",
		"map": [".o...o.", ".r...r.", ".......", "...o...", "...r...", ".......", "......."],
		"goals": {"pearls": 3, "rocks": true}, "high": 2300},
	{"id": "pearl-rain", "shore": "The pearl beds", "name": "Pearl rain", "kinds": 5, "moves": 28,
		"about": "Two pearls at a time come in with the tide. Five to gather.",
		"size": [7, 7], "pearls": 5, "pearls_at_once": 2, "goals": {"pearls": 5}, "high": 2600},
	{"id": "oyster-bed", "shore": "The pearl beds", "name": "The oyster bed", "kinds": 5, "moves": 28,
		"about": "A round bed with sand at its heart and pearls round its rim.",
		"map": ["#o...o#", ".......", "..sss..", ".sssss.", "..sss..", ".......", "#.....#"],
		"goals": {"pearls": 2, "sand": true}, "high": 2400},
	{"id": "shining", "shore": "The pearl beds", "name": "Shining", "kinds": 6, "moves": 26,
		"about": "Pearl shells and sinking pearls together. Score high while you bring the pearls down.",
		"size": [7, 7], "pearls": 3, "pearls_at_once": 1, "goals": {"pearls": 3, "points": 2400}, "high": 4200},
	{"id": "the-pearl-bed", "shore": "The pearl beds", "name": "The last bed", "kinds": 5, "moves": 36,
		"about": "The last and biggest bed: pearls behind barnacles and on rocks, sand at the bottom.",
		"map": ["o......o", "........", "..r..r..", "bb....bb", "...oo...", "...rr...", "........", "ssssssss"],
		"pearls": 6, "pearls_at_once": 1, "goals": {"pearls": 6, "rocks": true, "sand": true, "barnacles": true}, "high": 3800},
]
