extends Node
## Looproom: a music toy root. The rows, their voices and the loop it starts
## with are rules, so a game built on this one is a new instrument. The voices
## themselves are functions in a rule, so a child can add a new sound. The
## projects, small things to try, are a rule too.

const Desk := preload("desk.gd")
const Projects := preload("projects.gd")


func _ready() -> void:
	Variations.set_rule("steps", 16)
	Variations.set_rule("bpm", 104.0)
	Variations.set_rule("rows", [
		{"name": "A", "voice": "bell", "note": 81, "colour": "f6b93b"},
		{"name": "G", "voice": "bell", "note": 79, "colour": "f6b93b"},
		{"name": "E", "voice": "bell", "note": 76, "colour": "12a87e"},
		{"name": "D", "voice": "pluck", "note": 62, "colour": "e3386b"},
		{"name": "C", "voice": "pluck", "note": 60, "colour": "e3386b"},
		{"name": "A", "voice": "pluck", "note": 57, "colour": "7b4fe0"},
		{"name": "Tick", "voice": "tick", "colour": "f0ecfa"},
		{"name": "Kick", "voice": "kick", "colour": "2f6bea"},
	])
	Variations.set_rule("pattern", [
		"....x.......x...",
		"x.........x.....",
		"......x.......x.",
		"........x.......",
		"x.....x.........",
		"............x...",
		"..x...x...x...x.",
		"x...x...x...x...",
	])
	# Each voice is a function: handed the seconds since the note began and
	# the note's pitch in hertz, it answers with the sound at that moment,
	# from -1 to 1. The band asks it 22050 times for each second of a note,
	# once, then keeps the answers and plays them again.
	Variations.set_rule("voices", {
		"bell": func(t: float, hertz: float) -> float:
			return (sin(TAU * hertz * t) + 0.3 * sin(TAU * hertz * 2.0 * t)) * exp(-t * 11.0) * 0.3,
		"pluck": func(t: float, hertz: float) -> float:
			# A triangle wave, which sounds softer and hollower than a sine.
			# The quarter starts it at 0, so it doesn't begin with a click.
			return (2.0 * absf(2.0 * fposmod(t * hertz + 0.25, 1.0) - 1.0) - 1.0) * exp(-t * 9.0) * 0.4,
		"kick": func(t: float, _hertz: float) -> float:
			# A low sine that falls in pitch as it fades.
			return sin(TAU * (48.0 * t + 70.0 * (1.0 - exp(-t * 30.0)) / 30.0)) * exp(-t * 14.0) * 0.9,
		"tick": func(t: float, _hertz: float) -> float:
			# Noise that fades very fast.
			return (randf() * 2.0 - 1.0) * exp(-t * 70.0) * 0.35,
	})
	Variations.set_rule("volume", 0.5)
	# The longest a note may ring, in seconds. A row's next note cuts it off.
	Variations.set_rule("note.seconds", 0.9)
	# The notes a row can be moved to, counted up from C. These five sound
	# well together whatever you do.
	Variations.set_rule("scale", [0, 2, 4, 7, 9])
	# A dial turns one of the game's rules while it plays. Looproom has none
	# of its own; a child that makes a voice with settings can offer them.
	Variations.set_rule("dials", [])
	Variations.set_rule("projects", Projects.LIST)
	Variations.set_rule("title", "Looproom")
	Variations.set_rule("title.line", "Tap squares to make a loop. Turn loops into a song.")
	Variations.set_rule("help", [
		"Tap a square to put a note there, and again to take it away. Drag to paint a line of them. Time runs left to right, and each number above is a beat.",
		"Touch changes how hard the next notes are played: soft is a small square, loud has a frame.",
		"Tap a row's name to give it another instrument, pitch or volume, or to hear it alone.",
		"A, B, C and D are four patterns. Build song puts them in order. Loop plays one pattern, Song plays them all.",
		"Everything can be undone, Clear too. Your tunes save themselves, on the Shelf.",
		"Keys: Space plays and pauses, S stops, arrows and Enter place notes, R opens the row, 1 to 4 pick a pattern, minus and plus change the speed, P the touch, Z undoes, Y redoes, C clears, G opens the goals, H hears and K checks a hidden tune, Escape opens More and closes pages.",
	])
	Variations.set_rule("colours", {"back": "17141f", "cell": "211b33", "beat": "2c2447", "ink": "f0ecfa", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var desk := Desk.new()
			desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(desk)
			Variations.emit_event("world.ready", {"desk": desk}))
