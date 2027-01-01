extends Node
## Crown Round: a party board game played by passing one phone around. Layers
## have no network, so every player is in the room. Each item is a minigame,
## and the root opens `items`, so a child adds to the party by registering
## one more. The boards of a festival are data in the `festival.boards` rule.

const Board := preload("res://layers/crown-round/board.gd")
const Boards := preload("res://layers/crown-round/boards.gd")
const Needle := preload("res://layers/crown-round/needle.gd")
const Flurry := preload("res://layers/crown-round/flurry.gd")
const Echo := preload("res://layers/crown-round/games/echo.gd")
const OddOne := preload("res://layers/crown-round/games/odd_one.gd")
const Tower := preload("res://layers/crown-round/games/tower.gd")
const QuickDraw := preload("res://layers/crown-round/games/quick_draw.gd")
const StarCount := preload("res://layers/crown-round/games/star_count.gd")
const Safe := preload("res://layers/crown-round/games/safe.gd")
const Balance := preload("res://layers/crown-round/games/balance.gd")
const Catcher := preload("res://layers/crown-round/games/catcher.gd")
const Pairs := preload("res://layers/crown-round/games/pairs.gd")
const Dive := preload("res://layers/crown-round/games/dive.gd")

const SPACES := [
	"plain", "gain", "plain", "lose", "gain", "plain", "swap", "gain",
	"plain", "lose", "plain", "gain", "plain", "gain", "lose", "plain",
]


var _board: Control


func _ready() -> void:
	Variations.save_part("party", func() -> Dictionary: return _board.snapshot if _board != null else {})
	Variations.set_rule("players.count", 3)
	Variations.set_rule("players.most", 4)
	Variations.set_rule("players.colours", ["ff6b8f", "2ee6c5", "f6b93b", "b49aff"])
	Variations.set_rule("rounds.count", 4)
	Variations.set_rule("board.spaces", SPACES)
	Variations.set_rule("stars.gain", 3)
	Variations.set_rule("stars.lose", 2)
	Variations.set_rule("stars.minigame", 5)
	Variations.set_rule("stars.runner_up", 2)
	Variations.set_rule("stars.duel", 3)
	Variations.set_rule("spin.most", 4)
	# What one more step costs after a spin. 0 takes the choice away.
	Variations.set_rule("spin.nudge", 1)
	Variations.set_rule("festival.boards", Boards.FESTIVAL)
	# Rounds on each festival board for two, three and four players. Fewer
	# players get more rounds, so everyone's evening is about as long.
	Variations.set_rule("festival.rounds", [6, 5, 4])
	Variations.register_item("needlepoint", func() -> Control: return Needle.new())
	Variations.register_item("flurry", func() -> Control: return Flurry.new())
	Variations.register_item("echo", func() -> Control: return Echo.new())
	Variations.register_item("odd-gem-out", func() -> Control: return OddOne.new())
	Variations.register_item("tall-order", func() -> Control: return Tower.new())
	Variations.register_item("lantern-watch", func() -> Control: return QuickDraw.new())
	Variations.register_item("stargazer", func() -> Control: return StarCount.new())
	Variations.register_item("jewel-box", func() -> Control: return Safe.new())
	Variations.register_item("balancing-act", func() -> Control: return Balance.new())
	Variations.register_item("gem-shower", func() -> Control: return Catcher.new())
	Variations.register_item("pair-up", func() -> Control: return Pairs.new())
	Variations.register_item("treasure-dive", func() -> Control: return Dive.new())
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			_board = Board.new()
			_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(_board)
			Variations.emit_event("world.ready", {"board": _board}))
