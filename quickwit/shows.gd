extends RefCounted
## The shows of the Quickwit Tour, in order. Their names and rules are words,
## so they live in words.gd under "show.<id>".
##
## kind    how it is played, and which list of the tour it draws from
## count   how many questions
## goal    the score that opens the next show
## aims    two more things to try for, each worth a star
## levels  which levels it may draw, if not all three
## mix     for the final: one question of each of these kinds

const SHOWS := [
	{"id": "warmup", "kind": "quiz", "count": 10, "goal": 7, "levels": [1], "aims": [["nohelp"], ["all"]]},
	{"id": "truth", "kind": "truth", "count": 12, "goal": 10, "aims": [["nohelp"], ["streak", 8]]},
	{"id": "picture", "kind": "picture", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "order", "kind": "order", "count": 8, "goal": 10, "aims": [["nohelp"], ["exact", 6]]},
	{"id": "odd", "kind": "odd", "count": 10, "goal": 7, "aims": [["nohelp"], ["streak", 7]]},
	{"id": "near", "kind": "near", "count": 8, "goal": 14, "aims": [["exact", 3], ["nomiss"]]},
	{"id": "doors", "kind": "doors", "count": 8, "goal": 7, "aims": [["bold", 3], ["score", 12]]},
	{"id": "two", "kind": "two", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "clues", "kind": "clues", "count": 8, "goal": 14, "aims": [["early", 3], ["score", 20]]},
	{"id": "chain", "kind": "chain", "count": 10, "goal": 7, "aims": [["streak", 7], ["all"]]},
	{"id": "missing", "kind": "missing", "count": 10, "goal": 7, "aims": [["nohelp"], ["streak", 7]]},
	{"id": "sure", "kind": "sure", "count": 8, "goal": 20, "aims": [["brave", 4], ["score", 28]]},
	{"id": "memory", "kind": "memory", "count": 9, "goal": 6, "aims": [["nohelp"], ["all"]]},
	{"id": "slip", "kind": "slip", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "final", "kind": "mix", "count": 12, "goal": 8, "aims": [["nohelp"], ["score", 11]],
		"mix": ["truth", "picture", "odd", "missing", "order", "two", "memory", "near", "chain", "slip", "clues", "quiz"]},
]
