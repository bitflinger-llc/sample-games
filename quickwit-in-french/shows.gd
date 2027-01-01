extends RefCounted
## The French tour: Quickwit's shows, with three of its own among them (un ou
## une, la dictée éclair, le tour de France) and a final that uses them.
## What each key means is written in Quickwit's own shows.gd.

const SHOWS := [
	{"id": "warmup", "kind": "quiz", "count": 10, "goal": 7, "levels": [1], "aims": [["nohelp"], ["all"]]},
	{"id": "gender", "kind": "gender", "count": 12, "goal": 10, "aims": [["nohelp"], ["streak", 8]]},
	{"id": "picture", "kind": "picture", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "france", "kind": "quiz", "count": 10, "goal": 7, "subject": "france", "aims": [["nohelp"], ["streak", 7]]},
	{"id": "order", "kind": "order", "count": 8, "goal": 10, "aims": [["nohelp"], ["exact", 6]]},
	{"id": "truth", "kind": "truth", "count": 12, "goal": 10, "aims": [["nohelp"], ["streak", 8]]},
	{"id": "missing", "kind": "missing", "count": 10, "goal": 7, "aims": [["nohelp"], ["streak", 7]]},
	{"id": "near", "kind": "near", "count": 8, "goal": 14, "aims": [["exact", 3], ["nomiss"]]},
	{"id": "doors", "kind": "doors", "count": 8, "goal": 7, "aims": [["bold", 3], ["score", 12]]},
	{"id": "odd", "kind": "odd", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "spelling", "kind": "spelling", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "clues", "kind": "clues", "count": 8, "goal": 14, "aims": [["early", 3], ["score", 20]]},
	{"id": "chain", "kind": "chain", "count": 10, "goal": 7, "aims": [["streak", 7], ["all"]]},
	{"id": "two", "kind": "two", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "sure", "kind": "sure", "count": 8, "goal": 20, "aims": [["brave", 4], ["score", 28]]},
	{"id": "memory", "kind": "memory", "count": 9, "goal": 6, "aims": [["nohelp"], ["all"]]},
	{"id": "slip", "kind": "slip", "count": 10, "goal": 7, "aims": [["nohelp"], ["all"]]},
	{"id": "final", "kind": "mix", "count": 12, "goal": 8, "aims": [["nohelp"], ["score", 11]],
		"mix": ["gender", "picture", "odd", "missing", "order", "spelling", "two", "memory", "near", "chain", "slip", "clues"]},
]
