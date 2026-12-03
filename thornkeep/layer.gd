extends Node
## Thornkeep: a real-time, top-down action adventure root. Cinder Road is the
## turn-based kind of role-playing game; this is the other kind. The keep is
## a rule, one string a row, so a child builds a new dungeon as text, and
## `tiles` lets a child add marks of its own to the legend.

const Keep := preload("keep.gd")

const ROWS := [
	"##########################",
	"#.......#........#.......#",
	"#.@.....#.h....k.#.......#",
	"#.......#...e....#..e....#",
	"#.......#........#...#...#",
	"#....#..#........#.......#",
	"#....#..#...##...#.......#",
	"#.......D........D...B...#",
	"#.......#...##...#.......#",
	"#.......#........#.......#",
	"#....e..#.....e..#...#...#",
	"#.......#........#....e..#",
	"#..k....#.e......#.h...$.#",
	"#.......#........#.......#",
	"##########################",
]


func _ready() -> void:
	Variations.set_rule("map.rows", ROWS)
	# Marks of a child's own. The keep's own marks are # wall, . floor, D door,
	# @ start, e creature, B brute, k key, h heart and $ treasure.
	Variations.set_rule("tiles", {})
	Variations.set_rule("hero.hearts", 4)
	Variations.set_rule("hero.speed", 230.0)
	Variations.set_rule("blade.reach", 78.0)
	Variations.set_rule("creature.hp", 2)
	Variations.set_rule("creature.speed", 95.0)
	Variations.set_rule("brute.hp", 8)
	Variations.set_rule("colours", {"floor": "3a2f6e", "wall": "211b33", "hero": "2ee6c5", "blade": "f0ecfa", "creature": "e3386b", "brute": "7b4fe0", "door": "c99835", "gold": "f6b93b"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var keep := Keep.new()
			keep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(keep)
			Variations.emit_event("world.ready", {"keep": keep}))
