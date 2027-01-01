extends Node
## Skylark Volley Swarm: hornets that dive in on time. Skylark Volley sends
## `clock.tick` once a second, and the child looks at the seconds. The hive's
## skies each have a list of swarms; the classic flight gets one every twenty
## seconds, bigger each time, on top of its own timetable.

const Hive := preload("hive.gd")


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
	# The skies of the hive, and the shapes that swarms fly in.
	Hive.open()
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "clock.tick":
		return
	# In the hive: [second, shape, how many, where, what to say].
	for swarm: Array in payload.sky.get("swarms", []):
		if swarm[0] == payload.seconds:
			payload.note.call(swarm[4])
			payload.send_flight.call("hornet", swarm[2], swarm[3], swarm[1])
	# In the classic flight: one every so many seconds.
	var every := maxi(1, int(Variations.rule("swarm.every")))
	var sides: Array = Variations.rule("swarm.sides")
	if not payload.sky.has("classic") or payload.seconds % every != 0 or sides.is_empty():
		return
	# The first swarm is number 0.
	var swarm: int = payload.seconds / every - 1
	var side: float = sides[swarm % sides.size()]
	var size := int(Variations.rule("swarm.first")) + swarm * int(Variations.rule("swarm.more"))
	payload.note.call("Hornets %s!" % ("on the left" if side < 0.4 else ("on the right" if side > 0.6 else "in the middle")))
	payload.send_flight.call("hornet", size, side)
