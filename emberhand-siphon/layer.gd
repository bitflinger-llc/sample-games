extends Node
## Emberhand Siphon: a new kind of card. Siphon harms the foe, then mends you
## by as much harm as got past the foe's guard. Emberhand doesn't know how to
## siphon, so the card names an `effect`, and the child does the work when
## Emberhand sends `card.effect`.


func _ready() -> void:
	var cards: Dictionary = (Variations.rule("cards") as Dictionary).duplicate(true)
	cards["siphon"] = {"cost": 2, "effect": "siphon", "amount": 7, "words": "harm 7\nheal dealt HP", "colour": "c0392b"}
	Variations.set_rule("cards", cards)
	# Start with one, so you meet it in the first fight.
	var deck: Array = (Variations.rule("deck.start") as Array).duplicate()
	deck.append("siphon")
	Variations.set_rule("deck.start", deck)
	# How much of the harm that gets through comes back to you: 1.0 is all of it.
	Variations.set_rule("siphon.share", 1.0)
	Variations.set_rule("display.title", "Emberhand Siphon")
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "card.effect" or payload.effect != "siphon":
		return
	var through: int = payload.harm.call(payload.amount)
	var mended := int(round(through * float(Variations.rule("siphon.share", 1.0))))
	var restored: Variant = payload.mend.call(mended)
	if through > 0:
		if restored is int or restored is float:
			payload.say.call("Siphon drinks %d and mends you %d" % [through, int(restored)])
		else:
			# A legacy parent may not return the actual healed amount.
			payload.say.call("Siphon drinks %d and mends up to %d" % [through, mended])
	else:
		payload.say.call("Siphon hits the guard. Nothing to drink")
