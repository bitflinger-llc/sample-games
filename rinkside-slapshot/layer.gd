extends Node
## Rinkside Slapshot: a new control. Hold a second finger, or space, and your
## striker plants itself, stops a puck in its reach and winds up. Move the
## first finger, or the arrow keys, to aim. Let go to shoot. Rinkside hands
## every touch and key to games built on it first, so the child takes the ones
## it wants and leaves the rest to the rink.

const Content := preload("content.gd")
const REACH := 116.0          # from the middle of the striker to the puck
const WIND_UP := 0.8          # seconds to full power
const FULL_FOR := 0.6         # how long it stays there, before it fades

var _wound := -1.0            # seconds held, or under 0 when not winding up
var _finger := -1             # which finger holds it, or -1 for space
var _angle := 0.0             # 0 is straight up the rink
var _from := 0.0              # where the first finger was, across the rink
var _rest := 0.0              # seconds until the next one


func _ready() -> void:
	# How fast the puck leaves at full power, in rink units a second.
	Variations.set_rule("slapshot.speed", 1700.0)
	Variations.set_rule("slapshot.rest", 1.5)
	Variations.set_rule("puck.fastest", 1700.0)
	Content.add()
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"player.input": _on_input(payload)
		"match.step": _on_step(payload)
		"rink.drawn": _draw_on(payload.canvas, payload.striker, payload.puck)
		"play.stopped": _wound = -1.0


func _on_input(payload: Dictionary) -> void:
	var input: InputEvent = payload.event
	var space: bool = input is InputEventKey and input.physical_keycode == KEY_SPACE and not input.echo
	var touch := input is InputEventScreenTouch
	if (space and input.pressed) or (touch and input.pressed and payload.dragging):
		# Take it, so the rink doesn't also move the striker to the second finger.
		payload.handled = true
		if _wound < 0.0 and _rest <= 0.0:
			_wound = 0.0
			_finger = input.index if touch else -1
			_angle = (Vector2(1280, 360) - payload.puck).angle()
			_from = INF
	elif _wound >= 0.0 and not input.is_pressed() and ((space and _finger == -1) or (touch and input.index == _finger)):
		payload.handled = true
		_shoot(payload)
	elif _wound >= 0.0 and input is InputEventScreenDrag:
		# The striker is planted: the first finger aims instead.
		payload.handled = true
		if input.index != _finger:
			_angle += (payload.at.y - _from) * 0.004 if _from != INF else 0.0
			_from = payload.at.y


func _on_step(payload: Dictionary) -> void:
	_rest = maxf(0.0, _rest - payload.delta)
	if _wound < 0.0:
		return
	_wound += payload.delta
	payload.still = true
	_angle = clampf(_angle + payload.keys.y * 1.4 * payload.delta, -1.1, 1.1)
	if payload.can_reach:
		# Stop the puck, so there is something to aim.
		payload.push.call(payload.puck_speed * pow(0.0001, payload.delta))


## From 0 to 1: it climbs, stays full for a moment, and fades if you wait.
func _power() -> float:
	return minf(_wound / WIND_UP, clampf(1.0 - (_wound - WIND_UP - FULL_FOR), 0.5, 1.0))


func _shoot(payload: Dictionary) -> void:
	var power := _power()
	_wound = -1.0
	var speed := float(Variations.rule("slapshot.speed")) * lerpf(0.5, 1.0, power)
	# At full power the puck is a heavy one, that rocks a rival who blocks it.
	if payload.push.call(Vector2.from_angle(_angle) * speed, 2.0 if power >= 1.0 else 1.0):
		_rest = float(Variations.rule("slapshot.rest"))
		# Tell any game built on this one, so it can add a sound or a flash.
		Variations.emit_event("slapshot.fired", {"puck": payload.puck, "power": power})
	else:
		Variations.emit_event("rink.say", {"text": "Out of reach. The puck has to be inside your big ring"})


## The ring is how far you can reach. It fills again while you rest, and
## while you wind up it shows the power, faint when the puck is out of reach,
## and the line shows the shot.
func _draw_on(canvas: CanvasItem, striker: Vector2, puck: Vector2) -> void:
	var ink := Color(str(Variations.rule("colours").ink))
	var near := puck.distance_to(striker) <= REACH
	canvas.draw_arc(striker, REACH, 0.0, TAU, 48, Color(ink, 0.6 if near and _rest <= 0.0 else 0.18), 4.0)
	if _rest > 0.0:
		canvas.draw_arc(striker, REACH, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - _rest / float(Variations.rule("slapshot.rest"))), 48, Color(ink, 0.5), 4.0)
	if _wound < 0.0:
		return
	var power := _power()
	canvas.draw_arc(striker, 60.0, -PI / 2.0, -PI / 2.0 + TAU * power, 48, Color(ink, 1.0 if near else 0.3), 14.0 if power >= 1.0 else 8.0)
	if near:
		var way := Vector2.from_angle(_angle)
		for i in range(2, 22):
			var at := puck + way * i * 45.0
			# Folded back at the long boards, as the puck will be.
			at.y = 46.0 + pingpong(at.y - 46.0, 628.0)
			if at.x < 1256.0:
				canvas.draw_circle(at, 9.0 - i * 0.25, Color(ink, 0.9 - i * 0.03))
