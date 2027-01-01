extends Node
## Quickwit: a quiz, and a tour of shows that each play it another way.
##
## Everything it asks and every word it shows is in a rule, so a game built
## on this one is a new quiz with no code. Setting `questions` and `strings`
## is enough for a whole quiz. `tour` holds the questions of the tour, and a
## child that has its own `questions` plays the tour only if it sets that too:
## one game never mixes two languages.

const Quiz := preload("quiz.gd")
const Questions := preload("questions.gd")
const Words := preload("words.gd")
const Tour := preload("tour.gd")

## The last layer that changed a rule: the save goes by its name.
var _whose := "quickwit"


func _ready() -> void:
	Variations.set_rule("questions", Questions.CLASSIC.duplicate(true))
	Variations.set_rule("strings", Words.ALL.duplicate())
	Variations.set_rule("tour", Tour.ALL.duplicate(true))
	Variations.set_rule("round.questions", 8)
	Variations.set_rule("answer.seconds", 10.0)
	Variations.set_rule("colours", Quiz.COLOURS.duplicate())
	Variations.rule_changed.connect(func(_key: String, _value: Variant) -> void: _whose = str(Variations.layers[-1].slug))
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var quiz := Quiz.new()
			quiz.part = _whose
			quiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(quiz)
			Variations.emit_event("world.ready", {"quiz": quiz}))
