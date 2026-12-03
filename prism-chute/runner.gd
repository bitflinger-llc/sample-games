extends "res://layers/starter-world/player.gd"
## The Starter World character with the camera locked behind it. Running
## forward is added by the layer through the parent's `player.physics` hook.


func _ready() -> void:
	super._ready()
	var arm := _pivot.get_child(0) as SpringArm3D
	arm.spring_length = 4.5
	(arm.get_child(0) as Camera3D).fov = 88.0


func _turn_camera(_delta: float) -> void:
	look = Vector2.ZERO
	_pivot.rotation = Vector3(-0.16, 0, 0)
