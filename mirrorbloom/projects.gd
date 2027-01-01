extends RefCounted
## Mirrorbloom's projects: ways of working to try, each with goals that tick
## themselves. See goals.gd for the kinds of goal. The page runs from -1000 to
## 1000 both ways, with the middle at 0, and a `line` is points on it.

const LIST := [
	{"id": "flower", "name": "First flower", "mirrors": 8,
		"about": "Paint one petal and the mirrors paint the other fifteen halves. Follow the dotted line, in any of its places.",
		"goals": [
			{"say": "Follow the dotted petal, with 8 mirrors", "kind": "follow", "mirrors": 8, "line": [[130, 0], [330, 70], [560, 130], [760, 90], [880, 0]]},
			{"say": "A small ring round the middle: a stroke within the first fifth", "kind": "strokes", "ring": [0, 220], "least": 1},
			{"say": "3 or more strokes between the petals and the edge", "kind": "strokes", "ring": [600, 1420], "least": 3},
			{"say": "Use at least 3 colours", "kind": "colours", "least": 3},
		]},
	{"id": "snow", "name": "Snowflake", "mirrors": 6,
		"about": "Every snowflake has six arms, because of how water freezes. Set Mirrors to 6 and work in thin lines.",
		"goals": [
			{"say": "Follow the dotted arm, with 6 mirrors", "kind": "follow", "mirrors": 6, "line": [[0, 0], [300, 0], [600, 0], [900, 0]]},
			{"say": "4 or more twigs, each a short stroke", "kind": "strokes", "mirrors": 6, "short": 420, "least": 4},
			{"say": "No more than 2 colours", "kind": "colours", "least": 1, "most": 2},
			{"say": "All of it with 6 mirrors", "kind": "mirrors", "least": 1, "most": 1},
		]},
	{"id": "glass", "name": "Stained glass", "mirrors": 8, "brush": "Glass",
		"about": "The Glass brush fills whatever shape you draw round. Lay panes of colour first, then draw the lead between them with Plain.",
		"goals": [
			{"say": "5 or more panes of Glass", "kind": "strokes", "brush": "Glass", "least": 5},
			{"say": "In at least 3 colours", "kind": "colours", "least": 3},
			{"say": "Then 3 or more Plain lines over the glass", "kind": "over", "brush": "Plain", "least": 3},
		]},
	{"id": "hole", "name": "What you leave out", "mirrors": 12,
		"about": "The paper is a colour too. Leave a round space in the middle, and it becomes the brightest thing on the page.",
		"goals": [
			{"say": "Nothing within the middle third", "kind": "empty", "ring": [0, 340]},
			{"say": "At least 6 strokes round it", "kind": "strokes", "least": 6},
			{"say": "Something that reaches the edge", "kind": "reach", "far": 900},
		]},
	{"id": "compass", "name": "Compass rose", "mirrors": 4,
		"about": "Old maps carry a star that points the way. Four long points first, and four shorter ones between.",
		"goals": [
			{"say": "Follow the dotted point, with 4 mirrors", "kind": "follow", "mirrors": 4, "line": [[950, 0], [600, 65], [180, 180]]},
			{"say": "Another 2 strokes with 4 mirrors", "kind": "strokes", "mirrors": 4, "least": 3},
			{"say": "Then a ring round them: a stroke with 12 mirrors", "kind": "strokes", "mirrors": 12, "least": 1},
			{"say": "Use the Ink brush for at least 2 strokes", "kind": "strokes", "brush": "Ink", "least": 2},
		]},
	{"id": "widths", "name": "Thick and thin", "mirrors": 8, "brush": "Ink",
		"about": "One colour can be a whole picture when its lines aren't all alike. Width changes the brush.",
		"goals": [
			{"say": "One colour only", "kind": "colours", "least": 1, "most": 1},
			{"say": "All 3 widths", "kind": "widths", "least": 3},
			{"say": "At least 8 strokes", "kind": "strokes", "least": 8},
		]},
	{"id": "layers", "name": "Wheels in wheels", "mirrors": 4,
		"about": "Change Mirrors between strokes and one pattern turns inside another.",
		"goals": [
			{"say": "Use at least 3 different numbers of mirrors", "kind": "mirrors", "least": 3},
			{"say": "2 or more strokes with 4 mirrors", "kind": "strokes", "mirrors": 4, "least": 2},
			{"say": "2 or more strokes with 12 mirrors", "kind": "strokes", "mirrors": 12, "least": 2},
			{"say": "Cross the whole page with one: a stroke longer than its half", "kind": "strokes", "long": 1000, "least": 1},
		]},
	{"id": "lantern", "name": "Lantern light", "mirrors": 6, "brush": "Glow",
		"about": "Glow is wide and soft. Paint the light first, then lay dark, sharp lines on top, like the frame of a lantern.",
		"goals": [
			{"say": "3 or more strokes of Glow", "kind": "strokes", "brush": "Glow", "least": 3},
			{"say": "Then 4 or more of Ink over them", "kind": "over", "brush": "Ink", "least": 4},
			{"say": "Leave the outside dark: nothing past nine tenths", "kind": "empty", "ring": [900, 1500]},
		]},
	{"id": "wreath", "name": "A wreath", "mirrors": 6, "brush": "Leaves",
		"about": "Leaves grow along your line, one side and then the other. Go round, not out.",
		"goals": [
			{"say": "3 or more strokes of Leaves in the ring halfway out", "kind": "strokes", "brush": "Leaves", "ring": [380, 850], "least": 3},
			{"say": "Berries: 3 or more short strokes of Dots", "kind": "strokes", "brush": "Dots", "short": 300, "least": 3},
			{"say": "Keep the middle clear", "kind": "empty", "ring": [0, 300]},
		]},
	{"id": "rings", "name": "Rose window", "mirrors": 12,
		"about": "The great round windows were built in rings, from the middle out. Work in three bands.",
		"goals": [
			{"say": "2 or more strokes that stay in the middle band", "kind": "strokes", "ring": [0, 360], "least": 2},
			{"say": "2 or more that stay in the next", "kind": "strokes", "ring": [330, 690], "least": 2},
			{"say": "2 or more that stay in the outer one", "kind": "strokes", "ring": [650, 1420], "least": 2},
			{"say": "At least 3 different brushes", "kind": "brushes", "least": 3},
		]},
	{"id": "rubber", "name": "Carving", "mirrors": 8,
		"about": "Fill the page first, with wide strokes. Then take the Rubber and draw with the paper.",
		"goals": [
			{"say": "4 or more bold strokes", "kind": "strokes", "wide": 30.0, "least": 4},
			{"say": "Then carve 4 or more lines with the Rubber", "kind": "over", "brush": "Rubber", "least": 4},
			{"say": "Change the paper, and see the lines change with it", "kind": "paper"},
		]},
	{"id": "own", "name": "One for the wall", "mirrors": 8,
		"about": "Everything you know, in one picture. Choose the paper and the colours first. When it's done, watch it paint itself.",
		"goals": [
			{"say": "A paper of your own choosing", "kind": "paper"},
			{"say": "At least 12 strokes", "kind": "strokes", "least": 12},
			{"say": "At least 4 brushes", "kind": "brushes", "least": 4},
			{"say": "At least 2 numbers of mirrors", "kind": "mirrors", "least": 2},
			{"say": "Tap Watch and see it bloom", "kind": "watch"},
		]},
]
