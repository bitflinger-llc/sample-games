extends Node
## Coldharbour Flax: additions that only work together. Flax grows on the
## shore and gives "flax", and four things are made from it. The basket doubles
## the berries you pick. Each one names the other by the word "flax", so the
## spelling has to match.


func _ready() -> void:
	var things: Dictionary = Variations.rule("shore.things").duplicate(true)
	things["flax"] = {"many": 8, "gives": "flax", "regrow": 30, "colour": "7f8ff0", "look": "flower"}
	Variations.set_rule("shore.things", things)

	var recipes: Dictionary = Variations.rule("recipes").duplicate(true)
	recipes["basket"] = {"needs": {"flax": 3}, "doubles": "berries", "carries": 6}
	recipes["cloak"] = {"needs": {"flax": 8}, "slows_cold": 0.6, "chapters": ["tide", "wood", "rain", "village"]}
	recipes["net"] = {"needs": {"flax": 6, "wood": 2}, "doubles": ["fish", "mussels"], "chapters": ["tide", "village", "choice"]}
	recipes["sail"] = {"needs": {"flax": 12, "wood": 4}, "sails": 1.3, "chapters": ["choice"]}
	Variations.set_rule("recipes", recipes)
