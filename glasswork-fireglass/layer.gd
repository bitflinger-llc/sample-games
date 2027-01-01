extends Node
## Glasswork Fireglass: a new boon. Catch the fire boon and for six seconds
## (the `fire.seconds` rule) your beads melt through every pane they touch.
## Glasswork drops any boon named in its `boons` rule, so the child adds
## "fire" and does the rest when it hears `boon.caught` and `boon.ended`.
## Its sixteen windows, made for fire, are in windows.gd.


func _ready() -> void:
	var boons: Array = (Variations.rule("boons") as Array).duplicate()
	boons.append("fire")
	Variations.set_rule("boons", boons)
	# How long one fire burns. Glasswork looks for a rule named after the
	# boon, times it, shows what is left, and says when it is over.
	Variations.set_rule("fire.seconds", 6.0)
	Variations.set_rule("boon.looks", {"fire": {"sign": "flame", "colour": "ff8a3d", "says": "Fire: the bead melts glass"}})
	Variations.set_rule("windows", preload("windows.gd").all())
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "boon.caught" and payload.boon == "fire":
		Variations.set_rule("bead.pierces", true)
	elif event_name == "boon.ended" and payload.boon == "fire":
		Variations.set_rule("bead.pierces", false)
