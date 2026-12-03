extends Node
## Lantern Ward Arc: a fourth lantern. The arc lantern shines like any other,
## then its light jumps on to the next two gloom nearby, a little weaker
## each time. Its script extends Lantern Ward's own lantern, so it only says
## what is different.


func _ready() -> void:
	var lanterns: Dictionary = (Variations.rule("lanterns") as Dictionary).duplicate(true)
	lanterns["arc"] = {"cost": 18, "reach": 2.0, "harm": 3, "beats": 0.9, "colour": "b48cff", "jumps": 2, "jump_reach": 1.6, "jump_keeps": 0.6, "script": preload("arc.gd")}
	Variations.set_rule("lanterns", lanterns)
