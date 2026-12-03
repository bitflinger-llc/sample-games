extends Node
## Sky Islands at Night, by Cy: the same islands after dark, with lanterns to
## light and a quest to light them all.

const Kit := preload("res://layers/starter-world/kit.gd")


var _lit := 0


func _ready() -> void:
	Variations.set_rule("sky.time", 22.0)
	# Where each lantern stands. Light them all to finish the quest.
	Variations.set_rule("lanterns.places", [
		Vector3(4, 0, -8), Vector3(-10, 0, 6), Vector3(0, 5, -30),
		Vector3(-6, 13, -56), Vector3(-44, 14, -50),
	])
	Variations.register_item("lantern", _lantern)
	Variations.register_zone("lantern-path", _build)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, _payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			Variations.emit_event("hud.message", {"text": "Light every lantern"})
		"lantern.lit":
			_lit += 1
			if _lit == (Variations.rule("lanterns.places") as Array).size():
				Variations.emit_event("quest.done", {"quest": "lanterns"})
				Variations.emit_event("hud.message", {"text": "The islands are lit"})


func _build() -> Node3D:
	var zone := Node3D.new()
	for at in Variations.rule("lanterns.places"):
		var lantern := Variations.make_item("lantern")
		lantern.position = at
		zone.add_child(lantern)
	return zone


func _lantern() -> Node3D:
	var lantern := Node3D.new()
	lantern.add_to_group("lantern")
	var post := CylinderMesh.new()
	post.top_radius = 0.08
	post.bottom_radius = 0.1
	post.height = 2.0
	lantern.add_child(Kit.mesh(post, Color("5e4a3a"), Vector3(0, 1.0, 0)))
	var shade := BoxMesh.new()
	shade.size = Vector3(0.6, 0.5, 0.6)
	var lamp := Kit.mesh(shade, Color("6b5a44"), Vector3(0, 2.2, 0))
	lantern.add_child(lamp)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.2, 0)
	glow.light_color = Color("ffd08a")
	glow.omni_range = 12.0
	glow.light_energy = 0.0
	lantern.add_child(glow)
	var touched := [false]
	lantern.add_child(Kit.trigger(1.6, func() -> void:
		if touched[0]:
			return
		touched[0] = true
		lamp.material_override = Kit.material(Color("ffd08a"), 0.5, 3.0)
		glow.light_energy = 2.5
		Variations.emit_event("lantern.lit", {})))
	return lantern
