extends Node
## Quickwit: a quiz root. The questions are one rule, each a single line,
## so a game built on this one is a new quiz with no code. Every word the
## game shows is in a rule too: `questions` and `strings`, so a child can
## put the whole game into another language.

const Quiz := preload("quiz.gd")


func _ready() -> void:
	Variations.set_rule("questions", [
		["How many sides has a hexagon?", "Six", "Five", "Seven", "Eight"],
		["Which planet is nearest the Sun?", "Mercury", "Venus", "Mars", "Earth"],
		["What do bees make?", "Honey", "Silk", "Wax paper", "Amber"],
		["Which of these is a prime number?", "Seventeen", "Fifteen", "Twenty-one", "Twenty-seven"],
		["What is frozen water called?", "Ice", "Steam", "Dew", "Mist"],
		["How many strings has a violin?", "Four", "Five", "Six", "Three"],
		["Which animal is the tallest?", "Giraffe", "Elephant", "Ostrich", "Camel"],
		["What colour do blue and yellow make?", "Green", "Purple", "Orange", "Brown"],
		["How many minutes are in two hours?", "120", "100", "90", "200"],
		["Which is the largest ocean?", "Pacific", "Atlantic", "Indian", "Arctic"],
		["What does a thermometer measure?", "Temperature", "Pressure", "Wind", "Weight"],
		["Which shape has no corners?", "Circle", "Triangle", "Square", "Kite"],
		["How many legs has a spider?", "Eight", "Six", "Ten", "Twelve"],
		["What is half of ninety?", "Forty-five", "Forty", "Fifty", "Thirty-five"],
	])
	Variations.set_rule("strings", {
		"question": "Question %d of %d",
		"points": "Points %d",
		"streak": "Streak x%d",
		"result": "%d of %d right",
		"again": "%d points. Touch for another round",
	})
	Variations.set_rule("round.questions", 8)
	Variations.set_rule("answer.seconds", 10.0)
	Variations.set_rule("colours", {"back": "17141f", "card": "4a3c96", "ink": "f0ecfa", "right": "2ee6c5", "wrong": "e3386b", "clock": "f6b93b"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var quiz := Quiz.new()
			quiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(quiz)
			Variations.emit_event("world.ready", {"quiz": quiz}))
