extends Control
## Hushwick's own HUD: what to do now at the top left, and the alarm as a
## bar at the top right. A game built on Hushwick can fill the `hud` slot with
## a Control of its own. Hushwick calls `show_state` on it every frame.

var _state := {"note": "", "alarm": 0.0}


## Called every frame. The keys are listed under `slots.hud` in
## variation.json.
func show_state(state: Dictionary) -> void:
	_state = state
	queue_redraw()


func _draw() -> void:
	var ui := float(_state.get("scale", 1.0))
	var font := ThemeDB.fallback_font
	var colours: Dictionary = Variations.rule("colours")
	var ink := Color(str(colours.ink))
	var bar := Rect2(size.x - 230.0 * ui, 34.0 * ui, 206.0 * ui, 20.0 * ui)
	var wide := bar.position.x - size.x * 0.03 - 16.0 * ui
	if size.y > size.x * 1.05:
		# A phone held upright: the note gets lines of its own under the bar.
		draw_multiline_string(font, Vector2(size.x * 0.04, 78.0 * ui), _state.note, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.93, int(20 * ui), 3, ink)
	else:
		draw_multiline_string(font, Vector2(size.x * 0.03, 34.0 * ui), _state.note, HORIZONTAL_ALIGNMENT_LEFT, wide, int(24 * ui), 2, ink)
	var alarm := float(_state.alarm)
	var word := "Asleep" if _state.get("asleep", false) else ("They see you!" if _state.get("seen", false) else ("Alarm %d%%" % int(alarm * 100.0) if alarm > 0.0 else ("Hidden" if _state.get("hidden", false) else "All quiet")))
	draw_string(font, bar.position - Vector2(0, 7.0 * ui), word, HORIZONTAL_ALIGNMENT_LEFT, bar.size.x, int(18 * ui), ink)
	draw_rect(bar, Color(ink, 0.15))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * alarm, bar.size.y)), Color(str(colours.lamp)))
	draw_rect(bar, ink, false, 2.0 * ui)
	# Notches, so how full it is can be read without its colour.
	for i in range(1, 4):
		var x := bar.position.x + bar.size.x * i / 4.0
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.position.y + bar.size.y * 0.4), ink, 2.0 * ui)
