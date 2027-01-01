extends Node
## Tumbledown: a physics puzzle root. Tap the pink parts away, flip the
## ramps, and get every marble into a cup. Puzzles come in campaigns; a game
## built on this one adds its own campaign to the `campaigns` rule.

const Game := preload("res://layers/tumbledown/game.gd")
const Levels := preload("res://layers/tumbledown/levels.gd")

var game: Node


func _ready() -> void:
	Variations.set_rule("campaigns", [Levels.CAMPAIGN.duplicate(true)])
	Variations.set_rule("campaign.first", "tumbledown")
	Variations.set_rule("title", "Tumbledown")
	Variations.set_rule("marble.bounce", 0.2)
	Variations.set_rule("marble.size", 22.0)
	Variations.set_rule("colours", {})
	Variations.save_part("tumbledown", func() -> Variant: return game.save_value() if game else null)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			game = Game.new()
			add_child(game))
