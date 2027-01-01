extends RefCounted
## Mirrorbloom Glitter's projects, played by Mirrorbloom's own code.

const LIST := [
	{"id": "night", "name": "A clear night", "mirrors": 6, "brush": "Glitter",
		"about": "A tap, or a very short stroke, is a star. Scatter them. Real stars are not evenly spaced, so don't be neat.",
		"goals": [
			{"say": "8 or more stars: tiny strokes of Glitter", "kind": "strokes", "brush": "Glitter", "short": 60, "least": 8},
			{"say": "Stars of at least 2 widths", "kind": "widths", "least": 2},
			{"say": "One far out, near the edge", "kind": "reach", "far": 880},
		]},
	{"id": "frost", "name": "Frost on a window", "mirrors": 6,
		"about": "Frost starts as a plain needle and then catches the light. Lay the ice first and the glitter on it.",
		"goals": [
			{"say": "Follow the dotted needle, with 6 mirrors", "kind": "follow", "mirrors": 6, "line": [[60, 0], [360, 50], [640, 60], [930, 0]]},
			{"say": "4 or more strokes of Glitter over the ice", "kind": "over", "brush": "Glitter", "least": 4},
			{"say": "No more than 2 colours", "kind": "colours", "least": 1, "most": 2},
		]},
	{"id": "woven", "name": "Over and under", "mirrors": 8, "brush": "Glitter",
		"about": "Whatever you paint last lies on top. Go back and forth between Glitter and the other brushes, and the picture weaves.",
		"goals": [
			{"say": "Change brush at least 6 times from one stroke to the next", "kind": "turns", "least": 6},
			{"say": "3 or more strokes of Plain over the glitter", "kind": "over", "brush": "Plain", "least": 3},
			{"say": "3 or more of Glitter over the rest", "kind": "over", "brush": "Glitter", "least": 3},
		]},
	{"id": "comet", "name": "Comet", "mirrors": 4, "brush": "Glitter",
		"about": "A bright head and a long tail that gets thinner. Dials, under More, makes the glitter coarser or finer.",
		"goals": [
			{"say": "Follow the dotted tail, with 4 mirrors", "kind": "follow", "mirrors": 4, "line": [[250, 60], [480, 150], [700, 330], [880, 620]]},
			{"say": "A head: a bold stroke of Glitter within the first third", "kind": "strokes", "brush": "Glitter", "wide": 60.0, "ring": [0, 360], "least": 1},
			{"say": "Turn Speck size to 5 or more", "kind": "dial", "key": "glitter.speck", "low": 5.0},
		]},
	{"id": "jewel", "name": "Cut jewel", "mirrors": 12, "brush": "Glass",
		"about": "Panes of Glass make the stone. A little glitter on its edges makes it shine. Too much and it's only glitter. Dials, under More, has the sparkle.",
		"goals": [
			{"say": "4 or more panes of Glass", "kind": "strokes", "brush": "Glass", "least": 4},
			{"say": "Between 1 and 4 strokes of Glitter, over them", "kind": "over", "brush": "Glitter", "least": 1},
			{"say": "And no more than 4", "kind": "strokes", "brush": "Glitter", "most": 4},
			{"say": "Turn Sparkle to 0.25 or more", "kind": "dial", "key": "glitter.sparkle", "low": 0.25},
		]},
	{"id": "signs", "name": "Constellation", "mirrors": 4, "brush": "Glitter",
		"about": "People have always joined the stars with lines and seen lions and ploughs. Set the stars, join them with thin lines, and say what you see.",
		"goals": [
			{"say": "5 or more stars: tiny strokes of Glitter", "kind": "strokes", "brush": "Glitter", "short": 60, "least": 5},
			{"say": "4 or more thin Plain lines to join them", "kind": "strokes", "brush": "Plain", "thin": 20.0, "least": 4},
			{"say": "Leave the middle dark", "kind": "empty", "ring": [0, 180]},
		]},
	{"id": "crown", "name": "A crown from above", "mirrors": 12, "brush": "Glitter",
		"about": "Look down on a crown and it's a ring with points. Everything happens far from the middle.",
		"goals": [
			{"say": "3 or more strokes of Glitter in the outer half", "kind": "strokes", "brush": "Glitter", "ring": [480, 1420], "least": 3},
			{"say": "Jewels: 3 or more short strokes of Dots", "kind": "strokes", "brush": "Dots", "short": 300, "least": 3},
			{"say": "At least 3 colours", "kind": "colours", "least": 3},
			{"say": "Nothing in the middle third", "kind": "empty", "ring": [0, 330]},
		]},
	{"id": "fire", "name": "Fireworks", "mirrors": 12, "brush": "Glitter",
		"about": "One burst, then another inside it, then the sparks. When it's done, watch it go off.",
		"goals": [
			{"say": "Bursts with at least 3 numbers of mirrors", "kind": "mirrors", "least": 3},
			{"say": "10 or more strokes", "kind": "strokes", "least": 10},
			{"say": "At least 4 colours", "kind": "colours", "least": 4},
			{"say": "Tap Watch and see it go off", "kind": "watch"},
		]},
]
