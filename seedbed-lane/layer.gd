extends Node
## Seedbed Lane: a farming root. "A Year on the Lane" is eight gardens, each
## with its own ground, weather, crops and neighbours to feed, and it is kept.
## The quick season is a dozen short days for a score.
##
## The crops are a rule, so a game built on this one can change what grows. A
## crop added to `crops` grows in the quick season and in every garden of the
## year. The gardens are rules too: see year.gd.

const Game := preload("game.gd")
const Year := preload("year.gd")


func _ready() -> void:
	# The quick season.
	Variations.set_rule("field.size", [6, 4])
	Variations.set_rule("season.days", 12)
	Variations.set_rule("day.energy", 14)
	Variations.set_rule("purse.start", 12)
	Variations.set_rule("rain.chance", 0.25)
	Variations.set_rule("seed", 3)
	Variations.set_rule("crops", {
		"radish": {"cost": 2, "days": 2, "sells": 5, "colour": "e3386b", "look": "root", "many": "radishes"},
		"squash": {"cost": 5, "days": 4, "sells": 16, "colour": "f6b93b", "look": "squash", "many": "squash"},
		"plum": {"cost": 9, "days": 6, "sells": 34, "colour": "7b4fe0", "look": "tree"},
	})
	# The year.
	Variations.set_rule("year.gardens", Year.gardens())
	Variations.set_rule("year.crops", Year.crops())
	Variations.set_rule("year.tools", Year.tools())
	Variations.set_rule("year.words", Year.words())
	Variations.set_rule("colours", {"back": "17141f", "soil": "43368a", "wet": "2a4fb0", "leaf": "12a87e", "ink": "f0ecfa", "button": "4a3c96"})
	var kept: Variant = Variations.loaded("seedbed-lane")
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var game := Game.new()
			game.open(kept)
			layer.add_child(game)
			Variations.emit_event("world.ready", {"field": game}))
