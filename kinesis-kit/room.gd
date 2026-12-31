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
## optional "when" Callable hides the spot while it returns false. An
## optional "sign" names it on the screen from anywhere in the room.
var spots: Array = []
## Called every physics step while the room runs.
var tick := Callable()
## How things stand here, asked every frame while the room is played.
## Returns any of {"detail": a line under the objective, "tip": what to do
## where the student is standing, "tip_key": the action to show with it,
## "panel": a small table, as hud.gd's _panel draws it}.
var status := Callable()
## What this room wants remembered, for a room with something in it that
## stays done. Returns a Dictionary of plain values: what has been solved,
## taken or beaten, and never anything half done. The kit asks before it
## takes the room away and each time the game saves.
var keep := Callable()
## Given what `keep` returned, once the room is in the scene and before its
## first step. It sets things as they were left, quietly: no event is sent,
## so nothing is rewarded, taught or said twice. It may move `entrance`,
## to put someone who got further back where they had got to.
var restore := Callable()
## True once `restore` has moved the entrance in from the door.
var moved_in := false


func _physics_process(delta: float) -> void:
	if tick.is_valid():
		tick.call(delta)
