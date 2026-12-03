extends Node
## Slabwise: a whole game from one input. A slab slides over the tower, a tap
## or any key stops it, and only the part over the tower stays. Every number
## and colour is a rule.

var world: Node3D
var _camera: Camera3D
var _label: Label
var _top_size := Vector3.ONE      # the slab the next one must land on
var _top_at := Vector3.ZERO
var _slab: MeshInstance3D
var _along_x := true
var _travel := 0.0
var _speed := 6.0
var _height := 0
var _done := false


func _ready() -> void:
	Variations.set_rule("slab.size", [4.0, 0.6, 4.0])
	Variations.set_rule("slab.speed", 6.0)
	Variations.set_rule("slab.quicken", 0.25)
	Variations.set_rule("slab.snap", 0.12)
	Variations.set_rule("colours", ["e3386b", "f6b93b", "12a87e", "2ee6c5", "2f6bea", "7b4fe0"])
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _build() -> void:
	world = Node3D.new()
	add_child(world)
	var sky := Environment.new()
	# The camera never turns, so the shared backdrop is the sky.
	sky.background_mode = Environment.BG_CANVAS
	sky.background_canvas_max_layer = Jewel.BACKDROP_LAYER
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("8f7fe0")
	sky.ambient_light_energy = 0.55
	var surroundings := WorldEnvironment.new()
	surroundings.environment = sky
	world.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color("d8d0ff")
	world.add_child(sun)
	# A second light from the other side, so no face is black.
	var fill := DirectionalLight3D.new()
	fill.light_color = Jewel.SAPPHIRE
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-30, -140, 0)
	world.add_child(fill)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 14.0
	world.add_child(_camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_label.offset_top = 40
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 56)
	layer.add_child(_label)
	_restart()
	Variations.emit_event("world.ready", {"world": world})


func _restart() -> void:
	for child in world.get_children():
		if child is MeshInstance3D:
			child.queue_free()
	var size_rule: Array = Variations.rule("slab.size")
	_top_size = Vector3(size_rule[0], size_rule[1], size_rule[2])
	_top_at = Vector3.ZERO
	_height = 0
	_done = false
	_speed = float(Variations.rule("slab.speed", 6.0))
	_box(_top_size * Vector3(1, 6, 1), _top_at - Vector3(0, _top_size.y * 3.5, 0), 0)
	_box(_top_size, _top_at, 0)
	_aim()
	_next()
	_label.text = "Tap to stop the slab"


func _box(size: Vector3, at: Vector3, tint: int) -> MeshInstance3D:
	var colours: Array = Variations.rule("colours")
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(str(colours[tint % colours.size()]))
	mesh.material = material
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.position = at
	world.add_child(box)
	return box


func _next() -> void:
	_along_x = not _along_x
	_travel = -7.0
	_slab = _box(_top_size, _top_at + Vector3(0, _top_size.y, 0), _height + 1)


func _aim() -> void:
	var look := _top_at + Vector3(0, 1.5, 0)
	_camera.position = look + Vector3(12, 10, 12)
	_camera.look_at(look)


func _process(delta: float) -> void:
	if _done or _slab == null:
		return
	_travel += _speed * delta
	if absf(_travel) > 7.0:
		_speed = -_speed
		_travel = clampf(_travel, -7.0, 7.0)
	var base := _top_at + Vector3(0, _top_size.y, 0)
	_slab.position = base + (Vector3(_travel, 0, 0) if _along_x else Vector3(0, 0, _travel))
	var want := _top_at.y + 1.5
	_camera.position.y = lerpf(_camera.position.y, want + 10.0, delta * 3.0)


func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)
	if not tapped or world == null:
		return
	if _done:
		_restart()
	else:
		_place()


## Keeps the part of the sliding slab that is over the one below.
func _place() -> void:
	var miss := _travel
	var room := _top_size.x if _along_x else _top_size.z
	var perfect := absf(miss) <= float(Variations.rule("slab.snap", 0.12))
	if perfect:
		miss = 0.0
	var kept := room - absf(miss)
	if kept <= 0.05:
		_done = true
		_slab.queue_free()
		_slab = null
		_label.text = "%d high. Tap to go again" % _height
		Variations.emit_event("tower.done", {"height": _height})
		return
	_top_at.y += _top_size.y
	if _along_x:
		_top_size.x = kept
		_top_at.x += miss / 2.0
	else:
		_top_size.z = kept
		_top_at.z += miss / 2.0
	(_slab.mesh as BoxMesh).size = _top_size
	_slab.position = _top_at
	_height += 1
	_speed = (absf(_speed) + float(Variations.rule("slab.quicken", 0.25))) * signf(_speed)
	_label.text = str(_height)
	Variations.emit_event("slab.placed", {"height": _height, "perfect": perfect, "slab": _slab, "world": world})
	_next()
