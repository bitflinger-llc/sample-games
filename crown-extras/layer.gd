extends Node
## Adds one minigame to Crown Round's rotation by registering one more item,
## and changes two rules. The board itself is untouched.

const Steady := preload("steady.gd")


func _ready() -> void:
	Variations.register_item("steady", func() -> Control: return Steady.new())
	Variations.set_rule("players.count", 4)
	Variations.set_rule("rounds.count", 6)
	# How long to hold in Steady, in seconds.
	Variations.set_rule("steady.seconds", 3.0)
	# Points lost for each second too early or too late, from 100.
	Variations.set_rule("steady.strictness", 30.0)
