extends Node
## Tumbledown Ramps: two more levels after Tumbledown's three. The child adds
## to the end of the parent's `levels`, so every level before it still plays.


func _ready() -> void:
	var levels: Array = Variations.rule("levels").duplicate(true)
	# A long ramp down to the right. Tap the prop under the marble.
	levels.append({"ball": [300, 150], "cup": [1000, 640], "blocks": [
		[300, 192, 120, 24, 0, "prop"],
		[620, 420, 700, 24, 0.22, "fixed"],
		[1110, 520, 24, 260, 0, "fixed"],
	]})
	# Down to the left, then back to the right.
	levels.append({"ball": [900, 150], "cup": [880, 640], "blocks": [
		[900, 192, 120, 24, 0, "prop"],
		[700, 330, 500, 24, -0.2, "fixed"],
		[350, 380, 24, 160, 0, "fixed"],
		[560, 520, 500, 24, 0.2, "fixed"],
		[985, 560, 24, 220, 0, "fixed"],
	]})
	Variations.set_rule("levels", levels)
