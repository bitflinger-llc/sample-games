extends Node
## Hushwick: a stealth root. The house is rows of text and each warden's round
## is a list of squares, so a game built on this one is a new house by
## rewriting two rules.

const House := preload("house.gd")
const Meter := preload("meter.gd")


func _ready() -> void:
	Variations.set_rule("map", [
		"####################",
		"#P...#......#.....E#",
		"#....#.~~...#..~...#",
		"#....#......#......#",
		"#.~..........~.....#",
		"#....#......#......#",
		"###.####.####..~####",
		"#......#....#......#",
		"#.~....#..L.....~..#",
		"#......~....#......#",
		"####################",
	])
	Variations.set_rule("wardens", [[8, 1, 8, 5, 10, 5, 10, 1], [14, 3, 17, 3, 17, 5, 14, 5], [2, 9, 5, 9, 5, 7, 2, 7], [9, 7, 9, 9, 13, 9]])
	Variations.set_rule("warden.speed", 1.6)
	Variations.set_rule("lamp.reach", 4.2)
	Variations.set_rule("lamp.spread", 64.0)
	Variations.set_rule("alarm.seconds", 0.9)
	Variations.set_rule("thief.speed", 3.4)
	Variations.set_rule("colours", {"floor": "3a2f6e", "wall": "211b33", "shadow": "2c2447", "thief": "2ee6c5", "warden": "e3386b", "lamp": "f6b93b", "ledger": "c9bfff", "exit": "12a87e", "ink": "f0ecfa"})
	Variations.fill_slot("hud", func() -> Control: return Meter.new())
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var house := House.new()
			house.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(house)
			Variations.emit_event("world.ready", {"house": house}))
