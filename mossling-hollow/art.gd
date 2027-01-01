extends RefCounted
## The hollow's models, cut from flat facets. Each one is a single mesh with
## its colours in the corners, and they all share one material, so a full
## ranch is a few dozen draws on a phone.

static var _material: StandardMaterial3D
static var _kept := {}
## The leaf colour the next bush should have, or "" for the rule's.
static var leaf_now := ""


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 1.0
		_material.metallic_specular = 0.0
	return _material


## Builds a mesh a piece at a time.
class Maker:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var rng := RandomNumberGenerator.new()

	func _init(seed_ := 1) -> void:
		rng.seed = seed_

	func face(a: Vector3, b: Vector3, c: Vector3, colour: Color, vary := 0.05) -> void:
		var normal := (c - a).cross(b - a)
		if normal.length_squared() < 1e-9:
			return
		var shade := colour.lightened(rng.randf() * vary) if rng.randf() < 0.5 else colour.darkened(rng.randf() * vary)
		for p in [a, b, c]:
			points.append(p)
			normals.append(normal.normalized())
			colours.append(shade)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, vary := 0.05) -> void:
		face(a, b, c, colour, vary)
		face(a, c, d, colour, vary)

	## A stack of rings, each [height, radius, colour]. `squash` makes the
	## rings oval, `rough` moves each corner a little, `lean` tips the top.
	func rings(at: Vector3, list: Array, sides := 8, squash := Vector2.ONE, rough := 0.0, lean := Vector3.ZERO) -> void:
		var rows := []
		for i in list.size():
			var row := []
			var along := float(i) / maxf(list.size() - 1, 1.0)
			for s in sides:
				var angle := TAU * (s + 0.5 * (i % 2)) / sides
				var wide: float = list[i][1] * (1.0 + rng.randf_range(-rough, rough))
				row.append(at + lean * along + Vector3(cos(angle) * wide * squash.x, list[i][0] + rng.randf_range(-rough, rough) * list[i][1] * 0.5, sin(angle) * wide * squash.y))
			rows.append(row)
		for i in rows.size() - 1:
			for s in sides:
				var n := (s + 1) % sides
				var low: Array = rows[i]
				var high: Array = rows[i + 1]
				if i % 2 == 0:
					face(low[s], low[n], high[s], list[i][2])
					face(low[n], high[n], high[s], list[i][2])
				else:
					face(low[s], low[n], high[n], list[i][2])
					face(low[s], high[n], high[s], list[i][2])

	func ball(at: Vector3, size: Vector3, colour: Color, sides := 8, rough := 0.0) -> void:
		var list := []
		for i in 6:
			var angle := -PI / 2 + PI * i / 5.0
			list.append([sin(angle) * size.y, maxf(cos(angle), 0.001) * size.x, colour])
		rings(at, list, sides, Vector2(1.0, size.z / size.x), rough)

	func cone(at: Vector3, wide: float, tall: float, colour: Color, sides := 7, lean := Vector3.ZERO, rough := 0.0) -> void:
		rings(at, [[0.0, 0.001, colour.darkened(0.3)], [0.0, wide, colour], [tall, 0.001, colour]], sides, Vector2.ONE, rough, lean)

	func post(at: Vector3, low: float, high: float, tall: float, colour: Color, sides := 6, lean := Vector3.ZERO) -> void:
		rings(at, [[0.0, low, colour], [tall, high, colour], [tall, 0.001, colour.lightened(0.12)]], sides, Vector2.ONE, 0.0, lean)

	func box(at: Vector3, size: Vector3, colour: Color, turn := 0.0) -> void:
		var h := size / 2.0
		var c := []
		for y in [-h.y, h.y]:
			for p in [Vector2(-h.x, -h.z), Vector2(h.x, -h.z), Vector2(h.x, h.z), Vector2(-h.x, h.z)]:
				c.append(at + Vector3(p.x, y, p.y).rotated(Vector3.UP, turn))
		quad(c[4], c[5], c[6], c[7], colour.lightened(0.1))
		for i in 4:
			var n := (i + 1) % 4
			quad(c[i], c[n], c[n + 4], c[i + 4], colour)

	func mesh() -> ArrayMesh:
		var made := ArrayMesh.new()
		if points.is_empty():
			return made
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(0, _shared())
		return made

	func _shared() -> Material:
		return load("res://layers/mossling-hollow/art.gd").material()


static func node(mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.position = at
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


## A mesh made once and shared by everything that asks for it by name.
static func kept(key: String, build: Callable) -> Mesh:
	if not _kept.has(key):
		_kept[key] = build.call()
	return _kept[key]


## Forgets the shared meshes: another game may have other colours.
static func forget() -> void:
	_kept.clear()


static func glow(colour: Color, strength := 0.6) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = colour
	made.emission_enabled = true
	made.emission = colour
	made.emission_energy_multiplier = strength
	return made


static func kept_glow(colour: Color) -> StandardMaterial3D:
	var key := "glow " + colour.to_html()
	if not _kept.has(key):
		_kept[key] = glow(colour, 0.35)
	return _kept[key]


## A soft dark spot under something. Real shadows cost a phone too much.
static func shadow(wide: float, strength := 0.3) -> MeshInstance3D:
	var mesh := kept("shadow", func() -> Mesh:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * 2.0
		var picture := GradientTexture2D.new()
		picture.gradient = Gradient.new()
		picture.gradient.colors = PackedColorArray([Color(0.02, 0.05, 0.12, 1), Color(0.02, 0.05, 0.12, 0)])
		picture.gradient.offsets = PackedFloat32Array([0.35, 1.0])
		picture.fill = GradientTexture2D.FILL_RADIAL
		picture.fill_from = Vector2(0.5, 0.5)
		picture.fill_to = Vector2(1.0, 0.5)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_texture = picture
		paint.albedo_color = Color(1, 1, 1, 0.34)
		plane.material = paint
		return plane)
	var made := node(mesh, Vector3(0, 0.03, 0))
	made.scale = Vector3(wide, 1, wide)
	return made


# --- The creatures -------------------------------------------------------------

## The part that takes the mossling's colour: pale, so the colour shows.
static func mossling_body() -> Mesh:
	return kept("body", func() -> Mesh:
		var m := Maker.new(3)
		m.rings(Vector3.ZERO, [[0.06, 0.001, Color.WHITE], [0.1, 0.42, Color(0.86, 0.86, 0.86)], [0.36, 0.58, Color.WHITE], [0.68, 0.53, Color.WHITE], [0.94, 0.34, Color.WHITE], [1.06, 0.001, Color.WHITE]], 9, Vector2.ONE, 0.03)
		for side in [-1.0, 1.0]:
			m.ball(Vector3(0.24 * side, 0.08, 0.2), Vector3(0.15, 0.1, 0.2), Color(0.78, 0.78, 0.78), 6)
			m.ball(Vector3(0.54 * side, 0.46, 0.08), Vector3(0.1, 0.15, 0.11), Color(0.9, 0.9, 0.9), 6)
		return m.mesh())


static func mossling_face() -> Mesh:
	return kept("face", func() -> Mesh:
		var m := Maker.new(4)
		var moss := Color("5fae4b")
		for side in [-1.0, 1.0]:
			m.ball(Vector3(0.2 * side, 0.66, 0.47), Vector3(0.1, 0.12, 0.06), Color("241d33"), 7)
			m.ball(Vector3(0.2 * side + 0.03, 0.71, 0.525), Vector3(0.035, 0.035, 0.02), Color.WHITE, 5)
			m.ball(Vector3(0.35 * side, 0.52, 0.42), Vector3(0.08, 0.05, 0.05), Color("ff9db0"), 6)
		m.ball(Vector3(0, 0.55, 0.535), Vector3(0.05, 0.025, 0.03), Color("7a3550"), 6)
		# A cap of moss, with two leaves standing up from it.
		m.rings(Vector3(0, 0.86, -0.02), [[-0.06, 0.47, moss.darkened(0.15)], [0.08, 0.4, moss], [0.23, 0.001, moss.lightened(0.1)]], 9, Vector2.ONE, 0.09)
		for side in [-1.0, 1.0]:
			var root := Vector3(0.03 * side, 1.04, 0)
			var tip := Vector3(0.3 * side, 1.46, -0.05)
			var mid := (root + tip) / 2.0 + Vector3(0.05 * side, 0.02, 0)
			for part in [Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
				m.face(root, tip, mid + part, moss.lightened(0.22))
				m.face(root, mid + part, tip, moss.lightened(0.12))
		return m.mesh())


static func keeper(cloak: Color, hat: Color) -> Mesh:
	var m := Maker.new(5)
	var skin := Color("e8b48c")
	for side in [-1.0, 1.0]:
		m.box(Vector3(0.14 * side, 0.1, 0.04), Vector3(0.17, 0.22, 0.28), Color("5b4030"))
	m.rings(Vector3.ZERO, [[0.16, 0.46, cloak.darkened(0.1)], [0.62, 0.34, cloak], [1.02, 0.19, cloak.lightened(0.08)], [1.05, 0.001, cloak]], 8)
	for side in [-1.0, 1.0]:
		m.ball(Vector3(0.36 * side, 0.66, 0.12), Vector3(0.11, 0.2, 0.12), cloak.lightened(0.1), 6)
		m.ball(Vector3(0.38 * side, 0.47, 0.18), Vector3(0.08, 0.08, 0.08), skin, 6)
	m.ball(Vector3(0, 1.24, 0), Vector3(0.24, 0.25, 0.24), skin, 9)
	for side in [-1.0, 1.0]:
		m.ball(Vector3(0.09 * side, 1.25, 0.215), Vector3(0.03, 0.045, 0.025), Color("241d33"), 6)
	m.rings(Vector3(0, 1.36, 0), [[0.0, 0.001, hat.darkened(0.3)], [0.0, 0.52, hat], [0.06, 0.48, hat], [0.09, 0.26, Color("e3386b")], [0.16, 0.25, hat], [0.36, 0.17, hat.lightened(0.05)], [0.4, 0.001, hat]], 10)
	# The basket on the back.
	m.post(Vector3(0, 0.52, -0.36), 0.17, 0.23, 0.36, Color("b07a45"), 7)
	return m.mesh()


static func bird() -> Mesh:
	return kept("bird", func() -> Mesh:
		var m := Maker.new(6)
		m.ball(Vector3(0, 0.3, 0), Vector3(0.22, 0.2, 0.36), Color("2a2740"), 7)
		m.ball(Vector3(0, 0.24, 0.12), Vector3(0.17, 0.14, 0.24), Color("f0ecfa"), 7)
		m.ball(Vector3(0, 0.52, 0.3), Vector3(0.15, 0.15, 0.16), Color("2a2740"), 7)
		m.cone(Vector3(0, 0.5, 0.42), 0.05, 0.05, Color("f6b93b"), 5, Vector3(0, -0.05, 0.2))
		for side in [-1.0, 1.0]:
			m.quad(Vector3(0.18 * side, 0.4, 0.15), Vector3(0.75 * side, 0.5, 0.0), Vector3(0.7 * side, 0.48, -0.22), Vector3(0.16 * side, 0.36, -0.2), Color("3b4a86"))
			m.quad(Vector3(0.16 * side, 0.36, -0.2), Vector3(0.7 * side, 0.48, -0.22), Vector3(0.75 * side, 0.5, 0.0), Vector3(0.18 * side, 0.4, 0.15), Color("f0ecfa"))
			m.ball(Vector3(0.09 * side, 0.57, 0.41), Vector3(0.03, 0.03, 0.03), Color.WHITE, 5)
		m.quad(Vector3(-0.08, 0.3, -0.3), Vector3(0.08, 0.3, -0.3), Vector3(0.12, 0.34, -0.8), Vector3(-0.12, 0.34, -0.8), Color("3b4a86"))
		m.quad(Vector3(-0.12, 0.34, -0.8), Vector3(0.12, 0.34, -0.8), Vector3(0.08, 0.3, -0.3), Vector3(-0.08, 0.3, -0.3), Color("2a2740"))
		return m.mesh())


# --- What grows ------------------------------------------------------------------

static func bush(leaf: Color) -> Mesh:
	var m := Maker.new(7)
	m.post(Vector3.ZERO, 0.12, 0.09, 0.4, Color("6b4a2f"))
	for blob in [[Vector3(-0.38, 0.5, 0.1), 0.5], [Vector3(0.4, 0.46, 0.12), 0.48], [Vector3(0.05, 0.5, -0.36), 0.5], [Vector3(0.02, 0.86, 0.02), 0.56]]:
		m.ball(blob[0], Vector3(blob[1], blob[1] * 0.82, blob[1]), leaf.lightened(0.05 if blob[0].y > 0.7 else 0.0), 7, 0.09)
	return m.mesh()


static func tree(leaf: Color, seed_ := 8) -> Mesh:
	var m := Maker.new(seed_)
	m.post(Vector3.ZERO, 0.3, 0.2, 1.7, Color("6b4a2f"), 6, Vector3(0.12, 0, 0))
	for blob in [[Vector3(-0.7, 2.1, 0.2), 1.0], [Vector3(0.8, 2.0, 0.1), 0.95], [Vector3(0.1, 2.0, -0.7), 1.0], [Vector3(0.1, 2.9, 0.0), 1.15]]:
		m.ball(blob[0], Vector3(blob[1], blob[1] * 0.8, blob[1]), leaf.lightened(0.07 if blob[0].y > 2.5 else 0.0), 7, 0.1)
	return m.mesh()


static func pine(leaf: Color, snow := 0.0) -> Mesh:
	var m := Maker.new(9)
	m.post(Vector3.ZERO, 0.24, 0.18, 0.7, Color("6b4a2f"))
	for i in 4:
		var wide := 1.35 - i * 0.3
		m.cone(Vector3(0, 0.55 + i * 0.75, 0), wide, 1.25, leaf.lightened(i * 0.03), 8, Vector3.ZERO, 0.05)
		if snow > 0.0:
			m.cone(Vector3(0, 0.99 + i * 0.75, 0), wide * 0.67, 0.84, Color("f2f6ff"), 8, Vector3.ZERO, 0.05)
	return m.mesh()


## A berry of each kind has its own outline, not only its own colour.
static func berry(shape: String, colour: Color) -> Mesh:
	var m := Maker.new(10)
	match shape:
		"star":
			for i in 5:
				var a := TAU * i / 5.0 + PI / 2
				var tip := Vector3(cos(a), sin(a), 0) * 0.42
				var left := Vector3(cos(a - 0.63), sin(a - 0.63), 0) * 0.2
				var right := Vector3(cos(a + 0.63), sin(a + 0.63), 0) * 0.2
				for z in [0.17, -0.17]:
					var peak := Vector3(0, 0, z)
					if z > 0:
						m.face(peak, tip, left, colour)
						m.face(peak, right, tip, colour.lightened(0.12))
					else:
						m.face(peak, left, tip, colour)
						m.face(peak, tip, right, colour)
		"drop":
			m.rings(Vector3.ZERO, [[-0.3, 0.001, colour], [-0.2, 0.22, colour], [0.0, 0.29, colour], [0.2, 0.15, colour.lightened(0.1)], [0.45, 0.001, colour.lightened(0.2)]], 8)
		"moon":
			for i in 7:
				var from := -1.9 + i * 0.543
				var a := []
				for angle in [from, from + 0.543]:
					var thick := 0.17 * cos(angle / 1.9 * PI / 2) + 0.01
					var mid := Vector3(-cos(angle), sin(angle), 0)
					a.append([mid * (0.31 + thick), mid * (0.31 - thick), thick])
				for z in [0.12, -0.12]:
					var c0: Vector3 = (a[0][0] + a[0][1]) / 2.0 + Vector3(0, 0, z)
					var c1: Vector3 = (a[1][0] + a[1][1]) / 2.0 + Vector3(0, 0, z)
					for edge in 2:
						if (edge == 0) == (z > 0):
							m.quad(a[0][edge], a[1][edge], c1, c0, colour)
						else:
							m.quad(c0, c1, a[1][edge], a[0][edge], colour)
		_:
			m.ball(Vector3.ZERO, Vector3(0.32, 0.31, 0.32), colour, 8)
			m.cone(Vector3(0, 0.24, 0), 0.16, 0.12, Color("5fae4b"), 5)
	return m.mesh()


static func glint(colour: Color) -> Mesh:
	var m := Maker.new(11)
	m.rings(Vector3(0, 0.5, 0), [[-0.42, 0.001, colour.darkened(0.1)], [0.0, 0.27, colour], [0.42, 0.001, colour.lightened(0.45)]], 5)
	return m.mesh()


# --- The place -------------------------------------------------------------------

static func well(stone: Color, roof: Color) -> Mesh:
	var m := Maker.new(12)
	for row in 3:
		for i in 10:
			var a := TAU * (i + 0.5 * (row % 2)) / 10.0
			m.box(Vector3(cos(a) * 1.02, 0.14 + row * 0.27, sin(a) * 1.02), Vector3(0.3, 0.25, 0.6), stone.lightened(m.rng.randf() * 0.12), -a)
	m.rings(Vector3.ZERO, [[0.6, 0.95, Color("5fd6e8")], [0.6, 0.001, Color("bff4ff")]], 10)
	for side in [-1.0, 1.0]:
		m.box(Vector3(1.08 * side, 1.1, 0), Vector3(0.17, 2.1, 0.17), Color("7a5533"))
	m.box(Vector3(0, 1.75, 0), Vector3(2.1, 0.12, 0.12), Color("7a5533"))
	for side in [-1.0, 1.0]:
		for i in 5:
			var x := -1.4 + i * 0.56
			m.quad(Vector3(x, 2.05, 0.95 * side), Vector3(x + 0.53, 2.05, 0.95 * side), Vector3(x + 0.53, 2.75, 0), Vector3(x, 2.75, 0), roof.lightened(0.05 * (i % 2)))
			m.quad(Vector3(x, 2.75, 0), Vector3(x + 0.53, 2.75, 0), Vector3(x + 0.53, 2.05, 0.95 * side), Vector3(x, 2.05, 0.95 * side), roof.darkened(0.2))
	return m.mesh()


static func gate() -> Mesh:
	var m := Maker.new(13)
	var wood := Color("a8713f")
	for i in 9:
		var z := -4.8 + i * 1.2
		m.post(Vector3(0, 0, z), 0.13, 0.1, 1.15 + 0.1 * (i % 2), wood)
	for y in [0.45, 0.9]:
		m.box(Vector3(0, y, 0), Vector3(0.1, 0.13, 9.6), wood.lightened(0.1))
	m.box(Vector3(0.0, 1.35, 0), Vector3(0.14, 0.6, 1.0), Color("f3e3b5"))
	return m.mesh()


static func roof(cloth: Color) -> Mesh:
	var m := Maker.new(14)
	for x in [-2.5, 2.5]:
		for z in [-1.9, 1.9]:
			m.post(Vector3(x, 0, z), 0.13, 0.1, 1.9, Color("8a6038"))
	for side in [-1.0, 1.0]:
		for i in 6:
			var x := -3.0 + i
			m.quad(Vector3(x, 1.75, 2.4 * side), Vector3(x + 1.0, 1.75, 2.4 * side), Vector3(x + 1.0, 2.9, 0), Vector3(x, 2.9, 0), cloth.lightened(0.16 * (i % 2)))
			m.quad(Vector3(x, 2.9, 0), Vector3(x + 1.0, 2.9, 0), Vector3(x + 1.0, 1.75, 2.4 * side), Vector3(x, 1.75, 2.4 * side), cloth.lightened(0.16 * (i % 2)))
	return m.mesh()


static func site() -> Mesh:
	return kept("site", func() -> Mesh:
		var m := Maker.new(15)
		for i in 12:
			var a := TAU * i / 12.0
			m.box(Vector3(cos(a) * 2.7, 0.06, sin(a) * 2.2), Vector3(0.7, 0.08, 0.16), Color("f3e3b5"), -a + PI / 2)
		m.post(Vector3(0, 0, 0), 0.08, 0.07, 1.1, Color("8a6038"))
		m.box(Vector3(0, 1.1, 0.06), Vector3(0.9, 0.5, 0.08), Color("f3e3b5"))
		return m.mesh())


static func plot() -> Mesh:
	return kept("plot", func() -> Mesh:
		var m := Maker.new(16)
		m.rings(Vector3.ZERO, [[0.0, 1.05, Color("8a5f3c")], [0.12, 0.9, Color("6b4428")], [0.14, 0.001, Color("7a5030")]], 9, Vector2.ONE, 0.05)
		for i in 9:
			var a := TAU * i / 9.0
			m.ball(Vector3(cos(a), 0.06, sin(a)), Vector3(0.17, 0.13, 0.15), Color("b3b0c4"), 6, 0.1)
		return m.mesh())


static func lantern(lit: bool) -> Mesh:
	return kept("lantern%s" % lit, func() -> Mesh:
		var m := Maker.new(17)
		m.post(Vector3.ZERO, 0.12, 0.08, 2.0, Color("5b4030"))
		m.box(Vector3(0, 2.25, 0), Vector3(0.42, 0.5, 0.42), Color("ffdf8a") if lit else Color("56607f"))
		m.cone(Vector3(0, 2.5, 0), 0.42, 0.34, Color("5b4030"), 4)
		return m.mesh())


static func rock(stone: Color) -> Mesh:
	var m := Maker.new(18)
	m.ball(Vector3(0, 0.25, 0), Vector3(0.85, 0.6, 0.7), stone, 7, 0.14)
	m.ball(Vector3(0.75, 0.12, 0.3), Vector3(0.4, 0.32, 0.36), stone.lightened(0.08), 6, 0.14)
	return m.mesh()


static func nest() -> Mesh:
	return kept("nest", func() -> Mesh:
		var m := Maker.new(19)
		m.post(Vector3.ZERO, 0.32, 0.24, 1.0, Color("6b4a2f"), 7)
		m.rings(Vector3(0, 0.95, 0), [[0.0, 0.4, Color("8a6038")], [0.22, 0.72, Color("a8713f")], [0.34, 0.62, Color("a8713f")], [0.14, 0.001, Color("5b4030")]], 9, Vector2.ONE, 0.07)
		return m.mesh())


static func ring() -> Mesh:
	return kept("ring", func() -> Mesh:
		var m := Maker.new(20)
		m.rings(Vector3.ZERO, [[0.0, 3.6, Color("e8cf94")], [0.05, 3.4, Color("efdaa6")], [0.05, 0.001, Color("f5e6bd")]], 18, Vector2.ONE, 0.02)
		for i in 14:
			var a := TAU * i / 14.0
			m.post(Vector3(cos(a), 0, sin(a)) * 3.7, 0.07, 0.06, 0.6, Color("e3386b") if i % 2 else Color("7b4fe0"))
		return m.mesh())


static func tuft(leaf: Color, petal: Color) -> Mesh:
	var m := Maker.new(23)
	for i in 5:
		var a := i * 1.26
		var foot := Vector3(cos(a), 0, sin(a)) * 0.12
		var tip := foot * 3.2 + Vector3(0, 0.34 + 0.08 * (i % 2), 0)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.07
		m.face(foot - side, foot + side, tip, leaf, 0.12)
		m.face(foot + side, foot - side, tip, leaf, 0.12)
	if petal.a > 0.0:
		m.ball(Vector3(0.03, 0.42, 0), Vector3(0.11, 0.07, 0.11), petal, 5)
	return m.mesh()


## Things bought for looks. Each stands at its own origin.
static func decoration(what: String) -> Mesh:
	return kept("deco" + what, func() -> Mesh:
		var m := Maker.new(21)
		match what:
			"bunting":
				for x in [-3.2, 0.0, 3.2]:
					m.post(Vector3(x, 0, 0), 0.1, 0.07, 2.6, Color("8a6038"))
				var flags := [Color("e3386b"), Color("f6b93b"), Color("2ee6c5"), Color("7b4fe0")]
				for i in 12:
					var x := -3.0 + i * 0.53
					var dip := 2.5 - 0.45 * sin(PI * fposmod(x + 3.2, 3.2) / 3.2)
					for flip in 2:
						var p := [Vector3(x, dip, 0), Vector3(x + 0.4, dip, 0), Vector3(x + 0.2, dip - 0.45, 0)]
						m.face(p[0], p[1 + flip], p[2 - flip], flags[i % 4])
			"flowers":
				for i in 22:
					var a := i * 2.4
					var p := Vector3(cos(a), 0, sin(a) * 0.6) * sqrt(i / 22.0) * 2.4
					m.post(p, 0.03, 0.03, 0.4 + 0.2 * (i % 3), Color("4d8f45"), 4)
					m.ball(p + Vector3(0, 0.45 + 0.2 * (i % 3), 0), Vector3(0.16, 0.1, 0.16), [Color("ff9db0"), Color("fff2c9"), Color("9b8cff"), Color("f6b93b")][i % 4], 6)
			"bench":
				m.box(Vector3(0, 0.5, 0), Vector3(2.2, 0.12, 0.6), Color("b07a45"))
				m.box(Vector3(0, 0.95, -0.28), Vector3(2.2, 0.5, 0.1), Color("c48d55"))
				for x in [-0.9, 0.9]:
					m.box(Vector3(x, 0.24, 0), Vector3(0.14, 0.48, 0.5), Color("7a5533"))
			"statue":
				m.box(Vector3(0, 0.3, 0), Vector3(1.6, 0.6, 1.6), Color("b3b0c4"))
				m.rings(Vector3(0, 0.6, 0), [[0.0, 0.5, Color("f6b93b")], [0.4, 0.75, Color("f6b93b")], [0.85, 0.68, Color("ffd36b")], [1.2, 0.4, Color("ffd36b")], [1.35, 0.001, Color("ffe49a")]], 9)
				for side in [-1.0, 1.0]:
					m.cone(Vector3(0.12 * side, 1.85, 0), 0.1, 0.6, Color("ffe49a"), 5, Vector3(0.35 * side, 0, 0))
					m.ball(Vector3(0.25 * side, 1.4, 0.62), Vector3(0.1, 0.14, 0.06), Color("7a5533"), 6)
		return m.mesh())


## The ground: one flat-shaded sheet for the whole valley, coloured by where
## it is. `lands` is a list of {at, size, colour, look}.
static func ground(lands: Array, wild: Color, path: Color) -> Mesh:
	var m := Maker.new(22)
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.11
	var step := 1.25
	var wide := 52
	var spot := func(ix: int, iz: int) -> Array:
		var p := Vector2(ix, iz) * step + Vector2(noise.get_noise_2d(ix * 9.0, iz * 9.0), noise.get_noise_2d(ix * 9.0 + 400.0, iz * 9.0)) * 0.9
		var out := 99.0
		var colour := wild
		for land in lands:
			var gap: float = p.distance_to(land.at) - land.size
			if gap < out:
				out = gap
				colour = land.colour
		var high := 0.0
		if out > 0.0:
			high = minf(out * 0.16, 2.2) * (0.75 + 0.5 * noise.get_noise_2d(p.x, p.y))
			colour = colour.lerp(wild, clampf(out / 3.0, 0.0, 1.0))
		elif noise.get_noise_2d(p.x * 1.4 + 90.0, p.y * 1.4) > 0.16:
			colour = colour.lightened(0.07)
		for land in lands:
			if land.get("look", "") == "pond" and p.distance_to(land.at) < land.size * 0.62:
				colour = land.water
		return [Vector3(p.x, high, p.y), colour]
	# Each facet is one colour. Worn earth lies round the well and out along the
	# ways to the other lands.
	var facet := func(a: Array, b: Array, c: Array) -> void:
		var middle: Vector3 = (a[0] + b[0] + c[0]) / 3.0
		var p := Vector2(middle.x, middle.z)
		var worn := p.length() - 2.9
		for land in lands:
			if land.at != Vector2.ZERO:
				var along: Vector2 = land.at.normalized()
				var far := clampf(p.dot(along), 0.0, land.at.length() - 2.0)
				worn = minf(worn, (p - along * far).length() - 1.0)
		var colour: Color = (a[1] as Color).lerp(b[1], 0.5).lerp(c[1], 0.33)
		if worn < 0.25 * noise.get_noise_2d(p.x * 9.0, p.y * 9.0) + 0.1 and middle.y < 0.05:
			colour = path
		m.face(a[0], b[0], c[0], colour, 0.035)
	var row := []
	for ix in range(-wide, wide + 1):
		row.append(spot.call(ix, -wide))
	for iz in range(-wide + 1, wide + 1):
		var next := []
		for ix in range(-wide, wide + 1):
			next.append(spot.call(ix, iz))
		for i in row.size() - 1:
			var a: Array = row[i]
			var b: Array = row[i + 1]
			var c: Array = next[i + 1]
			var d: Array = next[i]
			facet.call(a, b, c)
			facet.call(a, c, d)
		row = next
	return m.mesh()
