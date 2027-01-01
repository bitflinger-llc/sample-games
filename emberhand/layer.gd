extends Node
## Emberhand: a deck-builder root. Cards and foes are rules, each one a short
## list of numbers, so a game built on this adds a card or a foe by adding a
## line. Quick Run retains three fights; the longer expedition adds routes.

const Table := preload("table.gd")
const Expedition := preload("expedition.gd")


func _ready() -> void:
	Variations.set_rule("cards", {
		"jab": {"cost": 1, "harm": 6, "colour": "e3386b", "reward": false},
		"brace": {"cost": 1, "guard": 5, "colour": "2f6bea", "reward": false},
		"cleave": {"cost": 2, "harm": 14, "colour": "e3386b"},
		"bulwark": {"cost": 2, "guard": 12, "colour": "2f6bea"},
		"kindle": {"cost": 0, "sparks": 1, "draw": 1, "colour": "f6b93b"},
		"study": {"cost": 1, "draw": 3, "colour": "12a87e"},
		"salve": {"cost": 1, "mend": 6, "colour": "12a87e"},
		"feint": {"cost": 1, "harm": 4, "weaken": 4, "colour": "7b4fe0"},
		"riposte": {"cost": 1, "harm": 5, "guard": 5, "colour": "7b4fe0"},
	})
	var cards: Dictionary = Variations.rule("cards").duplicate(true)
	var additions := Expedition.cards()
	for card in additions:
		additions[card]["expedition"] = true
	cards.merge(additions, true)
	Variations.set_rule("cards", cards)
	Variations.set_rule("expedition.routes", Expedition.routes())
	Variations.set_rule("expedition.profiles", Expedition.profiles())
	Variations.set_rule("deck.start", ["jab", "jab", "jab", "jab", "brace", "brace", "brace", "brace", "kindle"])
	Variations.set_rule("foes", [
		{"name": "Ash Hound", "health": 34, "colour": "f6b93b", "plan": [["strike", 7], ["strike", 9], ["guard", 6]]},
		{"name": "Cinder Monk", "health": 48, "colour": "7b4fe0", "plan": [["guard", 8], ["strike", 12], ["strike", 6], ["strike", 15]]},
		{"name": "The Furnace", "health": 70, "colour": "f6b93b", "plan": [["strike", 10], ["guard", 10], ["strike", 18], ["strike", 8]]},
	])
	Variations.set_rule("hero.health", 50)
	Variations.set_rule("turn.sparks", 3)
	Variations.set_rule("turn.draw", 5)
	Variations.set_rule("rewards.offered", 3)
	Variations.set_rule("colours", {"back": "17141f", "card": "4a3c96", "ink": "f0ecfa", "guard": "2f6bea", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var table := Table.new()
			table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(table)
			Variations.emit_event("world.ready", {"table": table}))
