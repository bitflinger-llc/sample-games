extends Node
## Thornkeep: a real-time, top-down action adventure root. Cinder Road is the
## turn-based kind of role-playing game; this is the other kind. Each keep is
## a map in text, one string a row, and `tiles` lets a child add marks of its
## own to the legend. The keeps come in `campaigns`, so a child can add a
## route of its own and keep this one.

const Game := preload("res://layers/thornkeep/game.gd")
const Keeps := preload("res://layers/thornkeep/keeps.gd")

var game: Node


func _ready() -> void:
	Variations.set_rule("campaigns", [Keeps.CAMPAIGN.duplicate(true)])
	Variations.set_rule("campaign.first", "thornkeep")
	Variations.set_rule("classic.rows", Keeps.CLASSIC.duplicate())
	Variations.set_rule("title", "Thornkeep")
	# Marks of a child's own. The keep's own marks are listed in world.gd.
	Variations.set_rule("tiles", {})
	Variations.set_rule("hero.hearts", 5)
	Variations.set_rule("hero.speed", 230.0)
	Variations.set_rule("blade.reach", 78.0)
	Variations.set_rule("creature.hp", 2)
	Variations.set_rule("creature.speed", 95.0)
	Variations.set_rule("brute.hp", 6)
	Variations.set_rule("colours", {"floor": "3a2f6e", "wall": "211b33", "hero": "2ee6c5", "blade": "f0ecfa", "creature": "e3386b", "brute": "7b4fe0", "door": "c99835"})
	Variations.save_part("thornkeep", func() -> Variant: return game.save_value() if game else null)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			game = Game.new()
			add_child(game))
