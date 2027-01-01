extends RefCounted
## How each building looks: functions that return a Node3D one tile wide,
## standing at y = 0. Shapes and paints are made once and shared, so a full
## board stays light on a phone.

static var _shapes := {}
static var _paints := {}


static func paint(colour: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f" % [colour.to_html(), glow]
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = colour
		made.roughness = 0.9
		if glow > 0.0:
			made.emission_enabled = true
			made.emission = colour
			made.emission_energy_multiplier = glow
		_paints[key] = made
	return _paints[key]


static func _shape(key: String, make: Callable) -> Mesh:
	if not _shapes.has(key):
		_shapes[key] = make.call()
	return _shapes[key]


static func _part(on: Node3D, shape: Mesh, colour: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = paint(colour, glow)
	node.position = at
	on.add_child(node)
	return node


static func box(on: Node3D, size: Vector3, colour: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	return _part(on, _shape("box %s" % size, func() -> Mesh:
		var made := BoxMesh.new()
		made.size = size
		return made), colour, at, glow)


static func roof(on: Node3D, size: Vector3, colour: Color, at: Vector3) -> MeshInstance3D:
	return _part(on, _shape("roof %s" % size, func() -> Mesh:
		var made := PrismMesh.new()
		made.size = size
		return made), colour, at)


static func ball(on: Node3D, radius: float, colour: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	return _part(on, _shape("ball %.2f" % radius, func() -> Mesh:
		var made := SphereMesh.new()
		made.radius = radius
		made.height = radius * 1.9
		made.radial_segments = 10
		made.rings = 5
		return made), colour, at, glow)


static func post(on: Node3D, radius: float, height: float, colour: Color, at: Vector3, top := -1.0, glow := 0.0) -> MeshInstance3D:
	return _part(on, _shape("post %.2f %.2f %.2f" % [radius, height, top], func() -> Mesh:
		var made := CylinderMesh.new()
		made.bottom_radius = radius
		made.top_radius = radius if top < 0.0 else top
		made.height = height
		made.radial_segments = 10
		made.rings = 1
		return made), colour, at, glow)


static func tree(on: Node3D, at: Vector3, tall := 1.0, colour := Color("3f7a4c")) -> void:
	post(on, 0.09, 0.6 * tall, Color("5e4a3a"), at + Vector3(0, 0.3 * tall, 0))
	ball(on, 0.42 * tall, colour, at + Vector3(0, 0.85 * tall, 0))


const PANE := Color("ffd98a")

static func home() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.2, 0.9, 1.2), Color("c9bfff"), Vector3(0, 0.45, 0))
	roof(it, Vector3(1.45, 0.7, 1.35), Color("a8452f"), Vector3(0, 1.25, 0))
	box(it, Vector3(0.2, 0.5, 0.2), Color("8a3524"), Vector3(-0.35, 1.45, -0.3))
	box(it, Vector3(0.3, 0.5, 0.05), Color("5e4a3a"), Vector3(0.25, 0.25, 0.62))
	box(it, Vector3(0.26, 0.26, 0.05), PANE, Vector3(-0.28, 0.5, 0.62), 0.5)
	box(it, Vector3(0.05, 0.26, 0.26), PANE, Vector3(0.62, 0.5, 0.0), 0.5)
	return it


static func rowhouse() -> Node3D:
	var it := Node3D.new()
	for i in 2:
		var x := -0.42 + i * 0.84
		box(it, Vector3(0.8, 1.7, 1.3), Color("c9bfff") if i == 0 else Color("e0b8d8"), Vector3(x, 0.85, 0))
		roof(it, Vector3(0.9, 0.55, 1.4), Color("a8452f") if i == 0 else Color("7b4fe0"), Vector3(x, 1.97, 0))
		box(it, Vector3(0.24, 0.45, 0.05), Color("5e4a3a"), Vector3(x + 0.18, 0.22, 0.67))
		for y in [0.55, 1.2]:
			box(it, Vector3(0.22, 0.24, 0.05), PANE, Vector3(x - 0.16, y, 0.67), 0.5)
	for z in [-0.3, 0.3]:
		box(it, Vector3(0.05, 0.24, 0.22), PANE, Vector3(0.83, 1.2, z), 0.5)
	return it


static func farm() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.8, 0.1, 1.8), Color("6b5138"), Vector3(0, 0.05, 0))
	for row in 5:
		box(it, Vector3(1.6, 0.22, 0.16), Color("5f9a4a") if row % 2 == 0 else Color("b59a2e"), Vector3(0, 0.2, -0.7 + row * 0.35))
	return it


static func glasshouse() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.7, 0.16, 1.5), Color("6b5138"), Vector3(0, 0.08, 0))
	box(it, Vector3(1.5, 0.7, 1.3), Color("7fe3d0"), Vector3(0, 0.5, 0), 0.25)
	roof(it, Vector3(1.6, 0.5, 1.4), Color("aef2e4"), Vector3(0, 1.1, 0))
	for x in [-0.5, 0.0, 0.5]:
		box(it, Vector3(0.06, 0.72, 1.34), Color("f0ecfa"), Vector3(x, 0.5, 0))
	return it


static func shop() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.4, 1.5, 1.2), Color("3f6fb0"), Vector3(0, 0.75, 0))
	for i in 4:
		box(it, Vector3(0.4, 0.12, 0.6), Color("c79a1e") if i % 2 == 0 else Color("f0ecfa"), Vector3(-0.6 + i * 0.4, 0.95, 0.8))
	box(it, Vector3(0.9, 0.5, 0.05), PANE, Vector3(0, 0.5, 0.62), 0.4)
	box(it, Vector3(0.5, 0.3, 0.5), Color("8f8672"), Vector3(0.3, 1.65, -0.2))
	return it


static func emporium() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.6, 1.3, 1.4), Color("2f6bea"), Vector3(0, 0.65, 0))
	box(it, Vector3(1.2, 0.8, 1.0), Color("3f6fb0"), Vector3(0, 1.7, 0))
	ball(it, 0.42, Color("f6b93b"), Vector3(0, 2.15, 0), 0.3)
	for i in 4:
		box(it, Vector3(0.42, 0.12, 0.4), Color("e3386b") if i % 2 == 0 else Color("f0ecfa"), Vector3(-0.63 + i * 0.42, 0.95, 0.8))
		box(it, Vector3(0.24, 0.45, 0.05), PANE, Vector3(-0.6 + i * 0.4, 0.45, 0.72), 0.4)
	return it


static func park() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.8, 0.1, 1.8), Color("6fa85a"), Vector3(0, 0.05, 0))
	box(it, Vector3(1.8, 0.04, 0.26), Color("d8c9a0"), Vector3(0, 0.1, 0.0))
	tree(it, Vector3(-0.45, 0, -0.45))
	tree(it, Vector3(0.45, 0, -0.5), 0.8, Color("12a87e"))
	for i in 4:
		ball(it, 0.1, [Color("e3386b"), Color("f6b93b"), Color("c9bfff"), Color("e3386b")][i], Vector3(-0.6 + i * 0.4, 0.16, 0.55))
	return it


static func storehouse() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.3, 1.1, 1.3), Color("9a3b2e"), Vector3(0, 0.55, 0))
	roof(it, Vector3(1.5, 0.6, 1.4), Color("d8c9a0"), Vector3(0, 1.4, 0))
	box(it, Vector3(0.55, 0.7, 0.05), Color("f0ecfa"), Vector3(0, 0.35, 0.67))
	post(it, 0.26, 1.7, Color("cfc6e8"), Vector3(0.62, 0.85, -0.45))
	ball(it, 0.27, Color("a8452f"), Vector3(0.62, 1.7, -0.45))
	return it


static func workshop() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.6, 1.0, 1.4), Color("6a5f8f"), Vector3(0, 0.5, 0))
	for i in 3:
		roof(it, Vector3(0.5, 0.35, 1.4), Color("4a3c66"), Vector3(-0.52 + i * 0.52, 1.17, 0))
	post(it, 0.16, 1.5, Color("a8452f"), Vector3(0.55, 1.3, -0.45), 0.12)
	ball(it, 0.14, Color("f6b93b"), Vector3(0.55, 2.1, -0.45), 0.8)
	for x in [-0.45, 0.05]:
		box(it, Vector3(0.36, 0.3, 0.05), PANE, Vector3(x, 0.5, 0.72), 0.5)
	return it


static func market() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.8, 0.08, 1.8), Color("8f8672"), Vector3(0, 0.04, 0))
	for i in 3:
		var at := [Vector3(-0.45, 0, -0.4), Vector3(0.45, 0, -0.3), Vector3(0.0, 0, 0.5)][i] as Vector3
		box(it, Vector3(0.7, 0.35, 0.45), Color("5e4a3a"), at + Vector3(0, 0.25, 0))
		roof(it, Vector3(0.85, 0.3, 0.65), [Color("e3386b"), Color("2ee6c5"), Color("f6b93b")][i], at + Vector3(0, 0.95, 0))
		box(it, Vector3(0.06, 0.8, 0.06), Color("f0ecfa"), at + Vector3(-0.34, 0.4, 0.2))
		box(it, Vector3(0.06, 0.8, 0.06), Color("f0ecfa"), at + Vector3(0.34, 0.4, 0.2))
	return it


static func fountain() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.8, 0.08, 1.8), Color("9a93b8"), Vector3(0, 0.04, 0))
	post(it, 0.72, 0.28, Color("cfc6e8"), Vector3(0, 0.2, 0))
	post(it, 0.6, 0.3, Color("2ee6c5"), Vector3(0, 0.22, 0), -1.0, 0.4)
	post(it, 0.12, 0.9, Color("cfc6e8"), Vector3(0, 0.6, 0))
	post(it, 0.34, 0.12, Color("cfc6e8"), Vector3(0, 0.95, 0))
	ball(it, 0.2, Color("aef2e4"), Vector3(0, 1.14, 0), 0.6)
	return it


static func bandstand() -> Node3D:
	var it := Node3D.new()
	post(it, 0.85, 0.3, Color("c9bfff"), Vector3(0, 0.15, 0))
	for i in 6:
		var way := Vector2.from_angle(TAU * i / 6.0) * 0.68
		post(it, 0.05, 1.0, Color("f0ecfa"), Vector3(way.x, 0.8, way.y))
	post(it, 0.95, 0.5, Color("e3386b"), Vector3(0, 1.5, 0), 0.08)
	ball(it, 0.12, Color("f6b93b"), Vector3(0, 1.8, 0), 0.8)
	return it


static func fishery() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(1.8, 0.14, 1.8), Color("7a5f45"), Vector3(0, 0.07, 0))
	box(it, Vector3(0.9, 0.8, 0.9), Color("2ea69a"), Vector3(-0.35, 0.54, -0.35))
	roof(it, Vector3(1.1, 0.5, 1.05), Color("35506e"), Vector3(-0.35, 1.18, -0.35))
	post(it, 0.05, 1.3, Color("5e4a3a"), Vector3(0.6, 0.75, 0.45))
	roof(it, Vector3(0.6, 0.7, 0.05), Color("f0ecfa"), Vector3(0.5, 1.05, 0.45))
	for i in 3:
		box(it, Vector3(0.3, 0.2, 0.3), Color("c79a1e"), Vector3(-0.6 + i * 0.4, 0.24, 0.6))
	return it


static func lantern() -> Node3D:
	var it := Node3D.new()
	box(it, Vector3(0.9, 0.1, 0.9), Color("8f8672"), Vector3(0, 0.05, 0))
	post(it, 0.08, 1.5, Color("4a3c66"), Vector3(0, 0.8, 0))
	box(it, Vector3(0.7, 0.07, 0.07), Color("4a3c66"), Vector3(0, 1.5, 0))
	for at in [Vector3(-0.32, 1.3, 0), Vector3(0.32, 1.3, 0), Vector3(0, 1.72, 0)]:
		ball(it, 0.17, Color("ffc65c"), at, 1.6)
	return it


static func trees() -> Node3D:
	var it := Node3D.new()
	tree(it, Vector3(-0.45, 0, -0.35), 1.1)
	tree(it, Vector3(0.45, 0, -0.1), 0.95, Color("2f6b52"))
	tree(it, Vector3(-0.1, 0, 0.5), 0.8, Color("12a87e"))
	return it


static func rock() -> Node3D:
	var it := Node3D.new()
	post(it, 0.8, 0.9, Color("6a5f8f"), Vector3(-0.1, 0.45, 0), 0.35)
	post(it, 0.45, 0.6, Color("8379a8"), Vector3(0.5, 0.3, 0.45), 0.15)
	return it
