extends Node
## Tumbledown Ramps: built on Tumbledown, it adds a campaign of its own to
## the end of the parent's `campaigns` and starts there. Tumbledown's own
## puzzles are still there to play, but nobody has to play them first.

const Levels := preload("res://layers/tumbledown-ramps/levels.gd")


func _ready() -> void:
	var campaigns: Array = Variations.rule("campaigns").duplicate(true)
	campaigns.append(Levels.CAMPAIGN.duplicate(true))
	Variations.set_rule("campaigns", campaigns)
	Variations.set_rule("campaign.first", "tumbledown-ramps")
	Variations.set_rule("title", "Tumbledown Ramps")
