extends Node
## Mirrorbloom: a drawing toy root. There is nothing to win. A game built on
## this one can change the palette, the mirrors and the brushes.

const Page := preload("page.gd")


func _ready() -> void:
	Variations.set_rule("palette", ["f6b93b", "e3386b", "7b4fe0", "2ee6c5", "12a87e", "f0ecfa"])
	Variations.set_rule("mirrors", [8, 12, 4, 6])
	Variations.set_rule("flip", true)
	Variations.set_rule("brush.width", 6.0)
	# Each brush has a `name` for its button, and may have a `material` that
	# changes how its strokes look. Plain has none.
	Variations.set_rule("brushes", [{"name": "Plain"}])
	Variations.set_rule("points.most", 6000)
	Variations.set_rule("colours", {"back": "17141f", "guide": "6e58cf", "ink": "f0ecfa", "button": "4a3c96"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var page := Page.new()
			page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(page)
			Variations.emit_event("world.ready", {"page": page}))
