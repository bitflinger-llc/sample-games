extends RefCounted
## The Lantern Festival, as data for Slabwise's `town` rule: nine towers where
## perfect landings are what lights the night. What a storey's `flame`, `asks`,
## `programme`, `ledges`, `two` and `fuse` mean is in lights.gd.

const Lights := preload("lights.gd")
const Show := preload("show.gd")


static func open() -> void:
	Variations.set_rule("town", town())
	var twists: Dictionary = Variations.rule("twists", {}).duplicate()
	twists.merge({"lanterns": Lights.Lanterns, "flame": Lights.Flame, "asks": Lights.Asks, "rockets": Lights.Rockets, "ledges": Lights.Ledges, "dark": Lights.Dark, "two": Lights.TwoFlames, "fuse": Lights.Fuse}, true)
	Variations.set_rule("twists", twists)


static func town() -> Dictionary:
	return {
		"id": "slabwise-sparks", "game": "Slabwise Sparks", "title": "The Lantern Festival", "start": "Light the first lantern", "place": "festival",
		"streets": [{"name": "Lamplighter Lane", "towers": 3}, {"name": "Ember Street", "towers": 3}, {"name": "The Harbour Wall", "towers": 3}],
		"ending": ["Every lantern is lit", "Nine towers stand in light. Now for the show: every perfect landing you made goes up again, in its own colour, as high as its row was long."],
		"show": Show, "towers": towers(),
	}


static func towers() -> Array:
	return [
		{"id": "flame", "name": "The First Flame", "base": [4.0, 4.0], "twists": ["lanterns", "flame"],
			"order": "Carry the flame to the top. A perfect landing fills it. Any other landing burns it down: after three it goes out, and near the top after two.",
			"tip": "When it burns low, wait for a slab you are sure of.",
			"storeys": [
				{"n": 10, "speed": 4.2, "marks": true, "flame": 3, "say": "Feed the flame with a perfect"},
				{"n": 11, "speed": 4.6, "jitter": 0.12, "flame": 3, "say": "Keep it burning"},
				{"n": 11, "speed": 5.0, "jitter": 0.14, "flame": 2, "say": "Windier here: it burns faster"}],
			"stars": [{"is": "kept", "text": "The flame never goes out"}, {"is": "perfects", "n": 20, "text": "20 perfects"}]},
		{"id": "asks", "name": "The Paper Row", "base": [4.0, 4.0], "twists": ["lanterns", "asks"],
			"order": "Each slab changes colour every time it turns. Land it in the colour the row asks for, and a lantern lights. A perfect lights two.",
			"tip": "You can let it go by until the colour is right, but every pass is quicker.",
			"storeys": [
				{"n": 10, "speed": 4.4, "asks": [0, 3], "lanterns": 10, "say": "Watch the colour, then the place"},
				{"n": 11, "speed": 4.6, "jitter": 0.1, "asks": [1, 4, 0], "lanterns": 13, "say": "Three colours now"},
				{"n": 11, "speed": 4.8, "from": "any", "asks": [5, 1, 3], "lanterns": 14, "say": "And from every side"}],
			"stars": [{"is": "lanterns", "n": 48, "text": "Light 48 lanterns"}, {"is": "clean", "text": "No slab lost, in one go"}]},
		{"id": "rockets", "name": "Rocket Yard", "base": [4.0, 4.0], "twists": ["lanterns", "rockets"],
			"order": "Perfects in a row charge a rocket. Press Launch to send it up, or hold on for a bigger one. A landing that isn't perfect wastes the charge.",
			"tip": "The programme lists the sizes the crowd wants. A bigger rocket can stand in for a smaller.",
			"storeys": [
				{"n": 11, "speed": 4.4, "jitter": 0.1, "programme": [1, 1, 2], "say": "Two small ones and a middling one"},
				{"n": 12, "speed": 4.8, "jitter": 0.12, "programme": [1, 2, 2], "say": "The crowd wants more"},
				{"n": 13, "speed": 5.0, "jitter": 0.14, "programme": [1, 2, 3], "say": "Now a big one to finish"}],
			"stars": [{"is": "rocket", "n": 4, "text": "Launch a rocket of four"}, {"is": "clean", "text": "No slab lost, in one go"}]},

		{"id": "ledges", "name": "The Ledge Lights", "base": [4.4, 4.4], "twists": ["ledges"],
			"order": "Sparks fall. A perfect lights every ledge in the last six slabs, but a ledge is only there where a slab was cut by 0.3 m or more.",
			"tip": "So miss a little on purpose, then land one perfectly. Not too often: the tower gets narrow.",
			"storeys": [
				{"n": 11, "speed": 4.4, "jitter": 0.24, "ledges": 2, "say": "Cut a ledge, then light it"},
				{"n": 12, "speed": 4.8, "jitter": 0.28, "ledges": 3, "say": "Three ledges here"},
				{"n": 12, "speed": 5.0, "jitter": 0.28, "ledges": 3, "say": "And three more near the top"}],
			"stars": [{"is": "wide", "n": 2.4, "text": "Finish 2.4 m wide"}, {"is": "ledges", "n": 11, "text": "Light 11 ledges"}]},
		{"id": "dark", "name": "The Dark Tower", "base": [4.0, 4.0], "twists": ["lanterns", "dark"],
			"order": "No lamps here. Your own sparks are the only light, and they fade with every landing until the next perfect.",
			"tip": "Even in the dark you can see the edges.",
			"storeys": [
				{"n": 11, "speed": 4.4, "jitter": 0.24, "say": "A perfect lights the way"},
				{"n": 12, "speed": 4.6, "jitter": 0.24, "kinds": ["stone", "stone", "stone", "lintel"], "say": "Two pegs to cover, every fourth slab"},
				{"n": 12, "speed": 4.8, "from": "any", "motion": ["steady", "linger"], "motion_any": true, "say": "Listen to the wind and look for edges"}],
			"stars": [{"is": "dark", "n": 2, "text": "Land two at most in full darkness"}, {"is": "row", "n": 6, "text": "Six perfects in a row"}]},
		{"id": "two", "name": "Two Flames", "base": [4.0, 4.0], "twists": ["lanterns", "two"],
			"order": "Two flames, red and green, and both burn down with every landing. A slab feeds the flame of its own colour, and it changes colour each time it turns.",
			"tip": "A perfect fills a flame right up. Feed the one that needs it most.",
			"storeys": [
				{"n": 11, "speed": 4.4, "jitter": 0.1, "two": 5, "say": "Red feeds red, green feeds green"},
				{"n": 12, "speed": 4.8, "jitter": 0.12, "two": 5, "say": "Which one needs it more?"},
				{"n": 11, "speed": 5.0, "from": "any", "two": 5, "say": "Keep both alive to the top"}],
			"stars": [{"is": "kept", "text": "Neither flame goes out"}, {"is": "perfects", "n": 21, "text": "21 perfects"}]},

		{"id": "dragon", "name": "The Paper Dragon", "base": [4.0, 4.0], "twists": ["lanterns"],
			"order": "The dragon's back curves, and it never lies still. Follow the outline while it moves.",
			"tip": "It swings one way, then the other. Meet it on the way back.",
			"storeys": [
				{"n": 11, "speed": 4.4, "marks": true, "steps": [[0.4, 0.0], [0.4, 0.0], [0.0, 0.4], [-0.4, 0.0], [-0.4, 0.0], [0.0, -0.4]], "wind": {"every": 3.2, "gust": 3.2, "lean": 0.5}, "say": "It is breathing"},
				{"n": 12, "speed": 4.6, "marks": true, "jitter": 0.18, "steps": [[0.6, 0.0], [0.0, -0.6], [0.6, 0.0], [0.0, 0.6], [-0.6, 0.0], [-0.6, 0.0]], "wind": {"every": 2.8, "gust": 2.8, "lean": 0.7}, "say": "It is waking up"},
				{"n": 11, "speed": 4.8, "marks": true, "jitter": 0.18, "steps": [[-0.5, 0.0], [0.5, 0.0], [0.0, 0.5], [0.0, -0.5]], "wind": {"every": 2.6, "gust": 2.6, "lean": 0.9}, "need": {"rows": 1}, "say": "Three in a row for the head"}],
			"stars": [{"is": "perfects", "n": 21, "text": "21 perfects"}, {"is": "wide", "n": 2.6, "text": "Finish 2.6 m wide"}]},
		{"id": "fuse", "name": "The Long Fuse", "base": [4.0, 4.0], "twists": ["lanterns", "fuse"],
			"order": "A fuse is lit at the foot, and it climbs as you build. Stay above it. Every perfect sets it back.",
			"tip": "There is no time to wait for a second pass here, unless you have won some.",
			"storeys": [
				{"n": 12, "speed": 4.8, "jitter": 0.1, "fuse": 0.34, "say": "The fuse is lit. Climb!"},
				{"n": 13, "speed": 5.2, "jitter": 0.12, "fuse": 0.4, "say": "It burns faster"},
				{"n": 13, "speed": 5.6, "from": "turns", "jitter": 0.12, "fuse": 0.44, "say": "Faster still. Don't look down"}],
			"stars": [{"is": "ahead", "n": 9, "text": "Finish nine slabs ahead of it"}, {"is": "clean", "text": "No slab lost, in one go"}]},
		{"id": "finale", "name": "The Great Lantern", "base": [4.2, 4.2], "lives": 4, "hands": 1, "twists": ["flame", "asks", "rockets", "fuse", "lanterns"],
			"order": "The last and tallest. Carry a flame, light the row, fill the programme, then race the fuse to the top.",
			"tip": "A new storey, a new rule: read the line under the count.",
			"storeys": [
				{"n": 10, "speed": 4.6, "jitter": 0.12, "flame": 2, "say": "Carry the flame"},
				{"n": 10, "speed": 4.6, "asks": [0, 3, 4], "lanterns": 11, "say": "Light the paper row"},
				{"n": 12, "speed": 4.8, "jitter": 0.12, "programme": [1, 1, 3], "say": "The programme: two small, one big"},
				{"n": 12, "speed": 5.2, "jitter": 0.12, "fuse": 0.4, "say": "And the fuse. Run!"}],
			"stars": [{"is": "row", "n": 7, "text": "Seven perfects in a row"}, {"is": "onego", "text": "In one go"}]},
	]
