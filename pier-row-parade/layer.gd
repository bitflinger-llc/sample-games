extends Node
## Pier Row Parade: on every third day a brass band marches onto the pier at
## midday and brings a crowd with it. The child doesn't add visitors itself.
## It sends `crowd.arrived`, an event Pier Row listens for, and Pier Row
## does the rest.


func _ready() -> void:
	# A parade comes every this many days.
	Variations.set_rule("parade.every", 3)
	# How many visitors it brings.
	Variations.set_rule("parade.crowd", 18)
	# When it arrives, in seconds after the pier opens.
	Variations.set_rule("parade.at", 5.0)
	# The line Pier Row shows when the crowd arrives.
	Variations.set_rule("parade.words", "A brass band leads a parade onto the pier")
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "day.opened" and payload.day % int(Variations.rule("parade.every")) == 0:
		await get_tree().create_timer(float(Variations.rule("parade.at"))).timeout
		Variations.emit_event("crowd.arrived", {"count": int(Variations.rule("parade.crowd")), "why": str(Variations.rule("parade.words"))})
