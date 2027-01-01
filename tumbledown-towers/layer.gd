extends Node
## Tumbledown Towers: built on Tumbledown Ramps, which is built on Tumbledown.
## It adds one more campaign to the end, so a player gets all three:
## Tumbledown's, Ramps' and this one, which it starts with.

const Levels := preload("res://layers/tumbledown-towers/levels.gd")


func _ready() -> void:
	var campaigns: Array = Variations.rule("campaigns").duplicate(true)
	campaigns.append(Levels.CAMPAIGN.duplicate(true))
	Variations.set_rule("campaigns", campaigns)
	Variations.set_rule("campaign.first", "tumbledown-towers")
	Variations.set_rule("title", "Tumbledown Towers")
