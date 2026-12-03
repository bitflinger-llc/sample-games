extends "res://layers/starter-world/player.gd"
## A kart in the player slot. It keeps the parent's contract (the group, the
## touch fields, the spawn and fall rule) and replaces how it moves: it steers
## and has momentum instead of running. The stick steers; pulling it back
## brakes. It drives itself forward unless `kart.auto_throttle` is off.

const Track := preload("res://layers/ringroad-rally/track.gd")

var heading := 0.0
var speed := 0.0
var _kart: Node3D


func _ready() -> void:
	super._ready()
	_body.visible = false
	_kart = build(Color("e8386d"))
	add_child(_kart)
	var arm := _pivot.get_child(0) as SpringArm3D
	arm.spring_length = 6.5
	(arm.get_child(0) as Camera3D).fov = 78.0


static func build(colour: Color) -> Node3D:
	var kart := Node3D.new()
	var hull := BoxMesh.new()
	hull.size = Vector3(1.3, 0.4, 2.2)
	kart.add_child(Kit.mesh(hull, colour, Vector3(0, 0.45, 0)))
	var nose := PrismMesh.new()
	nose.size = Vector3(1.3, 0.4, 0.9)
	var front := Kit.mesh(nose, colour.lightened(0.2), Vector3(0, 0.45, -1.5))
	front.rotation.x = -PI / 2.0
	kart.add_child(front)
	var helmet := SphereMesh.new()
	helmet.radius = 0.34
	helmet.height = 0.68
	kart.add_child(Kit.mesh(helmet, Color("f4f1e6"), Vector3(0, 1.0, 0.2)))
	for x in [-0.75, 0.75]:
		for z in [-0.8, 0.8]:
			var tyre := CylinderMesh.new()
			tyre.top_radius = 0.34
			tyre.bottom_radius = 0.34
			tyre.height = 0.3
			var wheel := Kit.mesh(tyre, Color("1b1c20"), Vector3(x, 0.34, z))
			wheel.rotation.z = PI / 2.0
			kart.add_child(wheel)
	return kart


func _turn_camera(delta: float) -> void:
	look = Vector2.ZERO
	_yaw = lerp_angle(_yaw, heading, 5.0 * delta)
	_pivot.rotation = Vector3(-0.3, _yaw, 0)


func _physics_process(delta: float) -> void:
	_turn_camera(delta)
	var steer := stick.x + float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var pedal := -stick.y + float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	if Variations.rule("kart.auto_throttle", true) and pedal > -0.3:
		pedal = 1.0
	var top: float = Variations.rule("player.speed", 26.0)
	if not Track.on_road(position):
		top *= float(Variations.rule("kart.grass_drag", 0.45))
	speed = move_toward(speed, clampf(pedal, -0.4, 1.0) * top, (12.0 if pedal > 0.0 else 26.0) * delta)
	heading -= clampf(steer, -1.0, 1.0) * 2.1 * delta * clampf(speed / 8.0, -1.0, 1.0)
	var forward := Vector3(-sin(heading), 0, -cos(heading))
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y -= float(Variations.rule("world.gravity", 24.0)) * delta
	Variations.emit_event("player.physics", {"player": self, "delta": delta, "jump_held": false})
	move_and_slide()
	if is_on_wall():
		speed = move_toward(speed, 0.0, 60.0 * delta)
	_kart.rotation.y = heading
	_kart.rotation.z = lerpf(_kart.rotation.z, -steer * 0.12, 8.0 * delta)
	if position.y < float(Variations.rule("world.fall_limit", -40.0)):
		position = spawn
		velocity = Vector3.ZERO
		speed = 0.0
		Variations.emit_event("player.fell", {"player": self})
