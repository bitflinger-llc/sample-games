extends Node
## Reedmere Giants: every fish is a fifth longer, a little slower and worth
## twice the points. Nothing is retyped: the child reads Reedmere's own fish
## and scales them, so if Reedmere adds a fish, the giant version gets it too.


func _ready() -> void:
	# A copy, so the parent's list is only changed through set_rule.
	var fish: Array = Variations.rule("fish").duplicate(true)
	for kind in fish:
		kind.length *= 1.2
		kind.speed *= 0.9
		kind.points *= 2
	Variations.set_rule("fish", fish)
	# The outing is longer by the same fifth.
	Variations.set_rule("outing.seconds", Variations.rule("outing.seconds") * 1.2)
	# The four giants, and the story of finding them, are in giants.gd.
	preload("giants.gd").new().join()
