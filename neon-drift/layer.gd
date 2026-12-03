extends Node
## Neon Drift, by Rio: Starter World with almost nothing left showing. The
## meadow is replaced by a night circuit, the runner by a hover car seen from
## above, the coins by energy cells that buy boosts, and there are rivals
## and three laps to beat.
##
## It does this with only what Starter World leaves open: it re-registers the
## `meadow` zone and the `coin` item under their own names, fills the `player`
## slot, and sets rules. Gravity is sealed and is left alone. The counter, the
## messages and the touch controls are still the root's.

const Kit := preload("res://layers/starter-world/kit.gd")
const Track := preload("res://layers/neon-drift/track.gd")
const Car := preload("res://layers/neon-drift/car.gd")
const Grid := preload("res://layers/neon-drift/grid.gdshader")

const PINK := Color("ff3dcb")
const CYAN := Color("3df5ff")
const GOLD := Color("ffe14d")
const RIVALS := [Color("ff7a3d"), Color("8dff3d"), Color("b47dff")]

var _car: CharacterBody3D
var _rivals: Array = []
var _status: Label
var _last_angle := 0.0
var _travelled := 0.0
var _lap := 1
var _clock := 0.0
var _racing := false
var _finished := false


func _ready() -> void:
	Variations.set_rule("sky.time", 0.0)
	Variations.set_rule("world.fall_limit", -20.0)
	Variations.set_rule("drift.top_speed", 30.0)
	Variations.set_rule("drift.turn", 4.5)
	Variations.set_rule("drift.grip", 2.2)
	Variations.set_rule("drift.boost", 1.7)
	Variations.set_rule("drift.boost_seconds", 1.6)
	Variations.set_rule("drift.laps", 3)
	Variations.set_rule("drift.rival_speed", 0.52)
	Variations.set_rule("drift.view", 62.0)
	Variations.fill_slot("player", func() -> Node3D: return Car.new())
	Variations.register_item("coin", _cell)
	Variations.register_zone("meadow", _circuit)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			_car = payload.player
			_darken(payload.world)
			_last_angle = Track.angle_of(_car.global_position)
			_racing = true
			Variations.emit_event("hud.message", {"text": "Three laps. Cells buy boosts."})
		"collected":
			if _car != null and payload.get("item") == "coin":
				_car.boosts += 1


func _physics_process(delta: float) -> void:
	if not _racing:
		return
	for rival in _rivals:
		rival.angle -= float(Variations.rule("drift.rival_speed", 0.52)) * rival.pace * delta
		rival.sway += delta * rival.pace
		var lane := sin(rival.sway * 0.7) * 0.6
		var at := Track.point(rival.angle, lane)
		rival.body.global_position = at
		var f := Track.forward(rival.angle)
		rival.body.rotation.y = atan2(-f.x, -f.z)
	if _finished:
		return
	_clock += delta
	var angle := Track.angle_of(_car.global_position)
	_travelled -= wrapf(angle - _last_angle, -PI, PI)
	_last_angle = angle
	var laps: int = Variations.rule("drift.laps", 3)
	if _travelled >= TAU * _lap:
		if _lap >= laps:
			_finished = true
			Variations.emit_event("race.finished", {"seconds": _clock})
			Variations.emit_event("hud.message", {"text": "Finished in %s" % _time(_clock)})
		else:
			_lap += 1
			Variations.emit_event("hud.message", {"text": "Lap %d of %d" % [_lap, laps]})
	_status.text = "LAP %d/%d   %s   BOOST %d" % [mini(_lap, laps), laps, _time(_clock), _car.boosts]


func _time(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


## The root lights its world for a meadow at night. Turn that into a black
## sky and let the unlit colours carry the picture.
func _darken(world: Node3D) -> void:
	for child in world.get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("07040f")
			env.ambient_light_color = Color("2a1a4a")
			env.ambient_light_energy = 0.4
			env.glow_enabled = true
			env.glow_intensity = 1.2
			env.glow_bloom = 0.25
		elif child is DirectionalLight3D:
			child.light_energy = 0.15
			child.shadow_enabled = false


func _circuit() -> Node3D:
	var zone := Node3D.new()

	var floor_body := Kit.box(Vector3(260, 2, 260), Color("05030a"), Vector3.ZERO)
	zone.add_child(floor_body)
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	var grid := MeshInstance3D.new()
	grid.mesh = plane
	var grid_material := ShaderMaterial.new()
	grid_material.shader = Grid
	grid.material_override = grid_material
	grid.position = Vector3(0, 0.02, 0)
	zone.add_child(grid)

	var n := Track.SEGMENTS
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		zone.add_child(_wall(Track.point(a, 1.08), Track.point(b, 1.08), PINK))
		zone.add_child(_wall(Track.point(a, -1.08), Track.point(b, -1.08), CYAN))
		_road(zone, a, b)
		if i % 4 == 0:
			var dash := BoxMesh.new()
			dash.size = Vector3(0.25, 0.05, 2.0)
			var mark := _glow(dash, Color("5a4a8a"), Track.point(a) + Vector3(0, 0.06, 0))
			var f := Track.forward(a)
			mark.rotation.y = atan2(-f.x, -f.z)
			zone.add_child(mark)

	# Start line across the road where the car begins.
	for step in 8:
		var lane := -0.875 + step * 0.25
		var tile := BoxMesh.new()
		tile.size = Vector3(1.3, 0.05, 1.3)
		zone.add_child(_glow(tile, Color.WHITE if step % 2 == 0 else Color("4a4a5a"), Track.point(-0.03, lane) + Vector3(0, 0.07, 0)))

	for i in 16:
		var cell := Variations.make_item("coin")
		cell.position = Track.point(-TAU * (i + 0.6) / 16.0, 0.6 if i % 2 == 0 else -0.6) + Vector3(0, 1.0, 0)
		zone.add_child(cell)

	for i in RIVALS.size():
		var rival := _rival(RIVALS[i])
		zone.add_child(rival)
		_rivals.append({"body": rival, "angle": [0.14, -0.2, -0.45][i], "pace": 1.0 - i * 0.07, "sway": i * 2.0})

	# Towers outside the road, so speed has something to be measured against.
	for i in 14:
		var a := TAU * i / 14.0 + 0.2
		var height := 4.0 + (i * 7 % 5) * 3.0
		var block := BoxMesh.new()
		block.size = Vector3(5, height, 5)
		var at := Track.point(a, 3.6)
		zone.add_child(_glow(block, Color("140a26"), at + Vector3(0, height / 2.0, 0)))
		var cap := BoxMesh.new()
		cap.size = Vector3(5.2, 0.3, 5.2)
		zone.add_child(_glow(cap, PINK if i % 2 == 0 else CYAN, at + Vector3(0, height, 0)))

	var layer := CanvasLayer.new()
	_status = Label.new()
	_status.position = Vector2(24, 24)
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", CYAN)
	_status.add_theme_color_override("font_outline_color", Color("07040f"))
	_status.add_theme_constant_override("outline_size", 6)
	layer.add_child(_status)
	zone.add_child(layer)
	return zone


func _road(zone: Node3D, a: float, b: float) -> void:
	var from := Track.point(a)
	var to := Track.point(b)
	var slab := BoxMesh.new()
	slab.size = Vector3(Track.HALF_WIDTH * 2.1, 0.04, from.distance_to(to) + 0.4)
	var road := _glow(slab, Color("0d0818"), (from + to) / 2.0 + Vector3(0, 0.03, 0))
	road.rotation.y = atan2(-(to - from).x, -(to - from).z)
	zone.add_child(road)


func _wall(from: Vector3, to: Vector3, color: Color) -> StaticBody3D:
	var size := Vector3(0.5, 1.4, from.distance_to(to) + 0.3)
	var body := StaticBody3D.new()
	body.position = (from + to) / 2.0 + Vector3(0, size.y / 2.0, 0)
	body.rotation.y = atan2(-(to - from).x, -(to - from).z)
	var m := BoxMesh.new()
	m.size = size
	body.add_child(_glow(m, color, Vector3.ZERO))
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body


## A rival: something solid that laps the circuit by itself. One starts
## behind the player and comes past; the other two are ahead to be caught.
func _rival(color: Color) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	var hull := PrismMesh.new()
	hull.size = Vector3(1.6, 2.6, 0.5)
	var nose := _glow(hull, color, Vector3(0, 0.6, 0))
	nose.rotation.x = -PI / 2.0
	body.add_child(nose)
	var shape := SphereShape3D.new()
	shape.radius = 1.0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, 0.9, 0)
	body.add_child(collider)
	return body


## Takes the place of the root's coin: same group and same event, so the
## root's counter still counts them, but each one is also a boost.
func _cell() -> Node3D:
	var cell := Node3D.new()
	cell.add_to_group("coin")
	var gem := BoxMesh.new()
	gem.size = Vector3(0.9, 0.9, 0.9)
	var core := _glow(gem, GOLD, Vector3.ZERO)
	core.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
	cell.add_child(core)
	cell.add_child(Kit.trigger(1.6, func() -> void:
		if cell.is_queued_for_deletion():
			return
		Variations.emit_event("collected", {"item": "coin"})
		cell.queue_free()))
	cell.tree_entered.connect(func() -> void:
		cell.create_tween().set_loops().tween_property(cell, "rotation:y", TAU, 1.2).from(0.0))
	return cell


static func _glow(shape: Mesh, color: Color, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	node.material_override = m
	node.position = at
	return node
