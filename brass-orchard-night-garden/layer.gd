extends Node
## Brass Orchard Night Garden: the same pinball table, with new art. The
## child fills Brass Orchard's `skin` slot and sets presentation rules only.
## The ball, flippers, scoring and circuit mechanics are inherited.

const Garden := preload("garden.gd")


func _ready() -> void:
	Variations.fill_slot("skin", func() -> Node2D: return Garden.new())
	Variations.set_rule("table.theme", "night")
	# Pale rails and moonlit bumpers to match.
	var colours: Dictionary = Variations.rule("colours").duplicate()
	colours.rail = "c9bfff"
	colours.bumper = "4a3c96"
	Variations.set_rule("colours", colours)
	# Each flower as [x, y, hex colour] on the 420 by 760 table.
	Variations.set_rule("garden.flowers", [[100, 420, "f72585"], [320, 380, "f6b93b"], [130, 520, "2ee6c5"], [290, 500, "c9bfff"], [210, 690, "f72585"], [100, 250, "f6b93b"], [320, 270, "2ee6c5"]])
	# The hedges down both sides.
	Variations.set_rule("garden.hedge", Color("12a87e").darkened(0.5).to_html(false))
