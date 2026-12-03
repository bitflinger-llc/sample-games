extends Node
## Pier Row: a tycoon root. The stalls are a rule. The game is a week long
## and nothing carries over, so the score is the purse on the last evening.

const Pier := preload("pier.gd")


func _ready() -> void:
	Variations.set_rule("pier.plots", 6)
	Variations.set_rule("stalls", {
		"ices": {"cost": 40, "price": 3, "buys": 0.5, "draw": 4, "colour": "e3386b"},
		"chips": {"cost": 70, "price": 5, "buys": 0.4, "draw": 5, "colour": "f6b93b"},
		"hoopla": {"cost": 110, "price": 6, "buys": 0.3, "draw": 12, "colour": "2ee6c5"},
		"kites": {"cost": 160, "price": 14, "buys": 0.18, "draw": 8, "colour": "7b4fe0"},
	})
	Variations.set_rule("week.days", 7)
	Variations.set_rule("day.visitors", 14)
	Variations.set_rule("variety.bonus", 0.12)
	Variations.set_rule("purse.start", 120)
	Variations.set_rule("colours", {"sky": "17141f", "sea": "24448f", "boards": "c99835", "plot": "43368a", "visitor": "17141f", "ink": "f0ecfa", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var pier := Pier.new()
			pier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(pier)
			Variations.emit_event("world.ready", {"pier": pier}))
