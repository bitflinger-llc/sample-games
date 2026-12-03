extends Node
## Reedmere: a fishing root. Every kind of fish is one line in a rule, so a
## game built on this one can stock the water with anything.

const Water := preload("water.gd")


func _ready() -> void:
	Variations.set_rule("outing.seconds", 90.0)
	Variations.set_rule("fish", [
		{"name": "minnow", "colour": "f6b93b", "depth": [0.08, 0.35], "speed": 150.0, "length": 34.0, "points": 5, "count": 7},
		{"name": "perch", "colour": "2ee6c5", "depth": [0.3, 0.6], "speed": 110.0, "length": 54.0, "points": 15, "count": 5},
		{"name": "bream", "colour": "c9bfff", "depth": [0.5, 0.8], "speed": 85.0, "length": 72.0, "points": 30, "count": 4},
		{"name": "old pike", "colour": "e3386b", "depth": [0.8, 0.96], "speed": 60.0, "length": 110.0, "points": 80, "count": 2},
	])
	Variations.set_rule("snags", 4)
	Variations.set_rule("line.speed", 0.55)
	Variations.set_rule("boat.speed", 420.0)
	Variations.set_rule("colours", {"sky": "43368a", "water": "24448f", "deep": "17141f", "boat": "f6b93b", "line": "f0ecfa", "ink": "f0ecfa", "snag": "9d94b8"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var water := Water.new()
			water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(water)
			Variations.emit_event("world.ready", {"water": water}))
