extends Node
## Kiln Drop: a falling-block puzzle root. There is no player, no camera and no
## world: one Control keeps a grid and draws it. The shapes, the colours, the
## way cells clear and the workshop's jobs are rules, so a child can make a
## different puzzle with a manifest and a few lines.

const Well := preload("res://layers/kiln-drop/well.gd")
const Tour := preload("res://layers/kiln-drop/tour.gd")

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
	Variations.set_rule("colours", ["d9a441", "c8553d", "5fb39a", "7d9a3c", "4f7fc4", "9a63b8", "d98a9c", "b98f6f"])
	Variations.set_rule("colour.per_cell", false)
	Variations.set_rule("clear.mode", "rows")
	Variations.set_rule("clear.group", 4)
	Variations.set_rule("fall.interval", 0.7)
	Variations.set_rule("fall.quicken", 0.985)
	Variations.set_rule("hold", true)
	Variations.set_rule("look", "clay")
	Variations.set_rule("title", "Kiln Drop")
	Variations.set_rule("title.line", "Turn clay, fill rows, fire the kiln")
	Variations.set_rule("tour", Tour.TOUR)
	Variations.set_rule("help", [
		"Fill a whole row with clay and it fires and vanishes. More rows with one drop score far more.",
		"Buttons, or on the kiln itself: drag to move, tap to turn, flick down to drop.",
		"Keys: arrows move and turn, Z turns back, Space drops, C holds a piece for later, Escape pauses. In a puzzle, U undoes, H hints and R starts again.",
		"The outline shows where the piece will land. Each clay has a mark of its own.",
		"In a workshop puzzle nothing falls until you drop it. Undo as often as you like. The star is for doing it with no undo and no hint.",
		"Cracked tiles go when their row fires. Bricks need two: the first firing only cracks them. A piece with a drop on it is wet, and slumps into the holes below.",
	])
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var well := Well.new()
			well.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(well)
			Variations.emit_event("world.ready", {"well": well}))
