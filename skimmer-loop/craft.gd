extends Node3D
## One skimmer: a low hover-craft in a jewel colour with a glow under it.
## Yours and the bots' move by `drive`; other players' follow what their
## devices last said, carried on at their speed and eased into place, so they
## glide between messages instead of jumping.

const Track := preload("res://layers/skimmer-loop/track.gd")

var heading := 0.0
var speed := 0.0
var drift := Vector3.ZERO   # the way it is really going: it lags the nose a little
var lap := 0
var halfway := false
var finished := false
var last_t := 0.0
var boost := 0.0
var steer_shown := 0.0
var solid := true           # false for the practice echo: nothing bumps it

var _goal := Vector3.ZERO
var _goal_heading := 0.0
var _goal_speed := 0.0
var _heard := false
var _tag: Label3D
var _hull: Node3D
var _glow: MeshInstance3D
var _bubble: Label3D
var _bubble_left := 0.0


func _init(colour: Color, name_tag := "", ghost := false) -> void:
	solid = not ghost
	_hull = Node3D.new()
	add_child(_hull)
	var body := BoxMesh.new()
	body.size = Vector3(1.6, 0.45, 2.6)
	_hull.add_child(_part(body, colour, Vector3(0, 0.75, 0.1), ghost))
	var nose := PrismMesh.new()
	nose.size = Vector3(1.6, 0.45, 1.1)
	var front := _part(nose, colour.lightened(0.25), Vector3(0, 0.75, -1.75), ghost)
	front.rotation.x = -PI / 2.0
	_hull.add_child(front)
	var dome := SphereMesh.new()
	dome.radius = 0.42
	dome.height = 0.6
	dome.radial_segments = 10
	dome.rings = 5
	_hull.add_child(_part(dome, Jewel.PEARL, Vector3(0, 1.05, 0.2), ghost))
	for x in [-0.95, 0.95]:
		var fin := BoxMesh.new()
		fin.size = Vector3(0.15, 0.6, 0.9)
		_hull.add_child(_part(fin, colour.darkened(0.3), Vector3(x, 1.0, 1.0), ghost))
	var pad := CylinderMesh.new()
	pad.top_radius = 1.1
	pad.bottom_radius = 1.3
	pad.height = 0.08
	pad.radial_segments = 12
	_glow = _part(pad, colour, Vector3(0, 0.25, 0), ghost, 0.0 if ghost else 2.5)
	_hull.add_child(_glow)
	if name_tag != "":
		_tag = Label3D.new()
		_tag.text = name_tag
		_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tag.font_size = 48
		_tag.outline_size = 10
		_tag.modulate = colour.lightened(0.4)
		_tag.position = Vector3(0, 2.4, 0)
		_tag.fixed_size = false
		_tag.pixel_size = 0.01
		# Not right in front of the camera: a skimmer just behind yours.
		_tag.visibility_range_begin = 9.0
		add_child(_tag)
	_bubble = Label3D.new()
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 64
	_bubble.outline_size = 12
	_bubble.pixel_size = 0.012
	_bubble.position = Vector3(0, 3.5, 0)
	_bubble.visible = false
	add_child(_bubble)


func _part(mesh: PrimitiveMesh, colour: Color, at: Vector3, ghost: bool, glow := 0.0) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if ghost:
		material.albedo_color.a = 0.18
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	return part


func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))


## Places it on the grid, still.
func put(at: Vector3, facing: float) -> void:
	position = at
	heading = facing
	speed = 0.0
	drift = Vector3.ZERO
	lap = 0
	halfway = false
	finished = false
	boost = 0.0
	last_t = Track.nearest(at)
	_goal = at
	_goal_heading = facing
	_goal_speed = 0.0
	_show(0.0)


## Moves it one step. `steer` is -1 (left) to 1, `throttle` 0 to 1, `brake`
## 0 to 1. `others` are the skimmers it bumps off. Gives back true when this
## step finished a lap.
func drive(delta: float, steer: float, throttle: float, brake: float, top: float, others: Array) -> bool:
	var fastest := top * (1.0 if Track.on_road(position) else 0.5)
	if boost > 0.0:
		boost -= delta
		fastest = top * 1.45
	var want := throttle * fastest
	if brake > 0.0:
		want = 0.0
	var rate := 14.0 if want > speed else (30.0 if brake > 0.0 else 9.0)
	speed = move_toward(speed, want, rate * delta)
	var grip := clampf(speed / 10.0, 0.0, 1.0)
	heading -= clampf(steer, -1.0, 1.0) * 2.0 * delta * grip
	# A skimmer slides: part of the old way carries on while it turns.
	drift = drift.lerp(forward() * speed, clampf(5.0 * delta, 0.0, 1.0))
	position += drift * delta
	for other in others:
		if other == self or not other.solid:
			continue
		var gap := Vector3(position.x - other.position.x, 0, position.z - other.position.z)
		if gap.length() < 2.6 and gap.length() > 0.01:
			var push := gap.normalized() * (2.6 - gap.length())
			position += push
			drift += push * 4.0
	# Far off the track, the field edge holds it in.
	if Track.off_centre(position) > Track.HALF_WIDTH + 14.0:
		var centre := Track.point(Track.nearest(position))
		position = position.lerp(Vector3(centre.x, 0, centre.z), 2.0 * delta)
		speed *= 0.97
	for pad in Track.PADS:
		if position.distance_to(Track.point(pad)) < 3.2 and boost <= 0.0:
			boost = 1.2
			speed = top * 1.45
	steer_shown = lerpf(steer_shown, steer, 8.0 * delta)
	_show(steer_shown)
	return _count_lap()


## Lap counting: past the halfway mark, then over the line.
func _count_lap() -> bool:
	var t := Track.nearest(position)
	if t > 0.4 and t < 0.6:
		halfway = true
	var crossed := last_t > 0.85 and t < 0.15
	last_t = t
	if crossed and halfway:
		halfway = false
		lap += 1
		return true
	return false


## What another player's device said about its skimmer.
func heard(at: Vector3, facing: float, how_fast: float, laps: int) -> void:
	_goal = at
	_goal_heading = facing
	_goal_speed = how_fast
	lap = laps
	if not _heard or position.distance_to(at) > 20.0:
		position = at
		heading = facing
	_heard = true


## Other players' skimmers, every frame: carry on, then ease towards it.
func follow(delta: float) -> void:
	_goal += Vector3(-sin(_goal_heading), 0, -cos(_goal_heading)) * _goal_speed * delta
	var blend := 1.0 - exp(-8.0 * delta)
	var before := heading
	position = position.lerp(_goal, blend)
	heading = lerp_angle(heading, _goal_heading, blend)
	speed = _goal_speed
	steer_shown = lerpf(steer_shown, clampf(-wrapf(heading - before, -PI, PI) / maxf(delta, 0.001) / 2.0, -1.0, 1.0), 6.0 * delta)
	_show(steer_shown)


## Shows an emote's words over it for a few seconds.
func say(words: String) -> void:
	_bubble.text = words
	_bubble.visible = true
	_bubble_left = 3.0


func _process(delta: float) -> void:
	if _bubble_left > 0.0:
		_bubble_left -= delta
		if _bubble_left <= 0.0:
			_bubble.visible = false
	_hull.position.y = 0.12 * sin(Time.get_ticks_msec() * 0.004 + get_instance_id() % 7)


func _show(lean: float) -> void:
	_hull.rotation = Vector3(0, heading, -lean * 0.22)
