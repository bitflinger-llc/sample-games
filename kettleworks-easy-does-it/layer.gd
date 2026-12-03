extends Node
## Kettleworks Easy Does It: the same works, with gentler prices for younger
## players. Kettleworks works out each price with a function kept in the
## `price` rule, and the child swaps in its own. Every machine now costs a
## tenth of its first price more for each one you own, instead of 15% on top
## of the last, so the tenth teaspoon costs 29 cups rather than 53.


func _ready() -> void:
	# How much of its first price a machine goes up by for each one you own.
	Variations.set_rule("price.step", 0.1)
	Variations.set_rule("price", func(cost: float, owned: int) -> float:
		return cost * (1.0 + float(Variations.rule("price.step")) * owned))
	Variations.set_rule("goal", 250000.0)
