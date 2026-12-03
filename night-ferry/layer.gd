extends Node
## The Night Ferry: a visual novel root. The whole story is one rule, a
## dictionary of scenes, so a game built on this one is a different story
## with no code at all. Endings found are counted for the sitting only.

const Stage := preload("stage.gd")


func _ready() -> void:
	Variations.set_rule("story.start", "quay")
	Variations.set_rule("story.places", {
		"quay": {"sky": "211b33", "ground": "3a2f6e"},
		"deck": {"sky": "17141f", "ground": "24448f"},
		"saloon": {"sky": "43368a", "ground": "2c2447"},
		"dawn": {"sky": "7b4fe0", "ground": "872849"},
	})
	Variations.set_rule("story.people", {
		"Mate": {"colour": "f6b93b", "side": "left"},
		"Ines": {"colour": "e3386b", "side": "right"},
	})
	Variations.set_rule("story.scenes", {
		"quay": {"place": "quay", "who": "", "says": "The last ferry of the night leaves at ten past one. You make it with a minute to spare, and so does one other passenger.", "next": "mate"},
		"mate": {"place": "quay", "who": "Mate", "says": "Two of you. That's a crowd for this crossing. Mind the step, it's wet.", "next": "deck1"},
		"deck1": {"place": "deck", "who": "", "says": "The other passenger stands at the rail with a small locked case held in both arms, the way you would hold a sleeping cat.", "choices": [["Say hello", "hello"], ["Leave her be and go inside", "saloon1"]]},
		"hello": {"place": "deck", "who": "Ines", "says": "Hello. I'm Ines. Don't ask what's in the case, I'll only have to make something up.", "choices": [["Ask anyway", "ask"], ["Ask where she's headed instead", "headed"]]},
		"ask": {"place": "deck", "who": "Ines", "says": "A clock. My grandfather's. It hasn't run in forty years and I'm taking it to the one person who says she can mend it.", "next": "ask2"},
		"ask2": {"place": "deck", "who": "Ines", "says": "She lives over the water and only sees people before breakfast. So: the night ferry.", "choices": [["Offer to carry it down the gangway", "carry"], ["Wish her luck and watch the lights", "lights"]]},
		"headed": {"place": "deck", "who": "Ines", "says": "Over the water, and back on the first boat. You? No, don't tell me. Let me guess from your shoes.", "next": "headed2"},
		"headed2": {"place": "deck", "who": "Ines", "says": "Going home. Nobody wears those to go anywhere new.", "choices": [["Admit it", "lights"], ["Tell her she's wrong, just to see", "wrong"]]},
		"wrong": {"place": "deck", "who": "Ines", "says": "Ha. Then I've lost my touch, and you owe me the true story before we land.", "next": "saloon2"},
		"saloon1": {"place": "saloon", "who": "", "says": "The saloon smells of tea and engine. You have it to yourself. Through the window you can see her at the rail, not moving.", "next": "saloon1b"},
		"saloon1b": {"place": "saloon", "who": "Mate", "says": "Same lady every month. Same case. Never opens it. Tea?", "choices": [["Take two cups out to the rail", "hello"], ["Drink yours and doze", "doze"]]},
		"saloon2": {"place": "saloon", "who": "", "says": "You tell it over tea, the true story, which is longer and odder than going home. She listens the whole way through and laughs in the right places.", "next": "end_story"},
		"carry": {"place": "dawn", "who": "Ines", "says": "Careful. Careful. There. You know, you're the first person I've let hold it.", "next": "end_clock"},
		"lights": {"place": "deck", "who": "", "says": "You stand a little apart and watch the far shore come up out of the dark, a few lamps at a time. Neither of you says anything else. It is not uncomfortable.", "next": "end_quiet"},
		"doze": {"place": "saloon", "who": "", "says": "You wake when the engine changes its note. The cup is cold and the rail outside is empty.", "next": "end_quiet"},
		"end_clock": {"place": "dawn", "who": "", "says": "On the first boat back she finds you by the rail and holds the case up to your ear. It is ticking.", "ending": "The Clock"},
		"end_story": {"place": "dawn", "who": "", "says": "At the gangway she says: same boat next month, and bring a better story. You find you are already working on one.", "ending": "The Story"},
		"end_quiet": {"place": "dawn", "who": "", "says": "The ferry ties up as the sky goes orange. You never do learn what was in the case. Some crossings are like that.", "ending": "The Quiet Crossing"},
	})
	Variations.set_rule("colours", {"box": "2c2447", "ink": "f0ecfa", "choice": "2f6bea", "teller": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var stage := Stage.new()
			stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(stage)
			Variations.emit_event("world.ready", {"stage": stage}))
