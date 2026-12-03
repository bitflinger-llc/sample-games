extends Node
## Tramline Dash: a lane runner root. The runner stays put and the track
## comes to it, so nothing ever travels far from the middle of the world.
## Whether something is hit is a sum on lane, distance and height.

const LANE := 2.2
const AHEAD := 90.0

var track: Node3D
var _runner: MeshInstance3D
var _label: Label
var _note: Label
var _things: Array[Dictionary] = []   # {node, lane, kind}
var _lane := 1
var _height := 0.0
var _rise := 0.0
var _duck := 0.0
var _speed := 0.0
var _metres := 0.0
var _tokens := 0
var _to_row := 0.0
var _over := false
var _over_at := 0
var _swipe_from := Vector2.ZERO
var _swiped := false
var _hud: CanvasLayer
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Variations.set_rule("run.speed", 13.0)
	Variations.set_rule("run.quicken", 0.25)
	Variations.set_rule("run.fastest", 30.0)
	Variations.set_rule("rows.gap", 13.0)
	Variations.set_rule("rows.kinds", ["low", "high", "full", "full", "token", "token", "clear", "clear"])
	Variations.set_rule("hop.height", 1.5)
	Variations.set_rule("seed", 0)
	Variations.set_rule("sky.hour", 14.0)
	Variations.set_rule("colours", {"sky": "211b33", "track": "2c2447", "rail": "7b4fe0", "runner": "f6b93b", "low": "e3386b", "high": "2f6bea", "full": "6e58cf", "token": "2ee6c5"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _box(size: Vector3, at: Vector3, colour: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	mesh.material = material
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.position = at
	track.add_child(box)
	return box


func _build() -> void:
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	var seed_rule := int(Variations.rule("seed", 0))
	if seed_rule == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_rule
	track = Node3D.new()
	add_child(track)
	var sky := Environment.new()
	# The faceted sky every game shares, at the hour the rule says.
	var heavens := Sky.new()
	heavens.sky_material = Jewel.new_sky_material(float(Variations.rule("sky.hour", 14.0)))
	sky.background_mode = Environment.BG_SKY
	sky.sky = heavens
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("8f7fe0")
	sky.ambient_light_energy = 0.7
	sky.fog_enabled = true
	sky.fog_light_color = _tint.sky
	sky.fog_density = 0.012
	var surroundings := WorldEnvironment.new()
	surroundings.environment = sky
	track.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 25, 0)
	sun.light_color = Color("d8d0ff")
	track.add_child(sun)
	# A second light from the other side, so no face is black.
	var fill := DirectionalLight3D.new()
	fill.light_color = Jewel.SAPPHIRE
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-30, -140, 0)
	track.add_child(fill)
	_box(Vector3(LANE * 3.0 + 0.6, 0.2, AHEAD + 20.0), Vector3(0, -0.1, -AHEAD / 2.0 + 8.0), _tint.track)
	for rail in [-1.5, -0.5, 0.5, 1.5]:
		_box(Vector3(0.08, 0.06, AHEAD + 20.0), Vector3(rail * LANE, 0.03, -AHEAD / 2.0 + 8.0), _tint.rail)
	var body := CapsuleMesh.new()
	body.radius = 0.38
	body.height = 1.6
	var material := StandardMaterial3D.new()
	material.albedo_color = _tint.runner
	body.material = material
	_runner = MeshInstance3D.new()
	_runner.mesh = body
	track.add_child(_runner)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4.6, 7.5)
	camera.rotation_degrees = Vector3(-22, 0, 0)
	camera.fov = 62.0
	track.add_child(camera)
	_hud = CanvasLayer.new()
	add_child(_hud)
	_label = Label.new()
	_label.position = Vector2(28, 18)
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", Color("f0ecfa"))
	_hud.add_child(_label)
	_note = Label.new()
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -70
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", 26)
	_note.add_theme_color_override("font_color", Color("f0ecfa"))
	_note.text = "Swipe to change lane, hop and duck"
	_hud.add_child(_note)
	_things.clear()
	_lane = 1
	_height = 0.0
	_rise = 0.0
	_duck = 0.0
	_metres = 0.0
	_tokens = 0
	_speed = float(Variations.rule("run.speed", 13.0))
	_to_row = 30.0
	_over = false
	Variations.emit_event("world.ready", {"track": track, "environment": sky, "sky": heavens.sky_material, "sun": sun, "fill": fill})


## One row across the three lanes. At least one lane is never `full`.
func _lay_row() -> void:
	var kinds: Array = Variations.rule("rows.kinds")
	var row := []
	for lane in 3:
		row.append(str(kinds[_rng.randi() % kinds.size()]))
	if not row.has("clear") and not row.has("token") and not row.has("low") and not row.has("high"):
		row[_rng.randi() % 3] = "clear"
	for lane in 3:
		var x := (lane - 1) * LANE
		var node: MeshInstance3D = null
		match row[lane]:
			"low": node = _box(Vector3(LANE * 0.85, 0.7, 0.5), Vector3(x, 0.35, -AHEAD), _tint.low)
			"high": node = _box(Vector3(LANE * 0.85, 0.9, 0.5), Vector3(x, 1.75, -AHEAD), _tint.high)
			"full": node = _box(Vector3(LANE * 0.85, 2.4, 1.2), Vector3(x, 1.2, -AHEAD), _tint.full)
			"token": node = _box(Vector3(0.5, 0.5, 0.5), Vector3(x, 0.9, -AHEAD), _tint.token, 1.0)
		if node != null:
			_things.append({"node": node, "lane": lane, "kind": row[lane]})


func _act(way: Vector2i) -> void:
	if way.x != 0:
		_lane = clampi(_lane + way.x, 0, 2)
	elif way.y < 0 and _height <= 0.0:
		_rise = sqrt(2.0 * 26.0 * float(Variations.rule("hop.height", 1.5)))
		_duck = 0.0
	elif way.y > 0:
		_duck = 0.65
		_rise = minf(_rise, -12.0) if _height > 0.0 else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if track == null:
		return
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			track.queue_free()
			_hud.queue_free()
			_build()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A: _act(Vector2i.LEFT)
			KEY_RIGHT, KEY_D: _act(Vector2i.RIGHT)
			KEY_UP, KEY_W, KEY_SPACE: _act(Vector2i.UP)
			KEY_DOWN, KEY_S: _act(Vector2i.DOWN)
	elif event is InputEventScreenTouch and event.pressed:
		_swipe_from = event.position
		_swiped = false
	elif event is InputEventScreenDrag and not _swiped:
		var pull: Vector2 = event.position - _swipe_from
		if pull.length() > 40.0:
			_swiped = true
			_act(Vector2i(signi(int(pull.x)), 0) if absf(pull.x) > absf(pull.y) else Vector2i(0, signi(int(pull.y))))


func _process(delta: float) -> void:
	if track == null or _over:
		return
	_speed = minf(float(Variations.rule("run.fastest", 30.0)), _speed + float(Variations.rule("run.quicken", 0.25)) * delta)
	_metres += _speed * delta
	_rise -= 26.0 * delta
	_height = maxf(0.0, _height + _rise * delta)
	_duck = maxf(0.0, _duck - delta)
	var ducking := _duck > 0.0 and _height <= 0.0
	_runner.scale = Vector3(1, 0.5 if ducking else 1.0, 1)
	_runner.position = Vector3(lerpf(_runner.position.x, (_lane - 1) * LANE, minf(1.0, delta * 16.0)), _height + (0.4 if ducking else 0.8), 0)
	_to_row -= _speed * delta
	if _to_row <= 0.0:
		_to_row = float(Variations.rule("rows.gap", 13.0)) * _speed / float(Variations.rule("run.speed", 13.0))
		_lay_row()
	for thing in _things.duplicate():
		var node: MeshInstance3D = thing.node
		node.position.z += _speed * delta
		if thing.kind == "token":
			node.rotation.y += delta * 4.0
		var here: bool = thing.lane == _lane and absf(node.position.z) < 0.7
		if here and thing.kind == "token":
			_tokens += 1
			Variations.emit_event("token.taken", {"tokens": _tokens})
			node.queue_free()
			_things.erase(thing)
		elif here and (thing.kind == "full" or (thing.kind == "low" and _height < 0.6) or (thing.kind == "high" and not ducking)):
			_over = true
			_over_at = Time.get_ticks_msec()
			_note.text = "%d metres and %d tokens. Touch to run again" % [int(_metres), _tokens]
			Variations.emit_event("run.ended", {"metres": int(_metres), "tokens": _tokens})
		elif node.position.z > 10.0:
			node.queue_free()
			_things.erase(thing)
	_label.text = "%d m     Tokens %d" % [int(_metres), _tokens]
	if _metres > 60.0 and not _over:
		_note.text = ""
