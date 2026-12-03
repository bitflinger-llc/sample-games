extends Node
## Wickfall Shrines: a shrine on every second floor that mends you fully and
## sharpens your blade, but a guard waits beside it. Wickfall sends
## `floor.entered` each time it digs a floor, with the empty squares and a
## way to put things on them, and the child answers that event.


func _ready() -> void:
	var finds: Dictionary = Variations.rule("finds").duplicate(true)
	# "scatter": false: Wickfall never leaves one lying about on its own.
	finds["shrine"] = {"mends": 99, "strike": 1, "colour": "f0ecfa", "scatter": false}
	Variations.set_rule("finds", finds)
	# A shrine on every this many floors.
	Variations.set_rule("shrine.every", 2)
	# The creature that guards it, from Wickfall's `creatures` rule. "" for none.
	Variations.set_rule("shrine.guard", "husk")
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "floor.entered" and payload.floor % int(Variations.rule("shrine.every")) == 0:
		var free: Array = payload.free
		if free.size() < 2:
			return
		var spot: Vector2i = free.pick_random()
		payload.place_find.call(spot, "shrine")
		# The nearest free square to the shrine gets its guard.
		free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return (a - spot).length() < (b - spot).length())
		var guard := str(Variations.rule("shrine.guard"))
		if guard != "":
			payload.place_creature.call(free[1], guard)
