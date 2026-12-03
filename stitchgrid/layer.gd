extends Node
## Stitchgrid: a logic puzzle root. A picture is only rows of text, and the
## clues come from the picture, so a game built on this one adds puzzles by
## adding to one rule.

const Grid := preload("grid.gd")


func _ready() -> void:
	Variations.set_rule("pictures", [
		[".#.#.", "#####", "#####", ".###.", "..#.."],
		["...#...", "..###..", ".#####.", "#######", ".#...#.", ".#.#.#.", ".#####."],
		["..####....", ".#....#...", "#..##..#..", "#.#..#.#.#", "#.#..#.###", "#..##..#.#", ".#....#...", "..####....", "...##.....", ".######..."],
	])
	Variations.set_rule("colours", {"back": "17141f", "cloth": "2c2447", "stitch": "2ee6c5", "cross": "6e58cf", "ink": "f0ecfa", "done": "12a87e"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var grid := Grid.new()
			grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(grid)
			Variations.emit_event("world.ready", {"grid": grid}))
