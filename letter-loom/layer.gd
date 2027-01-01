extends Node
## Letter Loom: a word game root. Spell words from seven letters; every word
## is a thread in a cloth. A journey of 32 racks, a rack a day, and the quick
## 90-second round it began as.
##
## The puzzles are a rule, so a child ships new letters and words, in any
## language, as data: {letters, words}, and `bonus` for words that score but
## that no goal asks for. A child's own puzzles take the journey's place, as
## a word hunt for each, and are what the quick round draws from.

const Loom := preload("res://layers/letter-loom/loom.gd")
const Library := preload("res://layers/letter-loom/library.gd")


func _ready() -> void:
	Variations.set_rule("puzzles", Library.classic())
	Variations.set_rule("round.seconds", 90.0)
	Variations.set_rule("word.shortest", 3)
	Variations.set_rule("hints.wait", 40.0)
	Variations.set_rule("colours", {"back": "17141f", "tile": "c9bfff", "accent": "f6b93b", "found": "2ee6c5"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var loom := Loom.new()
			loom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(loom)
			Variations.emit_event("world.ready", {"loom": loom}))
