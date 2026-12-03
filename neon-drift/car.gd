extends CharacterBody3D
## The hover car that takes the player's place. Seen from straight above:
## push the stick the way you want to go and the car swings round to it,
## sliding as it turns. The jump button spends a boost.
##
## It keeps the names the root's touch controls write to (stick, look,
## jump_queued, jump_held), which is all a replacement player has to do.

const Kit := preload("res://layers/starter-world/kit.gd")
const Track := preload("res://layers/neon-drift/track.gd")

var stick := Vector2.ZERO
var look := Vector2.ZERO
var jump_queued := false
var jump_held := false

var heading := 0.0
var boost_left := 0.0
var boosts := 1
var _camera: Camera3D
var _body: Node3D
var _flame: MeshInstance3D


func _ready() -> void:
	add_to_group("player")
	position = Track.point(0.0) + Vector3(0, 0.6, 0)
	var f := Track.forward(0.0)
	heading = atan2(-f.x, -f.z)

	var shape := SphereShape3D.new()
	shape.radius = 0.9
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, 0.9, 0)
	add_child(collider)

	_body = Node3D.new()
	add_child(_body)
	var hull := PrismMesh.new()
	hull.size = Vector3(1.6, 2.6, 0.5)
	var nose := _glow(hull, Color("3df5ff"), Vector3(0, 0.6, 0))
	nose.rotation.x = -PI / 2.0
	_body.add_child(nose)
	var fin := BoxMesh.new()
	fin.size = Vector3(2.2, 0.2, 0.5)
	_body.add_child(_glow(fin, Color("ff3dcb"), Vector3(0, 0.7, 1.0)))
	var flame := BoxMesh.new()
	flame.size = Vector3(0.7, 0.2, 1.6)
	_flame = _glow(flame, Color("ffe14d"), Vector3(0, 0.6, 2.0))
	_flame.visible = false
	_body.add_child(_flame)
	var under := OmniLight3D.new()
	under.position = Vector3(0, 0.4, 0)
	under.light_color = Color("3df5ff")
	under.omni_range = 7.0
	under.light_energy = 2.0
	_body.add_child(under)

	# Straight down, north up, no perspective: the world reads as a flat board.
	_camera = Camera3D.new()
	_camera.top_level = true
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = float(Variations.rule("drift.view", 62.0))
	_camera.far = 200.0
	_camera.rotation = Vector3(-PI / 2.0, 0, 0)
	_camera.current = true
	add_child(_camera)
	_camera.global_position = global_position + Vector3(0, 60, 0)


func _physics_process(delta: float) -> void:
	var input := stick
	input.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	input.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if pad.length() > 0.2:
		input += pad
	input = input.limit_length(1.0)
	look = Vector2.ZERO

	var pressed := jump_queued or Input.is_action_just_pressed("ui_accept")
	jump_queued = false
	if pressed and boosts > 0 and boost_left <= 0.0:
		boosts -= 1
		boost_left = float(Variations.rule("drift.boost_seconds", 1.6))
		Variations.emit_event("drift.boosted", {"left": boosts})
	boost_left = maxf(boost_left - delta, 0.0)
	_flame.visible = boost_left > 0.0

	var throttle := input.length()
	if throttle > 0.15:
		var want := atan2(-input.x, -input.y)
		heading = lerp_angle(heading, want, float(Variations.rule("drift.turn", 4.5)) * delta)
	var top: float = Variations.rule("drift.top_speed", 30.0)
	if boost_left > 0.0:
		top *= float(Variations.rule("drift.boost", 1.7))
		throttle = 1.0
	var nose := Vector3(-sin(heading), 0, -cos(heading))
	var wanted := nose * top * throttle
	# Low grip is the drift: the car points one way and still slides the other.
	var grip: float = Variations.rule("drift.grip", 2.2)
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(wanted, clampf(grip * delta, 0.0, 1.0))
	velocity.x = flat.x
	velocity.z = flat.z
	# Gravity is the root's rule and sealed. The car obeys it like anything else.
	velocity.y -= float(Variations.rule("world.gravity", 24.0)) * delta
	Variations.emit_event("player.physics", {"player": self, "delta": delta, "jump_held": jump_held})
	move_and_slide()

	_body.rotation.y = heading
	_body.rotation.z = lerp_angle(_body.rotation.z, clampf(-nose.cross(flat).y * 0.02, -0.5, 0.5), 8.0 * delta)
	var ahead := global_position + flat * 0.35
	var target := Vector3(ahead.x, 60.0, ahead.z)
	_camera.global_position = _camera.global_position.lerp(target, clampf(4.0 * delta, 0.0, 1.0))


static func _glow(shape: Mesh, color: Color, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	node.material_override = m
	node.position = at
	return node
