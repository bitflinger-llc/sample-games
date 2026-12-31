extends Node
## Burrowmate: needs and care remain open data rules for variations.
const Den := preload("den.gd")
var _den: Control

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
	Variations.set_rule("colours", {
		"back":"f5e4d6", "floor":"d3b090", "fur":"d97c6f", "belly":"ffe4b0",
		"ink":"47352f", "bar":"518c76", "low":"bd5e58", "button":"fdf3e3"
	})
	# Register with the actual layer owner, before start and child overlays.
	Variations.save_part("burrowmate", func() -> Variant:
		return _den.save_data() if is_instance_valid(_den) else Variations.loaded("burrowmate"))
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			_den = Den.new()
			_den.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(_den)
			Variations.emit_event("world.ready", {"den": _den}))
