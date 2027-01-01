extends Node
## Adds three hold-and-release minigames to Crown Round's rotation by
## registering three more items, puts a board of its own in the festival, and
## changes three rules. The party itself is untouched.

const Steady := preload("steady.gd")
const Feather := preload("feather.gd")
const Pour := preload("pour.gd")

## Takes the place of the third festival board. See Crown Round's `boards.gd`.
const HARBOUR := {
	"name": "Quiet Harbour", "look": "harbour", "shape": "square",
	"story": "Lanterns line the pier and thieves row between the boats. Cross the rope bridge if you dare.",
	"ring": ["plain", "gain", "lantern", "duel", "gain", "lose", "lantern", "plain", "charm", "gain", "wheel", "lose", "gain", "lantern", "swap", "gain", "duel", "lose"],
	"paths": [
		{"from": 4, "to": 12, "pull": 0.85, "spaces": ["lose", "gain", "lantern"], "name": "Rope bridge", "hint": "Short, with a thief and a lantern", "stay": "Pier", "stay_hint": "A lantern, a charm and a wheel"},
		{"from": 13, "to": 17, "pull": 0.6, "spaces": ["gain", "stall"], "name": "Fish market", "hint": "Stars and a stall", "stay": "Sea wall", "stay_hint": "A swap, stars and a duel"},
	],
}


func _ready() -> void:
	Variations.register_item("steady", func() -> Control: return Steady.new())
	Variations.register_item("sky-lantern", func() -> Control: return Feather.new())
	Variations.register_item("pour", func() -> Control: return Pour.new())
	Variations.set_rule("players.count", 4)
	Variations.set_rule("rounds.count", 6)
	var boards: Array = Variations.rule("festival.boards", []).duplicate()
	if boards.size() > 2:
		boards[2] = HARBOUR
		Variations.set_rule("festival.boards", boards)
	# How long to hold in Steady, in seconds.
	Variations.set_rule("steady.seconds", 3.0)
	# Points lost for each second too early or too late, from 100.
	Variations.set_rule("steady.strictness", 30.0)
