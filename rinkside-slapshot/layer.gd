extends Node
## Rinkside Slapshot: a new control. Tap with a second finger, or press space,
## and your striker fires the puck at the bot's goal, if it is close enough to
## reach. Rinkside hands every touch and key to games built on it first, so
## the child takes the ones it wants and leaves the rest to the rink.

const GOAL := Vector2(1280, 360)


func _ready() -> void:
	# How fast the puck leaves, in rink units a second.
	Variations.set_rule("slapshot.speed", 1400.0)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "player.input":
		return
	var input: InputEvent = payload.event
	var second_finger: bool = input is InputEventScreenTouch and input.pressed and input.index == 1
	var space: bool = input is InputEventKey and input.pressed and not input.echo and input.keycode == KEY_SPACE
	if second_finger or space:
		# Take it, so the rink doesn't also move the striker to the second finger.
		payload.handled = true
		var aim: Vector2 = (GOAL - payload.puck).normalized()
		if payload.push.call(aim * float(Variations.rule("slapshot.speed"))):
			# Tell any game built on this one, so it can add a sound or a flash.
			Variations.emit_event("slapshot.fired", {"puck": payload.puck})
