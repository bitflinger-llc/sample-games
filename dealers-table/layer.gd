extends Node
## Dealer's Table: a card game root. The chips are a score and nothing more:
## they cannot be bought, kept or cashed.

const Table := preload("table.gd")


func _ready() -> void:
	Variations.set_rule("table.title", "Dealer's Table")
	Variations.set_rule("hands", 8)
	Variations.set_rule("chips.start", 100)
	Variations.set_rule("stake", 10)
	Variations.set_rule("target", 21)
	Variations.set_rule("dealer.stands", 17)
	Variations.set_rule("colours", {"felt": "173f36", "card": "f8efdc", "red": "e3386b", "black": "17141f", "ink": "f0ecfa", "button": "2e6257"})
	# One of each card. A game built on this one can fill the slot with a
	# different deck.
	Variations.fill_slot("deck", func() -> Array:
		return range(52))
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var table := Table.new()
			table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(table)
			Variations.emit_event("world.ready", {"table": table}))
