extends Node
## Skylark Volley Swarm: every twenty seconds a swarm of hornets dives in from
## a different side, on top of Skylark Volley's own timetable. Skylark Volley
## sends `clock.tick` once a second, and the child counts the seconds.


func _ready() -> void:
	var raiders: Dictionary = Variations.rule("raiders").duplicate(true)
	raiders["hornet"] = {"health": 1, "speed": 260, "sway": 30, "shots": 0.0, "points": 15, "size": 14, "colour": "2ee6c5"}
	Variations.set_rule("raiders", raiders)
	# Seconds between swarms.
	Variations.set_rule("swarm.every", 20)
	# Hornets in the first swarm, and how many more join each swarm after.
	Variations.set_rule("swarm.first", 8)
	Variations.set_rule("swarm.more", 2)
	# Where each swarm comes in, across the screen from 0 (left) to 1 (right),
	# taking turns.
	Variations.set_rule("swarm.sides", [0.15, 0.85, 0.5])
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	var every := int(Variations.rule("swarm.every"))
	if event_name != "clock.tick" or payload.seconds % every != 0:
		return
	# The first swarm is number 1.
	var swarm: int = payload.seconds / every
	var sides: Array = Variations.rule("swarm.sides")
	var size := int(Variations.rule("swarm.first")) + (swarm - 1) * int(Variations.rule("swarm.more"))
	payload.note.call("Hornets!")
	payload.send_flight.call("hornet", size, sides[swarm % sides.size()])
