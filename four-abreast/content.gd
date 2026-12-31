extends RefCounted
## The lessons, the puzzles and the league, as data. Each list is a rule
## (`lessons`, `puzzles`, `league`), so a child can hand over its own.
##
## A position is written as the columns played so far, "4433". You are always
## the side to play next, whoever began.


static func lessons() -> Array:
	return [
		{"id": "across", "name": "Across", "moves": "334455", "wins_in": 1,
			"say": "Line up four counters to win. You have three across the bottom. Finish the line."},
		{"id": "up", "name": "Up", "moves": "414247", "wins_in": 1,
			"say": "A line can go straight up. Counters land on top of each other, so column 4 is nearly yours."},
		{"id": "aslant", "name": "Aslant", "moves": "1223433446", "wins_in": 1,
			"say": "A line can slant. Yours climbs from the bottom left corner. Where is its fourth step?"},
		{"id": "block", "name": "Block", "moves": "717263", "holds": 1,
			"say": "The other side has three across the bottom. Get in the way before it plays again."},
		{"id": "fork", "name": "Two at once", "moves": "4433", "wins_in": 2,
			"say": "One threat can be blocked. Two can't. Make three in a row with room at both ends."},
		{"id": "under", "name": "Mind the square above", "moves": "2143127374", "holds": 1,
			"say": "The other side wants the second square of column 5. It can't have it until somebody fills the square below. Play anywhere that doesn't hand it over."},
	]


const TWO := "Look for one counter that makes two threats."
const HOLD := "Nothing wins at once here. Ask where the other side makes two threats, and be there first."
const FORCE := "Start with a move the other side must answer, and see what its answer lets you do."

static func puzzles() -> Array:
	return [
		{"name": "Two at once", "about": "Win with two counters.", "hint": TWO, "wins_in": 2,
			"moves": ["12554442", "131443443", "5553744346", "4344672435", "5423642645346", "24622515343655"]},
		{"name": "Hold on", "about": "Only one column keeps you in the game. Find it.", "hint": HOLD, "holds": 4,
			"moves": ["173742443", "33323453464", "35473755455", "5622266336543", "343654214633736", "3255364533355675"]},
		{"name": "Three deep", "about": "Win with three counters.", "hint": FORCE, "wins_in": 3,
			"moves": ["4546143244", "7325335543", "12724344422546", "4776554423664", "6434422443375141", "2442765261444475"]},
		{"name": "Odd racks", "about": "Stones, small racks, and lines of five.", "hint": FORCE, "each": [
			{"moves": "63673534547", "wins_in": 3, "stones": [2, 0, 1, 0, 1, 0, 2]},
			{"moves": "4336332535616", "wins_in": 3, "size": [6, 5]},
			{"moves": "425521674", "holds": 4, "stones": [0, 1, 2, 3, 2, 1, 0], "hint": HOLD},
			{"moves": "4773774512741634", "wins_in": 2, "size": [9, 6], "line": 5, "hint": TWO},
			{"moves": "7243226551534", "wins_in": 3, "size": [8, 6], "stones": [1, 0, 0, 0, 0, 0, 0, 1]},
			{"moves": "5935863456576515166", "wins_in": 3, "size": [9, 6], "line": 5}]},
		{"name": "Four deep", "about": "Win with four counters.", "hint": FORCE, "wins_in": 4,
			"moves": ["4741532231", "1347442547", "7255326435522", "14555265462744", "223456524673", "627441345173332543"]},
	]


## `about` is what the player is told at the start, and `tip` what they are
## told after losing a game. `style` is described in mind.gd. `first` "bot"
## means the opponent begins every game; otherwise you take turns.
static func league() -> Array:
	return [
		{"id": "pip", "name": "Pip", "about": "Pip is new to this and drops counters all over the place.",
			"tip": "Pip often doesn't see three in a row. Make one and hope.",
			"style": {"sees_win": 0.6, "sees_block": 0.35, "likes": "any"}},
		{"id": "stack", "name": "Tower", "about": "Tower likes to build straight up.",
			"tip": "Cap Tower's column when it reaches two or three. Tower is slow to notice lines across.",
			"style": {"sees_win": 0.95, "sees_block": 0.75, "blind": [0], "likes": "stack"}},
		{"id": "echo", "name": "Echo", "about": "Echo plays on top of your last counter whenever it can.",
			"tip": "You choose where Echo plays. Put a counter under a square you want Echo to waste, or one you want to be level with.",
			"style": {"sees_win": 0.9, "sees_block": 0.8, "likes": "copy"}},
		{"id": "sill", "name": "Sill", "about": "Sill plays on a small rack, six across and five down, and keeps to the edges.",
			"tip": "Sill leaves the middle to you. Take it early.", "size": [6, 5],
			"style": {"sees_win": 1.0, "sees_block": 0.92, "careful": 0.5, "likes": "edges"}},
		{"id": "rook", "name": "Rook", "about": "Rook watches across and up very closely.",
			"tip": "Rook never looks aslant. Build a staircase.",
			"style": {"blind": [2, 3], "careful": 1.0}},
		{"id": "warden", "name": "Warden", "about": "Warden always blocks you, even when it could win instead. There are stones in this rack.",
			"tip": "Warden stops one threat at a time. Make two.", "stones": [0, 1, 0, 2, 0, 1, 0],
			"style": {"block_first": true, "careful": 0.5}},
		{"id": "quint", "name": "Quint", "about": "Quint plays on a wide rack, where it takes five in a row to win.",
			"tip": "Four in a row with both ends open can't be stopped. Watch for three.", "size": [9, 6], "line": 5,
			"style": {"careful": 0.4, "sees_block": 0.85}},
		{"id": "mason", "name": "Mason", "about": "Mason has built steps into the rack, and looks two counters ahead.",
			"tip": "The steps make slants quick. Look along them first.", "stones": [3, 2, 1, 0, 1, 2, 3],
			"style": {"ahead": 2, "wobble": 10}},
		{"id": "vesper", "name": "Vesper", "about": "Vesper begins every game, and looks three counters ahead.",
			"tip": "The middle column matters most when you play second. Don't let Vesper have all of it.", "first": "bot",
			"style": {"ahead": 3, "wobble": 10}},
		{"id": "abe", "name": "Old Abe", "about": "Abe has played this for sixty years.",
			"tip": "Abe rarely misses a threat, so win late. Get a square that Abe can't fill without handing it to you.",
			"style": {"ahead": 5, "wobble": 10}},
	]
