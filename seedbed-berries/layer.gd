extends Node
## Seedbed Berries: one new crop in Seedbed Lane's field. The child copies the
## parent's crops, adds a line for strawberries and hands the list back, so
## the radishes, squash and plums are all still there. The Berry Festival, its
## gardens and its other berries, is added the same way: see festival.gd.

const Festival := preload("festival.gd")


func _ready() -> void:
	var crops: Dictionary = Variations.rule("crops").duplicate(true)
	crops["strawberry"] = {"cost": 3, "days": 3, "sells": 11, "colour": "f72585", "look": "berry", "many": "strawberries"}
	Variations.set_rule("crops", crops)

	Variations.set_rule("year.crops", Festival.crops(Variations.rule("year.crops")))
	Variations.set_rule("year.gardens", Festival.gardens())
	Variations.set_rule("year.words", Festival.words())
