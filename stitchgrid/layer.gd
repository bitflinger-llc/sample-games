extends Node
## Stitchgrid: a logic puzzle root. A picture is only rows of text, and the
## clues come from the picture, so a game built on this one adds puzzles by
## adding to one rule.

const Grid := preload("res://layers/stitchgrid/grid.gd")
const Pictures := preload("res://layers/stitchgrid/pictures.gd")

var grid: Grid


func _ready() -> void:
	Variations.set_rule("pictures", Pictures.ALL.duplicate(true))
	Variations.set_rule("colours", {"back": "17141f", "cloth": "2c2447", "stitch": "2ee6c5", "cross": "6e58cf", "ink": "f0ecfa", "done": "12a87e"})
	Variations.set_rule("menu.first", "")
	Variations.save_part("stitchgrid", func() -> Variant: return grid.snapshot() if grid else Variations.loaded("stitchgrid", null))
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start" and grid == null:
			var layer := CanvasLayer.new()
			add_child(layer)
			grid = Grid.new()
			grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(grid)
			if Variations.has_save():
				grid.load_save(Variations.loaded("stitchgrid", null))
			Variations.emit_event("world.ready", {"grid": grid}))
