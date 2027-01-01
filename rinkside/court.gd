extends Control
## Everything on the ice that moves: pucks, strikers, posts, sparks, and the
## words over them. Pictures only: nothing here changes the match.

const Rival := preload("rival.gd")

var rink: Control               # rink.gd
var calm := false               # less movement: no shake, sparks or trails

var _trails: Array = []         # for each puck, where it has been
var _sparks: Array = []         # {at, way, age, colour}
var _rings: Array = []          # {at, age, r, colour}
var _flash := 0.0
var _flash_by_you := true
var _shake := 0.0
var _note := ""
var _note_age := 99.0
var _note_stays := 1.7
var _blink := 0.0


func say(words: String, stays := 1.7) -> void:
	_note = words
	_note_stays = stays
	_note_age = 0.0


func clear() -> void:
	_trails.clear()
	_sparks.clear()
	_rings.clear()
	_flash = 0.0
	_shake = 0.0
	_note_age = 99.0


func show_hit(at: Vector2, hard: float, colour: Color) -> void:
	_rings.append({"at": at, "age": 0.0, "r": 18.0 + hard * 40.0, "colour": colour})
	if calm:
		return
	for i in int(3 + hard * 9.0):
		_sparks.append({"at": at, "way": Vector2.from_angle(randf() * TAU) * randf_range(80, 160 + 340 * hard), "age": 0.0, "colour": colour})
	_shake = maxf(_shake, clampf(hard - 0.6, 0.0, 0.4) * 12.0)


func show_goal(by_you: bool, at: Vector2) -> void:
	_flash = 1.0
	_flash_by_you = by_you
	if calm:
		return
	_shake = 9.0
	for i in 40:
		_sparks.append({"at": at, "way": Vector2.from_angle(randf() * TAU) * randf_range(120, 620), "age": -randf() * 0.15, "colour": rink.tint.you if by_you else rink.tint.bot})


func move_on(delta: float) -> void:
	_note_age += delta
	_blink += delta
	_flash = maxf(0.0, _flash - delta * 1.3)
	_shake = maxf(0.0, _shake - delta * 30.0)
	for spark in _sparks:
		spark.age += delta
		if spark.age > 0.0:
			spark.at += spark.way * delta
			spark.way *= pow(0.05, delta)
	_sparks = _sparks.filter(func(spark): return spark.age < 0.5)
	for ring in _rings:
		ring.age += delta
	_rings = _rings.filter(func(ring): return ring.age < 0.3)
	var pucks: Array = rink.game.pucks
	if _trails.size() != pucks.size():
		_trails = pucks.map(func(_puck): return [])
	for i in pucks.size():
		if pucks[i].held > 0.0:
			_trails[i].clear()
		_trails[i].append(pucks[i].at)
		if _trails[i].size() > 12:
			_trails[i].pop_front()
	queue_redraw()


func _draw() -> void:
	var game: RefCounted = rink.game
	var tint: Dictionary = rink.tint
	var shaken: Transform2D = rink.view
	if _shake > 0.0 and not calm:
		shaken.origin += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * rink.view.get_scale().x
	draw_set_transform_matrix(shaken)
	if _flash > 0.0:
		var side: Color = tint.you if _flash_by_you else tint.bot
		var x: float = 640.0 if _flash_by_you else game.EDGE
		draw_rect(Rect2(x, game.EDGE, 640.0 - game.EDGE, game.RINK.y - game.EDGE * 2.0), Color(side, _flash * (0.12 if calm else 0.3)))
	if rink.drill != null and rink.drill.lit != 0 and not rink.drill.done:
		var half: float = game.their_goal_width / 2.0
		var lit: float = rink.drill.lit
		var lane := Rect2(1120, 360.0 if lit > 0.0 else 360.0 - half, 136, half)
		draw_rect(lane, Color(tint.ink, 0.3 + 0.12 * sin(_blink * 6.0)))
		draw_rect(lane, tint.ink, false, 4.0)
	for post in game.posts:
		draw_circle(post.now + Vector2(5, 7), post.r, Color(0, 0, 0, 0.3))
		draw_circle(post.now, post.r, tint.line.lightened(0.25))
		draw_circle(post.now, post.r * 0.78, tint.line)
		draw_circle(post.now - Vector2(post.r, post.r) * 0.2, post.r * 0.3, tint.line.lightened(0.45))
	for rival in game.rivals:
		if rival.aiming > 0.0:
			_aim_line(rival)
	# What a game built on this one draws goes under the strikers.
	Variations.emit_event("rink.drawn", {"canvas": self, "striker": game.you, "puck": game.nearest().at})
	_trail(tint)
	_striker(game.you, game.STRIKER, tint.you)
	for rival in game.rivals:
		_striker(rival.at, rival.r, tint.bot.darkened(0.35) if rival.asleep else tint.bot)
		rink.draw_face(self, {"plays": {"style": rival.habit}}, rival.at, rival.r * 0.72, rival.asleep or rival.reeling > 0.0, rink.look(rival.at, game.nearest().at), true)
		if rival.asleep:
			for i in 3:
				var rise := fmod(_blink * 0.7 + i / 3.0, 1.0)
				_words("z", rival.at, Color(tint.ink, 1.0 - rise), 22.0 + 12.0 * rise, Vector2(30 + 18 * rise, -30 - 60 * rise))
	for puck in game.pucks:
		_puck(puck, tint)
	for ring in _rings:
		draw_arc(ring.at, ring.r * (0.4 + ring.age * 2.6), 0.0, TAU, 24, Color(ring.colour, 1.0 - ring.age / 0.3), 5.0)
	for spark in _sparks:
		if spark.age > 0.0:
			draw_line(spark.at, spark.at - spark.way * 0.035, Color(spark.colour.lightened(0.4), 1.0 - spark.age / 0.5), 5.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _note_age < _note_stays and _note != "":
		_plate(_note, clampf((_note_stays - _note_age) * 4.0, 0.0, 1.0))


func _trail(tint: Dictionary) -> void:
	if calm:
		return
	for i in mini(_trails.size(), rink.game.pucks.size()):
		var been: Array = _trails[i]
		for n in range(1, been.size()):
			var share := float(n) / been.size()
			if been[n].distance_to(been[n - 1]) > 4.0:
				draw_line(been[n - 1], been[n], Color(tint.puck, share * 0.35), 34.0 * share)


func _striker(at: Vector2, r: float, colour: Color) -> void:
	draw_circle(at + Vector2(5, 8), r, Color(0, 0, 0, 0.35))
	draw_circle(at, r, colour.darkened(0.3))
	draw_circle(at, r * 0.93, colour)
	draw_arc(at, r * 0.86, -2.6, -0.6, 16, colour.lightened(0.5), 3.5, true)
	draw_circle(at, r * 0.55, colour.darkened(0.22))
	draw_circle(at, r * 0.42, colour.lightened(0.18))


func _puck(puck: Dictionary, tint: Dictionary) -> void:
	var r: float = rink.game.PUCK
	draw_circle(puck.at + Vector2(3, 5), r, Color(0, 0, 0, 0.4))
	draw_circle(puck.at, r, tint.puck.darkened(0.35))
	draw_circle(puck.at, r * 0.86, tint.puck if puck.weight <= 1.0 else tint.you.lightened(0.6))
	draw_arc(puck.at, r * 0.55, 0.0, TAU, 20, tint.puck.darkened(0.3), 3.0, true)
	if puck.held > 0.0 and is_finite(puck.held) and (puck.at.x > 640.0 or puck.by != 0):
		# Not yet: the ring closes as the puck comes free.
		var share := clampf(puck.held / maxf(rink.held_from, 0.01), 0.0, 1.0)
		draw_arc(puck.at, r + 15.0, -PI / 2.0, -PI / 2.0 + TAU * share, 32, tint.ink, 7.0, true)
	var left: float = rink.game.time_left(puck)
	if left < 4.0 and puck.held <= 0.0:
		_words(str(maxi(1, ceili(left))), puck.at, tint.ink, 40.0, Vector2(0, -52))


func _aim_line(rival: RefCounted) -> void:
	var puck: Dictionary = {}
	for each in rink.game.pucks:
		if each.at.distance_to(rival.at) < 130.0:
			puck = each
	if puck.is_empty():
		return
	var far := 900.0
	for i in 18:
		var from: float = i * far / 18.0 + 30.0
		draw_line(puck.at + rival.aim * from, puck.at + rival.aim * (from + 26.0), Color(rink.tint.bot.lightened(0.45), 0.9 - i * 0.045), 6.0)


## Words on the rink, upright whichever way the rink is turned. `off` is how
## far from `at`, as the player sees it.
func _words(text: String, at: Vector2, colour: Color, high: float, off: Vector2) -> void:
	var scale_: float = rink.view.get_scale().x
	var s := int(maxf(high * scale_, 1.0))
	var font := ThemeDB.fallback_font
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var where: Vector2 = rink.view * at + off * scale_
	where += Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x / 2.0, s * 0.35)
	draw_string_outline(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, int(s * 0.3), Color(rink.tint.ice.darkened(0.5), colour.a))
	draw_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, colour)
	draw_set_transform_matrix(rink.view)


func _plate(text: String, seen: float) -> void:
	var font := ThemeDB.fallback_font
	var s := int(18.0 * rink.unit)
	var middle: Vector2 = rink.note_at
	var room: float = rink.note_wide - 24.0 * rink.unit
	var box := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, room, s)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(rink.tint.ice.darkened(0.55), 0.88 * seen)
	style.set_corner_radius_all(int(10.0 * rink.unit))
	draw_style_box(style, Rect2(middle - box / 2.0, box).grow_individual(12.0 * rink.unit, 5.0 * rink.unit, 12.0 * rink.unit, 6.0 * rink.unit))
	draw_multiline_string(font, Vector2(middle.x - room / 2.0, middle.y - box.y / 2.0 + font.get_ascent(s)), text, HORIZONTAL_ALIGNMENT_CENTER, room, s, -1, Color(rink.tint.ink, seen))
