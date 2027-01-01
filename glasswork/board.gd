extends Control
## What you see and touch. table.gd is the game; this turns fingers and keys
## into the bat, and draws the glass. A wide screen gets a board of 1280 by
## 720 units and a tall one 720 by 1080, so the glass is never tiny.

signal pause_asked
## A bead was lost or came off the bat: a safe moment to keep the game.
signal safe_moment(lost: bool)
signal ended(cleared: bool)

const Table := preload("table.gd")
const Glass := preload("glass.gd")

const WORDS := {"wide": "Wide bat", "split": "Two beads from each", "slow": "Slow bead", "net": "Safety net", "hold": "The bat holds a bead"}
const SHARDS_MOST := 90
## A finger that moves less than this, in board units, is a tap.
const TAP := 16.0

var table := Table.new()
var paused := true
var title := ""
var goal := ""                        # what the top says there is to beat
var bar := Rect2()                    # the strip the numbers stand in
var button := Rect2()                 # where the pause button is: no serving there

var _glass := Glass.new()
var _picture: Array[Dictionary] = []  # every pane the window began with
var _tint := {}
var _looks := {}
var _finger := -1
var _from := Vector2.ZERO
var _dragged := false
var _toast := ""
var _toast_left := 0.0
var _ease := 0.0
var _shards: Array[Dictionary] = []
var _say := ""
var _shine := 0.0
var _u := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours", {})
	for key in colours:
		_tint[key] = colours[key] if colours[key] is Array or colours[key] is Dictionary else Color(str(colours[key]))
	_looks = Variations.rule("boon.looks", {})
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.show_behind_parent = true
	_glass.board = self
	_glass.tint = _tint
	add_child(_glass)
	table.told.connect(_told)
	table.sparked.connect(_sparked)
	resized.connect(_fit_all)
	_fit_all()


func begin(window: Dictionary, title_: String, say: String) -> void:
	table.start(window)
	title = title_
	_say = say
	_picture.clear()
	for pane in table.cells.values():
		_picture.append(pane.duplicate())
	_shards.clear()
	_toast_left = 0.0
	_shine = 0.0
	_finger = -1
	table.bat = table.shape.size.x / 2.0
	refresh()


func refresh() -> void:
	_glass.queue_redraw()
	queue_redraw()


func resume() -> void:
	paused = false
	_finger = -1
	# A moment to find the bead again.
	_ease = 0.9 if table.served else 0.0


func picture() -> Array[Dictionary]:
	return _picture


# --- Where things go --------------------------------------------------------

func _fit_all() -> void:
	table.turn(size.y > size.x)
	_u = minf(size.x, size.y) / 720.0
	if table.shape == Table.TALL:
		bar = Rect2(24.0 * _u, 16.0 * _u, size.x - 48.0 * _u, 118.0 * _u)
	else:
		bar = Rect2(origin().x + 30.0 * fit(), origin().y, 1220.0 * fit(), 60.0 * fit())
	button = Rect2(bar.end.x - 76.0 * _u, bar.position.y + 2.0 * _u, 76.0 * _u, 56.0 * _u)
	refresh()


func fit() -> float:
	if table.shape == Table.TALL:
		return minf(size.x / Table.TALL.size.x, (size.y - 170.0 * _u) / Table.TALL.size.y)
	return minf(size.x / Table.WIDE.size.x, size.y / Table.WIDE.size.y)


func origin() -> Vector2:
	var room: Vector2 = size - table.shape.size * fit()
	if table.shape == Table.TALL:
		# Under the numbers, with what is left over kept for the thumb.
		var top := 150.0 * _u
		return Vector2(room.x / 2.0, top + maxf(0.0, room.y - top) * 0.3)
	return room / 2.0


# --- Fingers and keys -------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if paused or table.over:
		return
	if event is InputEventKey:
		# Only a fresh press: a key held down repeats.
		if event.pressed and not event.echo:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_UP]:
				_serve()
			elif event.keycode in [KEY_ESCAPE, KEY_P]:
				pause_asked.emit()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and not button.has_point(event.position):
			_finger = event.index
			_from = event.position
			_dragged = false
			if table.served and not table.holding():
				_slide_to(event.position)
		elif not event.pressed and event.index == _finger:
			_finger = -1
			# A tap serves. A drag only ever moves the bat.
			if not _dragged and not event.canceled:
				_serve()
	elif event is InputEventScreenDrag and event.index == _finger:
		if event.position.distance_to(_from) > TAP * fit():
			_dragged = true
		if _dragged:
			_slide_to(event.position)
	elif event is InputEventMouseMotion and event.button_mask == 0 and _finger == -1 and not DisplayServer.is_touchscreen_available():
		_slide_to(event.position)


func _slide_to(point: Vector2) -> void:
	table.bat = ((point - origin()) / fit()).x


func _serve() -> void:
	if _ease <= 0.0:
		_say = ""
		table.serve()


func _process(delta: float) -> void:
	_toast_left = maxf(0.0, _toast_left - delta)
	for shard in _shards:
		shard.life -= delta
		shard.at += shard.way * delta
		shard.way.y += 900.0 * delta
		shard.turn += shard.spin * delta
	_shards = _shards.filter(func(shard: Dictionary) -> bool: return shard.life > 0.0)
	if table.cleared:
		_shine = minf(1.0, _shine + delta * 1.2)
		_glass.shine = _shine
		_glass.queue_redraw()
	else:
		_glass.shine = 0.0
	queue_redraw()
	if paused or table.over:
		return
	table.push = float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))
	if _ease > 0.0:
		_ease -= delta
		return
	table.advance(delta)
	if table.served and _moves():
		_glass.queue_redraw()


## Whether any pane looks different from one frame to the next by itself.
func _moves() -> bool:
	return not table.window.get("slides", {}).is_empty() or table.window.has("sinks") or table.window.has("echo")


# --- What the game says -----------------------------------------------------

func _told(event_name: String, payload: Dictionary) -> void:
	Variations.emit_event(event_name, payload)
	if event_name == "bead.lost":
		_glass.queue_redraw()
		safe_moment.emit(true)
	elif event_name == "game.ended":
		ended.emit(payload.cleared)


func _sparked(what: String, at: Vector2, colour: String) -> void:
	match what:
		"caught":
			_toast = str(WORDS.get(colour, _looks.get(colour, {}).get("says", "Caught: %s" % colour)))
			_toast_left = 1.6
			return
		"bat":
			safe_moment.emit(false)
			return
		"sunk":
			_toast = "The wall came down too far"
			_toast_left = 2.0
			return
		"break", "burst":
			_shatter(at, _glass.shade(colour, 1), 7 if what == "break" else 16)
		"knock":
			_shatter(at, _glass.shade(colour, 1), 2)
		"cold":
			_toast = "Fire makes cold glass thicker"
			_toast_left = 1.6
	_glass.queue_redraw()


func _shatter(at: Vector2, colour: Color, count: int) -> void:
	for i in count:
		if _shards.size() >= SHARDS_MOST:
			return
		_shards.append({"at": at + Vector2(randf_range(-34, 34), randf_range(-12, 12)), "way": Vector2(randf_range(-170, 170), randf_range(-220, 60)),
			"turn": randf() * TAU, "spin": randf_range(-9, 9), "size": randf_range(5, 13), "life": randf_range(0.4, 0.8), "colour": colour.lightened(randf() * 0.35)})


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	draw_set_transform(origin(), 0.0, Vector2(fit(), fit()))
	var shape: Dictionary = table.shape
	var ink: Color = _tint.ink
	if table.window.has("sinks"):
		draw_dashed_line(Vector2(shape.left, shape.bat_y - 110.0), Vector2(shape.size.x - shape.left, shape.bat_y - 110.0), Color(Jewel.RUBY, 0.8), 3.0, 14.0)
	if table.timers.has("net"):
		draw_dashed_line(Vector2(shape.left, shape.bat_y + 40.0), Vector2(shape.size.x - shape.left, shape.bat_y + 40.0), Jewel.EMERALD.lightened(0.3), 5.0, 12.0)
	for shard in _shards:
		var a := Vector2.from_angle(shard.turn) * float(shard.size)
		draw_colored_polygon(PackedVector2Array([shard.at + a, shard.at + a.rotated(2.2) * 0.8, shard.at + a.rotated(4.0) * 0.6]), Color(shard.colour, minf(1.0, shard.life * 2.5)))
	for boon in table.boons:
		draw_circle(boon.at, 21.0, Color(_tint.back, 0.9))
		draw_arc(boon.at, 21.0, 0.0, TAU, 28, _boon_colour(boon.kind), 3.0)
		_icon(str(boon.kind), boon.at, 1.0)
	if not table.over:
		_draw_bat()
		_draw_beads()
	draw_set_transform(Vector2.ZERO)
	_draw_bar(ink)
	if paused:
		return
	var font := ThemeDB.fallback_font
	# Over the arrow, under the glass.
	var middle: float = origin().y + (shape.bat_y - (330.0 if shape == Table.TALL else 180.0)) * fit()
	var words := ""
	if not table.served and not table.over:
		words = (_say + "\n" if _say != "" else "") + "Tap to serve"
	elif table.holding():
		words = "Tap to let go"
	if words != "":
		var wide := minf(size.x - 60.0 * _u, 900.0 * _u)
		draw_multiline_string_outline(font, Vector2((size.x - wide) / 2.0, middle), words, HORIZONTAL_ALIGNMENT_CENTER, wide, int(28 * _u), -1, int(10 * _u), Color(_tint.back, 0.9))
		draw_multiline_string(font, Vector2((size.x - wide) / 2.0, middle), words, HORIZONTAL_ALIGNMENT_CENTER, wide, int(28 * _u), -1, ink)
	elif _toast_left > 0.0:
		draw_string(font, Vector2(0, middle + 70.0 * _u), _toast, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(28 * _u), Color(ink, minf(1.0, _toast_left * 2.0)))


func _draw_bat() -> void:
	var half := table.half_bat()
	var y: float = table.shape.bat_y
	var colour: Color = _tint.bat
	if table.timers.has("hold"):
		colour = _boon_colour("hold").lightened(0.4)
	draw_rect(Rect2(table.bat - half, y, half * 2.0, 16.0), colour)
	for end in [table.bat - half, table.bat + half]:
		draw_circle(Vector2(end, y + 8.0), 8.0, colour)
	draw_rect(Rect2(table.bat - half, y + 11.0, half * 2.0, 5.0), colour.darkened(0.35))
	draw_rect(Rect2(table.bat - 3.0, y, 6.0, 11.0), colour.darkened(0.35))


func _draw_beads() -> void:
	var r := table.radius()
	var pierces: bool = Variations.rule("bead.pierces", false)
	var hot := Color("ff8a3d")
	for bead in table.beads:
		if bead.held > 0.0:
			_draw_aim(bead.at)
		else:
			for i in 4:
				draw_circle(bead.at - bead.way * (i + 1) * r * 0.9, r * (0.85 - i * 0.17), Color(hot if pierces else _tint.bead, 0.32 - i * 0.07))
			if table.guiding() and bead.way.y < 0.0:
				var to := table.guide_to(bead.at)
				if to != Vector2.INF:
					draw_dashed_line(bead.at, to, Color(_tint.bead, 0.35), 2.0, 10.0)
		draw_circle(bead.at, r, _tint.bead)
		draw_circle(bead.at - Vector2(r, r) * 0.3, r * 0.35, Color(1, 1, 1, 0.8))
		if pierces:
			draw_arc(bead.at, r + 5.0, 0.0, TAU, 24, hot, 4.0)
	if not table.served:
		var at := Vector2(table.bat, table.shape.bat_y - r - 2.0)
		_draw_aim(at)
		draw_circle(at, r, _tint.bead)


func _draw_aim(from: Vector2) -> void:
	var way := Vector2.UP.rotated(table.aim)
	var reach := 180.0 if table.shape == Table.TALL else 116.0
	for i in 5:
		draw_circle(from + way * lerpf(28.0, reach - 22.0, i / 4.0), 5.0 - i * 0.5, Color(_tint.bead, 0.95 - i * 0.13))
	var tip := from + way * reach
	draw_colored_polygon(PackedVector2Array([tip, tip - way.rotated(0.5) * 24.0, tip - way.rotated(-0.5) * 24.0]), _tint.bead)


## The strip at the top: what is being played, beads left, panes left, the
## returns so far, and a ring for each boon that is running.
func _draw_bar(ink: Color) -> void:
	var font := ThemeDB.fallback_font
	var tall: bool = table.shape == Table.TALL
	var small := int(26 * _u)
	var y := bar.position.y + 40.0 * _u
	var x := bar.position.x
	draw_string(font, Vector2(x, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)
	if tall:
		y += 54.0 * _u
	else:
		x += font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + 30.0 * _u
	for i in maxi(0, table.lives):
		draw_circle(Vector2(x + 9.0 * _u, y - 9.0 * _u), 8.0 * _u, _tint.bead)
		x += 24.0 * _u
	x += 14.0 * _u
	var words := "%d left   %s" % [table.left(), goal % table.returns if "%d" in goal else "%d points" % table.points]
	draw_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)
	x = bar.end.x - (24.0 if tall else 110.0) * _u
	for kind in table.timers:
		var share: float = 1.0 if table.timers[kind] == INF else clampf(table.timers[kind] / table.spans[kind], 0.0, 1.0)
		var at := Vector2(x, y - 10.0 * _u)
		if share < 1.0 or table.timers[kind] != INF:
			var count := str(ceili(table.timers[kind]))
			draw_string(font, Vector2(x - 68.0 * _u, y), count, HORIZONTAL_ALIGNMENT_RIGHT, 36.0 * _u, small, ink)
		draw_arc(at, 20.0 * _u, 0.0, TAU, 28, Color(ink, 0.2), 4.0 * _u)
		draw_arc(at, 20.0 * _u, -PI / 2.0, -PI / 2.0 + TAU * share, 28, _boon_colour(kind), 4.0 * _u)
		draw_set_transform(at, 0.0, Vector2(_u, _u) * 0.8)
		_icon(kind, Vector2.ZERO, 1.0)
		draw_set_transform(Vector2.ZERO)
		x -= 100.0 * _u


func _boon_colour(kind: String) -> Color:
	return {"wide": Jewel.AQUA, "split": Jewel.CITRINE, "slow": Jewel.AMETHYST.lightened(0.35), "net": Jewel.EMERALD.lightened(0.3), "hold": Jewel.SAPPHIRE.lightened(0.3)}.get(kind, Color(str(_looks.get(kind, {}).get("colour", "f0ecfa"))))


## A boon's sign, in lines, so no two look alike. One a child adds names a
## sign in `boon.looks`, or shows its first letter.
func _icon(kind: String, at: Vector2, s: float) -> void:
	var c := _boon_colour(kind)
	match kind if kind in WORDS else str(_looks.get(kind, {}).get("sign", "")):
		"wide":
			draw_line(at + Vector2(-13, 0) * s, at + Vector2(13, 0) * s, c, 3.0 * s)
			for side in [-1, 1]:
				draw_line(at + Vector2(13 * side, 0) * s, at + Vector2(7 * side, -6) * s, c, 3.0 * s)
				draw_line(at + Vector2(13 * side, 0) * s, at + Vector2(7 * side, 6) * s, c, 3.0 * s)
		"split":
			draw_circle(at + Vector2(-7, 3) * s, 5.0 * s, c)
			draw_circle(at + Vector2(7, -3) * s, 5.0 * s, c)
		"slow":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-8, -11) * s, at + Vector2(8, -11) * s, at]), c)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 11) * s, at + Vector2(8, 11) * s, at]), c)
		"net":
			for i in [-8, 0, 8]:
				draw_line(at + Vector2(i, -9) * s, at + Vector2(i, 9) * s, c, 2.0 * s)
				draw_line(at + Vector2(-11, i * 0.8) * s, at + Vector2(11, i * 0.8) * s, c, 2.0 * s)
		"hold":
			draw_arc(at + Vector2(0, -1) * s, 9.0 * s, 0.0, PI, 14, c, 4.0 * s)
			draw_circle(at + Vector2(0, -4) * s, 4.0 * s, c)
		"flame":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -14) * s, at + Vector2(8, 0) * s, at + Vector2(7, 8) * s, at + Vector2(0, 12) * s, at + Vector2(-7, 8) * s, at + Vector2(-8, 0) * s]), c)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -3) * s, at + Vector2(4, 5) * s, at + Vector2(0, 10) * s, at + Vector2(-4, 5) * s]), Jewel.CITRINE.lightened(0.4))
		_:
			draw_string(ThemeDB.fallback_font, at + Vector2(-20, 8) * s, kind.left(1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 40 * s, int(22 * s), c)
