extends Node
## Skylark Volley: a shoot-'em-up root. The raiders are a rule and so is the
## timetable they arrive on, so a game built on this one is a new level by
## rewriting two lists, or a new journey by bringing skies of its own.

const Heights := preload("sky.gd")
const Journey := preload("journey.gd")


func _ready() -> void:
	Variations.set_rule("raiders", Journey.first_raiders())
	Variations.set_rule("flights", Journey.first_flights())
	Variations.set_rule("kite.lives", 3)
	Variations.set_rule("kite.pace", 0.16)
	Variations.set_rule("kite.harm", 1)
	Variations.set_rule("charm.every", 8)
	Variations.set_rule("colours", {"sky": "17141f", "star": "c9bfff", "kite": "f6b93b", "shot": "f9d280", "their_shot": "e3386b", "charm": "12a87e", "ink": "f0ecfa"})
	Variations.set_rule("journey", Journey.campaign())
	Variations.set_rule("raiders.more", Journey.raiders())
	Variations.set_rule("guardians", Journey.guardians())
	Variations.set_rule("kites", Journey.kites())
	Variations.set_rule("tails", Journey.tails())
	Variations.set_rule("shapes", {})
	Variations.set_rule("art", {})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var sky := Heights.new()
			sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(sky)
			Variations.emit_event("world.ready", {"sky": sky}))
