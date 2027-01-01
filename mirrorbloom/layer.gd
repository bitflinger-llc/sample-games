extends Node
## Mirrorbloom: a drawing toy root. There is nothing to win. A game built on
## this one can change the palettes, the papers, the mirrors, the brushes and
## the projects.

const Page := preload("page.gd")
const Projects := preload("projects.gd")


func _ready() -> void:
	Variations.set_rule("palette", ["f6b93b", "e3386b", "7b4fe0", "2ee6c5", "12a87e", "f0ecfa"])
	Variations.set_rule("palettes", [
		{"name": "Garden", "colours": ["f7d08a", "e87ea1", "b5e48c", "52b69a", "1a759f", "fff4e0"]},
		{"name": "Embers", "colours": ["ffba08", "faa307", "f48c06", "dc2f02", "9d0208", "ffe8d6"]},
		{"name": "Sea", "colours": ["caf0f8", "90e0ef", "00b4d8", "0077b6", "ffd166", "ef476f"]},
		{"name": "Ink pots", "colours": ["1d3557", "457b9d", "a8323e", "2d6a4f", "6d597a", "2b2d42"]},
	])
	Variations.set_rule("papers", ["0b2036", "2b0f26", "10281f", "f6efe0", "dfe7ec"])
	Variations.set_rule("mirrors", [8, 12, 4, 6])
	Variations.set_rule("flip", true)
	Variations.set_rule("brush.width", 6.0)
	# Each brush has a `name`, and may have a `material` that changes how its
	# strokes look. The rest say how a stroke is shaped; Plain has none.
	Variations.set_rule("brushes", [
		{"name": "Plain", "about": "A line as wide as you ask."},
		{"name": "Ink", "taper": 0.92, "about": "Thin at both ends."},
		{"name": "Dots", "stamp": "dot", "gap": 2.3, "about": "Beads on a string."},
		{"name": "Leaves", "stamp": "leaf", "gap": 2.4, "about": "Left and right along the line."},
		{"name": "Glow", "soft": 1.0, "alpha": 0.6, "about": "Soft light. Best bold."},
		{"name": "Glass", "fill": true, "alpha": 0.55, "about": "Draw round a shape to fill it."},
		{"name": "Rubber", "paper": true, "about": "Paints with the paper."},
	])
	Variations.set_rule("points.most", 6000)
	Variations.set_rule("colours", {"back": "17141f", "guide": "6e58cf", "ink": "f0ecfa", "button": "4a3c96"})
	# A dial turns one of the game's rules while you paint. Mirrorbloom has
	# none of its own; a child whose brush has settings can offer them.
	Variations.set_rule("dials", [])
	Variations.set_rule("projects", Projects.LIST)
	Variations.set_rule("title", "Mirrorbloom")
	Variations.set_rule("title.line", "Paint one stroke, and the mirrors paint the rest.")
	Variations.set_rule("help", [
		"Drag on the page to paint. Every stroke is mirrored round the middle. Mirrors changes how many times, for the strokes that come next.",
		"What you paint last lies on top. Brush, Width and the colours change the next stroke, never the ones before.",
		"Undo takes back one stroke at a time, and Clear too. Undo while your finger is still down gives up that stroke.",
		"Colours has more sets of colours, and the paper. Just look puts the buttons away. Watch paints the picture again from the start.",
		"Your pictures save themselves, in the Gallery.",
		"Keys: 1 to 6 pick a colour, B a brush, W a width, M the mirrors. Z undoes, Y redoes, C clears, P watches, L puts the buttons away, G opens the goals, Escape opens More and closes pages.",
	])
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var page := Page.new()
			page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(page)
			Variations.emit_event("world.ready", {"page": page}))
