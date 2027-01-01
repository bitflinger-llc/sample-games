extends Control
## The score, the names and the pause button, around the rink: above and below
## it on a phone held upright, at its sides on a wide one, above it otherwise.

const Pages := preload("pages.gd")

var rink: Control               # rink.gd


func _draw() -> void:
	if rink.mode == "menu":
		return
	var u: float = rink.unit
	var tint: Dictionary = rink.tint
	_side(rink.their_box, true)
	_side(rink.your_box, false)
	var pause: Rect2 = rink.pause_box
	draw_circle(pause.get_center(), pause.size.x / 2.0, tint.ice.lightened(0.12))
	for x in [-4.5, 4.5]:
		draw_rect(Rect2(pause.get_center() + Vector2(x - 2.0, -7.0) * u, Vector2(4.0, 14.0) * u), tint.ink)


func _side(box: Rect2, theirs: bool) -> void:
	var u: float = rink.unit
	var tint: Dictionary = rink.tint
	var game: RefCounted = rink.game
	var colour: Color = tint.bot if theirs else tint.you
	if rink.drill != null:
		if theirs:
			_line(str(rink.drill.about.name), Vector2(box.position.x, box.get_center().y - 13.0 * u), box.size.x, 15.0, tint.ink)
			if rink.drill.about.kind != "first":
				_line("%d to go" % (rink.drill.total() - rink.drill.number), Vector2(box.position.x, box.get_center().y + 5.0 * u), box.size.x, 13.0, tint.ink)
			else:
				_line("Step %d of %d" % [mini(rink.drill.number + 1, rink.drill.total()), rink.drill.total()], Vector2(box.position.x, box.get_center().y + 5.0 * u), box.size.x, 13.0, tint.ink)
		else:
			_dots(box)
		return
	var narrow := box.size.x < 130.0 * u
	var score := str(game.score[1 if theirs else 0])
	var name_: String = str(rink.rival.name) if theirs else ("You" if narrow else "You, first to %d" % int(rink.rival.to))
	var under: String = rink.habit_words() if theirs else rink.also_words()
	if narrow:
		# At the side of a wide screen: one thing under another.
		var y := box.position.y + (48.0 * u if theirs else 8.0 * u)
		_line(name_, Vector2(box.position.x, y), box.size.x, 15.0, colour.lightened(0.35))
		_line(score, Vector2(box.position.x, y + 18.0 * u), box.size.x, 44.0, tint.ink)
		_line(under, Vector2(box.position.x, y + 76.0 * u), box.size.x, 12.5, tint.ink)
		_pips(Vector2(box.get_center().x, y + 72.0 * u), int(rink.rival.to), game.score[1 if theirs else 0], colour)
		return
	var y2 := box.get_center().y
	var number := 34.0 * u
	draw_rect(Rect2(box.position.x, y2 - 17.0 * u, number, 34.0 * u), colour.darkened(0.25))
	_line(score, Vector2(box.position.x, y2 - 17.0 * u), number, 25.0, tint.ink)
	_line(name_, Vector2(box.position.x + number + 8.0 * u, y2 - 18.0 * u), box.size.x - number - 8.0 * u, 15.0, colour.lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT)
	_line(under, Vector2(box.position.x + number + 8.0 * u, y2 + 1.0 * u), box.size.x - number - 8.0 * u, 12.5, tint.ink, HORIZONTAL_ALIGNMENT_LEFT)


## How many goals there are to get, and how many are in.
func _pips(at: Vector2, many: int, filled: int, colour: Color) -> void:
	if many > 7:
		return
	for i in many:
		var where: Vector2 = at + Vector2((i - (many - 1) / 2.0) * 11.0, 0) * rink.unit
		draw_circle(where, 4.0 * rink.unit, colour if i < filled else rink.tint.ice.lightened(0.15))


## How each puck of a drill went.
func _dots(box: Rect2) -> void:
	var u: float = rink.unit
	var drill: RefCounted = rink.drill
	var many: int = drill.total()
	var across := maxi(1, int(box.size.x / (22.0 * u)))
	for i in many:
		var row := i / across
		var on_row := mini(across, many - row * across)
		var at := Vector2(box.get_center().x + (i % across - (on_row - 1) / 2.0) * 21.0 * u, box.get_center().y + (row - (ceili(many / float(across)) - 1) / 2.0) * 21.0 * u)
		draw_circle(at, 8.0 * u, rink.tint.ice.lightened(0.15))
		if i < drill.results.size():
			if drill.results[i]:
				draw_circle(at, 6.0 * u, rink.tint.you)
				draw_polyline(PackedVector2Array([at + Vector2(-3, 0) * u, at + Vector2(-0.8, 2.6) * u, at + Vector2(3.4, -2.8) * u]), rink.tint.ink, 1.8 * u)
			else:
				for turn in [1.0, -1.0]:
					draw_line(at + Vector2(-3.2, -3.2 * turn) * u, at + Vector2(3.2, 3.2 * turn) * u, rink.tint.ink, 1.8 * u)
		elif i == drill.results.size():
			draw_arc(at, 8.0 * u, 0.0, TAU, 20, rink.tint.ink, 1.5 * u)


func _line(text: String, at: Vector2, wide: float, high: float, colour: Color, side := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	var s := int(high * rink.unit)
	draw_multiline_string(font, at + Vector2(0, font.get_ascent(s) * 0.95), text, side, wide, s, 3, colour)
