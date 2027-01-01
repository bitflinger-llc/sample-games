extends Node
## Gem Kiln: a different puzzle from the same well, made only by changing
## rules. Nothing here draws or handles input: even its workshop is a list of
## jobs for the parent to play.

const Tour := preload("res://layers/gem-kiln/tour.gd")


func _ready() -> void:
	Variations.set_rule("shapes", [[[0, 0], [0, 1]], [[0, 0], [1, 0], [0, 1]]])
	Variations.set_rule("colours", ["2ee6c5", "e3386b", "f6b93b", "2f6bea"])
	Variations.set_rule("colour.per_cell", true)
	Variations.set_rule("clear.mode", "groups")
	Variations.set_rule("clear.group", 4)
	Variations.set_rule("fall.interval", 0.8)
	Variations.set_rule("fall.quicken", 0.985)
	Variations.set_rule("hold", false)
	Variations.set_rule("look", "gems")
	Variations.set_rule("title", "Gem Kiln")
	Variations.set_rule("title.line", "Join four of a colour, and let the rest fall")
	Variations.set_rule("tour", Tour.TOUR)
	Variations.set_rule("help", [
		"Four or more gems of one colour that touch side by side clear. Corners don't count. Each colour has a shape of its own.",
		"What was above falls. If that joins four more, it is a chain, and a chain scores far more.",
		"Gems come in twos and in threes. Each one falls as far as it can when you drop it. The outlines show where.",
		"Buttons, or on the kiln itself: drag to move, tap to turn, flick down to drop.",
		"Keys: arrows move and turn, Z turns back, Space drops, Escape pauses. In a puzzle, U undoes, H hints and R starts again.",
		"In a workshop puzzle nothing falls until you drop it. The star is for doing it with no undo and no hint. Slag matches nothing, and breaks when a group beside it clears.",
	])
