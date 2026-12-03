extends Node
## Mossling Hollow Snowfall: the hollow in winter. The child registers its own
## `mossling`, `bush` and `glint` items, so every mossling Mossling Hollow
## hatches has ears and a scarf, every bush is a pine, and every glint is a
## shard of ice. The game itself doesn't change at all.


func _ready() -> void:
	Variations.register_item("mossling", _mossling)
	Variations.register_item("bush", _pine)
	Variations.register_item("glint", _ice)
	var colours: Dictionary = (Variations.rule("colours") as Dictionary).duplicate()
	colours.grass = "e4ecf7"
	colours.berry = "d7263d"
	Variations.set_rule("colours", colours)
	Variations.set_rule("herd.colours", ["9b8cff", "f2a65a", "6ec6ff", "ff8fab"])
	# Winter colours of the child's own: the mosslings' scarves, the pine
	# needles and the ice glints. Read each time a model is made.
	Variations.set_rule("winter.scarf", "e3386b")
	Variations.set_rule("winter.pine", "2a7a5f")
	Variations.set_rule("winter.ice", "8fd3ff")


func _mossling() -> Node3D:
	var mossling := Node3D.new()
	# Mossling Hollow colours the part named Body, so keep the name.
	var body := _part(_sphere(0.55), Color.WHITE, Vector3(0, 0.55, 0))
	body.name = "Body"
	mossling.add_child(body)
	for side in [-1.0, 1.0]:
		mossling.add_child(_part(_sphere(0.09), Color("17141f"), Vector3(0.2 * side, 0.7, 0.47)))
		# An ear: a cone tipped out to the side.
		var ear := _part(_cone(0.16, 0.4), Color("f0ecfa"), Vector3(0.3 * side, 1.12, 0))
		ear.rotation.z = -0.4 * side
		mossling.add_child(ear)
	# A scarf: a flat ring around the middle.
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.42
	scarf.outer_radius = 0.6
	mossling.add_child(_part(scarf, _colour("winter.scarf"), Vector3(0, 0.3, 0)))
	return mossling


func _pine() -> Node3D:
	var pine := Node3D.new()
	pine.add_child(_part(_cylinder(0.15, 0.6), Color("6b4a2f"), Vector3(0, 0.3, 0)))
	# Three cones, each smaller and higher. Mossling Hollow hangs the berry
	# 1.6 above the ground, so the tree stops just below it.
	for tier in 3:
		var wide := 0.95 - tier * 0.22
		pine.add_child(_part(_cone(wide, 0.7), _colour("winter.pine"), Vector3(0, 0.75 + tier * 0.3, 0)))
	return pine


func _ice() -> Node3D:
	var shard := _part(_cone(0.22, 0.8), _colour("winter.ice"), Vector3(0, 0.45, 0), 1.2)
	return shard


func _sphere(radius: float) -> SphereMesh:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	return shape


func _cone(radius: float, height: float) -> CylinderMesh:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.0
	shape.bottom_radius = radius
	shape.height = height
	return shape


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	return shape


func _part(shape: Mesh, colour: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.position = at
	return node


func _colour(rule: String) -> Color:
	return Color(str(Variations.rule(rule)))
