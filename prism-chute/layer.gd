extends Node
## Prism Chute: a tunnel runner built on Starter World. The meadow becomes a
## long neon chute, the coin becomes a shard, and the parent's physics hook
## pushes the player forward faster and faster. The sky is not something the
## root opens, so the layer darkens it by reaching into the world it is handed.

const Kit := preload("res://layers/starter-world/kit.gd")
const Runner := preload("res://layers/prism-chute/runner.gd")

const LENGTH := 900.0
const WIDTH := 8.0
const LANES := [-2.7, 0.0, 2.7]

var _pace := 0.0
var _player: CharacterBody3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	Variations.set_rule("runner.start_pace", 14.0)
	Variations.set_rule("runner.top_pace", 34.0)
	Variations.set_rule("runner.gain", 0.45)
	Variations.set_rule("player.speed", 9.0)
	Variations.set_rule("player.jump_height", 2.0)
	Variations.set_rule("player.double_jump", false)
	Variations.set_rule("world.fall_limit", -12.0)
	Variations.set_rule("sky.time", 0.0)
	# The chute's four neon colours, as hex: shards, high bars, the rings, low
	# bars. Unlike the runner's pace, these are not sealed.
	Variations.set_rule("chute.neon", ["39f0d0", "ff3fa4", "7a5cff", "ffe14a"])
	Variations.register_item("coin", _shard)
	Variations.register_zone("meadow", _chute)
	Variations.fill_slot("player", func() -> Node3D: return Runner.new())
	Variations.event.connect(_on_event)
	_pace = Variations.rule("runner.start_pace")


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			_player = payload.player
			_darken(payload.world)
			Variations.emit_event("hud.message", {"text": "Steer and hop. The chute only gets faster"})
		"player.physics":
			var player: CharacterBody3D = payload.player
			_pace = minf(_pace + float(Variations.rule("runner.gain")) * payload.delta, Variations.rule("runner.top_pace"))
			player.velocity.z = -_pace
			player._body.rotation.y *= 0.5
		"player.fell":
			_pace = Variations.rule("runner.start_pace")
			Variations.emit_event("hud.message", {"text": "Out the far end. Again, faster"})


func _crash() -> void:
	if _player == null:
		return
	_player.position = _player.spawn
	_player.velocity = Vector3.ZERO
	_pace = Variations.rule("runner.start_pace")
	Variations.emit_event("hud.message", {"text": "Clipped a bar. Back to the top"})


func _darken(world: Node3D) -> void:
	for child in world.get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("05030c")
			env.fog_enabled = true
			env.fog_light_color = Color("140a2e")
			env.fog_density = 0.012
		elif child is DirectionalLight3D:
			child.shadow_enabled = false


func _chute() -> Node3D:
	var zone := Node3D.new()
	var floor_at := Vector3(0, 0, -LENGTH / 2.0 + 8.0)
	zone.add_child(Kit.box(Vector3(WIDTH, 1, LENGTH), Color("1a1238"), floor_at))
	for side in [-1.0, 1.0]:
		var rail := Kit.box(Vector3(0.4, 4, LENGTH), Color("1a1238"), floor_at + Vector3(side * (WIDTH / 2.0 + 0.2), 3, 0))
		(rail.get_child(0) as MeshInstance3D).visible = false
		zone.add_child(rail)
	zone.add_child(_rings())
	zone.add_child(_stripes())
	var z := -40.0
	var shard_lane := 1
	while z > -LENGTH + 30.0:
		var open := _rng.randi_range(0, 2)
		var low := _rng.randf() < 0.3
		for lane in 3:
			if low or lane != open:
				zone.add_child(_bar(Vector3(LANES[lane], 0, z), low))
		shard_lane = open
		for step in 2:
			var shard := Variations.make_item("coin")
			shard.position = Vector3(LANES[shard_lane], 2.6 if low else 1.1, z + (0.0 if low else -5.0 - step * 4.0))
			zone.add_child(shard)
			if low:
				break
		z -= _rng.randf_range(20.0, 30.0)
	return zone


## Every ring of the tunnel in one draw call: a MultiMesh of glowing panels.
func _rings() -> MultiMeshInstance3D:
	var panel := BoxMesh.new()
	panel.size = Vector3(2.6, 0.25, 1.2)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	panel.material = paint
	var per_ring := 10
	var rings := int(LENGTH / 7.0)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = panel
	multi.instance_count = per_ring * rings
	for ring in rings:
		var twist := ring * 0.11
		for i in per_ring:
			var angle := TAU * i / per_ring + twist
			var basis := Basis(Vector3.BACK, angle + PI / 2.0)
			var origin := Vector3(cos(angle) * 7.5, 2.5 + sin(angle) * 7.5, 6.0 - ring * 7.0)
			var index := ring * per_ring + i
			multi.set_instance_transform(index, Transform3D(basis, origin))
			var colour: Color = _neon()[(ring + i / 3) % _neon().size()]
			multi.set_instance_color(index, colour if (i + ring) % 2 == 0 else colour.darkened(0.7))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	return node


func _stripes() -> MultiMeshInstance3D:
	var dash := BoxMesh.new()
	dash.size = Vector3(0.12, 0.02, 3.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("7a5cff")
	dash.material = paint
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = dash
	var count := int(LENGTH / 6.0)
	multi.instance_count = count * 2
	for i in count:
		for side in 2:
			multi.set_instance_transform(i * 2 + side, Transform3D(Basis(), Vector3(-1.35 + side * 2.7, 0.02, 6.0 - i * 6.0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	return node


func _bar(at: Vector3, low: bool) -> Node3D:
	var bar := Node3D.new()
	bar.position = at
	var shape := BoxMesh.new()
	shape.size = Vector3(2.5, 0.7 if low else 2.6, 0.5)
	var colour: Color = _neon()[3] if low else _neon()[1]
	bar.add_child(Kit.mesh(shape, colour, Vector3(0, shape.size.y / 2.0, 0), 2.0))
	var touch := Kit.trigger(0.55 if low else 1.25, _crash)
	touch.position = Vector3(0, 0.35 if low else 1.2, 0)
	bar.add_child(touch)
	return bar


func _shard() -> Node3D:
	var shard := Node3D.new()
	shard.add_to_group("coin")
	var prism := PrismMesh.new()
	prism.size = Vector3(0.6, 0.9, 0.3)
	shard.add_child(Kit.mesh(prism, _neon()[0], Vector3.ZERO, 2.5))
	shard.add_child(Kit.trigger(1.0, func() -> void:
		if shard.is_queued_for_deletion():
			return
		Variations.emit_event("collected", {"item": "coin"})
		shard.queue_free()))
	shard.tree_entered.connect(func() -> void:
		shard.create_tween().set_loops().tween_property(shard, "rotation:y", TAU, 1.2).from(0.0))
	return shard


## The `chute.neon` rule as colours.
func _neon() -> Array[Color]:
	var neon: Array[Color] = []
	for hex in Variations.rule("chute.neon"):
		neon.append(Color(str(hex)))
	return neon
