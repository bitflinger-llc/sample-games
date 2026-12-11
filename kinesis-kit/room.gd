extends Node3D
## One room: its bounds, where the student comes in, and the spots that can
## be used. A zone registered with the kit builds and returns one of these.

var id := ""
## Anyone outside this box is put back at the door.
var bounds := AABB(Vector3(-20, -2, -8), Vector3(40, 14, 16))
var entrance := Vector3.ZERO
## Which way the student faces on arrival, in radians. 0 looks along -Z.
var entrance_yaw := 0.0
## Each is {"id": String, "at": Vector3, "radius": float, "prompt": String}.
## Using one sends `spot.used` with the room's name and the spot's id. An
## optional "when" Callable hides the spot while it returns false.
var spots: Array = []
## Called every physics step while the room runs.
var tick := Callable()


func _physics_process(delta: float) -> void:
	if tick.is_valid():
		tick.call(delta)
