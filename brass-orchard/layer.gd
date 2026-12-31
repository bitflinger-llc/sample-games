extends Node
## Brass Orchard: a pinball root. The ball's motion is worked out here, not
## by the physics engine, so the table feels the same on every device.

const Table := preload("table.gd")


func _ready() -> void:
	Variations.set_rule("balls", 3)
	Variations.set_rule("table.theme", "orchard")
	Variations.set_rule("table.tilt", 950.0)
	Variations.set_rule("flipper.speed", 20.0)
	Variations.set_rule("bumpers", [[150, 210, 24], [270, 210, 24], [210, 300, 24]])
	Variations.set_rule("bumper.kick", 520.0)
	Variations.set_rule("bumper.points", 100)
	Variations.set_rule("lights", [[130, 110], [210, 110], [290, 110]])
	Variations.set_rule("lights.bonus", 1000)
	Variations.set_rule("colours", {"back": "17141f", "table": "29203b", "rail": "be965d", "ball": "f0ecfa", "flipper": "f6b93b", "bumper": "9e4b63", "lit": "2ee6c5", "ink": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var table := Table.new()
			table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(table)
			Variations.emit_event("world.ready", {"table": table}))
