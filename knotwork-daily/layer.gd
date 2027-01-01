extends Node
## Knotwork Daily: new tangles every day, the same for everyone that day.
## The seed is made from today's date, so two friends playing on the same day
## get the same knots and can compare how many moves they took.


func _ready() -> void:
	Variations.set_rule("title", "Knotwork Daily")
	Variations.set_rule("daily", true)
	Variations.set_rule("tangles", [9, 12])
	Variations.set_rule("colours", {"back": "10212b", "knot": "fff4e3", "held": "f2a65a", "thread": "7fd1ae", "crossed": "ff6f7d", "cloth": "1d3b4a", "gold": "f2c14e", "blue": "7db8ff"})
	_set_day()
	# Someone may leave the game open past midnight, so look again when asked.
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "seed.asked":
			_set_day())


func _set_day() -> void:
	var today := Time.get_date_dict_from_system(true)
	Variations.set_rule("seed", today.year * 10000 + today.month * 100 + today.day)
