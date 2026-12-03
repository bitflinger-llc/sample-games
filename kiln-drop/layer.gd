extends Node
## Kiln Drop: a falling-block puzzle root. There is no player, no camera and no
## world: one Control keeps a grid and draws it. The shapes, the colours and
## the way cells clear are rules, so a child can make a different puzzle with
## a manifest and a few lines.

const Well := preload("res://layers/kiln-drop/well.gd")

const SHAPES := [
	[[-1, 0], [0, 0], [1, 0], [2, 0]],
	[[0, 0], [1, 0], [0, 1], [1, 1]],
	[[-1, 0], [0, 0], [1, 0], [0, 1]],
	[[-1, 0], [0, 0], [1, 0], [1, 1]],
	[[-1, 0], [0, 0], [1, 0], [-1, 1]],
	[[-1, 0], [0, 0], [0, 1], [1, 1]],
	[[0, 0], [1, 0], [-1, 1], [0, 1]],
	[[-1, 0], [0, 0], [1, 0], [-1, 1], [1, 1]],
]


func _ready() -> void:
	Variations.set_rule("well.size", [10, 16])
	Variations.set_rule("shapes", SHAPES)
	Variations.set_rule("colours", ["f6b93b", "e3386b", "2ee6c5", "12a87e", "2f6bea", "7b4fe0", "c9bfff", "f0ecfa"])
	Variations.set_rule("colour.per_cell", false)
	Variations.set_rule("clear.mode", "rows")
	Variations.set_rule("clear.group", 4)
	Variations.set_rule("fall.interval", 0.7)
	Variations.set_rule("fall.quicken", 0.96)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var well := Well.new()
			well.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(well)
			Variations.emit_event("world.ready", {"well": well}))
