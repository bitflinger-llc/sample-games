extends RefCounted
## The cups, the rivals and the drills, as data. A game built on this one can
## add to them or put its own in their place, with the `cups` and `drills`
## rules.
##
## A rival's `rink` changes the court for its match:
##   corner, goal_width, their_goal_width, slide, pucks
##   posts    round posts to play off: {at, r}, and `sway` and `every` to move
##   patches  {at, r, slide}: snow slows the puck (low), black ice doesn't (1)
## Its `also` is what wins the second star:
##   {"do": "let_in", "n": 1}   let in no more than n
##   {"do": "bank", "n": 1}     score n goals off the boards
##   {"do": "time", "n": 90}    win within n seconds of play
##   {"do": "row", "n": 2}      score n in a row
##   {"do": "lead"}             never be behind

const CUPS := [
	{"id": "pond", "name": "Pond Cup", "about": "Three friendly games to find your feet.", "rivals": [
		{"id": "dot", "name": "Dot", "to": 3, "about": "New to this. Slow to turn, slow to shoot.",
			"tip": "Get behind the puck, then swipe through it.",
			"plays": {"style": "plain", "pace": 250.0, "late": 0.22, "miss": 0.35},
			"also": {"do": "let_in", "n": 1}},
		{"id": "wally", "name": "Wally", "to": 3, "about": "Never leaves his goal. Reads a straight shot every time.",
			"tip": "Shoot off the long boards. He reads those badly.",
			"plays": {"style": "wall", "pace": 165.0, "late": 0.24, "miss": 0.3},
			"also": {"do": "bank", "n": 1}},
		{"id": "rush", "name": "Rush", "to": 3, "about": "Waits at the middle line and charges at everything.",
			"tip": "Let the charge go by. Then the goal is wide open.",
			"plays": {"style": "charger", "pace": 400.0, "late": 0.14, "miss": 0.25},
			"also": {"do": "row", "n": 2}},
	]},
	{"id": "yard", "name": "Yard Cup", "about": "Round posts on the ice, and rivals with habits.", "rivals": [
		{"id": "carom", "name": "Carom", "to": 4, "about": "Shoots off the boards, hardly ever straight.",
			"tip": "Watch where it will come off the board, and wait there.",
			"plays": {"style": "banker", "pace": 430.0, "late": 0.12, "miss": 0.08},
			"rink": {"corner": 60.0},
			"also": {"do": "let_in", "n": 2}},
		{"id": "echo", "name": "Echo", "to": 4, "about": "Watches you, not the puck, and stands where you stand.",
			"tip": "Stand high and shoot low, or the other way round.",
			"plays": {"style": "mirror", "pace": 620.0, "late": 0.1, "miss": 0.2},
			"rink": {"posts": [{"at": Vector2(640, 360), "r": 34.0}]},
			"also": {"do": "lead"}},
		{"id": "nod", "name": "Nod", "to": 4, "about": "Quick and sharp, until he nods off.",
			"tip": "Hold the puck while his eyes are open. Shoot when they shut.",
			"plays": {"style": "dozer", "pace": 640.0, "late": 0.05, "miss": 0.1},
			"rink": {"posts": [{"at": Vector2(640, 170), "r": 30.0}, {"at": Vector2(640, 550), "r": 30.0}]},
			"also": {"do": "time", "n": 90}},
	]},
	{"id": "frost", "name": "Frost Cup", "about": "Snow, black ice and two at once.", "rivals": [
		{"id": "vice", "name": "Vice", "to": 4, "about": "Stops the puck dead, takes aim, and shoots at the side you left open.",
			"tip": "The line shows the shot. Get in front of it.",
			"plays": {"style": "trapper", "pace": 600.0, "late": 0.06, "miss": 0.04, "power": 1350.0, "windup": 0.65},
			"rink": {"patches": [{"at": Vector2(330, 170), "r": 100.0, "slide": 0.12}, {"at": Vector2(950, 550), "r": 100.0, "slide": 0.12}]},
			"also": {"do": "row", "n": 3}},
		{"id": "twins", "name": "Pip and Pop", "to": 4, "about": "Two small strikers. Each keeps to their own side.",
			"tip": "The gap is down the middle, just after one has gone forward.",
			"plays": {"style": "plain", "pace": 520.0, "late": 0.08, "miss": 0.1, "r": 36.0, "at": Vector2(1100, 200), "lane": Vector2(0, 372)},
			"second": {"style": "plain", "pace": 520.0, "late": 0.08, "miss": 0.1, "r": 36.0, "at": Vector2(1100, 520), "lane": Vector2(348, 720)},
			"rink": {"their_goal_width": 300.0},
			"also": {"do": "bank", "n": 1}},
		{"id": "slide", "name": "Slider", "to": 4, "about": "Fast, but can't stop. Slides right past the puck.",
			"tip": "Pass it slowly across. Slider will overshoot.",
			"plays": {"style": "drifter", "pace": 900.0, "late": 0.05, "miss": 0.12},
			"rink": {"slide": 0.96, "patches": [{"at": Vector2(640, 360), "r": 150.0, "slide": 1.0}]},
			"also": {"do": "let_in", "n": 2}},
	]},
	{"id": "crown", "name": "Crown Cup", "about": "The best there are. Every trick you've met, and a few more.", "rivals": [
		{"id": "fable", "name": "Fable", "to": 5, "about": "Takes aim like Vice, then changes her mind.",
			"tip": "Stay in the middle until the line jumps, then go.",
			"plays": {"style": "feinter", "pace": 640.0, "late": 0.05, "miss": 0.04, "power": 1420.0, "windup": 0.7},
			"rink": {"corner": 190.0},
			"also": {"do": "lead"}},
		{"id": "deuce", "name": "Deuce", "to": 5, "about": "Plays with two pucks at once.",
			"tip": "One at a time. Clear the near one first.",
			"plays": {"style": "plain", "pace": 430.0, "late": 0.14, "miss": 0.2},
			"rink": {"pucks": 2},
			"also": {"do": "bank", "n": 1}},
		{"id": "regent", "name": "Regent", "to": 5, "about": "The champion. Changes habit after every goal.",
			"tip": "The word under the name says what is coming.",
			"plays": {"style": "all", "pace": 580.0, "late": 0.07, "miss": 0.06, "power": 1150.0, "windup": 0.75},
			"rink": {"posts": [{"at": Vector2(640, 360), "r": 30.0, "sway": Vector2(0, 200), "every": 7.0}]},
			"also": {"do": "row", "n": 3}},
	]},
]

## Drills. `kind` says what counts:
##   score   put each puck in their goal; `off` is "bank" (it must touch a
##           board first), "lane" (it must go in at the lit side) or "heavy"
##           (it must be a heavy puck: see `push`); `speed` passes it to you
##   save    keep each puck out of yours
##   clear   get each puck over the middle line before its time is up
## `plays` puts a rival in, and `rally` plays each puck for up to 15 seconds.
## `spots` are where the pucks start, used in turn. `medals` are how many out
## of `pucks` earn bronze, silver and gold.
const DRILLS := [
	{"id": "open", "name": "Open net", "kind": "score", "pucks": 8, "medals": [3, 5, 7],
		"rink": {"their_goal_width": 320.0},
		"say": "Nobody in goal. Get behind each puck and swipe through it.",
		"spots": [Vector2(400, 360), Vector2(400, 220), Vector2(400, 500), Vector2(480, 150), Vector2(480, 570), Vector2(300, 360)]},
	{"id": "stop", "name": "Stop it", "kind": "save", "pucks": 8, "medals": [4, 6, 8], "speed": 780.0,
		"say": "Keep the puck out of your goal. Stand in its way.",
		"spots": [Vector2(1000, 360), Vector2(1000, 200), Vector2(1000, 520), Vector2(900, 120), Vector2(900, 600)]},
	{"id": "corner", "name": "Dig it out", "kind": "clear", "pucks": 8, "medals": [3, 5, 7], "seconds": 6.0,
		"say": "Get the puck out of your corner and over the middle line. Six seconds each.",
		"spots": [Vector2(60, 60), Vector2(60, 660), Vector2(50, 250), Vector2(50, 470), Vector2(250, 50), Vector2(250, 670)]},
	{"id": "posts", "name": "Round the post", "kind": "score", "pucks": 8, "medals": [3, 5, 7],
		"say": "A post stands in front of the goal. Find the way past.",
		"rink": {"posts": [{"at": Vector2(980, 360), "r": 56.0}]},
		"spots": [Vector2(400, 360), Vector2(420, 200), Vector2(420, 520), Vector2(350, 300), Vector2(350, 420)]},
	{"id": "bank", "name": "Off the boards", "kind": "score", "off": "bank", "pucks": 8, "medals": [2, 4, 6],
		"say": "It only counts if the puck touches a board on the way.",
		"rink": {"posts": [{"at": Vector2(800, 360), "r": 80.0}], "their_goal_width": 280.0},
		"spots": [Vector2(400, 300), Vector2(400, 420), Vector2(460, 220), Vector2(460, 500)]},
	{"id": "call", "name": "Call the side", "kind": "score", "off": "lane", "pucks": 8, "medals": [3, 5, 7],
		"say": "One side of the goal lights up. Put the puck in there.",
		"rink": {"their_goal_width": 330.0},
		"spots": [Vector2(420, 360), Vector2(420, 240), Vector2(420, 480), Vector2(330, 300), Vector2(330, 420)]},
	{"id": "rebound", "name": "Read the rebound", "kind": "save", "bank": true, "pucks": 8, "medals": [4, 6, 8], "speed": 950.0,
		"say": "These come at you off the boards. Watch where they turn.",
		"spots": [Vector2(1000, 300), Vector2(1000, 420), Vector2(860, 240), Vector2(860, 480)]},
	{"id": "gate", "name": "Swinging gate", "kind": "score", "pucks": 8, "medals": [3, 5, 7],
		"say": "Two posts swing across the ice. Pick your moment.",
		"rink": {"posts": [{"at": Vector2(860, 360), "r": 50.0, "sway": Vector2(0, 170), "every": 3.4}, {"at": Vector2(1050, 360), "r": 44.0, "sway": Vector2(0, -150), "every": 2.6}]},
		"spots": [Vector2(420, 360), Vector2(420, 220), Vector2(420, 500)]},
]

## The three strengths of a quick match. Normal plays as the `bot.speed` rule
## says; the others are quicker or slower than that.
const QUICK := {
	"easy": {"name": "Easy", "pace": 0.55, "late": 0.18, "miss": 0.3},
	"normal": {"name": "Normal", "pace": 1.0, "late": 0.0, "miss": 0.0},
	"hard": {"name": "Hard", "pace": 1.35, "late": 0.0, "miss": 0.0},
}


static func set_up(game: RefCounted, rink: Dictionary) -> void:
	for key in ["corner", "goal_width", "their_goal_width", "slide"]:
		if rink.has(key):
			game.set(key, float(rink[key]))
	game.posts = rink.get("posts", []).map(func(post): return post.duplicate())
	game.patches = rink.get("patches", [])
	game.place_posts()
