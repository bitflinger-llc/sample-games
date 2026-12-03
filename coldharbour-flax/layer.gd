extends Node
## Coldharbour Flax: two additions that only work together. Flax grows on the
## shore and gives "flax", and a basket is made from flax. The basket doubles
## the berries you pick. Each one names the other by the word "flax", so the
## spelling has to match.


func _ready() -> void:
	var things: Dictionary = Variations.rule("shore.things").duplicate(true)
	things["flax"] = {"many": 8, "gives": "flax", "regrow": 30, "colour": "f6b93b", "shape": "diamond"}
	Variations.set_rule("shore.things", things)

	var recipes: Dictionary = Variations.rule("recipes").duplicate(true)
	recipes["basket"] = {"needs": {"flax": 3}, "doubles": "berries"}
	Variations.set_rule("recipes", recipes)
