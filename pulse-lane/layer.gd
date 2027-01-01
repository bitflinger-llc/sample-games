extends Node
## Pulse Lane: a rhythm runner root. A layer cannot ship a sound file, so the
## music is made in code, sample by sample, from the same chart that lays out
## the notes. A child can add charts or lanes, or change the Classic chart with
## the old `song.*` rules.

const Lane := preload("res://layers/pulse-lane/lane.gd")
const Charts := preload("res://layers/pulse-lane/charts.gd")

## The Classic chart: one entry a beat, 0 open, 1 a block, 2 a bar.
const TRACK := [
	0, 0, 0, 0, 1, 0, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0,
	2, 0, 1, 0, 2, 0, 1, 0, 1, 1, 0, 2, 0, 1, 0, 0,
	1, 0, 1, 1, 0, 2, 2, 0, 1, 0, 1, 0, 1, 1, 1, 0,
	2, 0, 1, 2, 0, 1, 1, 0, 1, 0, 2, 0, 1, 1, 1, 1,
]
const NOTES := [57, 0, 60, 64, 62, 0, 60, 57, 55, 0, 59, 62, 60, 59, 57, 0]


func _ready() -> void:
	Variations.set_rule("title", "Pulse Lane")
	Variations.set_rule("charts", Charts.ALL.duplicate(true))
	Variations.set_rule("lanes", Charts.LANES.duplicate(true))
	Variations.set_rule("song.bpm", 112.0)
	Variations.set_rule("song.track", TRACK)
	Variations.set_rule("song.notes", NOTES)
	Variations.set_rule("song.volume", 0.5)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			var layer := CanvasLayer.new()
			add_child(layer)
			var lane := Lane.new()
			lane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(lane)
			Variations.emit_event("world.ready", {"lane": lane}))
