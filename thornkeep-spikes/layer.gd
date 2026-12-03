extends Node
## Thornkeep Spikes: two new marks in the keep's legend. ^ is a spike pit
## that costs a heart, ~ is a bog that slows you to half speed. The child
## says what each mark means in `tiles`, then uses them in its own map.


func _ready() -> void:
	Variations.set_rule("tiles", {
		"^": {"colour": "9d94b8", "hurts": 1},
		"~": {"colour": "2a4fb0", "slows": 0.5},
	})
	Variations.set_rule("map.rows", [
		"##########################",
		"#.......#........#.......#",
		"#.@.....#.h.^^.k.#..~~~..#",
		"#.......#...e^...#..e~~..#",
		"#..~~...#...^....#..~#~..#",
		"#..~~#..#........#..~~~..#",
		"#....#..#.^.##...#.......#",
		"#.......D........D...B...#",
		"#.......#...##.^.#.......#",
		"#..^^...#........#.^^^^..#",
		"#....e..#..~..e..#...#...#",
		"#.......#.~~~....#....e..#",
		"#..k....#.e~.....#.h...$.#",
		"#.......#........#.......#",
		"##########################",
	])
