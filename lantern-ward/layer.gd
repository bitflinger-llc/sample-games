extends Node
## Lantern Ward: a tower defence root. The road, the lanterns and the waves are
## all rules, so a game built on this one can redraw the map, add a lantern or
## rewrite the waves without touching any code.

const Ward := preload("ward.gd")


func _ready() -> void:
	Variations.set_rule("map", [
		"################",
		"S.....###......#",
		"##o##.oo#.o#o#.#",
		"####o.....###o.#",
		"#G..o###o##....#",
		"##o.#o#o##o.oo##",
		"###.........####",
		"################",
	])
	Variations.set_rule("lanterns", {
		"spark": {"cost": 10, "reach": 2.2, "harm": 4, "beats": 0.5, "slow": 0.0, "splash": 0.0, "colour": "f6b93b"},
		"frost": {"cost": 14, "reach": 2.0, "harm": 1, "beats": 0.8, "slow": 0.5, "splash": 0.0, "colour": "2ee6c5"},
		"flare": {"cost": 22, "reach": 2.8, "harm": 7, "beats": 1.6, "slow": 0.0, "splash": 1.2, "colour": "e3386b"},
	})
	Variations.set_rule("waves", [[6, 10, 1.2, 2], [9, 14, 1.3, 2], [10, 22, 1.5, 3], [14, 26, 1.7, 3], [8, 70, 1.1, 6], [18, 40, 1.9, 3]])
	Variations.set_rule("purse.start", 30)
	Variations.set_rule("gate.lives", 10)
	Variations.set_rule("brighten.most", 2)
	Variations.set_rule("colours", {"moor": "211b33", "road": "3a2f6e", "stone": "4a3c96", "gloom": "7b4fe0", "gate": "f0ecfa", "ink": "f0ecfa", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var ward := Ward.new()
			ward.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(ward)
			Variations.emit_event("world.ready", {"ward": ward}))
