extends RefCounted
## The tidepool's pools, in order. Each has a map (see board.gd for the
## letters), how many kinds of shell it uses, the moves, the goals, and the
## points for the High tide medal. Goals:
##   points: n         score n points
##   collect: {k: n}   clear n shells of kind k (0 ruby, 1 amber, 2 jade,
##                     3 aqua, 4 violet, 5 pearl)
##   sand: true        wash away all the sand
##   barnacles: true   knock off every barnacle
##   rocks: true       crack every rock
##   chain: n          a chain of n clears from one swap
##   waves: n          make n waves (lines of four)
##   whirls: n         make n whirls (lines of five)
##   pearls: n         bring n pearls down to the bottom

const ABOUT := "Swap two shells side by side to line up three or more of a kind. Each pool has its own goal: sand to wash away, barnacles to knock off, rocks to crack, shells to gather. Every pool has three medals: the goal, Thrifty for moves to spare, and High tide for a big score."
const FINALE := "That's every pool on the shore. Every pool stays open, and the High tide medals wait."

const POOLS := [
	# --- Rock pools: learning to swap -----------------------------------
	{"id": "first-swap", "shore": "Rock pools", "name": "First swap", "kinds": 4, "moves": 14,
		"about": "Swap two shells side by side so three of a kind line up. They wash away, and more come in from the top.",
		"map": ["......", "......", "......", "......", "......", "......"],
		"goals": {"points": 500}, "high": 1100},
	{"id": "gather", "shore": "Rock pools", "name": "Gather the rubies", "kinds": 4, "moves": 16,
		"about": "Some pools want one kind of shell. Line up the ruby triangles.",
		"size": [7, 7], "goals": {"collect": {0: 24}}, "high": 1400},
	{"id": "five-kinds", "shore": "Rock pools", "name": "Five kinds", "kinds": 5, "moves": 20,
		"about": "Five kinds of shell now. Look low in the pool: a clear down there shakes everything above it.",
		"size": [7, 7], "goals": {"points": 1100}, "high": 2000},
	{"id": "waves", "shore": "Rock pools", "name": "Make a wave", "kinds": 5, "moves": 22,
		"about": "Line up four and the shell left behind carries a wave. When it goes, it takes its whole row or column.",
		"size": [7, 7], "goals": {"waves": 2}, "high": 2200},
	{"id": "chains", "shore": "Rock pools", "name": "Chains", "kinds": 4, "moves": 18,
		"about": "When falling shells line up by themselves, that's a chain, and each link is worth more. Make a chain of four.",
		"size": [7, 7], "goals": {"chain": 4}, "high": 1800},
	{"id": "two-kinds", "shore": "Rock pools", "name": "Amber and aqua", "kinds": 5, "moves": 22,
		"about": "Two kinds to gather at once. Don't chase one and forget the other.",
		"size": [7, 7], "goals": {"collect": {1: 14, 3: 14}}, "high": 2200},
	# --- Sandbar: wash the sand away -------------------------------------
	{"id": "first-sand", "shore": "Sandbar", "name": "First sand", "kinds": 4, "moves": 16,
		"about": "Sand lies under some shells. Clear a shell that sits on sand and the sand washes away with it.",
		"map": [".......", ".......", "..sss..", "..sss..", "..sss..", ".......", "......."],
		"goals": {"sand": true}, "high": 1500},
	{"id": "sand-floor", "shore": "Sandbar", "name": "Sandy floor", "kinds": 5, "moves": 24,
		"about": "The sand is all along the bottom, where new shells don't reach. Line up shells low down.",
		"map": [".......", ".......", ".......", ".......", ".......", ".......", "sssssss"],
		"goals": {"sand": true}, "high": 2000},
	{"id": "hourglass", "shore": "Sandbar", "name": "Hourglass", "kinds": 4, "moves": 20,
		"about": "Not every pool is square. Shells fall down their own column, around the rocks of the pool's edge.",
		"map": ["#.....#", "##...##", "###s###", "##sss##", "#.sss.#", ".......", "......."],
		"goals": {"sand": true}, "high": 1500},
	{"id": "sand-and-jade", "shore": "Sandbar", "name": "Sand and jade", "kinds": 5, "moves": 26,
		"about": "Wash the sand away and gather jade pentagons on the way.",
		"map": [".......", "s.....s", "s.....s", "ss...ss", ".......", ".......", "......."],
		"goals": {"sand": true, "collect": {2: 10}}, "high": 2300},
	{"id": "corners", "shore": "Sandbar", "name": "Four corners", "kinds": 5, "moves": 30,
		"about": "Corners are hard to reach: few lines pass through them. A wave helps.",
		"map": ["ss...ss", "s.....s", ".......", ".......", ".......", "s.....s", "ss...ss"],
		"goals": {"sand": true}, "high": 2300},
	{"id": "whirl", "shore": "Sandbar", "name": "The whirl", "kinds": 4, "moves": 26,
		"about": "Line up five and a whirl is left. Swap the whirl with any shell and every shell of that kind goes.",
		"size": [7, 7], "goals": {"whirls": 1, "points": 1200}, "high": 2600},
	# --- Barnacle reef: shells that won't move ---------------------------
	{"id": "first-barnacles", "shore": "Barnacle reef", "name": "Barnacles", "kinds": 4, "moves": 18,
		"about": "A barnacle holds its shell in place: it can't be swapped, and nothing falls past it. Clear a line beside it, or through it, to knock it off.",
		"map": [".......", ".......", ".......", "bbbbbbb", ".......", ".......", "......."],
		"goals": {"barnacles": true}, "high": 1700},
	{"id": "reef-ring", "shore": "Barnacle reef", "name": "Reef ring", "kinds": 5, "moves": 22,
		"about": "A ring of barnacles. The shells inside it only refill once the ring has a gap.",
		"map": [".......", ".bbbbb.", ".b...b.", ".b...b.", ".b...b.", ".bbbbb.", "......."],
		"goals": {"barnacles": true}, "high": 2100},
	{"id": "buried", "shore": "Barnacle reef", "name": "Buried", "kinds": 5, "moves": 24,
		"about": "Barnacles on sand. Knock the barnacle off first, then clear the shell to wash the sand away.",
		"map": [".......", ".......", "..S.S..", ".S.S.S.", "..S.S..", ".......", "......."],
		"goals": {"barnacles": true, "sand": true}, "high": 2200},
	{"id": "channels", "shore": "Barnacle reef", "name": "Channels", "kinds": 4, "moves": 22,
		"about": "Three channels between the reef. Work each channel from the bottom up.",
		"map": [".#.#.#.", ".#.#.#.", "b#b#b#b", ".......", ".......", "bb...bb", "......."],
		"goals": {"barnacles": true}, "high": 1800},
	{"id": "reef-violets", "shore": "Barnacle reef", "name": "Violets on the reef", "kinds": 5, "moves": 24,
		"about": "Gather violet circles while you clear the reef.",
		"map": [".......", "b.....b", ".b...b.", "..b.b..", ".......", ".......", "......."],
		"goals": {"barnacles": true, "collect": {4: 14}}, "high": 2300},
	{"id": "reef-chain", "shore": "Barnacle reef", "name": "Reef chain", "kinds": 4, "moves": 22,
		"about": "A chain of three, with barnacles in the way. Clearing low sets more shells falling.",
		"map": [".......", ".......", "b.....b", ".......", "..bbb..", ".......", "......."],
		"goals": {"chain": 3, "barnacles": true}, "high": 2200},
	# --- Storm rocks: crack the rocks ------------------------------------
	{"id": "first-rocks", "shore": "Storm rocks", "name": "Rocks", "kinds": 4, "moves": 18,
		"about": "A rock takes up a square. Clear a line beside it and it cracks open, and shells fall into its place.",
		"map": [".......", ".......", ".......", ".r.r.r.", ".......", ".......", "......."],
		"goals": {"rocks": true}, "high": 1600},
	{"id": "rock-wall", "shore": "Storm rocks", "name": "Rock wall", "kinds": 5, "moves": 24,
		"about": "A wall of rock across the pool. Below it, new shells can't come in until the wall has a gap.",
		"map": [".......", ".......", ".......", "rrrrrrr", ".......", ".......", "......."],
		"goals": {"rocks": true}, "high": 2100},
	{"id": "rocks-and-sand", "shore": "Storm rocks", "name": "Rocks and sand", "kinds": 5, "moves": 26,
		"about": "Crack the rocks to reach the sand beneath the pool.",
		"map": [".......", ".......", "..r.r..", ".......", "r.....r", ".......", "sssssss"],
		"goals": {"rocks": true, "sand": true}, "high": 2300},
	{"id": "storm-reef", "shore": "Storm rocks", "name": "Storm reef", "kinds": 5, "moves": 26,
		"about": "Rocks and barnacles together. A wave cracks every rock in its line.",
		"map": [".......", ".r...r.", ".......", "bb.r.bb", ".......", ".r...r.", "......."],
		"goals": {"rocks": true, "barnacles": true}, "high": 2400},
	{"id": "cove", "shore": "Storm rocks", "name": "The cove", "kinds": 5, "moves": 26,
		"about": "A narrow cove with a bit of everything in it.",
		"map": ["##...##", "#.....#", "..r.r..", ".s...s.", ".bsssb.", "..s.s..", "......."],
		"goals": {"rocks": true, "sand": true, "barnacles": true}, "high": 2300},
	{"id": "big-tide", "shore": "Storm rocks", "name": "The big tide", "kinds": 5, "moves": 36,
		"about": "The last pool on the shore, and the biggest: sand, barnacles and rocks, and ruby shells to gather.",
		"map": ["........", ".r....r.", "........", "bb.ss.bb", "...ss...", ".r.ss.r.", "sssbbsss", "ssssssss"],
		"goals": {"rocks": true, "sand": true, "barnacles": true, "collect": {0: 12}}, "high": 3800},
]
