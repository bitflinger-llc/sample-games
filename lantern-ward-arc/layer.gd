extends Node
## Lantern Ward Arc: another lantern, and six wards made for it. The arc
## lantern shines like any other, then its light jumps on to the next two
## gloom nearby, a little weaker each time. Its script extends Lantern Ward's
## own lantern, so it only says what is different.


func _ready() -> void:
	var lanterns: Dictionary = (Variations.rule("lanterns") as Dictionary).duplicate(true)
	lanterns["arc"] = {"name": "Arc", "cost": 18, "reach": 2.0, "harm": 6, "beats": 0.8, "colour": "b48cff", "look": "arc",
		"jumps": 2, "jump_reach": 2.1, "jump_keeps": 0.8, "script": preload("arc.gd"),
		"about": "Leaps to two more gloom nearby. Best on a crowd.",
		"branches": [{"name": "Fork", "jumps": 5, "about": "Leaps to five more gloom."}, {"name": "Steady", "harm": 8, "jump_keeps": 1.0, "about": "Hits harder, and no weaker with each leap."}]}
	Variations.set_rule("lanterns", lanterns)
	Variations.set_rule("journeys", [preload("wards.gd").road()] + (Variations.rule("journeys") as Array))
	Variations.set_rule("title", "Lantern Ward Arc")
