extends Node
## Knotwork: a puzzle root played entirely by dragging. Each tangle is made
## from a seed: knots are scattered, joined by threads that do not cross, and
## then shuffled onto a ring. Untangling it is finding that first layout again,
## or another that works.

const Board := preload("board.gd")


func _ready() -> void:
	Variations.set_rule("tangles", [6, 8, 10, 13])
	Variations.set_rule("threads.per_knot", 1.7)
	Variations.set_rule("seed", 7)
	Variations.set_rule("colours", {"back": "17141f", "knot": "f0ecfa", "held": "f6b93b", "thread": "2ee6c5", "crossed": "e3386b"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var board := Board.new()
			board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(board)
			Variations.emit_event("world.ready", {"board": board}))
