extends "res://layers/starter-world/player.gd"
## The Starter World character seen from straight above. Movement is the
## parent's; only the camera and the look change.

const CAMERA_TILT := 1.25
const CAMERA_DISTANCE := 40.0


func _ready() -> void:
	super._ready()
	for child in _pivot.get_children():
		child.queue_free()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 22.0
	camera.rotation = Vector3(-CAMERA_TILT, 0, 0)
	camera.position = Vector3(0, sin(CAMERA_TILT), cos(CAMERA_TILT)) * CAMERA_DISTANCE
	camera.current = true
	_pivot.add_child(camera)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.2
	cap.bottom_radius = 0.42
	cap.height = 0.22
	_body.add_child(Kit.mesh(cap, Color("d9623b"), Vector3(0, 1.78, 0)))
	var satchel := BoxMesh.new()
	satchel.size = Vector3(0.5, 0.45, 0.3)
	_body.add_child(Kit.mesh(satchel, Color("8a5a35"), Vector3(0.3, 0.7, 0.3)))


## The camera never turns: up on the stick is always up the screen.
func _turn_camera(_delta: float) -> void:
	look = Vector2.ZERO
	_pivot.rotation = Vector3.ZERO
