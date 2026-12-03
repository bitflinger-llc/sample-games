extends Node
## Glasswork: a brick-breaker root. The wall of panes is rows of text in a
## rule, and so are the boons that fall, so a game built on this one can
## redraw the wall without any code.

const Board := preload("board.gd")


func _ready() -> void:
	Variations.set_rule("panes", [
		"..3333333333..",
		".222+2222+222.",
		"11111+11+11111",
		"1.1.1.11.1.1.1",
		".1+1.1..1.1+1.",
	])
	Variations.set_rule("boons", ["wide", "split", "slow"])
	Variations.set_rule("boon.seconds", 10.0)
	Variations.set_rule("bead.pierces", false)
	Variations.set_rule("bead.speed", 560.0)
	Variations.set_rule("bat.width", 170.0)
	Variations.set_rule("lives", 3)
	Variations.set_rule("colours", {"back": "17141f", "bat": "f0ecfa", "bead": "f6b93b", "bright": "f0ecfa", "ink": "f0ecfa", "panes": ["2ee6c5", "12a87e", "f6b93b"]})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var board := Board.new()
			board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(board)
			Variations.emit_event("world.ready", {"board": board}))
