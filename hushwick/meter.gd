extends Control
## Hushwick's own HUD: the note at the top left and the alarm as a bar at the
## top right. A game built on Hushwick can fill the `hud` slot with a Control
## of its own. Hushwick calls `show_state` on it every frame.

var _state := {"note": "", "alarm": 0.0}


## Called every frame with `note`, `alarm` (0 to 1), `has_ledger`, `tries`,
## `seconds` and `hidden` (true while the thief stands in shadow).
func show_state(state: Dictionary) -> void:
	_state = state
	queue_redraw()


func _draw() -> void:
	var colours: Dictionary = Variations.rule("colours")
	var ink := Color(str(colours.ink))
	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.03, size.y * 0.065), _state.note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
	var bar := Rect2(size.x * 0.72, size.y * 0.03, size.x * 0.25, size.y * 0.035)
	draw_rect(bar, Color(ink, 0.15))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(_state.alarm), bar.size.y)), Color(str(colours.lamp)))
