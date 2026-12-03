extends Node
## Four Abreast: a board game root against a bot. The size of the rack and
## the length of a winning line are rules.

const Rack := preload("rack.gd")


func _ready() -> void:
	Variations.set_rule("rack.size", [7, 6])
	Variations.set_rule("line.length", 4)
	Variations.set_rule("bot.care", 0.9)
	Variations.set_rule("colours", {"back": "17141f", "rack": "4a3c96", "hole": "17141f", "you": "f6b93b", "bot": "e3386b", "ink": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var rack := Rack.new()
			rack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(rack)
			Variations.emit_event("world.ready", {"rack": rack}))
