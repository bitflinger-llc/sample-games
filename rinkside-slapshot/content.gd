extends RefCounted
## Slapshot's own drills and cups, put in front of Rinkside's.

const DRILLS := [
	{"id": "slap-wind", "name": "Wind up", "kind": "score", "off": "heavy", "pucks": 6, "medals": [2, 4, 6],
		"say": "Keep the puck inside your big ring. Hold a second finger, or space, until the white ring is full. Let go.",
		"spots": [Vector2(300, 360), Vector2(320, 260), Vector2(320, 460)]},
	{"id": "slap-aim", "name": "Take aim", "kind": "score", "off": "lane", "pucks": 8, "medals": [3, 5, 7],
		"say": "While you wind up, your first finger or the arrow keys aim. Hit the lit side.",
		"rink": {"their_goal_width": 300.0, "posts": [{"at": Vector2(900, 360), "r": 60.0}]},
		"spots": [Vector2(340, 360), Vector2(340, 240), Vector2(340, 480)]},
	{"id": "slap-catch", "name": "Catch and shoot", "kind": "score", "off": "heavy", "speed": 480.0, "pucks": 8, "medals": [3, 5, 7],
		"say": "Winding up stops the puck in your ring. Catch each pass and shoot.",
		"spots": [Vector2(900, 360), Vector2(900, 160), Vector2(900, 560)]},
	{"id": "slap-rebound", "name": "Rock and roll", "kind": "score", "pucks": 6, "medals": [2, 3, 5], "rally": true,
		"say": "He blocks everything. Rock him with a full shot, then put the rebound in.",
		"plays": {"style": "wall", "pace": 420.0, "late": 0.07, "miss": 0.2, "r": 54.0},
		"spots": [Vector2(360, 360), Vector2(360, 250), Vector2(360, 470)]},
]

const CUPS := [
	{"id": "slap", "name": "Slap Cup", "about": "Three rivals who are hard to beat without a slapshot.", "rivals": [
		{"id": "brick", "name": "Brick", "to": 3, "about": "Big, and always in the way.",
			"tip": "A full slapshot rocks him. Then put in the rebound.",
			"plays": {"style": "wall", "pace": 300.0, "late": 0.12, "miss": 0.3, "r": 56.0},
			"also": {"do": "let_in", "n": 1}},
		{"id": "swift", "name": "Swift", "to": 4, "about": "Faster than you, and never far from the puck.",
			"tip": "Catch the puck in your ring first. Then aim where she isn't.",
			"plays": {"style": "plain", "pace": 640.0, "late": 0.07, "miss": 0.12},
			"also": {"do": "row", "n": 2}},
		{"id": "cannon", "name": "Cannon", "to": 4, "about": "Has a slapshot too.",
			"tip": "The line shows it coming. Stand on the line, then shoot back while he is out of place.",
			"plays": {"style": "trapper", "pace": 520.0, "late": 0.08, "miss": 0.05, "power": 1650.0, "windup": 0.95},
			"also": {"do": "lead"}},
	]},
	{"id": "thunder", "name": "Thunder Cup", "about": "Two at once, a rink full of posts, and Boomer.", "rivals": [
		{"id": "tongs", "name": "Hammer and Tongs", "to": 4, "about": "One stays home. One comes for you.",
			"tip": "Rock the one in goal while the other is up the rink.",
			"plays": {"style": "wall", "pace": 330.0, "late": 0.1, "miss": 0.2, "r": 38.0},
			"second": {"style": "charger", "pace": 400.0, "late": 0.12, "miss": 0.2, "r": 38.0, "at": Vector2(760, 360)},
			"also": {"do": "bank", "n": 1}},
		{"id": "tilt", "name": "Tilt", "to": 4, "about": "Plays off everything on a rink full of posts.",
			"tip": "The dotted line folds at the boards. The posts are up to you.",
			"plays": {"style": "banker", "pace": 540.0, "late": 0.08, "miss": 0.06},
			"rink": {"posts": [{"at": Vector2(640, 200), "r": 32.0}, {"at": Vector2(640, 520), "r": 32.0}, {"at": Vector2(900, 360), "r": 32.0, "sway": Vector2(0, 150), "every": 5.0}]},
			"also": {"do": "let_in", "n": 2}},
		{"id": "boomer", "name": "Boomer", "to": 5, "about": "Changes habit after every goal, and shoots harder than anyone.",
			"tip": "Save your slapshot for when Boomer has just missed one.",
			"plays": {"style": "all", "pace": 620.0, "late": 0.06, "miss": 0.05, "power": 1700.0, "windup": 0.75},
			"also": {"do": "row", "n": 3}},
	]},
]


static func add() -> void:
	# Copies: what the root gave is its own.
	var cups: Array = Variations.rule("cups", []).duplicate(true)
	if not cups.is_empty():
		cups[0].open = true       # Rinkside's first cup needn't wait for these
	Variations.set_rule("cups", CUPS + cups)
	Variations.set_rule("lesson.next", "slap-wind")
	Variations.set_rule("drills", DRILLS + Variations.rule("drills", []))
