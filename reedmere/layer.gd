extends Node
## Reedmere: a fishing root. Every kind of fish is one line in a rule, and so
## is every outing, bait, water and way of fighting, so a game built on this one
## can stock the lake with anything, and send its anglers out for anything.

const Water := preload("water.gd")
const Species := preload("species.gd")
const Season := preload("season.gd")
const Twists := preload("twists.gd")


func _ready() -> void:
	Variations.set_rule("outing.seconds", 90.0)
	Variations.set_rule("fish", Species.first_list())
	Variations.set_rule("snags", 4)
	Variations.set_rule("line.speed", 0.55)
	Variations.set_rule("boat.speed", 420.0)
	Variations.set_rule("colours", {"sky": "43368a", "water": "24448f", "deep": "17141f", "boat": "f6b93b", "line": "f0ecfa", "ink": "f0ecfa", "snag": "9d94b8"})
	Variations.set_rule("campaign", Season.campaign())
	Variations.set_rule("waters", Season.waters())
	Variations.set_rule("baits", Season.baits())
	Variations.set_rule("tackle", Season.tackle())
	Variations.set_rule("moves", Season.moves())
	Variations.set_rule("fights", Season.fights())
	Variations.set_rule("twists", Twists.all())
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var water := Water.new()
			water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(water)
			Variations.emit_event("world.ready", {"water": water}))
