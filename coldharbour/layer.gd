extends Node
## Coldharbour: a survival crafting root. What grows on the shore and what can
## be made from it are both rules, so a game built on this one adds a resource
## or a recipe with a line each. It is played two ways: "One night" is a whole
## game in two minutes, and the journey is eight chapters, which are a rule too.

const Shore := preload("shore.gd")
const Chapters := preload("chapters.gd")


func _ready() -> void:
	Variations.set_rule("shore.size", [20, 10])
	Variations.set_rule("shore.things", {
		"wood": {"many": 12, "gives": "wood", "regrow": 0, "colour": "2f8f6b", "look": "tree"},
		"stone": {"many": 7, "gives": "stone", "regrow": 0, "colour": "a9adc2", "look": "rock", "zone": "g.p"},
		"berries": {"many": 6, "gives": "berries", "regrow": 25, "colour": "e3386b", "look": "bush"},
	})
	Variations.set_rule("recipes", {
		"snack": {"needs": {"berries": 2}, "feeds": 0.5},
		"axe": {"needs": {"wood": 2, "stone": 1}, "doubles": "wood"},
		"fire": {"needs": {"wood": 3, "stone": 2}, "warms": 2.5},
		"shelter": {"needs": {"wood": 8, "stone": 3}, "shelters": true},
	})
	# Only in the journey, and only in the chapters that name them.
	Variations.set_rule("journey.things", {
		"mussels": {"gives": "mussels", "regrow": 60, "colour": "4a5fa8", "look": "mussels", "zone": ","},
		"reeds": {"gives": "reeds", "regrow": 40, "colour": "8a5a34", "look": "reeds", "zone": "m"},
		"silverleaf": {"gives": "silverleaf", "regrow": 60, "colour": "a8d8c0", "look": "herb", "zone": "m"},
	})
	Variations.set_rule("journey.recipes", {
		"pick": {"needs": {"wood": 2, "stone": 3}, "doubles": "stone"},
		"torch": {"needs": {"wood": 2}, "lights": 55.0},
		"roast": {"needs": {"mussels": 3}, "by_fire": true, "feeds": 0.8},
		"grill": {"needs": {"fish": 1}, "by_fire": true, "feeds": 0.6},
		"rope": {"needs": {"reeds": 3}, "gives": {"rope": 1}},
		"tea": {"needs": {"silverleaf": 4}, "by_fire": true, "gives": {"tea": 1}},
		"stew": {"needs": {"fish": 2, "silverleaf": 1}, "by_fire": true, "gives": {"stew": 1}},
	})
	Variations.set_rule("chapters", Chapters.all())
	Variations.set_rule("day.seconds", 70.0)
	Variations.set_rule("night.seconds", 45.0)
	Variations.set_rule("hunger.seconds", 60.0)
	Variations.set_rule("cold.seconds", 14.0)
	Variations.set_rule("journey.hunger_seconds", 190.0)
	Variations.set_rule("journey.cold_seconds", 45.0)
	Variations.set_rule("journey.fire_seconds", 80.0)
	Variations.set_rule("journey.pack", 14)
	Variations.set_rule("seed", 0)
	Variations.set_rule("colours", {"day": "6fa35c", "night": "1b2145", "you": "f0ecfa", "fire": "f6b93b", "shelter": "7b4fe0", "ink": "f0ecfa", "button": "4a3c96", "sand": "e6d3a3", "sea": "2f7f96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var shore := Shore.new()
			shore.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(shore)
			Variations.emit_event("world.ready", {"shore": shore}))
