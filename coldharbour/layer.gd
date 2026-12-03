extends Node
## Coldharbour: a survival crafting root in one sitting. What grows on the
## shore and what can be made from it are both rules, so a game built on
## this one adds a resource or a recipe with a line each.

const Shore := preload("shore.gd")


func _ready() -> void:
	Variations.set_rule("shore.size", [20, 10])
	Variations.set_rule("shore.things", {
		"wood": {"many": 12, "gives": "wood", "regrow": 0, "colour": "12a87e"},
		"stone": {"many": 7, "gives": "stone", "regrow": 0, "colour": "c9bfff"},
		"berries": {"many": 6, "gives": "berries", "regrow": 25, "colour": "e3386b"},
	})
	Variations.set_rule("recipes", {
		"snack": {"needs": {"berries": 2}, "feeds": 0.5},
		"axe": {"needs": {"wood": 2, "stone": 1}, "doubles": "wood"},
		"fire": {"needs": {"wood": 3, "stone": 2}, "warms": 2.5},
		"shelter": {"needs": {"wood": 8, "stone": 3}, "shelters": true},
	})
	Variations.set_rule("day.seconds", 70.0)
	Variations.set_rule("night.seconds", 45.0)
	Variations.set_rule("hunger.seconds", 60.0)
	Variations.set_rule("cold.seconds", 14.0)
	Variations.set_rule("seed", 0)
	Variations.set_rule("colours", {"day": "43368a", "night": "211b33", "you": "f0ecfa", "fire": "f6b93b", "shelter": "7b4fe0", "ink": "f0ecfa", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var shore := Shore.new()
			shore.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(shore)
			Variations.emit_event("world.ready", {"shore": shore}))
