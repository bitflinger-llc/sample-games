extends Node
## Slabwise: a whole game from one input. A slab slides over the tower, a tap
## or a key stops it, and only the part over the tower stays. Every number and
## colour is a rule, and so is the whole town of towers to build.

const Yard := preload("yard.gd")
const Towers := preload("towers.gd")

var world: Node3D


func _ready() -> void:
	Variations.set_rule("slab.size", [4.0, 0.6, 4.0])
	Variations.set_rule("slab.speed", 6.0)
	Variations.set_rule("slab.quicken", 0.25)
	Variations.set_rule("slab.snap", 0.12)
	Variations.set_rule("colours", ["e3386b", "f6b93b", "12a87e", "2ee6c5", "2f6bea", "7b4fe0"])
	Variations.set_rule("town", Towers.town())
	Variations.set_rule("offers", Towers.offers())
	Variations.set_rule("twists", {})
	Variations.set_rule("look.calm", false)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _build() -> void:
	world = Node3D.new()
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	var yard := Yard.new()
	yard.world = world
	yard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(yard)
	Variations.emit_event("world.ready", {"world": world})
