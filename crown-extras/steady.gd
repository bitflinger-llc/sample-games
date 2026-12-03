extends "res://layers/crown-round/minigame.gd"
## Hold for exactly the `steady.seconds` rule, three seconds unless a game
## built on this one changes it, with no clock to look at.

var _held := 0.0
var _holding := false
var _target := 3.0      # seconds to hold, from the `steady.seconds` rule


func _init() -> void:
	_target = float(Variations.rule("steady.seconds", 3.0))
	title = "Steady"
	how = "Hold down, and let go after exactly %s seconds" % String.num(_target, 1).trim_suffix(".0")


func _process(delta: float) -> void:
	if _holding:
		_held += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tapped(event):
		_holding = true
	elif released(event) and _holding:
		_holding = false
		finish(100.0 - absf(_held - _target) * float(Variations.rule("steady.strictness", 30.0)))


func _draw() -> void:
	draw_circle(size / 2.0 + Vector2(0, 40), 120.0 + (sin(_held * 9.0) * 8.0 if _holding else 0.0), tint)
	write("Holding" if _holding else "Hold", size.y / 2.0 + 52.0, 36, Color.BLACK)
