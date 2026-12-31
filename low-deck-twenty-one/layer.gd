extends Node
## Low Deck Twenty-One: Dealer's Table with no picture cards. Dealer's Table
## asks its `deck` slot for the cards to shuffle, and the child hands back a
## deck without jacks, queens or kings. With fewer tens about, hands are
## smaller, so the target drops to 18 and the dealer stands on 15.


func _ready() -> void:
	Variations.fill_slot("deck", func() -> Array:
		# Read when the cards are dealt, so a game built on this one can change it.
		var ranks := int(Variations.rule("deck.ranks", 10))
		var cards := []
		for card in 52:
			# card % 13 is the rank: 0 is the ace, 9 the ten, 10 the jack, 11 the
			# queen, 12 the king.
			if card % 13 < ranks:
				cards.append(card)
		return cards)
	# How many ranks of each suit stay in the deck, from the ace up: 10 keeps
	# the ace to the ten.
	Variations.set_rule("deck.ranks", 10)
	Variations.set_rule("target", 18)
	Variations.set_rule("dealer.stands", 15)
	Variations.set_rule("table.title", "Low Deck Twenty-One")
	Variations.set_rule("colours", {"felt": "17141f", "card": "f0ecfa", "red": "e3386b", "black": "17141f", "ink": "f0ecfa", "button": "2b4a9e"})
