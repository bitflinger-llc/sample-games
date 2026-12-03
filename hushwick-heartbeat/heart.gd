extends Control
## A heart in the corner that beats faster as the alarm rises, in place of
## Hushwick's bar. It draws the note too, because a HUD that fills the slot
## replaces all of Hushwick's own.

var _state := {"note": "", "alarm": 0.0, "hidden": false}
var _beat := 0.0


func show_state(state: Dictionary) -> void:
	_state = state


func _process(delta: float) -> void:
	# From `heart.calm` beats a second when calm (one) to `heart.caught`
	# when nearly caught (four).
	var calm := float(Variations.rule("heart.calm", 1.0))
	var caught := float(Variations.rule("heart.caught", 4.0))
	_beat += delta * lerpf(calm, caught, float(_state.alarm))
	queue_redraw()


func _draw() -> void:
	var pearl := Color("f0ecfa")
	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.03, size.y * 0.065), _state.note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, pearl)
	var pulse := pow(maxf(0.0, sin(_beat * TAU)), 8.0)
	var radius := 16.0 + 6.0 * pulse
	var at := Vector2(size.x - 60.0, 52.0)
	var red := Color(str(Variations.rule("heart.colour", "e3386b"))).lerp(pearl, 0.6 if _state.hidden else 0.0)
	draw_circle(at + Vector2(-radius * 0.5, -radius * 0.3), radius * 0.6, red)
	draw_circle(at + Vector2(radius * 0.5, -radius * 0.3), radius * 0.6, red)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-radius, 0), at + Vector2(radius, 0), at + Vector2(0, radius * 1.1)]), red)
