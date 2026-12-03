extends Node
## Mossling Hollow: a creature ranch root. You walk; everything else happens
## by being near things. Walk into a berry to carry it, near a hungry mossling
## to feed it, over a glint to pocket it, and to the well to bank what you
## hold. Nothing is saved: one day, one score.
##
## There is no physics here. Everything is a distance check on the flat.
##
## Mosslings, bushes and glints are items, so a game built on this one can
## give them a new look by registering its own `mossling`, `bush` or `glint`.
## Each item is built standing on the ground at its own origin. A mossling's
## part named `Body` takes its herd colour.

const NEAR := 1.3

var hollow: Node3D
var _camera: Camera3D
var _keeper: Node3D
var _label: Label
var _note: Label
var _herd: Array[Dictionary] = []      # {node, colour, aim, fed, eaten, pause}
var _bushes: Array[Dictionary] = []    # {at, berry, wait}
var _glints: Array[Node3D] = []
var _berries := 0
var _pocket := 0
var _banked := 0
var _left := 0.0
var _clock := 0.0
var _done := false
var _done_at := 0
var _hud: CanvasLayer
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Variations.set_rule("day.seconds", 150.0)
	Variations.set_rule("hollow.size", 16.0)
	Variations.set_rule("herd.start", 3)
	Variations.set_rule("herd.most", 14)
	Variations.set_rule("herd.feeds_to_split", 3)
	Variations.set_rule("herd.colours", ["2ee6c5", "f6b93b", "c9bfff", "2f6bea"])
	Variations.set_rule("glint.seconds", 4.0)
	Variations.set_rule("bush.count", 6)
	Variations.set_rule("bush.seconds", 7.0)
	Variations.set_rule("keeper.speed", 6.5)
	Variations.set_rule("keeper.carries", 3)
	Variations.set_rule("seed", 11)
	Variations.set_rule("colours", {"sky": "17141f", "grass": "14a07a", "bush": "0f6e55", "berry": "e3386b", "glint": "f6b93b", "well": "6e58cf", "keeper": "f0ecfa"})
	Variations.register_item("mossling", _mossling)
	Variations.register_item("bush", _bush)
	Variations.register_item("glint", _glint)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


# The items. Each builds one thing standing at its own origin.

func _mossling() -> Node3D:
	var mossling := Node3D.new()
	var body := _part(_sphere(0.55), Color.WHITE, Vector3(0, 0.55, 0))
	body.name = "Body"
	mossling.add_child(body)
	for side in [-1.0, 1.0]:
		mossling.add_child(_part(_sphere(0.09), Color("17141f"), Vector3(0.2 * side, 0.7, 0.47)))
	return mossling


func _bush() -> Node3D:
	var bush := Node3D.new()
	bush.add_child(_part(_sphere(0.9), Color(str(Variations.rule("colours").bush)), Vector3(0, 0.6, 0)))
	return bush


func _glint() -> Node3D:
	var shape := PrismMesh.new()
	shape.size = Vector3(0.45, 0.6, 0.45)
	return _part(shape, Color(str(Variations.rule("colours").glint)), Vector3(0, 0.45, 0), 1.0)


func _sphere(radius: float) -> SphereMesh:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	return shape


## A mesh in one colour, not yet placed in the hollow.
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


## Build an item and stand it in the hollow.
func _place(item_name: String, at: Vector3) -> Node3D:
	var node := Variations.make_item(item_name)
	node.position = at
	hollow.add_child(node)
	return node


## A mesh in one colour, placed in the hollow.
func _mesh(shape: Mesh, colour: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var node := _part(shape, colour, at, glow)
	hollow.add_child(node)
	return node


func _ball(radius: float, colour: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	return _mesh(_sphere(radius), colour, at, glow)


func _somewhere(least: float) -> Vector3:
	var reach := float(Variations.rule("hollow.size", 16.0)) - 1.5
	var spot := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(least, reach)
	return Vector3(spot.x, 0.0, spot.y)


func _build() -> void:
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rng.seed = int(Variations.rule("seed", 11))
	hollow = Node3D.new()
	add_child(hollow)
	var sky := Environment.new()
	# The faceted sky every game shares, in its long dusk.
	var heavens := Sky.new()
	heavens.sky_material = Jewel.new_sky_material(14.0)
	sky.background_mode = Environment.BG_SKY
	sky.sky = heavens
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("8f7fe0")
	sky.ambient_light_energy = 0.6
	var surroundings := WorldEnvironment.new()
	surroundings.environment = sky
	hollow.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_color = Color("d8d0ff")
	hollow.add_child(sun)
	# A second light from the other side, so no face is black.
	var fill := DirectionalLight3D.new()
	fill.light_color = Jewel.SAPPHIRE
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-30, -140, 0)
	hollow.add_child(fill)
	var reach := float(Variations.rule("hollow.size", 16.0))
	var ground := CylinderMesh.new()
	ground.top_radius = reach
	ground.bottom_radius = reach
	ground.height = 0.4
	_mesh(ground, _tint.grass, Vector3(0, -0.2, 0))
	var well := CylinderMesh.new()
	well.top_radius = 1.0
	well.bottom_radius = 1.1
	well.height = 0.8
	_mesh(well, _tint.well, Vector3(0, 0.4, 0))
	for i in int(Variations.rule("bush.count", 6)):
		var at := _somewhere(5.0)
		_place("bush", at)
		var berry := _ball(0.32, _tint.berry, at + Vector3(0, 1.6, 0), 0.4)
		_bushes.append({"at": at, "berry": berry, "wait": 0.0})
	for i in int(Variations.rule("herd.start", 3)):
		_hatch(_somewhere(3.0))
	_keeper = Node3D.new()
	_keeper.position = Vector3(0, 0, 2.5)
	hollow.add_child(_keeper)
	var body := CapsuleMesh.new()
	body.radius = 0.35
	body.height = 1.5
	var figure := _mesh(body, _tint.keeper, Vector3(0, 0.75, 0))
	figure.reparent(_keeper, false)
	_camera = Camera3D.new()
	_camera.fov = 55.0
	hollow.add_child(_camera)
	_follow(1.0)
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = layer
	_label = Label.new()
	_label.position = Vector2(28, 18)
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", Color("f0ecfa"))
	layer.add_child(_label)
	_note = Label.new()
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -70
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", 26)
	_note.add_theme_color_override("font_color", Color("f0ecfa"))
	_note.text = "Carry berries to the mosslings. Bank their glints at the well"
	layer.add_child(_note)
	_left = float(Variations.rule("day.seconds", 150.0))
	Variations.emit_event("world.ready", {"hollow": hollow})


func _hatch(at: Vector3) -> void:
	var colours: Array = Variations.rule("herd.colours")
	var colour := Color(str(colours[_rng.randi() % colours.size()]))
	var node := _place("mossling", at)
	var body := node.get_node_or_null("Body") as MeshInstance3D
	if body != null:
		var skin := StandardMaterial3D.new()
		skin.albedo_color = colour
		body.material_override = skin
	_herd.append({"node": node, "aim": at, "fed": 0.0, "eaten": 0, "pause": _rng.randf() * 2.0, "skip": _rng.randf() * TAU})


func _follow(weight: float) -> void:
	var want := _keeper.position + Vector3(0, 11.0, 9.0)
	_camera.position = _camera.position.lerp(want, weight)
	_camera.look_at(_camera.position + Vector3(0, -11.0, -9.0) + Vector3(0, 1.0, 0))


## After dusk, a touch or a key starts a new day from nothing.
func _again() -> void:
	hollow.queue_free()
	_hud.queue_free()
	_herd.clear()
	_bushes.clear()
	_glints.clear()
	_berries = 0
	_pocket = 0
	_banked = 0
	_stick_touch = -1
	_stick = Vector2.ZERO
	_done = false
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
		if pressed and Time.get_ticks_msec() - _done_at > 1500:
			_again()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _stick_touch == -1:
			_stick_touch = event.index
			_stick_from = event.position
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick = ((event.position - _stick_from) / 90.0).limit_length(1.0)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _process(delta: float) -> void:
	if hollow == null or _done:
		return
	_clock += delta
	_left -= delta
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var way := (keys + _stick).limit_length(1.0)
	var reach := float(Variations.rule("hollow.size", 16.0)) - 1.0
	var step := Vector3(way.x, 0, way.y) * float(Variations.rule("keeper.speed", 6.5)) * delta
	var next := _keeper.position + step
	if Vector2(next.x, next.z).length() > reach:
		next = next.normalized() * reach
	if _flat(next, Vector3.ZERO) < 1.5:
		next = _keeper.position
	_keeper.position = next
	_follow(minf(1.0, delta * 5.0))
	_tend_bushes(delta)
	_tend_herd(delta)
	# Pocket glints underfoot, and bank them at the well.
	for glint in _glints.duplicate():
		glint.rotation.y += delta * 3.0
		if _flat(glint.position, _keeper.position) < NEAR:
			_glints.erase(glint)
			glint.queue_free()
			_pocket += 1
	if _pocket > 0 and _flat(_keeper.position, Vector3.ZERO) < 2.4:
		_banked += _pocket
		_pocket = 0
		_note.text = "Banked. The well holds %d" % _banked
		Variations.emit_event("glints.banked", {"banked": _banked})
	_label.text = "Dusk in %d     Berries %d     Glints held %d     Banked %d     Herd %d" % [ceili(maxf(_left, 0.0)), _berries, _pocket, _banked, _herd.size()]
	if _left <= 0.0:
		_done = true
		_done_at = Time.get_ticks_msec()
		_note.text = "Dusk. %d glints banked from a herd of %d. Touch for a new day" % [_banked, _herd.size()]
		Variations.emit_event("day.ended", {"banked": _banked, "herd": _herd.size()})


func _tend_bushes(delta: float) -> void:
	for bush in _bushes:
		var berry: MeshInstance3D = bush.berry
		if berry.visible:
			if _berries < int(Variations.rule("keeper.carries", 3)) and _flat(bush.at, _keeper.position) < NEAR + 0.6:
				berry.visible = false
				bush.wait = float(Variations.rule("bush.seconds", 7.0))
				_berries += 1
		else:
			bush.wait -= delta
			if bush.wait <= 0.0:
				berry.visible = true


func _tend_herd(delta: float) -> void:
	var reach := float(Variations.rule("hollow.size", 16.0)) - 1.5
	for mossling in _herd.duplicate():
		var node: Node3D = mossling.node
		# Wander: hop to a spot, rest, pick another.
		var gap := _flat(mossling.aim, node.position)
		if gap > 0.2:
			var heading := Vector3(mossling.aim.x - node.position.x, 0, mossling.aim.z - node.position.z).normalized()
			node.position += heading * 1.6 * delta
			node.rotation.y = atan2(heading.x, heading.z)
		else:
			mossling.pause -= delta
			if mossling.pause <= 0.0:
				mossling.pause = _rng.randf_range(0.5, 2.5)
				var spot := node.position + Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))
				spot.y = 0.0
				if Vector2(spot.x, spot.z).length() < reach and Vector2(spot.x, spot.z).length() > 2.5:
					mossling.aim = spot
		node.position.y = absf(sin(_clock * 5.0 + mossling.skip)) * (0.35 if gap > 0.2 else 0.06)
		# A fed mossling glows while it makes a glint.
		if mossling.fed > 0.0:
			mossling.fed -= delta
			node.scale = Vector3.ONE * (1.0 + 0.15 * sin(_clock * 9.0))
			if mossling.fed <= 0.0:
				node.scale = Vector3.ONE
				_glints.append(_place("glint", Vector3(node.position.x, 0.0, node.position.z) + Vector3(0.9, 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)))
				if mossling.eaten >= int(Variations.rule("herd.feeds_to_split", 3)) and _herd.size() < int(Variations.rule("herd.most", 14)):
					mossling.eaten = 0
					_hatch(Vector3(node.position.x, 0, node.position.z))
					_note.text = "A mossling split in two"
					Variations.emit_event("mossling.split", {"herd": _herd.size()})
		elif _berries > 0 and _flat(node.position, _keeper.position) < NEAR:
			_berries -= 1
			mossling.eaten += 1
			mossling.fed = float(Variations.rule("glint.seconds", 4.0))
			Variations.emit_event("mossling.fed", {"herd": _herd.size()})
