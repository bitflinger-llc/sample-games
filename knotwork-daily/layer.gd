extends Node
## Knotwork Daily: new tangles every day, the same for everyone that day.
## The seed is made from today's date, so two friends playing on the same day
## get the same knots and can compare how many moves they took.


func _ready() -> void:
	var today := Time.get_date_dict_from_system(true)
	Variations.set_rule("seed", today.year * 10000 + today.month * 100 + today.day)
	Variations.set_rule("tangles", [9, 12])
