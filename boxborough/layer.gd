extends Node
## Boxborough: a 3D root that is a town simulation, seen from a fixed tilted
## camera with no perspective. A building is an item (how it looks) plus a
## rule `build.<id>` (what it costs and gives), so a child adds a new kind of
## building by registering one of each. The board's size is sealed.

const TILE := 2.0

var _n := 10
var _board: Node3D
var _camera: Camera3D
var _built := {}
var _tool := "home"
var _coins := 40.0
var _people := 6
var _status: Label
var _buttons := {}
var _tick := 0.0
var _walkers: Array[Node3D] = []


func _ready() -> void:
	Variations.set_rule("board.tiles", 10)
	Variations.set_rule("town.coins", 40.0)
	Variations.set_rule("build.home", {"label": "Home", "cost": 10, "homes": 4})
	Variations.set_rule("build.farm", {"label": "Farm", "cost": 12, "food": 6})
	Variations.set_rule("build.shop", {"label": "Shop", "cost": 20, "jobs": 4})
	Variations.set_rule("build.park", {"label": "Park", "cost": 8, "joy": 1})
	Variations.set_rule("town.seed", [["home", 3, 3], ["home", 4, 3], ["home", 3, 4], ["farm", 6, 3], ["farm", 6, 4], ["shop", 4, 6], ["park", 5, 5]])
	Variations.register_item("home", _home)
	Variations.register_item("farm", _farm)
	Variations.register_item("shop", _shop)
	Variations.register_item("park", _park)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _build() -> void:
	_n = Variations.rule("board.tiles")
	_coins = Variations.rule("town.coins")
	_board = Node3D.new()
	add_child(_board)
	var span := _n * TILE
	var centre := Vector3(span / 2.0, 0, span / 2.0)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = span * 1.25
	_camera.position = centre + Vector3(30, 30, 30)
	_board.add_child(_camera)
	_camera.look_at(centre + Vector3(0, -1.5, 0), Vector3.UP)
	_camera.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.75
	_board.add_child(sun)
	var env := Environment.new()
	# The camera never turns, so the shared backdrop is the sky.
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = Jewel.BACKDROP_LAYER
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfd6e6")
	env.ambient_light_energy = 0.3
	var holder := WorldEnvironment.new()
	holder.environment = env
	_board.add_child(holder)
	_board.add_child(_block(Vector3(span + 1.0, 1.0, span + 1.0), Color("2c2447"), centre + Vector3(0, -0.6, 0)))
	for x in _n:
		for z in _n:
			var shade := Color("4a3c96") if (x + z) % 2 == 0 else Color("43368a")
			_board.add_child(_block(Vector3(TILE - 0.08, 0.2, TILE - 0.08), shade, _spot(x, z) + Vector3(0, -0.1, 0)))
	for entry in Variations.rule("town.seed"):
		_put(entry[0], Vector2i(entry[1], entry[2]), false)
	_interface()
	_refresh()
	Variations.emit_event("world.ready", {"world": _board})


func _spot(x: int, z: int) -> Vector3:
	return Vector3((x + 0.5) * TILE, 0, (z + 0.5) * TILE)


func _block(size: Vector3, colour: Color, at: Vector3) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _solid(shape, colour, at)


func _solid(shape: Mesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.9
	node.material_override = paint
	node.position = at
	return node


# Buildings. Each returns something that fits on one tile, standing at y = 0.

func _home() -> Node3D:
	var home := Node3D.new()
	home.add_child(_block(Vector3(1.2, 0.9, 1.2), Color("c9bfff"), Vector3(0, 0.45, 0)))
	var roof := PrismMesh.new()
	roof.size = Vector3(1.45, 0.7, 1.35)
	home.add_child(_solid(roof, Color("a8452f"), Vector3(0, 1.25, 0)))
	home.add_child(_block(Vector3(0.3, 0.5, 0.05), Color("5e4a3a"), Vector3(0.2, 0.25, 0.62)))
	return home


func _farm() -> Node3D:
	var farm := Node3D.new()
	farm.add_child(_block(Vector3(1.8, 0.1, 1.8), Color("6b5138"), Vector3(0, 0.05, 0)))
	for row in 5:
		farm.add_child(_block(Vector3(1.6, 0.22, 0.16), Color("5f9a4a") if row % 2 == 0 else Color("b59a2e"), Vector3(0, 0.2, -0.7 + row * 0.35)))
	return farm


func _shop() -> Node3D:
	var shop := Node3D.new()
	shop.add_child(_block(Vector3(1.4, 1.5, 1.2), Color("3f6fb0"), Vector3(0, 0.75, 0)))
	shop.add_child(_block(Vector3(1.6, 0.12, 0.6), Color("c79a1e"), Vector3(0, 0.95, 0.8)))
	shop.add_child(_block(Vector3(0.9, 0.5, 0.05), Color("cfe0ee"), Vector3(0, 0.5, 0.62)))
	shop.add_child(_block(Vector3(0.5, 0.3, 0.5), Color("8f8672"), Vector3(0.3, 1.65, -0.2)))
	return shop


func _park() -> Node3D:
	var park := Node3D.new()
	park.add_child(_block(Vector3(1.8, 0.1, 1.8), Color("6fa85a"), Vector3(0, 0.05, 0)))
	for at in [Vector3(-0.4, 0, -0.3), Vector3(0.45, 0, 0.35)]:
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.07
		trunk.bottom_radius = 0.09
		trunk.height = 0.6
		park.add_child(_solid(trunk, Color("5e4a3a"), at + Vector3(0, 0.3, 0)))
		var crown := SphereMesh.new()
		crown.radius = 0.42
		crown.height = 0.8
		park.add_child(_solid(crown, Color("3f7a4c"), at + Vector3(0, 0.85, 0)))
	return park


# Building and clearing.

func _put(id: String, tile: Vector2i, charge := true) -> void:
	if _built.has(tile) or not Variations.items().has(id):
		return
	var facts: Dictionary = Variations.rule("build." + id, {})
	if charge:
		if _coins < float(facts.get("cost", 0)):
			_flash("Not enough coins for that")
			return
		_coins -= float(facts.get("cost", 0))
	var node := Variations.make_item(id)
	node.position = _spot(tile.x, tile.y)
	_board.add_child(node)
	if charge:
		node.scale = Vector3(1, 0.05, 1)
		node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_built[tile] = {"id": id, "node": node}
	Variations.emit_event("town.built", {"id": id, "tile": tile})


func _clear(tile: Vector2i) -> void:
	if not _built.has(tile):
		return
	_built[tile].node.queue_free()
	_built.erase(tile)


func _unhandled_input(event: InputEvent) -> void:
	if _camera == null or not (event is InputEventScreenTouch) or not event.pressed:
		return
	if event.position.y > get_viewport().get_visible_rect().size.y - 110.0:
		return
	var from := _camera.project_ray_origin(event.position)
	var way := _camera.project_ray_normal(event.position)
	if absf(way.y) < 0.001:
		return
	var hit := from + way * (-from.y / way.y)
	var tile := Vector2i(floori(hit.x / TILE), floori(hit.z / TILE))
	if tile.x < 0 or tile.y < 0 or tile.x >= _n or tile.y >= _n:
		return
	if _tool == "clear":
		_clear(tile)
	else:
		_put(_tool, tile)
	_refresh()


# The economy: once a second.

func _process(delta: float) -> void:
	if _camera == null:
		return
	_tick += delta
	if _tick < 1.0:
		return
	_tick = 0.0
	var sums := _sums()
	var room: int = mini(sums.homes, sums.food)
	_people += signi(room - _people)
	var mood := _mood(sums)
	_coins += (mini(_people, sums.jobs) * 0.6 + _people * 0.1) * mood
	_refresh()
	_crowd()


func _sums() -> Dictionary:
	var sums := {"homes": 0, "food": 0, "jobs": 0, "joy": 0}
	for tile in _built:
		var facts: Dictionary = Variations.rule("build." + _built[tile].id, {})
		for key in sums:
			sums[key] += int(facts.get(key, 0))
	return sums


func _mood(sums: Dictionary) -> float:
	return clampf(0.5 + 2.0 * sums.joy / maxf(1.0, _people), 0.5, 1.0)


func _refresh() -> void:
	var sums := _sums()
	_status.text = "People %d of %d    Food for %d    Jobs %d    Mood %d%%    Coins %d" % [
		_people, sums.homes, sums.food, sums.jobs, int(_mood(sums) * 100.0), int(_coins)]
	for id in _buttons:
		_buttons[id].button_pressed = id == _tool


func _flash(text: String) -> void:
	_status.text = text


## One townsperson for every two people, strolling between buildings.
func _crowd() -> void:
	var want := mini(_people / 2, 18)
	while _walkers.size() > want:
		_walkers.pop_back().queue_free()
	while _walkers.size() < want and not _built.is_empty():
		var body := CapsuleMesh.new()
		body.radius = 0.12
		body.height = 0.5
		var walker := _solid(body, Color.from_hsv(randf(), 0.5, 0.75), _spot(randi() % _n, randi() % _n) + Vector3(0, 0.25, 0))
		_board.add_child(walker)
		_walkers.append(walker)
		_stroll(walker)


func _stroll(walker: Node3D) -> void:
	while is_instance_valid(walker) and not _built.is_empty():
		var tiles := _built.keys()
		var tile: Vector2i = tiles[randi() % tiles.size()]
		var to := _spot(tile.x, tile.y) + Vector3(randf_range(-0.9, 0.9), 0.25, 0.95)
		var seconds := walker.position.distance_to(to) / 1.6
		var walk := walker.create_tween()
		walk.tween_property(walker, "position", to, maxf(0.2, seconds))
		await walk.finished
		await get_tree().create_timer(randf_range(0.3, 1.5)).timeout


func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_status = Label.new()
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_status.offset_top = 18
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 26)
	_status.add_theme_color_override("font_color", Jewel.PEARL)
	layer.add_child(_status)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -96
	row.offset_bottom = -20
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	layer.add_child(row)
	var ids: Array = Variations.items().keys()
	ids.append("clear")
	for id in ids:
		var facts: Dictionary = Variations.rule("build." + id, {})
		var button := Button.new()
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(170, 70)
		button.add_theme_font_size_override("font_size", 24)
		button.text = "Clear" if id == "clear" else "%s  %d" % [facts.get("label", id), facts.get("cost", 0)]
		button.pressed.connect(func() -> void:
			_tool = id
			_refresh())
		row.add_child(button)
		_buttons[id] = button
