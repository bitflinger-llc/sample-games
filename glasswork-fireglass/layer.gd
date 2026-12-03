extends Node
## Glasswork Fireglass: a new boon. Catch the fire boon and for six seconds
## (the `fire.seconds` rule) your beads melt through every pane they touch.
## Glasswork drops any boon named in its `boons` rule, so the child adds
## "fire" and does the rest when it hears `boon.caught`.

var _fire_ends := 0.0      # when the fire goes out, in seconds since start


func _ready() -> void:
	var boons: Array = (Variations.rule("boons") as Array).duplicate()
	boons.append("fire")
	Variations.set_rule("boons", boons)
	# How long one fire burns, in seconds.
	Variations.set_rule("fire.seconds", 6.0)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "boon.caught" and payload.boon == "fire":
		Variations.set_rule("bead.pierces", true)
		# A second fire caught while the first burns makes it last longer.
		var seconds := float(Variations.rule("fire.seconds", 6.0))
		_fire_ends = _now() + seconds
		await get_tree().create_timer(seconds).timeout
		# Only the last fire caught puts it out.
		if _now() >= _fire_ends:
			Variations.set_rule("bead.pierces", false)
	elif event_name == "game.ended":
		# Never leave the fire burning into the next game.
		_fire_ends = 0.0
		Variations.set_rule("bead.pierces", false)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
