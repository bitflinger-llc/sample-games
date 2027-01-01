extends Node
## Rinkside: a sports root for one player against a bot: quick matches, drills
## and four cups of rivals. A two-player game on one screen would be a child of
## this that swaps the bot for a second finger.

const Rink := preload("rink.gd")
const Content := preload("content.gd")


func _ready() -> void:
	Variations.set_rule("goals.to_win", 5)
	Variations.set_rule("goal.width", 240.0)
	Variations.set_rule("puck.fastest", 1500.0)
	Variations.set_rule("puck.slide", 0.82)
	Variations.set_rule("bot.speed", 520.0)
	Variations.set_rule("shot.clock", 10.0)
	Variations.set_rule("cups", Content.CUPS)
	Variations.set_rule("drills", Content.DRILLS)
	Variations.set_rule("lesson.next", "")
	Variations.set_rule("colours", {"ice": "2c2447", "line": "7b4fe0", "puck": "f0ecfa", "you": "e3386b", "bot": "2f6bea", "ink": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var rink := Rink.new()
			rink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(rink)
			Variations.emit_event("world.ready", {"rink": rink}))
