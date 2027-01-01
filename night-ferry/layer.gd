extends Node
## The Night Ferry: a visual novel root. The whole story is rules: scenes,
## places, people, chapters, clues and endings, so a game built on this one
## can tell a different story with no code. It saves where you are, what you
## have found out, the lines you've read and every ending you've reached.

const Stage := preload("res://layers/night-ferry/stage.gd")
const Story := preload("res://layers/night-ferry/story.gd")

var stage: Control


func _ready() -> void:
	Variations.set_rule("story.title", "The Night Ferry")
	Variations.set_rule("story.start", "c1_quay")
	Variations.set_rule("story.scenes", Story.SCENES.duplicate(true))
	Variations.set_rule("story.chapters", Story.CHAPTERS.duplicate(true))
	Variations.set_rule("story.clues", Story.CLUES.duplicate(true))
	Variations.set_rule("story.endings", Story.ENDINGS.duplicate(true))
	Variations.set_rule("story.people", Story.PEOPLE.duplicate(true))
	# Each place: its sky and horizon, the sea, what is around you (kind),
	# the light and the weather.
	Variations.set_rule("story.places", {
		"quay": {"kind": "quay", "sky": "1b1630", "horizon": "3a2f6e", "ground": "24448f"},
		"quay_snow": {"kind": "quay", "sky": "2a2640", "horizon": "5a5478", "ground": "2b3f7a", "weather": "snow", "moon": false},
		"quay_storm": {"kind": "quay", "sky": "141220", "horizon": "2a2840", "ground": "1c2f5e", "weather": "rain", "moon": false},
		"quay_fog": {"kind": "quay", "sky": "3a3650", "horizon": "6a6488", "ground": "3a4a78", "weather": "fog", "moon": false, "shore": false},
		"quay_dawn": {"kind": "quay", "sky": "7b4fe0", "horizon": "f6b93b", "ground": "2f6bea", "light": "dawn", "moon": false},
		"quay_dawn_rain": {"kind": "quay", "sky": "4a3f7a", "horizon": "c98a6b", "ground": "2b4f8a", "light": "dawn", "weather": "rain", "moon": false},
		"quay_spring": {"kind": "quay", "sky": "1f2a5e", "horizon": "7b4fe0", "ground": "2f6bea", "light": "spring"},
		"deck": {"kind": "deck", "sky": "17141f", "horizon": "2c2447", "ground": "24448f"},
		"deck_snow": {"kind": "deck", "sky": "2a2640", "horizon": "5a5478", "ground": "2b3f7a", "weather": "snow", "moon": false},
		"deck_storm": {"kind": "deck", "sky": "100e1a", "horizon": "24223a", "ground": "162650", "weather": "rain", "moon": false},
		"deck_fog": {"kind": "deck", "sky": "3a3650", "horizon": "6a6488", "ground": "3a4a78", "weather": "fog", "moon": false, "shore": false},
		"deck_fog_lift": {"kind": "deck", "sky": "2c2850", "horizon": "6a6488", "ground": "2f4a88", "weather": "fog_lift"},
		"deck_dawn": {"kind": "deck", "sky": "5a3fb0", "horizon": "f6b93b", "ground": "2f6bea", "light": "dawn", "moon": false},
		"deck_spring": {"kind": "deck", "sky": "1f2a5e", "horizon": "7b4fe0", "ground": "2f6bea", "light": "spring"},
		"saloon": {"kind": "saloon", "sky": "17141f", "horizon": "2c2447", "ground": "24448f"},
		"saloon_storm": {"kind": "saloon", "sky": "100e1a", "horizon": "24223a", "ground": "162650", "moon": false},
		"wheelhouse": {"kind": "wheelhouse", "sky": "17141f", "horizon": "2c2447", "ground": "24448f"},
		"wheelhouse_clock": {"kind": "wheelhouse", "sky": "1f2a5e", "horizon": "7b4fe0", "ground": "2f6bea", "clock": true},
		"engine": {"kind": "engine", "sky": "17141f", "ground": "17141f", "shore": false, "moon": false},
		"harbour": {"kind": "workshop", "wall": "1f4a44", "floor": "3a3424", "sky": "3a3650", "horizon": "6a6488", "ground": "2f4a88", "light": "dawn", "moon": false},
		"workshop": {"kind": "workshop", "sky": "5a3fb0", "horizon": "f6b93b", "ground": "2f6bea", "light": "dawn", "moon": false},
		"dawn": {"kind": "deck", "sky": "7b4fe0", "horizon": "f6b93b", "ground": "872849", "light": "dawn", "moon": false},
	})
	Variations.set_rule("colours", {"box": "2c2447", "ink": "f0ecfa", "choice": "2f6bea", "teller": "f0ecfa"})
	Variations.save_part("night-ferry", func() -> Variant: return stage.save_value() if stage else null)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			stage = Stage.new()
			layer.add_child(stage)
			Variations.emit_event("world.ready", {"stage": stage}))
