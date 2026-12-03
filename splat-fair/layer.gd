extends Node
## Splat Fair: a family-friendly first-person shooter built on Starter World.
## The meadow stays. The coin item is replaced by a target, so everywhere an
## ancestor placed a coin there is now something to throw paint at, and the
## parent's counter keeps score without knowing anything changed.

const Kit := preload("res://layers/starter-world/kit.gd")
const Thrower := preload("res://layers/splat-fair/thrower.gd")


var _world: Node3D
var _player: CharacterBody3D
var _blobs: Array[Dictionary] = []
var _splats: Array[Node3D] = []
var _next := 0
var _presses := {}
var _swatch: ColorRect


func _ready() -> void:
	Variations.set_rule("paint.throw_speed", 24.0)
	# The paints you throw, in turn, as hex colours.
	Variations.set_rule("paint.colours", ["e8386d", "2fb5e8", "f2c230", "58c35a", "9a5cf0"])
	# The most splats left on things at once. The oldest go first.
	Variations.set_rule("paint.most_splats", 140)
	Variations.set_rule("player.speed", 6.0)
	Variations.set_rule("sky.time", 12.0)
	Variations.register_item("coin", _target)
	Variations.register_zone("fairground", _fairground)
	Variations.fill_slot("player", func() -> Node3D: return Thrower.new())
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "world.ready":
		_world = payload.world
		_player = payload.player
		_sights()
		Variations.emit_event("hud.message", {"text": "Tap to throw paint. Splat every target"})


## A quick tap on the right half throws. A drag there is the parent's camera.
func _input(event: InputEvent) -> void:
	if _player == null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F, KEY_E, KEY_ENTER]:
		_throw()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_presses[event.index] = [event.position, Time.get_ticks_msec()]
		elif _presses.has(event.index):
			var press: Array = _presses[event.index]
			_presses.erase(event.index)
			var size := get_viewport().get_visible_rect().size
			var quick: bool = Time.get_ticks_msec() - int(press[1]) < 300 and event.position.distance_to(press[0]) < 18.0
			var on_jump: bool = event.position.distance_to(size - Vector2(120, 120)) < 90.0
			if quick and not on_jump and event.position.x > size.x / 2.0:
				_throw()


func _throw() -> void:
	var camera := get_viewport().get_camera_3d()
	var forward := -camera.global_transform.basis.z
	var colour: Color = _paints()[_next]
	_next = (_next + 1) % _paints().size()
	_swatch.color = _paints()[_next]
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	var node := Kit.mesh(ball, colour, camera.global_position + forward * 0.6 - Vector3(0, 0.25, 0), 0.3)
	_world.add_child(node)
	var speed: float = Variations.rule("paint.throw_speed", 24.0)
	_blobs.append({"node": node, "velocity": forward * speed + Vector3(0, 3.0, 0), "colour": colour, "age": 0.0})


func _physics_process(delta: float) -> void:
	if _blobs.is_empty():
		return
	var space := _world.get_world_3d().direct_space_state
	var gravity: float = Variations.rule("world.gravity", 24.0)
	for blob in _blobs.duplicate():
		var node: Node3D = blob.node
		blob.velocity.y -= gravity * delta
		blob.age += delta
		var from := node.global_position
		var to: Vector3 = from + blob.velocity * delta
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = [_player.get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			_splat(hit.position, hit.normal, blob.colour, hit.collider)
		if not hit.is_empty() or blob.age > 5.0:
			node.queue_free()
			_blobs.erase(blob)
		else:
			node.global_position = to


func _splat(at: Vector3, normal: Vector3, colour: Color, collider: Object) -> void:
	if collider.has_meta("target"):
		var target: Node3D = collider.get_meta("target")
		target.call("splatted", colour)
		return
	var disc := SphereMesh.new()
	disc.radius = randf_range(0.35, 0.8)
	disc.height = 0.08
	var splat := Kit.mesh(disc, colour, Vector3.ZERO)
	_world.add_child(splat)
	splat.global_position = at + normal * 0.03
	if absf(normal.y) < 0.95:
		splat.look_at(at + normal, Vector3.UP)
		splat.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	_splats.append(splat)
	if _splats.size() > int(Variations.rule("paint.most_splats")):
		_splats.pop_front().queue_free()


func _sights() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ring := Control.new()
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		var centre := ring.size / 2.0
		ring.draw_arc(centre, 14.0, 0, TAU, 32, Color(1, 1, 1, 0.9), 3.0, true)
		ring.draw_circle(centre, 2.5, Color(1, 1, 1, 0.9)))
	layer.add_child(ring)
	_swatch = ColorRect.new()
	_swatch.color = _paints()[0]
	_swatch.size = Vector2(44, 44)
	_swatch.position = Vector2(28, 28)
	layer.add_child(_swatch)


func _target() -> Node3D:
	var target := Node3D.new()
	target.add_to_group("coin")
	target.set_script(preload("res://layers/splat-fair/target.gd"))
	return target


func _fairground() -> Node3D:
	var zone := Node3D.new()
	# A stall with a row of targets sliding along its counter.
	zone.add_child(Kit.box(Vector3(12, 1.2, 2), Color("c0392b"), Vector3(0, 1.2, -18)))
	zone.add_child(Kit.box(Vector3(12.6, 0.3, 3), Color("f4f1e6"), Vector3(0, 5.2, -18)))
	for x in [-6.0, 6.0]:
		zone.add_child(Kit.box(Vector3(0.3, 5, 0.3), Color("f4f1e6"), Vector3(x, 5.0, -18)))
	for i in 3:
		var slider := Variations.make_item("coin")
		slider.position = Vector3(-4.0 + i * 4.0, 2.4, -18)
		zone.add_child(slider)
		var sweep := 1.4 + 0.5 * i
		slider.tree_entered.connect(func() -> void:
			var slide := slider.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			slide.tween_property(slider, "position:x", slider.position.x + 1.5, sweep)
			slide.tween_property(slider, "position:x", slider.position.x - 1.5, sweep))
	# Bunting between poles, and a few big boards that are fun to paint.
	for i in 14:
		var flag := PrismMesh.new()
		flag.size = Vector3(0.7, 0.8, 0.05)
		var pennant := Kit.mesh(flag, _paints()[i % _paints().size()], Vector3(-9.1 + i * 1.4, 6.2 - 0.6 * sin(PI * i / 13.0), -14))
		pennant.rotation.z = PI
		zone.add_child(pennant)
	zone.add_child(Kit.box(Vector3(8, 5, 0.4), Color("f4f1e6"), Vector3(-16, 5, -8)))
	zone.add_child(Kit.box(Vector3(0.4, 5, 8), Color("f4f1e6"), Vector3(18, 5, 2)))
	return zone


## The `paint.colours` rule as colours.
func _paints() -> Array[Color]:
	var paints: Array[Color] = []
	for hex in Variations.rule("paint.colours"):
		paints.append(Color(str(hex)))
	return paints
