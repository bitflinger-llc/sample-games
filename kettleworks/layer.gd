extends Node
## Kettleworks: an idle clicker root, cut down to one sitting. A real one
## would keep brewing while you are away; this one sets a goal and times you,
## because nothing here is saved yet.

const Works := preload("works.gd")


func _ready() -> void:
	Variations.set_rule("machines", {
		"teaspoon": {"cost": 15, "brews": 0.5},
		"tea trolley": {"cost": 120, "brews": 4},
		"samovar": {"cost": 900, "brews": 22},
		"steam press": {"cost": 7500, "brews": 130},
		"kettle hall": {"cost": 60000, "brews": 800},
	})
	Variations.set_rule("price.growth", 1.15)
	# A rule can hold a function. This one works out what the next machine of
	# a kind costs: its first `cost`, then 15% more for each you own.
	Variations.set_rule("price", func(cost: float, owned: int) -> float:
		return cost * pow(float(Variations.rule("price.growth", 1.15)), owned))
	Variations.set_rule("tap.cups", 1.0)
	Variations.set_rule("tap.share", 0.05)
	Variations.set_rule("goal", 1000000.0)
	Variations.set_rule("colours", {"back": "17141f", "kettle": "e3386b", "steam": "f6b93b", "card": "4a3c96", "ink": "f0ecfa", "dim": "9d94b8"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var works := Works.new()
			works.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(works)
			Variations.emit_event("world.ready", {"works": works}))
