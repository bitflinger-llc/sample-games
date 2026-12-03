extends Node
## Teeter Tor: a physics platformer root. The climber is a real rigid body
## that is only nudged: a push along the ground, a hop, and a spring that
## tries to stand it up. Everything it meets is a rigid body too, so the
## crate shoves, the planks slip and the stack topples.

var tor: Node3D
var hero: RigidBody3D
var _camera: Camera3D
var _crate: RigidBody3D
var _label: Label
var _note: Label
var _restart := Vector3(0, 1.2, 0)
var _on_ledge := false
var _done := false
var _done_at := 0
var _falls := 0
var _clock := 0.0
var _hop_wait := 0.0
var _hop := false
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _tint := {}
var _hud: CanvasLayer


func _ready() -> void:
	Variations.set_rule("hero.push", 20.0)
	Variations.set_rule("hero.hop", 5.2)
	Variations.set_rule("hero.steady", 16.0)
	Variations.set_rule("hero.weight", 1.0)
	Variations.set_rule("crate.mass", 0.6)
	Variations.set_rule("plank.count", 3)
	Variations.set_rule("colours", {"sky": "17141f", "rock": "4a3c96", "hero": "e3386b", "crate": "f6b93b", "plank": "7b4fe0", "beacon": "2ee6c5"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _shape(body: PhysicsBody3D, shape: Shape3D, mesh: Mesh, colour: Color, glow := 0.0) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	mesh.surface_set_material(0, material)
	var look := MeshInstance3D.new()
	look.mesh = mesh
	body.add_child(look)


func _block(body: PhysicsBody3D, size: Vector3, at: Vector3, colour: Color) -> PhysicsBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var mesh := BoxMesh.new()
	mesh.size = size
	_shape(body, shape, mesh, colour)
	body.position = at
	tor.add_child(body)
	return body


func _loose(size: Vector3, at: Vector3, colour: Color, mass: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = mass
	return _block(body, size, at, colour) as RigidBody3D


func _build() -> void:
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	tor = Node3D.new()
	add_child(tor)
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
	tor.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	sun.light_color = Color("d8d0ff")
	tor.add_child(sun)
	# A second light from the other side, so no face is black.
	var fill := DirectionalLight3D.new()
	fill.light_color = Jewel.SAPPHIRE
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-30, -140, 0)
	tor.add_child(fill)
	# The climb, left to right: a low shelf, a ledge too high to hop, a gap
	# with loose planks across it, and the far shelf with the beacon.
	var rock: Color = _tint.rock
	_block(StaticBody3D.new(), Vector3(12, 1, 5), Vector3(3, -0.5, 0), rock)
	_block(StaticBody3D.new(), Vector3(8, 2.7, 5), Vector3(13, 0.35, 0), rock.darkened(0.1))
	_block(StaticBody3D.new(), Vector3(10, 2.7, 5), Vector3(26, 0.35, 0), rock.darkened(0.2))
	_crate = _loose(Vector3(1.2, 0.9, 1.2), Vector3(4.5, 0.45, 0), _tint.crate, float(Variations.rule("crate.mass", 0.6)))
	var planks := int(Variations.rule("plank.count", 3))
	for i in planks:
		_loose(Vector3(5.4, 0.2, 1.1), Vector3(19, 1.82, (i - (planks - 1) / 2.0) * 1.35), _tint.plank, 2.0)
	for i in 9:
		var crate: Color = _tint.crate
		_loose(Vector3(0.7, 0.7, 0.7), Vector3(25.5, 2.05 + (i / 3) * 0.71, (i % 3 - 1) * 0.75), crate.lightened(0.15 * (i % 2)), 0.15)
	var beacon := StaticBody3D.new()
	var pillar := CylinderShape3D.new()
	pillar.radius = 0.3
	pillar.height = 3.0
	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.3
	pillar_mesh.bottom_radius = 0.3
	pillar_mesh.height = 3.0
	_shape(beacon, pillar, pillar_mesh, _tint.beacon, 1.5)
	beacon.position = Vector3(29.5, 3.2, 0)
	tor.add_child(beacon)
	# The climber: a capsule that can topple, with two arms that only dangle.
	hero = RigidBody3D.new()
	hero.mass = 1.0
	hero.gravity_scale = float(Variations.rule("hero.weight", 1.0))
	hero.linear_damp = 1.2
	hero.angular_damp = 1.5
	hero.contact_monitor = true
	hero.max_contacts_reported = 6
	hero.continuous_cd = true
	var grip := PhysicsMaterial.new()
	grip.friction = 0.15
	hero.physics_material_override = grip
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.4
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.4
	capsule_mesh.height = 1.4
	_shape(hero, capsule, capsule_mesh, _tint.hero)
	hero.position = _restart
	tor.add_child(hero)
	for side in [-1.0, 1.0]:
		var arm := RigidBody3D.new()
		arm.mass = 0.05
		arm.collision_layer = 0
		arm.collision_mask = 0
		arm.angular_damp = 0.8
		var hero_colour: Color = _tint.hero
		_block(arm, Vector3(0.16, 0.7, 0.16), _restart + Vector3(0, 0.0, side * 0.5), hero_colour.lightened(0.25))
		var shoulder := PinJoint3D.new()
		shoulder.position = _restart + Vector3(0, 0.35, side * 0.5)
		tor.add_child(shoulder)
		shoulder.node_a = shoulder.get_path_to(hero)
		shoulder.node_b = shoulder.get_path_to(arm)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	tor.add_child(_camera)
	_camera.position = hero.position + Vector3(0, 4.5, 10)
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = layer
	_label = Label.new()
	_label.position = Vector2(28, 18)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color("f0ecfa"))
	layer.add_child(_label)
	_note = Label.new()
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -70
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", 26)
	_note.add_theme_color_override("font_color", Color("f0ecfa"))
	_note.text = "Get to the beacon. The ledge is too high to hop: shove the crate"
	layer.add_child(_note)
	Variations.emit_event("world.ready", {"tor": tor, "hero": hero})


func _unhandled_input(event: InputEvent) -> void:
	if tor == null:
		return
	if _done:
		var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
		if pressed and Time.get_ticks_msec() - _done_at > 1500:
			tor.queue_free()
			_hud.queue_free()
			_restart = Vector3(0, 1.2, 0)
			_on_ledge = false
			_done = false
			_falls = 0
			_clock = 0.0
			_build()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_hop = true
	elif event is InputEventScreenTouch:
		var left: bool = event.position.x < get_viewport().get_visible_rect().size.x / 2.0
		if event.pressed and left and _stick_touch == -1:
			_stick_touch = event.index
			_stick_from = event.position
		elif event.pressed and not left:
			_hop = true
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick = ((event.position - _stick_from) / 90.0).limit_length(1.0)


func _set_back() -> void:
	hero.global_position = _restart
	hero.linear_velocity = Vector3.ZERO
	hero.angular_velocity = Vector3.ZERO
	hero.rotation = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if tor == null:
		return
	var want := hero.global_position + Vector3(1.5, 4.5, 10)
	_camera.position = _camera.position.lerp(want, minf(1.0, delta * 4.0))
	_camera.look_at(hero.global_position + Vector3(1.5, 0.6, 0))
	if _done:
		return
	_clock += delta
	_label.text = "Time %.1f     Falls %d" % [_clock, _falls]
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var push := (keys + _stick).limit_length(1.0)
	var grounded := hero.get_contact_count() > 0
	# Push a little above the middle, so walking leans the climber forward.
	var force := Vector3(push.x, 0, push.y) * float(Variations.rule("hero.push", 20.0)) * (1.0 if grounded else 0.35)
	hero.apply_force(force, hero.global_transform.basis.y * 0.25)
	# The spring that stands the climber up: softer means more sway.
	var up := hero.global_transform.basis.y
	hero.apply_torque(up.cross(Vector3.UP) * float(Variations.rule("hero.steady", 16.0)) - hero.angular_velocity * 1.6)
	_hop_wait -= delta
	if _hop and grounded and _hop_wait <= 0.0:
		hero.apply_central_impulse(Vector3.UP * float(Variations.rule("hero.hop", 5.2)) * hero.mass)
		_hop_wait = 0.4
	_hop = false
	if not _on_ledge and hero.global_position.x > 10.0 and hero.global_position.y > 2.0:
		_on_ledge = true
		_restart = Vector3(11, 3.0, 0)
		_note.text = "Up. The planks are loose, so tread lightly"
		Variations.emit_event("ledge.reached", {})
	if hero.global_position.y < -6.0:
		_falls += 1
		_set_back()
		Variations.emit_event("hero.fell", {"falls": _falls})
	if _crate.global_position.y < -6.0:
		_crate.global_position = Vector3(4.5, 1.0, 0)
		_crate.linear_velocity = Vector3.ZERO
	if Vector2(hero.global_position.x - 29.5, hero.global_position.z).length() < 1.8 and hero.global_position.y > 1.5:
		_done = true
		_done_at = Time.get_ticks_msec()
		_note.text = "The beacon. %.1f seconds, %d falls. Touch to climb again" % [_clock, _falls]
		Variations.emit_event("beacon.reached", {"seconds": _clock, "falls": _falls})
