extends Node
## Burrowmate: a pet care root. The needs and the things you can do about
## them are two rules, so a game built on this one can keep any creature.

const Den := preload("den.gd")


func _ready() -> void:
	Variations.set_rule("day.seconds", 150.0)
	Variations.set_rule("needs", {
		"food": {"falls": 0.022, "asks": "Hungry"},
		"clean": {"falls": 0.014, "asks": "Grubby"},
		"fun": {"falls": 0.026, "asks": "Bored"},
		"rest": {"falls": 0.016, "asks": "Sleepy"},
	})
	Variations.set_rule("care", {
		"Feed": {"seconds": 1.6, "gives": {"food": 0.4, "clean": -0.08}},
		"Wash": {"seconds": 2.0, "gives": {"clean": 0.6, "fun": -0.06}},
		"Play": {"seconds": 2.2, "gives": {"fun": 0.45, "rest": -0.12, "food": -0.05}},
		"Nap": {"seconds": 3.5, "gives": {"rest": 0.55}},
	})
	Variations.set_rule("asks.below", 0.35)
	Variations.set_rule("colours", {"back": "17141f", "floor": "3a2f6e", "fur": "e3386b", "belly": "f9d280", "ink": "f0ecfa", "bar": "2ee6c5", "low": "e3386b", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var den := Den.new()
			den.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(den)
			Variations.emit_event("world.ready", {"den": den}))
