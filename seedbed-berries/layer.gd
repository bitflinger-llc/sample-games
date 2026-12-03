extends Node
## Seedbed Berries: one new crop in Seedbed Lane's field. The child copies the
## parent's crops, adds a line for strawberries and hands the list back, so
## the radishes, squash and plums are all still there.


func _ready() -> void:
	var crops: Dictionary = Variations.rule("crops").duplicate(true)
	crops["strawberry"] = {"cost": 3, "days": 3, "sells": 11, "colour": "f72585"}
	Variations.set_rule("crops", crops)
