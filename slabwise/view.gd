extends Node
## What the tower and the town look like. The tower stands in `world`, where a
## game built on this one can add things; the town is one MultiMesh far below.

const EDGE := preload("edge.gdshader")
const MARK := preload("mark.gdshader")
const Keep := preload("keep.gd")
const TOWN := Vector3(0, -600, 0)
const LOOK := Vector3(12, 10, 12)
const PLOT := 0.3              # how much smaller a tower is in the town
const COURSES := 15            # and in how many layers it is drawn there
const PIECES := 18

var world: Node3D
var camera: Camera3D
var tower: Node3D              # the slabs stand in it, and it leans in the wind
var colours: Array[Color] = []
var calm := false
var streets: Array = []        # how many plots each street of the town has
var canvas := Vector2(1280, 720)

var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _air: Environment
var _edge: ShaderMaterial
var _thin: ShaderMaterial      # the same edge, finer, for the town
var _marks: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _ring_age := 9.0
var _pieces: Array[Dictionary] = []
var _lights: MultiMeshInstance3D
var _light_count := -1
var _lamps: Array[OmniLight3D] = []
var _bursts: Array[CPUParticles3D] = []
var _next_burst := 0
var _hill: Node3D
var _bricks: MultiMeshInstance3D
var _windows: MultiMeshInstance3D
var _town: Array = []          # {plot, slabs, stars}
var _growing := -1
var _grown := 1.0
var _plot_mark: MeshInstance3D
var _want := {}
var _k := 0.03                 # metres to a canvas pixel
var _eye := Vector3.ZERO
var _shake := 0.0
var _light := 1.0
var _time := 0.0
var _height := 0.6


func build(new_world: Node3D) -> void:
	world = new_world
	_air = Environment.new()
	# The camera never turns, so the shared backdrop is the sky.
	_air.background_mode = Environment.BG_CANVAS
	_air.background_canvas_max_layer = Jewel.BACKDROP_LAYER
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_color = Color("8f7fe0")
	_air.ambient_light_energy = 0.8
	var surroundings := WorldEnvironment.new()
	surroundings.environment = _air
	world.add_child(surroundings)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-50, 35, 0)
	_sun.light_color = Color("e6e0ff")
	_sun.light_energy = 1.2
	world.add_child(_sun)
	# A second light from the other side, so no face is black.
	_fill = DirectionalLight3D.new()
	_fill.light_color = Jewel.SAPPHIRE
	_fill.light_energy = 0.45
	_fill.rotation_degrees = Vector3(-30, -140, 0)
	world.add_child(_fill)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 160.0
	world.add_child(camera)
	camera.look_at_from_position(LOOK, Vector3.ZERO)
	tower = Node3D.new()
	world.add_child(tower)
	_edge = ShaderMaterial.new()
	_edge.shader = EDGE
	_thin = _edge.duplicate()
	_thin.set_shader_parameter("glow", 0.22)
	_thin.set_shader_parameter("wide", 0.9)
	for i in 2:
		_marks.append(_plane(Jewel.AQUA, 0.1))
	_ring = _plane(Jewel.CITRINE, 0.0)
	var spark := SphereMesh.new()
	spark.radius = 0.5
	spark.height = 1.0
	spark.radial_segments = 8
	spark.rings = 4
	_lights = _many(spark, tower, false)
	for i in 2:
		var lamp := Jewel.new_lamp_light(Jewel.CITRINE, 9.0, 0.0)
		world.add_child(lamp)
		_lamps.append(lamp)
	_build_hill()


func _plane(colour: Color, fill: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = MARK
	material.set_shader_parameter("colour", colour)
	material.set_shader_parameter("fill", fill)
	mesh.material = material
	node.mesh = mesh
	node.visible = false
	tower.add_child(node)
	return node


func _many(mesh: PrimitiveMesh, under: Node3D, lit: bool) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	if lit:
		material.metallic_specular = 0.2
		material.next_pass = _thin
	else:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	many.mesh = mesh
	node.multimesh = many
	under.add_child(node)
	return node


# ---------------------------------------------------------------- the tower

func colour(tint: int) -> Color:
	return colours[posmod(tint, colours.size())]


## A slab of its own, with its own mesh and material: a game built on this one
## may stretch it, recolour it or hang things on it.
func box(size: Vector3, at: Vector3, tint: int, kind := "stone") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour(tint)
	material.roughness = 0.6
	material.metallic_specular = 0.2
	material.next_pass = _edge
	if kind == "ice":
		material.albedo_color = Color("9fe8ff")
		material.roughness = 0.15
	elif kind == "glass":
		material.albedo_color = Color(0.45, 0.95, 1.0, 0.42)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	tower.add_child(node)
	return node


func clear_tower() -> void:
	for child in tower.get_children():
		if child is MeshInstance3D and not child in _marks and child != _ring:
			child.queue_free()
	for piece in _pieces:
		piece.node.queue_free()
	_pieces.clear()
	_light_count = -1
	tower.transform = Transform3D.IDENTITY
	for mark in _marks:
		mark.visible = false


## The foot of the tower, and everything already on it.
func set_tower(site: RefCounted) -> void:
	clear_tower()
	var base: Vector3 = site._top
	_height = base.y
	for foot: Array in site.plan.get("piers", [[0.0, 0.0]]):
		var at := Vector3(foot[0], 0, foot[1])
		box(base * Vector3(1, 6, 1), at - Vector3(0, base.y * 3.5, 0), 0)
		box(base, at, 0)
	_rock(tower, Vector3(0, -base.y * 6.5, 0), maxf(5.0, (base.x + base.z) * 0.62 + absf(float(site.plan.get("piers", [[0.0, 0.0]])[0][0]))), 9.0)
	for slab: Dictionary in site.slabs:
		dress(box(slab.size, slab.at, int(slab.tint), str(slab.kind)), slab)


## A faceted rock with a flat top, hanging in the sky.
func _rock(under: Node3D, at: Vector3, wide: float, deep: float) -> void:
	for part: Array in [[wide, wide * 0.94, 0.5, "4a3c96"], [wide * 0.94, wide * 0.12, deep, "2c2360"]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = part[0]
		mesh.bottom_radius = part[1]
		mesh.height = part[2]
		mesh.radial_segments = 9
		mesh.rings = 1
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(str(part[3]))
		material.roughness = 0.8
		mesh.material = material
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = at - Vector3(0, part[2] * 0.5 + (0.5 if part[2] == deep else 0.0), 0)
		under.add_child(node)


## Pegs for a lintel and the weight on a bell slab.
func dress(node: MeshInstance3D, slab: Dictionary) -> void:
	if str(slab.kind) == "bell" and float(slab.get("lean", 0.0)) != 0.0:
		var ball := SphereMesh.new()
		ball.radius = 0.62
		ball.height = 1.24
		ball.radial_segments = 6
		ball.rings = 3
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Jewel.CITRINE
		gold.emission_enabled = true
		gold.emission = Jewel.CITRINE * 0.4
		ball.material = gold
		var weight := MeshInstance3D.new()
		weight.mesh = ball
		weight.position = Vector3(signf(float(slab.lean)) * ((node.mesh as BoxMesh).size.x * 0.5 - 0.5), (node.mesh as BoxMesh).size.y * 0.5 + 0.35, 0)
		node.add_child(weight)


func _pegs(slab: Dictionary, node: Node3D) -> void:
	var a := int(slab.axis) * 2
	for way in [-1.0, 1.0]:
		var peg := BoxMesh.new()
		peg.size = Vector3(0.22, 0.5, 0.22)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Jewel.CITRINE
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		peg.material = glow
		var post := MeshInstance3D.new()
		post.mesh = peg
		var at := Vector3.ZERO
		at[a] = way * (slab.size[a] * 0.5 - 0.42)
		at.y = 0.2
		post.position = at
		node.add_child(post)


## What slides and where it is, at the moment the tower has reached.
func draw_site(site: RefCounted, marks: bool) -> void:
	var when: float = site.t
	var lean: float = site.sway(when)
	var top: float = maxf(site.stacks[0].at.y, 1.0)
	# The whole tower bends with its top.
	var bend := lean / top
	var tip := 0.0
	if site.plan.get("balance", false):
		tip = float(site.tilt) * -0.016
	tower.transform = Transform3D(Basis(Vector3.RIGHT, Vector3(bend * 0.7071, 1, -bend * 0.7071), Vector3.BACK).rotated(Vector3.BACK, tip), Vector3.ZERO)
	for i in _marks.size():
		_marks[i].visible = false
	for i in site.active.size():
		var slab: Dictionary = site.active[i]
		if not slab.has("node"):
			slab.node = box(slab.size, slab.target, int(slab.tint), str(slab.kind))
			dress(slab.node, slab)
			slab.shown = int(slab.tint)
		var at: Vector3 = slab.target
		at[int(slab.axis) * 2] += site.path(slab, when)
		if slab.has("off"):
			at += slab.off
		# It slides in still air: only the tower leans.
		slab.node.position = tower.transform.affine_inverse() * at if lean != 0.0 or tip != 0.0 else at
		var tint: int = site.tint_of(slab, when)
		if tint != int(slab.shown):
			slab.shown = tint
			(slab.node.mesh.material as StandardMaterial3D).albedo_color = colour(tint)
		if i == 0:
			var kind := str(slab.kind)
			if marks or kind == "lintel" or kind == "ice":
				_mark(_marks[0], slab.target, slab.outline, Jewel.AQUA if kind != "lintel" else Jewel.CITRINE)
				if kind == "ice":
					# It slides on after it stops, so the place to stop it is short of the mark.
					var short: Vector3 = slab.target
					short[int(slab.axis) * 2] -= float(slab.slip) * site.heading(slab, when)
					_mark(_marks[1], short, slab.outline, Color("ffffff"))
				if kind == "lintel":
					_show_pegs(slab)
			slab.node.visible = true
	_edge.set_shader_parameter("glow", lerpf(0.9, 0.55, _light))
	_edge.set_shader_parameter("tint", Jewel.AQUA.lerp(Color(0.93, 0.9, 1.0), _light))


func _show_pegs(slab: Dictionary) -> void:
	if slab.has("pegged"):
		return
	slab.pegged = true
	var holder := MeshInstance3D.new()
	holder.position = slab.target - Vector3(0, slab.size.y * 0.5, 0)
	_pegs(slab, holder)
	tower.add_child(holder)
	slab.posts = holder


func _mark(mark: MeshInstance3D, target: Vector3, outline: Vector3, tint: Color) -> void:
	mark.visible = true
	mark.position = target - Vector3(0, outline.y * 0.5 - 0.02, 0)
	mark.scale = Vector3(outline.x, 1, outline.z)
	((mark.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("colour", tint)


func landed(info: Dictionary) -> MeshInstance3D:
	var slab: Dictionary = info.slab
	var node: MeshInstance3D = slab.get("node") if slab.get("node") != null else box(info.size, info.at, int(info.tint), str(info.kind))
	(node.mesh as BoxMesh).size = info.size
	node.position = info.at
	if slab.has("posts"):
		slab.posts.queue_free()
	for piece: Dictionary in info.pieces:
		_drop(piece.size, piece.at, int(info.tint), str(info.kind), int(slab.axis), signf(piece.at[int(slab.axis) * 2] - info.at[int(slab.axis) * 2]) * 1.6)
	if info.perfect:
		_ring_age = 0.0
		_ring.position = info.at + Vector3(0, info.size.y * 0.5 + 0.03, 0)
		_ring.scale = Vector3(info.size.x, 1, info.size.z)
		_shake = 0.0 if calm else 0.07
	return node


func missed(info: Dictionary) -> void:
	var slab: Dictionary = info.slab
	if slab.has("posts"):
		slab.posts.queue_free()
	if slab.get("node") == null:
		return
	var node: MeshInstance3D = slab.node
	var at := node.position
	var size: Vector3 = (node.mesh as BoxMesh).size
	node.queue_free()
	if info.how == "cracked":
		for i in 6:
			var bit := size * Vector3(0.5, 1, 0.33)
			_drop(bit, at + Vector3((i % 2 - 0.5) * bit.x, 0, (i / 2 - 1) * bit.z), int(slab.tint), "glass", i % 2, (i % 2 * 2 - 1) * 2.4)
	else:
		_drop(size, at, int(slab.tint), str(slab.kind), int(slab.axis), float(info.way) * (4.0 if info.how != "tipped" else 2.0))


func forget(active: Array) -> void:
	for slab: Dictionary in active:
		if slab.get("node") != null:
			slab.node.queue_free()
			slab.erase("node")


func _drop(size: Vector3, at: Vector3, tint: int, kind: String, axis: int, speed: float) -> void:
	if _pieces.size() >= PIECES:
		_pieces.pop_front().node.queue_free()
	var node := box(size, at, tint, kind)
	var v := Vector3(0, 1.2, 0)
	v[axis * 2] = speed
	_pieces.append({"node": node, "v": v, "spin": Vector3(speed * 0.5, 0, 0) if axis == 1 else Vector3(0, 0, -speed * 0.5), "age": 0.0})


## Sparks in the sky: `size` from 1 to 4, `near` smaller over the town.
func burst(at: Vector3, tint: Color, size: float, near := 1.0) -> void:
	if _bursts.size() < 8:
		var made := CPUParticles3D.new()
		made.one_shot = true
		made.emitting = false
		made.explosiveness = 1.0
		made.lifetime = 1.4
		made.spread = 180.0
		made.damping_min = 2.0
		made.damping_max = 3.0
		made.gravity = Vector3(0, -3.2, 0)
		var bit := BoxMesh.new()
		bit.size = Vector3.ONE
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo = true
		glow.vertex_color_is_srgb = true
		bit.material = glow
		made.mesh = bit
		var fade := Curve.new()
		fade.add_point(Vector2(0, 1))
		fade.add_point(Vector2(0.6, 0.8))
		fade.add_point(Vector2(1, 0))
		made.scale_amount_curve = fade
		world.add_child(made)
		_bursts.append(made)
	var sparks := _bursts[_next_burst % _bursts.size()] if _bursts.size() >= 8 else _bursts[-1]
	_next_burst += 1
	sparks.emitting = false
	sparks.amount = int((14.0 if calm else 26.0) + size * (4.0 if calm else 16.0))
	sparks.initial_velocity_min = (2.0 + size * 1.6) * near
	sparks.initial_velocity_max = (3.0 + size * 2.4) * near
	sparks.scale_amount_min = (0.1 + size * 0.02) * near
	sparks.scale_amount_max = (0.18 + size * 0.04) * near
	sparks.color = tint
	sparks.position = at
	sparks.restart()


## Lanterns on the tower and the flames it carries.
func _draw_lights(site: RefCounted) -> void:
	var flames: Array = site.flames
	var lights: Array = site.lights
	var many := _lights.multimesh
	var count := lights.size() + flames.size()
	if count != _light_count:
		_light_count = count
		many.instance_count = count
		for i in lights.size():
			var one: Dictionary = lights[i]
			many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(one.size)), one.at))
			many.set_instance_color(i, one.colour)
	for i in flames.size():
		var one: Dictionary = flames[i]
		var strong := float(one.strength)
		var top: Dictionary = site.stacks[0]
		var side := (i - (flames.size() - 1) * 0.5) * 1.1
		var at: Vector3 = top.at + Vector3(side, top.size.y * 0.5 + 0.55 * strong + 0.1, -side)
		if one.has("at"):
			at = one.at
		elif site.phase == "slide":
			at.y += 1.0
		var flick := 1.0 + (0.0 if calm else 0.08 * sin(_time * 17.0 + i * 2.0))
		many.set_instance_transform(lights.size() + i, Transform3D(Basis.from_scale(Vector3(0.62, 1.25 * flick, 0.62) * maxf(strong, 0.12)), at))
		many.set_instance_color(lights.size() + i, one.colour)
		if i < _lamps.size():
			_lamps[i].position = at + Vector3(0, 0.6, 0)
			_lamps[i].light_color = one.colour
			_lamps[i].light_energy = 2.6 * strong * flick
	for i in range(flames.size(), _lamps.size()):
		_lamps[i].light_energy = 0.0


# ----------------------------------------------------------------- the town

func _build_hill() -> void:
	_hill = Node3D.new()
	_hill.position = TOWN
	add_child(_hill)
	var brick := BoxMesh.new()
	_bricks = _many(brick, _hill, true)
	var pane := BoxMesh.new()
	_windows = _many(pane, _hill, false)
	_plot_mark = _plane(Jewel.CITRINE, 0.25)
	tower.remove_child(_plot_mark)
	_hill.add_child(_plot_mark)


## The hill rises a step for every street, so no street hides behind another.
func lay_streets(counts: Array) -> void:
	streets = counts
	for i in counts.size():
		var part := float(i) / maxi(counts.size() - 1, 1)
		var wide := lerpf(10.8, 9.2, part)
		for slice: Array in [[Vector3(wide, 0.16, 2.9), 0.0, Color("6552b8").lerp(Color("7d68d0"), part)], [Vector3(wide * 0.985, 5.5, 2.78), 0.16, Color("2b2260").lerp(Color("3d3184"), part)]]:
			var mesh := BoxMesh.new()
			mesh.size = slice[0]
			var material := StandardMaterial3D.new()
			material.albedo_color = slice[2]
			material.metallic_specular = 0.1
			material.next_pass = _thin
			mesh.material = material
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.rotation_degrees.y = 45.0
			node.position = _street(i) - Vector3(0, slice[1] + slice[0].y * 0.5, 0)
			_hill.add_child(node)


func _street(i: int) -> Vector3:
	return Vector3(-0.7071, 0, -0.7071) * (i - (streets.size() - 1) * 0.5) * 2.7 + Vector3(0, i * 1.7, 0)


func plot(index: int) -> Vector3:
	var street := 0
	while street < streets.size() - 1 and index >= int(streets[street]):
		index -= int(streets[street])
		street += 1
	var count := int(streets[street])
	var across := (index - (count - 1) * 0.5) * minf(3.0, 9.0 / count)
	return _street(street) + Vector3(0.7071, 0, -0.7071) * across


## `built` is one entry for each finished tower: {plot, shape, stars}. The one
## at `growing` rises from its plot.
func set_town(built: Array, growing := -1) -> void:
	_town = []
	for one: Dictionary in built:
		_town.append({"plot": int(one.plot), "slabs": _courses(Keep.read_shape(str(one.shape))), "stars": int(one.stars)})
	_growing = growing
	_grown = 0.0 if growing >= 0 else 1.0
	_lay_bricks()


## A small house can't show fifty slabs, so it shows one in every few, as wide
## and as far out as it really lies.
func _courses(slabs: Array) -> Array:
	if slabs.size() <= COURSES:
		return slabs
	var out := []
	for i in COURSES:
		out.append(slabs[int((i + 0.5) * slabs.size() / COURSES)])
	return out


func _lay_bricks() -> void:
	var count := 0
	for one: Dictionary in _town:
		count += one.slabs.size() + 1
	_bricks.multimesh.instance_count = count
	var panes: Array = []
	var n := 0
	for one: Dictionary in _town:
		var at := plot(one.plot)
		var grown := _grown if int(one.plot) == _growing else 1.0
		var low := Vector2(-2, -2) if one.slabs.is_empty() else Vector2(INF, INF)
		var high := -low
		for slab: Dictionary in one.slabs:
			low = low.min(slab.at - slab.size * 0.5)
			high = high.max(slab.at + slab.size * 0.5)
		var middle := (low + high) * 0.5
		# One that wanders is drawn smaller, to keep to its plot.
		var fit := PLOT * minf(1.0, 5.6 / maxf(maxf(high.x - low.x, high.y - low.y), 0.1))
		var tall := 0.17
		_brick(n, at + Vector3(0, 0.04, 0), Vector3(minf(high.x - low.x, 5.0) * fit + 0.14, 0.08, minf(high.y - low.y, 5.0) * fit + 0.14), 0)
		n += 1
		for i in one.slabs.size():
			var slab: Dictionary = one.slabs[i]
			var size := Vector3(slab.size.x * fit, tall, slab.size.y * fit)
			var where: Vector3 = at + Vector3((slab.at.x - middle.x) * fit, 0.08 + tall * (i + 0.5) * grown, (slab.at.y - middle.y) * fit)
			_brick(n, where, size * Vector3(1, grown, 1), int(slab.tint))
			n += 1
			# Its stars light its windows.
			var bits := int(one.stars)
			var lit := (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)
			if i % 4 == 2 and i / 4 < lit and grown >= 1.0 and minf(slab.size.x, slab.size.y) > 0.8:
				for across in [-0.24, 0.24]:
					panes.append([where + Vector3(size.x * across, 0, size.z * 0.5), Vector3(0.12, 0.11, 0.02)])
					panes.append([where + Vector3(size.x * 0.5, 0, size.z * across), Vector3(0.02, 0.11, 0.12)])
	_windows.multimesh.instance_count = panes.size()
	for i in panes.size():
		_windows.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(panes[i][1]), panes[i][0]))
		_windows.multimesh.set_instance_color(i, Color("ffd98a"))


func _brick(n: int, at: Vector3, size: Vector3, tint: int) -> void:
	_bricks.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(size.max(Vector3.ONE * 0.001)), at))
	_bricks.multimesh.set_instance_color(n, colour(tint))


func mark_plot(index: int) -> void:
	_plot_mark.visible = index >= 0
	if index >= 0:
		_plot_mark.position = plot(index) + Vector3(0, 0.06, 0)
		_plot_mark.scale = Vector3(1.1, 1, 1.1)


# --------------------------------------------------------------- the camera

## Shows a point of the world at the middle of `rect`, a part of the canvas,
## with at least this many metres to each side and above and below.
func frame(at: Vector3, side: float, up: float, rect: Rect2, down := -1.0) -> void:
	var below := up if down < 0.0 else down
	var k := maxf(side * 2.0 / maxf(rect.size.x, 1.0), (up + below) / maxf(rect.size.y, 1.0))
	var spot := Vector2(rect.get_center().x, rect.position.y + rect.size.y * up / (up + below))
	_want = {"at": at, "k": k, "spot": spot}


## The town, or one street of it with -1 for all.
func frame_town(rect: Rect2, street := -1) -> void:
	var lift := streets.size() * 1.7
	if street < 0:
		frame(TOWN + Vector3(0, lift * 0.5 + 0.6, 0), 5.7, lift * 0.62 + 3.6, rect, lift * 0.62 + 2.6)
	else:
		frame(TOWN + _street(street) + Vector3(0, 2.6, 0), 5.4, 4.2, rect, 3.6)


## The whole tower, from its foot to its top.
func frame_tower(site: RefCounted, rect: Rect2) -> void:
	var low := Vector3(-2, -1, -2)
	var high := Vector3(2, 1, 2)
	for slab: Dictionary in site.slabs:
		low = low.min(slab.at - slab.size * 0.5)
		high = high.max(slab.at + slab.size * 0.5)
	var middle := (low + high) * 0.5
	frame(middle, (high.x - low.x + high.z - low.z) * 0.3536 + 0.8, (high.y - low.y) * 0.433 + 1.6, rect, (high.y - low.y) * 0.433 + 2.4)


## The top of the tower and all of the slab's way to it.
func frame_play(site: RefCounted, rect: Rect2) -> void:
	var at: Vector3 = site.stacks[0].at
	var side := 0.0
	var top: Vector3 = site._top
	var body := (top.x + top.z) * 0.3536
	if site.stacks.size() > 1:
		at = (site.stacks[0].at + site.stacks[1].at) * 0.5
		side = absf(site.stacks[0].at.x - at.x) * 0.7071
	var now: Dictionary = site.storey_plan()
	var way := float(now.get("travel", 5.4)) * (1.12 if now.get("from", "") == "any" else 1.0 + float(now.get("jitter", 0.0)))
	if now.has("planks"):
		way += top.x * 0.5 - 0.7
	var out := 1.25 if site.plan.get("balance", false) else 0.0
	for step: Array in now.get("steps", []):
		out = maxf(out, maxf(absf(step[0]), absf(step[1])))
	way += out
	side += way * 0.7071 + body + 0.35
	var up := way * 0.3536 + body * 0.5 + 0.9
	frame(at + Vector3(0, top.y, 0), side, up, rect, maxf(up, 5.5))
	# A tall window shows more of the tower, not more sky.
	var k: float = _want.k
	var spare := rect.size.y - (up + maxf(up, 5.5)) / k
	if spare > 0.0:
		_want.spot = Vector2(rect.get_center().x, rect.position.y + up / k + spare * 0.3)


func snap() -> void:
	if not _want.is_empty():
		_k = _want.k
		_eye = _goal()


func _goal() -> Vector3:
	var turn := camera.global_basis
	var off: Vector2 = (canvas * 0.5 - _want.spot) * _k
	return _want.at + turn.z * 60.0 + turn.x * off.x - turn.y * off.y


func tick(delta: float, site: RefCounted, playing: bool) -> void:
	_time += delta
	if site != null:
		_draw_lights(site)
	var pace := 1.0 - exp(-delta * (6.0 if playing else 3.2))
	if not _want.is_empty():
		if (_eye - _goal()).length() > 200.0:
			snap()
		_k = lerpf(_k, _want.k, pace)
		_eye = _eye.lerp(_goal(), pace)
		camera.size = maxf(_k * canvas.y, 0.1)
		_shake = maxf(0.0, _shake - delta * 0.5)
		camera.position = _eye + Vector3(0, sin(_time * 70.0) * _shake, 0)
	_ring_age += delta
	_ring.visible = _ring_age < 0.45
	if _ring.visible:
		var grow := 1.0 + delta * (0.6 if calm else 1.5)
		_ring.scale *= Vector3(grow, 1, grow)
		((_ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("colour", Color(Jewel.CITRINE, 1.0 - _ring_age / 0.45))
	for i in range(_pieces.size() - 1, -1, -1):
		var piece: Dictionary = _pieces[i]
		piece.age += delta
		piece.v.y -= 16.0 * delta
		piece.node.position += piece.v * delta
		if not calm:
			piece.node.rotation += piece.spin * delta
		if piece.age > 2.2:
			piece.node.queue_free()
			_pieces.remove_at(i)
	if _grown < 1.0:
		_grown = minf(1.0, _grown + delta * (4.0 if calm else 0.9))
		_lay_bricks()
	if _plot_mark.visible:
		var beat := 1.1 + (0.0 if calm else 0.09 * sin(_time * 4.0))
		_plot_mark.scale = Vector3(beat, 1, beat)


## How light the evening is, from 0 (only the slabs' edges) to 1.
func set_light(amount: float) -> void:
	if is_equal_approx(amount, _light):
		return
	_light = amount
	_air.ambient_light_energy = 0.8 * lerpf(0.06, 1.0, amount)
	_sun.light_energy = lerpf(0.03, 1.2, amount)
	_fill.light_energy = 0.45 * lerpf(0.04, 1.0, amount)


## Where a point of the tower is on the canvas.
func on_canvas(at: Vector3) -> Vector2:
	return camera.unproject_position(tower.transform * at) * canvas / Vector2(get_viewport().get_visible_rect().size)
