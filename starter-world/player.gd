extends CharacterBody3D
## Third-person character: run, jump, double jump, and a camera on a spring arm.
## Reads everything tunable from rules, so a child layer changes how it feels
## without touching this file.

const Kit := preload("res://layers/starter-world/kit.gd")

## Set by the touch controls each frame.
var stick := Vector2.ZERO
var look := Vector2.ZERO
var jump_queued := false
var jump_held := false

var spawn := Vector3(0, 2, 0)
var _jumps := 0
var _yaw := 0.0
var _pitch := -0.35
var _pivot: Node3D
var _body: Node3D


func _ready() -> void:
	add_to_group("player")
	position = spawn
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, 0.85, 0)
	add_child(collider)

	_body = Node3D.new()
	add_child(_body)
	var torso := CapsuleMesh.new()
	torso.radius = 0.36
	torso.height = 1.1
	_body.add_child(Kit.mesh(torso, Color("c9bfff"), Vector3(0, 0.6, 0)))
	var head := SphereMesh.new()
	head.radius = 0.34
	head.height = 0.68
	_body.add_child(Kit.mesh(head, Color("e9e4ff"), Vector3(0, 1.42, 0)))
	var scarf := BoxMesh.new()
	scarf.size = Vector3(0.14, 0.5, 0.1)
	_body.add_child(Kit.mesh(scarf, Color("7e6bd9"), Vector3(0, 0.9, 0.4)))

	_pivot = Node3D.new()
	_pivot.position = Vector3(0, 1.4, 0)
	add_child(_pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 7.0
	arm.margin = 0.3
	arm.add_excluded_object(get_rid())
	_pivot.add_child(arm)
	var camera := Camera3D.new()
	camera.fov = 65
	camera.current = true
	arm.add_child(camera)


func _physics_process(delta: float) -> void:
	_turn_camera(delta)
	var input := stick
	input.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	input.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	input += _axes(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	input = input.limit_length(1.0)

	var direction := Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y)
	var speed: float = Variations.rule("player.speed", 7.0)
	var grip := 60.0 if is_on_floor() else 25.0
	velocity.x = move_toward(velocity.x, direction.x * speed, grip * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, grip * delta)

	var gravity: float = Variations.rule("world.gravity", 24.0)
	velocity.y -= gravity * delta
	if is_on_floor():
		_jumps = 0
	var pressed := jump_queued or Input.is_action_just_pressed("ui_accept")
	jump_queued = false
	var held := jump_held or Input.is_action_pressed("ui_accept")
	var most := 2 if Variations.rule("player.double_jump", true) else 1
	if pressed and _jumps < most:
		velocity.y = sqrt(2.0 * gravity * float(Variations.rule("player.jump_height", 2.6)))
		_jumps += 1
		Variations.emit_event("player.jumped", {"player": self, "count": _jumps})

	# Layers hook in here to add movement of their own, such as gliding.
	Variations.emit_event("player.physics", {"player": self, "delta": delta, "jump_held": held})
	move_and_slide()

	if direction.length() > 0.1:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-direction.x, -direction.z), 12.0 * delta)
	if position.y < float(Variations.rule("world.fall_limit", -40.0)):
		position = spawn
		velocity = Vector3.ZERO
		Variations.emit_event("player.fell", {"player": self})


func _turn_camera(delta: float) -> void:
	var turn := _axes(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y) * 2.5 * delta
	turn.x += (float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))) * 2.0 * delta
	turn.y += (float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP))) * 1.5 * delta
	turn += look * 0.006
	look = Vector2.ZERO
	_yaw -= turn.x
	_pitch = clampf(_pitch - turn.y, -1.2, 0.4)
	_pivot.rotation = Vector3(_pitch, _yaw, 0)


func _axes(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, x), Input.get_joy_axis(0, y))
	return v if v.length() > 0.2 else Vector2.ZERO
