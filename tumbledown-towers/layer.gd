extends Node
## Tumbledown Towers: built on Tumbledown Ramps, which is built on Tumbledown.
## It adds one more level to the end, so a player gets all six: three from
## Tumbledown, two from Ramps and this one.


func _ready() -> void:
	var levels: Array = Variations.rule("levels").duplicate(true)
	# A loose plank on two towers. Take the right tower away and it tips.
	levels.append({"ball": [640, 200], "cup": [950, 640], "blocks": [
		[640, 242, 420, 20, 0, "loose"],
		[500, 300, 30, 90, 0, "prop"],
		[780, 300, 30, 90, 0, "prop"],
		[500, 357, 120, 20, 0, "fixed"],
		[780, 357, 120, 20, 0, "fixed"],
		[1130, 480, 24, 320, 0, "fixed"],
	]})
	Variations.set_rule("levels", levels)
