extends RefCounted
## Blocker's league: the same bot seven times, on a different rack or with a
## different habit. `play` is its brain, which takes the board, whether it
## wins before it blocks, and how often it forgets to block.


static func all(play: Callable) -> Array:
	return [
		{"id": "sleepy", "name": "Sleepy Blocker", "about": "It has just woken up, and misses a block now and then.",
			"tip": "It blocks most threats, not all of them. Keep making them.",
			"brain": play.bind(false, 0.3)},
		{"id": "blocker", "name": "Blocker", "about": "Wide awake. It never misses a block.",
			"tip": "It can only block one square at a time. Threaten two.",
			"brain": play.bind(false, 0.0)},
		{"id": "stones", "name": "Blocker on stones", "about": "The same bot, on a rack with stones in it.",
			"tip": "Two threats still beat it. The stones decide where they fit.", "stones": [2, 0, 1, 0, 1, 0, 2],
			"brain": play.bind(false, 0.0)},
		{"id": "small", "name": "Blocker in a box", "about": "A small rack leaves less room for two threats at once.",
			"tip": "Work in the middle four columns. A line at the edge has only one open end.", "size": [6, 5],
			"brain": play.bind(false, 0.0)},
		{"id": "greedy", "name": "Greedy Blocker", "about": "It has learned to win first and block second, and it begins every game.",
			"tip": "Now it takes a win when it has one. Check for its threes before you build yours.", "first": "bot",
			"brain": play.bind(true, 0.0)},
		{"id": "five", "name": "Long Blocker", "about": "A wide rack, and five in a row to win.",
			"tip": "Four with both ends open is two threats.", "size": [9, 6], "line": 5,
			"brain": play.bind(true, 0.0)},
		# No brain of its own here: Four Abreast's bot, told to look ahead.
		{"id": "wise", "name": "Wise Blocker", "about": "It has worked out how you beat it, and now it looks for two threats before you make them.",
			"tip": "It sees two counters ahead. Fill the rack slowly, and win with a square it has to give you.",
			"style": {"ahead": 2, "wobble": 10}},
	]
