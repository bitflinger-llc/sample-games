extends Node
## Pier Row: a tycoon root. The stalls and the weeks are rules, so a game
## built on this one can add a stall or a week of its own. Each week is a
## short scenario with its own goal; the Quick Week is the classic seven days.

const Pier := preload("pier.gd")
const Scenarios := preload("scenarios.gd")


func _ready() -> void:
	Variations.set_rule("title", "Pier Row")
	Variations.set_rule("pier.plots", 6)
	# Each stall: what it costs, its price, the chance a passer-by buys, how
	# many more visitors it brings, how many it can serve a day, its upkeep a
	# day, and how the weather changes buying there.
	Variations.set_rule("stalls", {
		"ices": {"cost": 40, "price": 3, "buys": 0.45, "draw": 4, "serve": 30, "upkeep": 4, "colour": "e3386b",
			"likes": {"sun": 1.6, "rain": 0.4, "wind": 0.8}},
		"chips": {"cost": 70, "price": 5, "buys": 0.35, "draw": 5, "serve": 24, "upkeep": 6, "colour": "f6b93b",
			"likes": {"rain": 1.5, "sun": 0.9}},
		"hoopla": {"cost": 110, "price": 6, "buys": 0.25, "draw": 12, "serve": 18, "upkeep": 8, "colour": "2ee6c5",
			"likes": {"family": 1.6}},
		"kites": {"cost": 160, "price": 14, "buys": 0.14, "draw": 8, "serve": 12, "upkeep": 10, "colour": "7b4fe0",
			"likes": {"wind": 2.2, "rain": 0.3}},
	})
	Variations.set_rule("scenarios", Scenarios.ALL.duplicate(true))
	Variations.set_rule("week.days", 7)
	Variations.set_rule("day.visitors", 14)
	Variations.set_rule("pier.crowd_most", 180)
	Variations.set_rule("variety.bonus", 0.12)
	Variations.set_rule("purse.start", 120)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var pier := Pier.new()
			pier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(pier)
			Variations.emit_event("world.ready", {"pier": pier}))
