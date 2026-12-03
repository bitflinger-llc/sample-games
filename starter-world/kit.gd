extends RefCounted
## Building blocks any layer may use. A parent's files are sealed, not secret:
## a child can load this script, it just cannot replace it.

## The Jewel Box world: emerald ground, amethyst stone, ink wood.
const GRASS := Color("14a07a")
const ROCK := Color("3b2f6e")
const STONE := Color("6e58cf")
const LEAVES := Color("12a87e")
const WOOD := Color("2c2447")


static func material(color: Color, roughness := 0.85, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


static func mesh(shape: Mesh, color: Color, at := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material(color, 0.85, emission)
	node.position = at
	return node


## A solid box whose top face is at `at.y`.
static func box(size: Vector3, color: Color, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at - Vector3(0, size.y / 2.0, 0)
	var m := BoxMesh.new()
	m.size = size
	body.add_child(mesh(m, color))
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body


## A round island with grass on top and rock underneath. Its top is at `at.y`.
static func island(radius: float, at: Vector3, grass := GRASS, rock := ROCK) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	var top := CylinderMesh.new()
	top.top_radius = radius
	top.bottom_radius = radius
	top.height = 1.2
	top.radial_segments = 48
	body.add_child(mesh(top, grass, Vector3(0, -0.6, 0)))
	var under := CylinderMesh.new()
	under.top_radius = radius * 0.94
	under.bottom_radius = radius * 0.25
	under.height = radius * 0.9
	under.radial_segments = 24
	body.add_child(mesh(under, rock, Vector3(0, -1.2 - radius * 0.45, 0)))
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 1.2
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, -0.6, 0)
	body.add_child(collider)
	return body


static func tree(at: Vector3, leaves := LEAVES) -> Node3D:
	var node := Node3D.new()
	node.position = at
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.3
	trunk.height = 2.4
	node.add_child(mesh(trunk, WOOD, Vector3(0, 1.2, 0)))
	var crown := SphereMesh.new()
	crown.radius = 1.5
	crown.height = 2.8
	node.add_child(mesh(crown, leaves, Vector3(0, 3.2, 0)))
	return node


## A gem on a post that lights the ground round it. `at` is its foot.
static func lamp(at: Vector3, colour: Color, reach := 14.0) -> Node3D:
	var node := Node3D.new()
	node.position = at
	var post := CylinderMesh.new()
	post.top_radius = 0.07
	post.bottom_radius = 0.1
	post.height = 2.2
	node.add_child(mesh(post, WOOD, Vector3(0, 1.1, 0)))
	var gem := PrismMesh.new()
	gem.size = Vector3(0.55, 0.7, 0.55)
	node.add_child(mesh(gem, colour, Vector3(0, 2.75, 0), 2.5))
	var under := mesh(gem, colour, Vector3(0, 2.3, 0), 2.5)
	under.scale = Vector3(1, -0.45, 1)
	node.add_child(under)
	var light := Jewel.new_lamp_light(colour, reach)
	light.position = Vector3(0, 2.6, 0)
	node.add_child(light)
	return node


## An area that calls `on_touch` once when the player walks into it.
static func trigger(radius: float, on_touch: Callable) -> Area3D:
	var area := Area3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	var collider := CollisionShape3D.new()
	collider.shape = shape
	area.add_child(collider)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			on_touch.call())
	return area
