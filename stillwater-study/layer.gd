extends Node
## Stillwater Study: a first-person puzzle root with no walking. You stand in
## the middle of a room, turn a quarter at a time, and touch things. Nothing
## uses physics: a touch is matched to whatever is drawn nearest to it.
##
## The puzzle: the cabinet's three dials want three colours. Two are on a
## painting behind a curtain, the third shows on the desk once the lamp is
## lit. The cabinet holds the key to the door.

var room: Node3D
var _camera: Camera3D
var _facing := 0                  # 0 north, 1 east, 2 south, 3 west
var _things: Array[Dictionary] = []
var _dials: Array[int] = [0, 0, 0]
var _dial_nodes: Array[MeshInstance3D] = []
var _note: Label
var _has_key := false
var _open := false
var _done := false
var _tint := {}
var _swipe_from := Vector2.ZERO


func _ready() -> void:
	Variations.set_rule("lock.code", [2, 0, 3])
	Variations.set_rule("lock.colours", ["e3386b", "f6b93b", "2ee6c5", "2f6bea"])
	Variations.set_rule("turn.seconds", 0.35)
	Variations.set_rule("room.colours", {"wall": "43368a", "floor": "2c2447", "wood": "6e58cf", "cloth": "e3386b", "lamp": "f6b93b"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _colour(index: int) -> Color:
	var colours: Array = Variations.rule("lock.colours")
	return Color(str(colours[index % colours.size()]))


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
	room.add_child(box)
	return box


func _thing(thing_name: String, node: Node3D, reach := 90.0) -> void:
	_things.append({"name": thing_name, "node": node, "reach": reach})


func _build() -> void:
	var colours: Dictionary = Variations.rule("room.colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	room = Node3D.new()
	add_child(room)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("17141f")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("a99cf0")
	sky.ambient_light_energy = 0.9
	var surroundings := WorldEnvironment.new()
	surroundings.environment = sky
	room.add_child(surroundings)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 3.2, 0)
	glow.omni_range = 9.0
	glow.light_energy = 1.4
	glow.light_color = Color("ffe2a6")
	room.add_child(glow)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 1.6, 0)
	_camera.fov = 70.0
	room.add_child(_camera)
	_box(Vector3(8, 0.2, 8), Vector3(0, -0.1, 0), _tint.floor)
	_box(Vector3(8, 0.2, 8), Vector3(0, 3.7, 0), _tint.floor)
	for side in 4:
		var out := Vector3.FORWARD.rotated(Vector3.UP, -side * PI / 2.0)
		var wall := _box(Vector3(8, 3.8, 0.2), out * 4.0 + Vector3(0, 1.8, 0), _tint.wall.darkened(0.08 * side))
		wall.rotation.y = -side * PI / 2.0
	# North: the cabinet and its three dials.
	_box(Vector3(2.6, 1.6, 0.6), Vector3(0, 1.5, -3.6), _tint.wood)
	for i in 3:
		var dial := _box(Vector3(0.5, 0.5, 0.1), Vector3(-0.8 + i * 0.8, 1.5, -3.25), _colour(0), 0.4)
		_dial_nodes.append(dial)
		_thing("dial %d" % (i + 1), dial, 70.0)
	# East: a painting behind a curtain. It shows the first two colours.
	var code: Array = Variations.rule("lock.code")
	_box(Vector3(0.1, 1.4, 2.2), Vector3(3.85, 1.7, 0), _tint.wood)
	_box(Vector3(0.1, 0.7, 0.7), Vector3(3.78, 1.7, -0.5), _colour(int(code[0])), 0.5)
	_box(Vector3(0.1, 0.7, 0.7), Vector3(3.78, 1.7, 0.5), _colour(int(code[1])), 0.5)
	_thing("curtain", _box(Vector3(0.1, 1.7, 2.6), Vector3(3.7, 1.7, 0), _tint.cloth), 170.0)
	# South: a desk, a lamp, and a card that only shows in lamplight.
	_box(Vector3(2.4, 0.15, 1.0), Vector3(0, 0.9, 3.3), _tint.wood)
	_box(Vector3(0.15, 0.9, 0.9), Vector3(-1.1, 0.45, 3.3), _tint.wood)
	_box(Vector3(0.15, 0.9, 0.9), Vector3(1.1, 0.45, 3.3), _tint.wood)
	_thing("lamp", _box(Vector3(0.35, 0.6, 0.35), Vector3(-0.7, 1.3, 3.3), _tint.lamp.darkened(0.6)), 80.0)
	var card := _box(Vector3(0.5, 0.5, 0.05), Vector3(0.5, 1.3, 3.5), _colour(int(code[2])), 0.6)
	card.visible = false
	_things.append({"name": "card", "node": card, "reach": 0.0})
	# West: the door.
	_thing("door", _box(Vector3(0.1, 2.8, 1.5), Vector3(-3.85, 1.4, 0), _tint.wood.darkened(0.3)), 200.0)
	_box(Vector3(0.12, 0.15, 0.15), Vector3(-3.78, 1.4, -0.5), _tint.lamp)
	var layer := CanvasLayer.new()
	add_child(layer)
	_note = Label.new()
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -80
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", 28)
	layer.add_child(_note)
	_say("Swipe or use the arrow keys to look around. Touch things")
	Variations.emit_event("world.ready", {"room": room})


func _say(text: String) -> void:
	_note.text = text


func _find(thing_name: String) -> Node3D:
	for thing in _things:
		if thing.name == thing_name:
			return thing.node
	return null


func _turn(way: int) -> void:
	_facing = posmod(_facing + way, 4)
	var spin := create_tween()
	spin.tween_property(_camera, "rotation:y", _camera.rotation.y - way * PI / 2.0, float(Variations.rule("turn.seconds", 0.35)))
	Variations.emit_event("view.turned", {"facing": _facing})


func _unhandled_input(event: InputEvent) -> void:
	if room == null or _done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT, KEY_A]:
			_turn(-1)
		elif event.keycode in [KEY_RIGHT, KEY_D]:
			_turn(1)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_swipe_from = event.position
		elif absf(event.position.x - _swipe_from.x) > 90.0:
			_turn(1 if event.position.x < _swipe_from.x else -1)
		else:
			_touch(event.position)


## The nearest touchable thing in front of the camera, within its reach.
func _touch(point: Vector2) -> void:
	var best := ""
	var best_gap := INF
	for thing in _things:
		var node: Node3D = thing.node
		if not node.visible or thing.reach <= 0.0 or _camera.is_position_behind(node.global_position):
			continue
		var gap := _camera.unproject_position(node.global_position).distance_to(point)
		if gap < thing.reach and gap < best_gap:
			best = thing.name
			best_gap = gap
	if best != "":
		Variations.emit_event("thing.touched", {"thing": best})
		_use(best)


func _use(thing_name: String) -> void:
	if thing_name.begins_with("dial"):
		if _open:
			return
		var index := int(thing_name.right(1)) - 1
		var colours: Array = Variations.rule("lock.colours")
		_dials[index] = (_dials[index] + 1) % colours.size()
		var material: StandardMaterial3D = (_dial_nodes[index].mesh as BoxMesh).material
		material.albedo_color = _colour(_dials[index])
		material.emission = _colour(_dials[index])
		var code: Array = Variations.rule("lock.code")
		if _dials[0] == int(code[0]) and _dials[1] == int(code[1]) and _dials[2] == int(code[2]):
			_open = true
			_thing("key", _box(Vector3(0.4, 0.15, 0.1), Vector3(0, 0.55, -3.2), _tint.lamp, 1.2), 90.0)
			_say("The cabinet clicks, and a key drops out")
			Variations.emit_event("cabinet.opened", {})
	elif thing_name == "curtain":
		_find("curtain").visible = false
		_say("Behind the curtain: a painting of two colours")
	elif thing_name == "lamp":
		var lamp := _find("lamp") as MeshInstance3D
		var material: StandardMaterial3D = (lamp.mesh as BoxMesh).material
		material.albedo_color = _tint.lamp
		material.emission_enabled = true
		material.emission = _tint.lamp
		material.emission_energy_multiplier = 2.0
		_find("card").visible = true
		_say("In the lamplight a coloured card shows on the desk")
	elif thing_name == "key":
		_has_key = true
		_find("key").visible = false
		_say("You have the key")
	elif thing_name == "door":
		if _has_key:
			_done = true
			_find("door").visible = false
			_box(Vector3(0.05, 2.8, 1.5), Vector3(-3.88, 1.4, 0), Color("f0ecfa"), 2.5)
			_say("The door swings open. You are out of the study")
			Variations.emit_event("door.opened", {})
		else:
			_say("The door is locked")
