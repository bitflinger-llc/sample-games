extends Node
## Wickfall: a roguelike root. Nothing is kept between runs, which is the
## point of the genre: the cellar is dug again and the hero starts over.
## Creatures and finds are rules, so a game built on this can restock it.

const Cellar := preload("cellar.gd")


func _ready() -> void:
	Variations.set_rule("floors", 5)
	Variations.set_rule("floor.size", [30, 16])
	Variations.set_rule("floor.rooms", 7)
	Variations.set_rule("seed", 0)
	Variations.set_rule("hero", {"health": 20, "strike": 3, "sight": 6})
	Variations.set_rule("creatures", {
		"moth": {"health": 3, "strike": 1, "floor": 1, "colour": "f9d280"},
		"rat": {"health": 5, "strike": 2, "floor": 1, "colour": "ed7e9f"},
		"husk": {"health": 9, "strike": 3, "floor": 2, "colour": "2f6bea"},
		"warden": {"health": 14, "strike": 4, "floor": 4, "colour": "e3386b"},
	})
	Variations.set_rule("finds", {
		"tonic": {"mends": 8, "colour": "12a87e"},
		"whetstone": {"strike": 1, "colour": "f6b93b"},
		"charm": {"health": 4, "colour": "7b4fe0"},
	})
	Variations.set_rule("floor.creatures", [3, 5])
	Variations.set_rule("floor.finds", 3)
	Variations.set_rule("colours", {"dark": "17141f", "floor": "3a2f6e", "wall": "2c2447", "hero": "2ee6c5", "stair": "f6b93b", "ink": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var cellar := Cellar.new()
			cellar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(cellar)
			Variations.emit_event("world.ready", {"cellar": cellar}))
