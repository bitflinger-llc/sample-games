extends Control
## A heart in the corner in place of Hushwick's bar. It beats faster the
## nearer a warden is, faster still while one sees you, and a ring round it
## fills as the alarm rises. It draws the note too, because a HUD that fills
## the slot replaces all of Hushwick's own.

var _state := {"note": "", "alarm": 0.0, "danger": 0.0, "hidden": false}
var _beat := 0.0


func show_state(state: Dictionary) -> void:
	_state = state


func _process(delta: float) -> void:
	# From `heart.calm` beats a second when nobody is near (one) to
	# `heart.caught` when nearly caught (four).
	var calm := float(Variations.rule("heart.calm", 1.0))
	var caught := float(Variations.rule("heart.caught", 4.0))
	var fear := maxf(float(_state.alarm), float(_state.danger) * 0.75)
	_beat += delta * lerpf(calm, caught, fear)
	queue_redraw()


## The same news as the beat, for anyone who can't follow it.
func _word() -> String:
	if _state.get("asleep", false): return "Asleep"
	if _state.get("seen", false): return "Seen!"
	if _state.hidden: return "Hidden"
	if float(_state.danger) > 0.6: return "Very near"
	return "Near" if float(_state.danger) > 0.2 else "Calm"


func _draw() -> void:
	var ui := float(_state.get("scale", 1.0))
	var font := ThemeDB.fallback_font
	var pearl := Color("f0ecfa")
	# On a phone held upright the note gets lines of its own under the heart.
	var tall := size.y > size.x * 1.05
	var note_at := Vector2(size.x * 0.04, (84.0 if tall else 34.0) * ui)
	var wide := size.x * 0.93 if tall else size.x * 0.97 - 210.0 * ui
	draw_multiline_string(font, note_at, _state.note, HORIZONTAL_ALIGNMENT_LEFT, wide, int((20 if tall else 24) * ui), 3 if tall else 2, pearl)
	var pulse := pow(maxf(0.0, sin(_beat * TAU)), 8.0)
	var radius := (15.0 + 7.0 * pulse) * ui
	var at := Vector2(size.x - 44.0 * ui, 36.0 * ui)
	var red := Color(str(Variations.rule("heart.colour", "e3386b"))).lerp(pearl, 0.6 if _state.hidden else 0.0)
	draw_circle(at + Vector2(-radius * 0.5, -radius * 0.3), radius * 0.6, red)
	draw_circle(at + Vector2(radius * 0.5, -radius * 0.3), radius * 0.6, red)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-radius, 0), at + Vector2(radius, 0), at + Vector2(0, radius * 1.1)]), red)
	draw_arc(at, 31.0 * ui, 0, TAU, 40, Color(pearl, 0.25), 4.0 * ui, true)
	if float(_state.alarm) > 0.0:
		draw_arc(at, 31.0 * ui, -PI / 2.0, -PI / 2.0 + TAU * float(_state.alarm), 40, pearl, 5.0 * ui, true)
	draw_string(font, Vector2(at.x - 160.0 * ui, 43.0 * ui), _word(), HORIZONTAL_ALIGNMENT_RIGHT, 118.0 * ui, int(20 * ui), pearl)
