extends Node
## Stillwater Sealed: the house's Sealed Wing, seven harder rooms, with a new
## code for the study's cabinet and new colours for its dials. All three are
## sealed in variation.json so that no game built on this one can change the
## answer. A child of this game can still repaint the room or slow the turning
## down. It just can't spoil the puzzle.


func _ready() -> void:
	Variations.set_rule("house.wing", "sealed")
	Variations.set_rule("lock.colours", ["7b4fe0", "2ee6c5", "f72585", "f6b93b", "2f6bea"])
	Variations.set_rule("lock.code", [4, 2, 1])
