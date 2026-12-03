extends "res://layers/starter-world/player.gd"
## The Starter World character seen through its own eyes: the camera arm is
## shortened to nothing and the body is hidden.


func _ready() -> void:
	super._ready()
	_pitch = 0.0
	_pivot.position = Vector3(0, 1.5, 0)
	var arm := _pivot.get_child(0) as SpringArm3D
	arm.spring_length = 0.0
	(arm.get_child(0) as Camera3D).fov = 75.0
	_body.visible = false
