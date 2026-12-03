extends Node
## Tidepool Trio: a match-three root. The pool's size, the kinds of shell,
## the moves and the goal are rules.

const Pool := preload("pool.gd")


func _ready() -> void:
	Variations.set_rule("pool.size", [7, 7])
	Variations.set_rule("shells", ["e3386b", "f6b93b", "12a87e", "2ee6c5", "7b4fe0"])
	Variations.set_rule("moves", 20)
	Variations.set_rule("goal", 1500)
	Variations.set_rule("seed", 0)
	Variations.set_rule("colours", {"back": "17141f", "pool": "2c2447", "ink": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var pool := Pool.new()
			pool.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(pool)
			Variations.emit_event("world.ready", {"pool": pool}))
