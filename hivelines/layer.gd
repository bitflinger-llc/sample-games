extends Node
## Hivelines: a 2D strategy root drawn entirely with lines and circles. There
## are no nodes per unit: one script keeps the hives and swarms as data and
## draws them each frame. The map and every number are rules, so a child can
## ship a new map or a harder rival with a manifest and a few lines.

const Board := preload("res://layers/hivelines/board.gd")
var _board: Control

## x, y on a 1280 by 720 board, owner (0 nobody, 1 you, 2 rival), units, size.
const NODES := [
	[150, 360, 1, 20, 1.3], [1130, 360, 2, 20, 1.3],
	[390, 190, 0, 8, 1.0], [390, 530, 0, 8, 1.0],
	[640, 360, 0, 18, 1.5],
	[890, 190, 0, 8, 1.0], [890, 530, 0, 8, 1.0],
	[640, 120, 0, 5, 0.8], [640, 600, 0, 5, 0.8],
	[240, 110, 0, 4, 0.7], [1040, 610, 0, 4, 0.7],
]


func _ready() -> void:
	Variations.set_rule("map.nodes", NODES)
	Variations.set_rule("growth.rate", 1.0)
	Variations.set_rule("swarm.speed", 190.0)
	Variations.set_rule("rival.pace", 2.4)
	Variations.set_rule("campaign.enabled", true)
	Variations.save_part(Board.PART, func() -> Variant: return _board.stable_save() if is_instance_valid(_board) else Variations.loaded(Board.PART, {}))
	Variations.set_rule("colours", {"back": "17141f", "grid": "7b4fe0", "nobody": "9d94b8", "you": "2ee6c5", "rival": "e3386b"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var board := Board.new()
			board.default_nodes = NODES.duplicate(true)
			board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_board = board
			layer.add_child(board)
			Variations.emit_event("world.ready", {"board": board}))
