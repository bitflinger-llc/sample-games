extends Node
## Pier Row Parade: on parade days (every third day of the Quick Week, and
## the days its own Grand Parade week names) a brass band marches the length of the
## pier and brings a crowd with it. The child never adds visitors itself. When
## a week is planned, Pier Row sends `week.planning`; the child answers with
## `crowd.booked` for each parade day, and Pier Row shows it on the forecast,
## lets the player choose where the band stops, and brings the crowd that day,
## once, however fast the day is watched.


func _ready() -> void:
	# A parade comes every this many days, in a week that doesn't name its own.
	Variations.set_rule("parade.every", 3)
	# How many visitors it brings.
	Variations.set_rule("parade.crowd", 24)
	# When it arrives, in seconds after the pier opens.
	Variations.set_rule("parade.at", 5.0)
	# How much more likely its crowd is to buy by the band's stop.
	Variations.set_rule("parade.stop_boost", 0.25)
	# The line Pier Row shows when the band arrives.
	Variations.set_rule("parade.words", "A brass band leads a parade onto the pier")
	# A week of its own, with a parade on days 2 and 4.
	var weeks: Array = Variations.rule("scenarios", [])
	weeks.insert(mini(5, weeks.size()), {"id": "grand-parade", "name": "Grand Parade", "days": 4, "purse": 260,
		"weather": ["fair", "sun", "fair", "family"], "parade_days": [2, 4],
		"about": "Two parades this week. Choose where the band stops, and have stalls there to serve its crowd.",
		"goal": {"kind": "takings", "words": "Take %d coins in all"}, "stars": [1600, 2200, 2800], "seed": 71})
	Variations.set_rule("scenarios", weeks)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "week.planning":
		return
	for day in _parade_days(str(payload.week), int(payload.days)):
		Variations.emit_event("crowd.booked", {"day": day, "at": float(Variations.rule("parade.at")),
			"count": int(Variations.rule("parade.crowd")), "why": str(Variations.rule("parade.words")),
			"band": true, "boost": float(Variations.rule("parade.stop_boost"))})


## The days this week has a parade: the ones the week names, or in the Quick
## Week every few. Pier Row's other weeks keep the days they were made with.
func _parade_days(week: String, days: int) -> Array:
	for one: Dictionary in Variations.rule("scenarios", []):
		if str(one.get("id")) == week:
			if one.has("parade_days"):
				return one.parade_days
			if one.get("quick", false):
				var every := maxi(1, int(Variations.rule("parade.every")))
				return range(every, days + 1, every)
	return []
