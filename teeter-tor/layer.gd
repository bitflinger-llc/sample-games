extends Node
## Teeter Tor: a physics platformer root. The climber is a real rigid body
## that is only nudged: a push along the ground, a hop, and a spring that
## tries to stand it up. Everything it meets is a rigid body too, so crates
## shove, planks tip, logs roll and stacks topple. The climbs are described
## in `climbs`, so a child can add climbs of its own or change these.

const Game := preload("res://layers/teeter-tor/game.gd")
const Climbs := preload("res://layers/teeter-tor/climbs.gd")

var game: Node


func _ready() -> void:
	Variations.set_rule("title", "Teeter Tor")
	Variations.set_rule("about", Climbs.ABOUT)
	Variations.set_rule("finale", Climbs.FINALE)
	Variations.set_rule("climbs", Climbs.all())
	Variations.set_rule("classic", Climbs.classic(3))
	Variations.set_rule("hero.push", 20.0)
	Variations.set_rule("hero.hop", 5.8)
	Variations.set_rule("hero.speed", 3.8)
	Variations.set_rule("hero.steady", 16.0)
	Variations.set_rule("hero.weight", 1.0)
	Variations.set_rule("crate.mass", 0.6)
	Variations.set_rule("plank.count", 3)
	Variations.set_rule("controls.always", false)
	Variations.set_rule("colours", {"rock": "4a3c96", "hero": "e3386b", "crate": "f6b93b", "plank": "7b4fe0", "beacon": "2ee6c5"})
	Variations.save_part("teeter-tor", func() -> Variant: return game.save_value() if game else null)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			# A child may have changed the plank count for the first climb.
			if Variations.rule("classic", {}) == Climbs.classic(3):
				Variations.set_rule("classic", Climbs.classic(int(Variations.rule("plank.count", 3))))
			game = Game.new()
			add_child(game))
