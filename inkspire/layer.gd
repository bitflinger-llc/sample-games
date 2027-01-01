extends Node
## Inkspire: a precision platformer built on Paper Run. The hero slot is
## filled with a climber that extends the parent's hero (a dash and wall
## jumps), and the `courses` rule is replaced with seven trials that teach one
## move at a time. The parent's stars, spikes, checkpoints, menu, pause,
## saving and touch pad are used as they are.

const Climber := preload("res://layers/inkspire/climber.gd")
const Trials := preload("res://layers/inkspire/trials.gd")


func _ready() -> void:
	Variations.set_rule("climber.dash", true)
	Variations.set_rule("climber.climb", true)
	Variations.set_rule("climber.dash_speed", 950.0)
	Variations.set_rule("climber.dash_time", 0.16)
	Variations.set_rule("climber.slide", 140.0)
	Variations.set_rule("courses", Trials.ALL.duplicate(true))
	Variations.set_rule("title", "Inkspire")
	Variations.set_rule("ready.extra", "Dash with {dash}, aimed with the arrows or WASD. It comes back when you land.")
	Variations.set_rule("course.colours", {"ground": "24448f", "lip": "789ff1", "ledge": "3a2f6e", "ledge_lip": "9d8cf0"})
	Variations.fill_slot("hero", func() -> Node2D: return Climber.new())
	# Inkspire 1 called its checkpoints banners. Both names place one.
	Variations.register_item("banner", func() -> Node2D: return Variations.items()["checkpoint"].build.call())
