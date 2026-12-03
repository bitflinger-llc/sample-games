extends Node
## Gem Kiln: a different puzzle from the same well, made only by changing
## rules. Nothing here draws or handles input.


func _ready() -> void:
	Variations.set_rule("shapes", [[[0, 0], [0, 1]], [[0, 0], [1, 0], [0, 1]]])
	Variations.set_rule("colours", ["2ee6c5", "e3386b", "f6b93b", "2f6bea"])
	Variations.set_rule("colour.per_cell", true)
	Variations.set_rule("clear.mode", "groups")
	Variations.set_rule("clear.group", 4)
	Variations.set_rule("fall.interval", 0.8)
	Variations.set_rule("fall.quicken", 0.985)
