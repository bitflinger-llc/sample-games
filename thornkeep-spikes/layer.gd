extends Node
## Thornkeep Spikes: new marks in the keep's legend. ^ is a spike pit that
## costs a heart, ! and : are spikes that rise and fall in turn, and ~ is a
## bog that slows you to half speed. The child says what each mark means in
## `tiles`, then builds a route of its own with them: The Spike Road.

const Keeps := preload("res://layers/thornkeep-spikes/keeps.gd")


func _ready() -> void:
	Variations.set_rule("tiles", {
		"^": {"colour": "9d94b8", "hurts": 1},
		# Up for 1 second in every 2.4; ":" comes up halfway between.
		"!": {"colour": "9d94b8", "hurts": 1, "cycle": [2.4, 1.0, 0.0]},
		":": {"colour": "9d94b8", "hurts": 1, "cycle": [2.4, 1.0, 1.2]},
		"~": {"colour": "2a4fb0", "slows": 0.5},
	})
	var campaigns: Array = Variations.rule("campaigns").duplicate(true)
	campaigns.append(Keeps.CAMPAIGN.duplicate(true))
	Variations.set_rule("campaigns", campaigns)
	Variations.set_rule("campaign.first", "spike-road")
	Variations.set_rule("classic.rows", Keeps.CLASSIC.duplicate())
	Variations.set_rule("title", "Thornkeep Spikes")
