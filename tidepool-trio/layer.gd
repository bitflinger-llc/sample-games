extends Node
## Tidepool Trio: a match-three root. Swap two shells side by side to line up
## three. The pools (their shapes, goals and moves) are the `campaign` rule,
## so a child can bring pools of its own. The first pool as it was plays from
## the old rules: the pool's size, the kinds of shell, the moves and the goal.

const Game := preload("res://layers/tidepool-trio/game.gd")
const Pools := preload("res://layers/tidepool-trio/pools.gd")

var game: Node


func _ready() -> void:
	Variations.set_rule("title", "Tidepool Trio")
	Variations.set_rule("about", Pools.ABOUT)
	Variations.set_rule("finale", Pools.FINALE)
	Variations.set_rule("campaign", Pools.POOLS)
	Variations.set_rule("pool.size", [7, 7])
	Variations.set_rule("shells", ["e3386b", "f6b93b", "12a87e", "2ee6c5", "7b4fe0"])
	Variations.set_rule("moves", 20)
	Variations.set_rule("goal", 1500)
	Variations.set_rule("seed", 0)
	Variations.set_rule("colours", {"back": "17141f", "pool": "2c2447", "ink": "f0ecfa"})
	Variations.save_part("tidepool-trio", func() -> Variant: return game.save_value() if game else null)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			game = Game.new()
			add_child(game))
