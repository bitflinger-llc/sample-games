extends Control
## The board is always 1280 by 720 units, scaled to fit the screen. Nothing
## uses the physics engine: a bead is a point with a radius, and a knock is
## worked out against each pane's rectangle.

const BOARD := Vector2(1280, 720)
const RADIUS := 10.0
const BAT_Y := 660.0

var points := 0
var lives := 0
var _panes: Array[Dictionary] = []    # {rect, knocks, bright}
var _beads: Array[Dictionary] = []    # {at, way}
var _boons: Array[Dictionary] = []    # {at, kind}
var _bat := 640.0
var _wide := 0.0
var _slow := 0.0
var _served := false
var _over := false
var _over_at := 0
var _note := ""
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = colours[key] if colours[key] is Array else Color(str(colours[key]))
	_rng.randomize()
	_begin()


func _begin() -> void:
	_panes.clear()
	_boons.clear()
	var rows: Array = Variations.rule("panes")
	var most := 1
	for row in rows:
		most = maxi(most, str(row).length())
	var wide := 1180.0 / most
	for y in rows.size():
		for x in str(rows[y]).length():
			var mark: String = str(rows[y])[x]
			if mark in ["1", "2", "3", "+"]:
				var rect := Rect2(50.0 + x * wide, 90.0 + y * 40.0, wide, 40.0).grow(-3.0)
				_panes.append({"rect": rect, "knocks": 1 if mark == "+" else int(mark), "bright": mark == "+"})
	points = 0
	lives = int(Variations.rule("lives", 3))
	_wide = 0.0
	_slow = 0.0
	_over = false
	_serve()


func _serve() -> void:
	_beads.clear()
	_served = false
	_note = "Tap to serve"


func _fit() -> float:
	return minf(size.x / BOARD.x, size.y / BOARD.y)


func _origin() -> Vector2:
	return (size - BOARD * _fit()) / 2.0


func _bat_width() -> float:
	return float(Variations.rule("bat.width", 170.0)) * (1.6 if _wide > 0.0 else 1.0)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_bat = ((event.position - _origin()) / _fit()).x
	if pressed and not _served and (event is InputEventScreenTouch or event.keycode == KEY_SPACE):
		_served = true
		_note = ""
		_beads.append({"at": Vector2(_bat, BAT_Y - 30.0), "way": Vector2(_rng.randf_range(-0.4, 0.4), -1.0).normalized()})


func _end(cleared: bool) -> void:
	_over = true
	_over_at = Time.get_ticks_msec()
	_beads.clear()
	_note = ("Every pane is gone. %d points. Touch to play again" if cleared else "Out of beads. %d points. Touch to try again") % points
	Variations.emit_event("game.ended", {"cleared": cleared, "points": points})


func _process(delta: float) -> void:
	queue_redraw()
	if _over:
		return
	_wide = maxf(0.0, _wide - delta)
	_slow = maxf(0.0, _slow - delta)
	_bat += (float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))) * 900.0 * delta
	var half := _bat_width() / 2.0
	_bat = clampf(_bat, 30.0 + half, BOARD.x - 30.0 - half)
	if not _served:
		return
	var speed := float(Variations.rule("bead.speed", 560.0)) * (0.6 if _slow > 0.0 else 1.0)
	# Several small steps a frame, so a fast bead cannot skip through a pane.
	var steps := 4
	for bead in _beads.duplicate():
		for step in steps:
			bead.at += bead.way * speed * delta / steps
			if bead.at.x < 30.0 + RADIUS:
				bead.way.x = absf(bead.way.x)
			elif bead.at.x > BOARD.x - 30.0 - RADIUS:
				bead.way.x = -absf(bead.way.x)
			if bead.at.y < 60.0 + RADIUS:
				bead.way.y = absf(bead.way.y)
			# Off the bat: where it lands on the bat sets the angle it leaves at.
			if bead.way.y > 0.0 and bead.at.y > BAT_Y - RADIUS and bead.at.y < BAT_Y + 14.0 and absf(bead.at.x - _bat) < half + RADIUS:
				bead.way = Vector2((bead.at.x - _bat) / half * 0.9, -1.0).normalized()
			for pane in _panes:
				var rect: Rect2 = pane.rect
				var near := Vector2(clampf(bead.at.x, rect.position.x, rect.end.x), clampf(bead.at.y, rect.position.y, rect.end.y))
				var gap: Vector2 = bead.at - near
				if gap.length() < RADIUS:
					# A piercing bead breaks what it touches and flies on.
					if Variations.rule("bead.pierces", false):
						_knock(pane)
						break
					if absf(gap.x) > absf(gap.y):
						bead.way.x = absf(bead.way.x) * signf(gap.x)
					else:
						bead.way.y = absf(bead.way.y) * (signf(gap.y) if gap.y != 0.0 else -signf(bead.way.y))
					_knock(pane)
					break
		if bead.at.y > BOARD.y + 20.0:
			_beads.erase(bead)
	for boon in _boons.duplicate():
		boon.at.y += 220.0 * delta
		if boon.at.y > BAT_Y - 12.0 and boon.at.y < BAT_Y + 20.0 and absf(boon.at.x - _bat) < half + 16.0:
			_boons.erase(boon)
			_catch(str(boon.kind))
		elif boon.at.y > BOARD.y + 20.0:
			_boons.erase(boon)
	if _panes.is_empty():
		_end(true)
	elif _beads.is_empty():
		lives -= 1
		Variations.emit_event("bead.lost", {"lives": lives})
		if lives <= 0:
			_end(false)
		else:
			_serve()


func _knock(pane: Dictionary) -> void:
	pane.knocks -= 1
	if pane.knocks > 0:
		return
	_panes.erase(pane)
	points += 30 if pane.bright else 10
	Variations.emit_event("pane.broken", {"left": _panes.size(), "points": points})
	var kinds: Array = Variations.rule("boons")
	if pane.bright and not kinds.is_empty():
		_boons.append({"at": pane.rect.get_center(), "kind": kinds[_rng.randi() % kinds.size()]})


func _catch(kind: String) -> void:
	var lasts := float(Variations.rule("boon.seconds", 10.0))
	if kind == "wide":
		_wide = lasts
	elif kind == "slow":
		_slow = lasts
	elif kind == "split":
		for bead in _beads.duplicate():
			if _beads.size() < 12:
				_beads.append({"at": bead.at, "way": Vector2(-bead.way.x if absf(bead.way.x) > 0.1 else 0.5, bead.way.y).normalized()})
	# Any other boon is one a game built on this one adds. It hears
	# `boon.caught` and does the rest.
	_note = "Caught: %s" % kind
	Variations.emit_event("boon.caught", {"boon": kind})


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_set_transform(_origin(), 0.0, Vector2(_fit(), _fit()))
	draw_rect(Rect2(30, 60, BOARD.x - 60, BOARD.y - 60), Color(ink, 0.04))
	var shades: Array = _tint.panes
	for pane in _panes:
		var colour: Color = _tint.bright if pane.bright else Color(str(shades[clampi(int(pane.knocks) - 1, 0, shades.size() - 1)]))
		draw_rect(pane.rect, colour)
	for boon in _boons:
		draw_circle(boon.at, 14.0, _tint.bright)
		draw_string(font, boon.at + Vector2(-40, 6), str(boon.kind)[0].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 80, 16, _tint.back)
	var half := _bat_width() / 2.0
	draw_rect(Rect2(_bat - half, BAT_Y, half * 2.0, 14.0), _tint.bat)
	var pierces: bool = Variations.rule("bead.pierces", false)
	for bead in _beads:
		draw_circle(bead.at, RADIUS, _tint.bead)
		if pierces:
			draw_arc(bead.at, RADIUS + 5.0, 0.0, TAU, 24, _tint.bright, 3.0)
	if not _served and not _over:
		draw_circle(Vector2(_bat, BAT_Y - RADIUS - 2.0), RADIUS, _tint.bead)
	draw_string(font, Vector2(40, 42), "Points %d     Beads %d     Panes %d" % [points, lives, _panes.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(0, 420), _note, HORIZONTAL_ALIGNMENT_CENTER, BOARD.x, 26, ink)
