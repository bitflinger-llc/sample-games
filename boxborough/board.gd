extends Node3D
## The board on screen: ground, buildings, paths, townsfolk and the camera.
## It draws what a town.gd says is there and answers "what is under here?".

const Buildings := preload("buildings.gd")
const Town := preload("town.gd")
const TILE := 2.0
const CROWD := 18

var town: Town
var _camera: Camera3D
var _nodes := {}                 # Vector2i -> {id, node}
var _solids := {}                # Mesh -> TriangleMesh, for picking
var _ground: MultiMeshInstance3D
var _paths: MultiMeshInstance3D
var _marks: Array[MeshInstance3D] = []
var _ghost: Node3D
var _ghost_id := ""
var _walkers: Array[Dictionary] = []
var _snow := false
var _sun: DirectionalLight3D
var _screen := Vector2(1280, 720)
var _clear := Rect2(0, 0, 1280, 720)
var _zoom := 1.0
var _shift := Vector2.ZERO       # how far the board's middle has been slid


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_camera)
	_sun = DirectionalLight3D.new()
	_sun.rotation = Vector3(-0.9, 0.5, 0)
	_sun.shadow_enabled = true
	add_child(_sun)
	var env := Environment.new()
	# The camera never turns, so the shared backdrop is the sky.
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = Jewel.BACKDROP_LAYER
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfd6e6")
	env.ambient_light_energy = 0.3
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	for i in 5:
		var plate := Buildings.box(self, Vector3(TILE - 0.1, 0.06, TILE - 0.1), Jewel.AQUA, Vector3.ZERO, 0.5)
		plate.visible = false
		_marks.append(plate)


func span() -> float:
	return town.size * TILE


func spot(tile: Vector2i) -> Vector3:
	return Vector3((tile.x + 0.5) * TILE, 0, (tile.y + 0.5) * TILE)


## Draws a town from nothing: a new chapter, or one brought back.
func show_town(shown: Town, chapter: Dictionary) -> void:
	town = shown
	_zoom = 1.0
	_shift = Vector2.ZERO
	_snow = bool(chapter.get("snow", false))
	var hour := float(chapter.get("hour", 22.0))
	Jewel.set_backdrop_hour(hour)
	_sun.light_energy = lerpf(0.65, 0.85, Jewel.daylight(hour))
	_sun.light_color = Color("e4e0ff").lerp(Color("fff0d8"), Jewel.daylight(hour))
	for tile in _nodes:
		_nodes[tile].node.queue_free()
	_nodes.clear()
	for walker in _walkers:
		walker.node.queue_free()
	_walkers.clear()
	point_at(Vector2i(-1, -1), "", false)
	_lay_ground()
	refresh()


func _lay_ground() -> void:
	if _ground != null:
		_ground.queue_free()
		_paths.queue_free()
	_ground = _many(Vector3(TILE - 0.08, 0.2, TILE - 0.08), town.size * town.size + 1)
	_paths = _many(Vector3(0.5, 0.05, 0.5), town.size * town.size * 2)
	var pale := Color("8f93d8") if _snow else Color("4a3c96")
	for x in town.size:
		for z in town.size:
			var tile := Vector2i(x, z)
			var i := x * town.size + z
			var wet: bool = town.land.get(tile, "") == "water"
			var colour := pale if (x + z) % 2 == 0 else pale.darkened(0.1)
			if wet:
				colour = Color("1f8fb0") if (x + z) % 2 == 0 else Color("1c84a6")
			_ground.multimesh.set_instance_transform(i, Transform3D(Basis(), spot(tile) + Vector3(0, -0.2 if wet else -0.1, 0)))
			_ground.multimesh.set_instance_color(i, colour)
	# The slab it all stands on.
	var last := town.size * town.size
	var middle := Vector3(span() / 2.0, -0.7, span() / 2.0)
	var grown := (span() + 1.0) / (TILE - 0.08)
	_ground.multimesh.set_instance_transform(last, Transform3D(Basis.from_scale(Vector3(grown, 4.0, grown)), middle))
	_ground.multimesh.set_instance_color(last, Color("2c2447"))


## Many boxes drawn as one.
func _many(size: Vector3, most: int) -> MultiMeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.roughness = 0.9
	shape.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = shape
	many.instance_count = most
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	add_child(node)
	return node


## Matches what is drawn to what stands. `fresh` pops up out of the ground.
func refresh(fresh := Vector2i(-1, -1)) -> void:
	for tile in _nodes.keys():
		if town.what(tile) != _nodes[tile].id:
			_nodes[tile].node.queue_free()
			_nodes.erase(tile)
	for tile in town.built.keys() + town.land.keys():
		if _nodes.has(tile):
			continue
		var id := town.what(tile)
		var node: Node3D
		match id:
			"water": continue
			"trees": node = Buildings.trees()
			"rock": node = Buildings.rock()
			_: node = Variations.make_item(id)
		node.position = spot(tile)
		add_child(node)
		_nodes[tile] = {"id": id, "node": node}
		if tile == fresh:
			node.scale = Vector3(1, 0.05, 1)
			node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lay_paths()


## A short path joins every two buildings that touch, so neighbours show.
func _lay_paths() -> void:
	var laid := 0
	for tile in town.built:
		for side in [Vector2i(1, 0), Vector2i(0, 1)]:
			if town.built.has(tile + side):
				_paths.multimesh.set_instance_transform(laid, Transform3D(Basis(), (spot(tile) + spot(tile + side)) / 2.0 + Vector3(0, 0.03, 0)))
				_paths.multimesh.set_instance_color(laid, Color("d8c9a0"))
				laid += 1
	_paths.multimesh.visible_instance_count = laid


# --- The camera, and what is under a finger ---------------------------------

## Fits the board into `clear`, the part of the screen no buttons cover.
func frame(screen: Vector2, clear: Rect2) -> void:
	_screen = screen
	_clear = clear
	_aim()


func _aim() -> void:
	var wide := (span() + 1.0) * sqrt(2.0)
	var tilt := asin(1.0 / sqrt(3.0))
	var tall := wide * sin(tilt) + 2.6
	var unit := maxf(wide / maxf(_clear.size.x, 1.0), tall / maxf(_clear.size.y, 1.0)) / _zoom
	# As far as brings each edge of the board into the clear, and a little over
	# so a tile at the edge can come out from under a tall task card.
	var spare := ((Vector2(wide, tall) / unit - _clear.size) / 2.0).max(Vector2.ZERO) + _clear.size * 0.15 * minf(_zoom - 1.0, 1.0)
	_shift = _shift.clamp(-spare, spare)
	_camera.size = unit * _screen.y
	var middle := Vector3(span() / 2.0, 0.4, span() / 2.0)
	_camera.position = middle + Vector3(30, 30, 30)
	_camera.look_at(middle, Vector3.UP)
	var off := _clear.get_center() + _shift - _screen / 2.0
	_camera.position += (_camera.basis.y * off.y - _camera.basis.x * off.x) * unit
	_camera.current = true


func close() -> bool:
	return _zoom > 1.01


func middle() -> Vector2:
	return _clear.get_center()


## Comes closer or goes back, keeping what is at `at` where it is.
func zoom(by: float, at: Vector2) -> void:
	var now := clampf(_zoom * by, 1.0, 3.0)
	_shift = at + (middle() + _shift - at) * (now / _zoom) - middle()
	_zoom = now
	_aim()


func slide(by: Vector2) -> void:
	_shift += by
	_aim()


## Back to the whole board.
func whole() -> void:
	_zoom = 1.0
	_shift = Vector2.ZERO
	_aim()


func on_screen(tile: Vector2i, up := 0.0) -> Vector2:
	return _camera.unproject_position(spot(tile) + Vector3(0, up, 0))


## The tile a finger means: the building whose walls or roof are under it,
## or else the ground there. (-1, -1) for off the board. When `building`,
## open ground behind a roof wins over the roof, since nothing can be built on
## a roof and the ground may be all but hidden.
func tile_at(point: Vector2, building := false) -> Vector2i:
	var from := _camera.project_ray_origin(point)
	var way := _camera.project_ray_normal(point)
	var ground := from + way * (-from.y / way.y)
	var under := Vector2i(floori(ground.x / TILE), floori(ground.z / TILE))
	if building and town.on_board(under) and town.what(under) == "":
		return under
	var nearest := INF
	var found := Vector2i(-1, -1)
	for tile in _nodes:
		var gap := _hit(_nodes[tile].node, from, way)
		if gap < nearest:
			nearest = gap
			found = tile
	if nearest < INF:
		return found
	return under if town.on_board(under) else Vector2i(-1, -1)


func _hit(node: Node3D, from: Vector3, way: Vector3) -> float:
	var nearest := INF
	# A building stands well inside this distance of its own middle.
	var past := node.global_position + Vector3(0, 1.0, 0) - from
	if (past - way * past.dot(way)).length() > 3.0:
		return INF
	for part in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		if part.mesh == null or not part.is_visible_in_tree():
			continue
		if not _solids.has(part.mesh):
			_solids[part.mesh] = part.mesh.generate_triangle_mesh()
		var solid: TriangleMesh = _solids[part.mesh]
		if solid == null or is_zero_approx(part.global_basis.determinant()):
			continue
		var back: Transform3D = part.global_transform.affine_inverse()
		var struck := solid.intersect_ray(back * from, (back.basis * way).normalized())
		if not struck.is_empty():
			nearest = minf(nearest, from.distance_to(part.global_transform * struck.position))
	return nearest


# --- Showing what a tap would do --------------------------------------------

## Lights a tile, and the neighbours that would matter. `id` is a building to
## show there, or "" for none. An off-board tile puts it all away.
func point_at(tile: Vector2i, id: String, good: bool, near: Array = []) -> void:
	var on := town != null and town.on_board(tile)
	for i in _marks.size():
		var at: Vector2i = tile if i == 0 else (near[i - 1] if i - 1 < near.size() else Vector2i(-1, -1))
		_marks[i].visible = on and town.on_board(at)
		if _marks[i].visible:
			_marks[i].position = spot(at) + Vector3(0, 0.05, 0)
			var tone := (Jewel.AQUA if good else Jewel.RUBY) if i == 0 else Jewel.CITRINE
			_marks[i].material_override = Buildings.paint(tone, 0.5)
	if _ghost_id != id and _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_ghost_id = id
	if id != "" and _ghost == null:
		_ghost = Variations.make_item(id)
		add_child(_ghost)
		for part in _ghost.find_children("*", "GeometryInstance3D", true, false):
			part.transparency = 0.45
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _ghost != null:
		_ghost.visible = on and good
		if on:
			_ghost.position = spot(tile) + Vector3(0, 0.08, 0)


# --- Townsfolk --------------------------------------------------------------

## One townsperson for every two people. They keep to the lanes between
## tiles, going from one building's corner to another's.
func crowd() -> void:
	var want := mini(town.people / 2, CROWD) if not town.built.is_empty() else 0
	while _walkers.size() > want:
		_walkers.pop_back().node.queue_free()
	while _walkers.size() < want:
		var i := _walkers.size()
		var body := Node3D.new()
		Buildings.post(body, 0.12, 0.36, Color.from_hsv(fmod(i * 0.618, 1.0), 0.55, 0.85), Vector3(0, 0.18, 0), 0.08)
		Buildings.ball(body, 0.1, Color("f0d8c0"), Vector3(0, 0.44, 0))
		add_child(body)
		var at := _corner()
		body.position = Vector3(at.x * TILE, 0, at.y * TILE)
		_walkers.append({"node": body, "at": at, "to": at, "goal": at, "rest": randf()})


func _corner() -> Vector2i:
	var tiles: Array = town.built.keys()
	return (tiles[randi() % tiles.size()] as Vector2i) + Vector2i(randi() % 2, randi() % 2)


func _process(delta: float) -> void:
	for walker in _walkers:
		if walker.rest > 0.0:
			walker.rest -= delta
			continue
		var body: Node3D = walker.node
		var to := Vector3(walker.to.x * TILE, 0, walker.to.y * TILE)
		body.position = body.position.move_toward(to, 1.5 * delta)
		if body.position.distance_to(to) > 0.01:
			continue
		walker.at = walker.to
		if walker.at == walker.goal:
			walker.rest = randf_range(0.4, 2.0)
			if not town.built.is_empty():
				walker.goal = _corner()
			continue
		var left: Vector2i = walker.goal - walker.at
		var step := Vector2i(signi(left.x), 0) if left.x != 0 and (left.y == 0 or randi() % 2 == 0) else Vector2i(0, signi(left.y))
		walker.to = walker.at if _wet(walker.at, step) and randi() % 3 != 0 else walker.at + step
		if walker.to == walker.at:
			walker.goal = _corner()


## Whether a lane between two corners has water on both sides.
func _wet(corner: Vector2i, step: Vector2i) -> bool:
	var a := Vector2i(mini(corner.x, corner.x + step.x), mini(corner.y, corner.y + step.y))
	var b := a - (Vector2i(0, 1) if step.x != 0 else Vector2i(1, 0))
	return town.land.get(a, "") == "water" and town.land.get(b, "") == "water"
