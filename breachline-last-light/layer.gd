extends Node
## Breachline Last Light: each round starts later in the day, and the bots
## get sharper as the light goes. The child changes rules while the match is
## being played, at the start of every round. Breachline reads the bots'
## rules each time it uses them, and listens for the sky's rule changing.


func _ready() -> void:
	Variations.set_rule("tour.night", true)
	Variations.set_rule("rounds.to_win", 3)
	# The hour each round starts at. Past the end of the list, the last one.
	Variations.set_rule("nightfall.hours", [15.0, 19.0, 21.5, 23.0, 23.5])
	# The bots' reaction time each round, in seconds. Smaller is sharper.
	Variations.set_rule("nightfall.reactions", [0.8, 0.65, 0.5, 0.4, 0.35])
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "round.began":
		return
	# Read the lists now, not when the game loaded, so a game built on this
	# one can change them.
	var hours: Array = Variations.rule("nightfall.hours", [])
	var reactions: Array = Variations.rule("nightfall.reactions", [])
	var round_index := int(payload.round) - 1
	if not hours.is_empty():
		Variations.set_rule("sky.hour", hours[mini(round_index, hours.size() - 1)])
	if not reactions.is_empty():
		Variations.set_rule("bots.reaction", reactions[mini(round_index, reactions.size() - 1)])
