extends Node
## Skylark Volley: a shoot-'em-up root. The raiders are a rule and so is the
## timetable they arrive on, so a game built on this one is a new level by
## rewriting two lists.

const Heights := preload("sky.gd")


func _ready() -> void:
	Variations.set_rule("raiders", {
		"gnat": {"health": 2, "speed": 150, "sway": 60, "shots": 0.0, "points": 10, "size": 16, "colour": "e3386b"},
		"wasp": {"health": 5, "speed": 100, "sway": 140, "shots": 2.2, "points": 30, "size": 22, "colour": "f6b93b"},
		"barge": {"health": 22, "speed": 45, "sway": 20, "shots": 0.9, "points": 120, "size": 40, "colour": "2f6bea"},
		"queen": {"health": 140, "speed": 18, "sway": 260, "shots": 0.35, "points": 1000, "size": 64, "colour": "7b4fe0"},
	})
	Variations.set_rule("flights", [
		[1, "gnat", 5, 0.3], [4, "gnat", 5, 0.7], [8, "wasp", 3, 0.5], [12, "gnat", 8, 0.2], [14, "wasp", 3, 0.8],
		[19, "barge", 1, 0.5], [22, "gnat", 8, 0.6], [26, "wasp", 5, 0.3], [30, "barge", 2, 0.4], [34, "gnat", 10, 0.5],
		[40, "queen", 1, 0.5],
	])
	Variations.set_rule("kite.lives", 3)
	Variations.set_rule("kite.pace", 0.16)
	Variations.set_rule("kite.harm", 1)
	Variations.set_rule("charm.every", 8)
	Variations.set_rule("colours", {"sky": "17141f", "star": "c9bfff", "kite": "f6b93b", "shot": "f9d280", "their_shot": "e3386b", "charm": "12a87e", "ink": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var sky := Heights.new()
			sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(sky)
			Variations.emit_event("world.ready", {"sky": sky}))
