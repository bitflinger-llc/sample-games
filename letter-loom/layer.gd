extends Node
## Letter Loom: a word game root. Seven letters, a clock, and as many words as
## you can spell from them. It is the first demo built from Godot's own
## buttons and labels. The puzzles are a rule, so a child ships new letters
## and words, in any language, as data.

const Loom := preload("res://layers/letter-loom/loom.gd")

const PUZZLES := [
	{"letters": "GARDENS", "words": [
		"dangers", "gardens", "angers", "danger", "garden", "grades", "ranges", "anger", "dares",
		"drags", "earns", "gears", "grade", "grand", "range", "reads", "sedan", "snare", "dare",
		"darn", "dear", "dens", "drag", "earn", "ends", "gear", "nags", "near", "rags", "rang",
		"read", "sand", "sang", "send", "age", "and", "are", "den", "ear", "end", "era", "gas",
		"nag", "rag", "ran", "red", "sad",
	]},
	{"letters": "PLANTER", "words": [
		"planter", "antler", "entrap", "parent", "planer", "planet", "rental", "alert", "alter",
		"later", "leant", "leapt", "learn", "paler", "panel", "pearl", "petal", "plane", "plant",
		"plate", "renal", "ante", "earl", "earn", "lane", "late", "lean", "leap", "lent", "nape",
		"near", "neat", "pale", "pane", "pant", "part", "peal", "pear", "peat", "pelt", "pert",
		"plan", "plea", "rant", "rapt", "real", "reap", "rent", "tale", "tape", "tarp", "teal",
		"tern", "trap", "ale", "alp", "ant", "ape", "apt", "are", "art", "ate", "ear", "eat", "era",
		"lap", "let", "nap", "net", "pal", "pan", "pat", "pea", "pen", "per", "pet", "rat", "rep",
		"tan", "tap", "tar", "tea", "ten",
	]},
	{"letters": "CANDLES", "words": [
		"candles", "candle", "cleans", "dances", "lanced", "lances", "canes", "clans", "clean",
		"dales", "dance", "deals", "decal", "laced", "laces", "lance", "lands", "lanes", "leads",
		"leans", "lends", "scald", "scale", "sedan", "aces", "acne", "cane", "cans", "case", "clad",
		"dale", "deal", "dean", "lace", "lads", "land", "lane", "lead", "lean", "lend", "sale",
		"sand", "scan", "seal", "send", "ace", "ads", "and", "can", "den", "end", "lad", "led",
		"sad", "sea",
	]},
]


func _ready() -> void:
	Variations.set_rule("puzzles", PUZZLES)
	Variations.set_rule("round.seconds", 90.0)
	Variations.set_rule("word.shortest", 3)
	Variations.set_rule("colours", {"back": "17141f", "tile": "c9bfff", "accent": "f6b93b", "found": "2ee6c5"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var loom := Loom.new()
			loom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(loom)
			Variations.emit_event("world.ready", {"loom": loom}))
