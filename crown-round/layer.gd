extends Node
## Crown Round: a party board game played by passing one phone around. Layers
## have no network, so every player is in the room. Each item is a minigame,
## and the root opens `items`, so a child adds to the party by registering
## one more.

const Board := preload("res://layers/crown-round/board.gd")
const Needle := preload("res://layers/crown-round/needle.gd")
const Flurry := preload("res://layers/crown-round/flurry.gd")

const SPACES := [
	"plain", "gain", "plain", "lose", "gain", "plain", "swap", "gain",
	"plain", "lose", "plain", "gain", "plain", "gain", "lose", "plain",
]


func _ready() -> void:
	Variations.set_rule("players.count", 3)
	Variations.set_rule("players.most", 4)
	Variations.set_rule("players.colours", ["e3386b", "2ee6c5", "f6b93b", "7b4fe0"])
	Variations.set_rule("rounds.count", 4)
	Variations.set_rule("board.spaces", SPACES)
	Variations.set_rule("stars.gain", 3)
	Variations.set_rule("stars.lose", 2)
	Variations.set_rule("stars.minigame", 5)
	Variations.set_rule("spin.most", 4)
	Variations.register_item("needlepoint", func() -> Control: return Needle.new())
	Variations.register_item("flurry", func() -> Control: return Flurry.new())
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var board := Board.new()
			board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(board)
			Variations.emit_event("world.ready", {"board": board}))
