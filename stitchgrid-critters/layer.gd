extends Node
## Stitchgrid Critters: three more pictures, a fish, a cat and a snail.
## Stitchgrid checks every picture before it plays it, so a row that is the
## wrong length or a stray letter is caught and explained, not played.


func _ready() -> void:
	var pictures: Array = Variations.rule("pictures").duplicate(true)
	pictures.append([
		"..##....",
		".####..#",
		"######.#",
		"#.######",
	])
	pictures.append([
		"#...#.",
		"##.##.",
		"#####.",
		"#.#.#.",
		"#####.",
		".###..",
	])
	pictures.append([
		"..###...",
		".#...#..",
		"#..#..#.",
		"#.#.#.#.",
		"#..#..#.",
		".#...#.#",
		"########",
	])
	Variations.set_rule("pictures", pictures)
