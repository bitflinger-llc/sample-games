extends Node
## Seedbed Lane: a farming root that fits in one sitting. There is nothing to
## save: a season is a dozen short days, and the score is the purse at the end.
## The crops are a rule, so a game built on this one can change what grows.

const Field := preload("field.gd")


func _ready() -> void:
	Variations.set_rule("field.size", [6, 4])
	Variations.set_rule("season.days", 12)
	Variations.set_rule("day.energy", 14)
	Variations.set_rule("purse.start", 12)
	Variations.set_rule("rain.chance", 0.25)
	Variations.set_rule("seed", 3)
	Variations.set_rule("crops", {
		"radish": {"cost": 2, "days": 2, "sells": 5, "colour": "e3386b"},
		"squash": {"cost": 5, "days": 4, "sells": 16, "colour": "f6b93b"},
		"plum": {"cost": 9, "days": 6, "sells": 34, "colour": "7b4fe0"},
	})
	Variations.set_rule("colours", {"back": "17141f", "soil": "43368a", "wet": "2a4fb0", "leaf": "12a87e", "ink": "f0ecfa", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var field := Field.new()
			field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(field)
			Variations.emit_event("world.ready", {"field": field}))
