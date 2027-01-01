extends Control
## The cloth and the tangle on it: drawn here, dragged here. A knot goes where
## the finger takes it and the move counts when it is let go, unless it was
## only tapped or has nowhere to lie.

signal moved
signal solved
signal shown
signal refused(why: String)

const Tangle := preload("tangle.gd")
const Content := preload("content.gd")
## A finger further from every knot than this, in points, picks up nothing.
const REACH := 34.0
## A finger that moves less than this only tapped.
const SLOP := 7.0

var tangle: Tangle
var field := Rect2()
## Pixels to a point: the short side of the screen is 400 points.
var point := 1.0
var active := false
var calm := false
var bold := false
var tint := {}
## The hint on show: {knot, to}, or empty.
var hinted := {}
var moves := 0
var undone := 0
## Moves made, each [knot, where it was].
var history := []
var faults := {"cross": [], "touch": [], "stone": [], "bad": {}, "left": 0}

var _held := -1
var _finger := -1
var _from := Vector2.ZERO
var _grab := Vector2.ZERO
var _pressed := Vector2.ZERO
var _dragged := false
## The knot the keyboard is on, or -1 when a finger is playing.
var _cursor := -1
var _keyed := false
var _reveal := -1.0
var _clock := 0.0
var _cloth := Control.new()

## The knots and threads on screen, for games built on this one.
var knots: Array[Vector2]:
	get:
		return tangle.knots if tangle else ([] as Array[Vector2])
var threads: Array[Vector2i]:
	get:
		return tangle.threads if tangle else ([] as Array[Vector2i])


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.show_behind_parent = true
	_cloth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cloth.draw.connect(_draw_cloth)
	add_child(_cloth)


## What is still wrong: crossings over what's allowed, threads through knots
## and threads on stones.
func crossings() -> int:
	return faults.left


func begin(what: Tangle) -> void:
	tangle = what
	moves = 0
	undone = 0
	history = []
	let_go()
	hinted = {}
	_cursor = -1
	_reveal = -1.0
	active = true
	refresh()


func refresh() -> void:
	if tangle:
		faults = tangle.faults()
	_cloth.queue_redraw()
	queue_redraw()


func place(area: Rect2, scale_to: float) -> void:
	let_go()
	field = area
	point = scale_to
	refresh()


## Puts a held knot back where it came from.
func let_go() -> void:
	if _held >= 0 and tangle:
		tangle.put(_held, _from)
		faults = tangle.faults()
	_held = -1
	_finger = -1
	_keyed = false
	queue_redraw()


func undo() -> void:
	if not active or history.is_empty():
		return
	let_go()
	var last: Array = history.pop_back()
	tangle.put(last[0], last[1])
	moves -= 1
	undone += 1
	hinted = {}
	refresh()


func to_screen(at: Vector2) -> Vector2:
	return field.position + at / Tangle.CLOTH * field.size


func to_cloth(at: Vector2) -> Vector2:
	return (at - field.position) / field.size * Tangle.CLOTH


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		let_go()


# --- Fingers and keys -------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not active or tangle == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _held < 0 and field.grow(10 * point).has_point(event.position):
				_pick(event.position, event.index)
		elif _held >= 0 and event.index == _finger:
			if event.canceled or not _dragged:
				let_go()
			else:
				_drop()
	elif event is InputEventScreenDrag and _held >= 0 and event.index == _finger:
		if not _dragged and event.position.distance_to(_pressed) >= SLOP * point:
			_dragged = true
		if _dragged:
			_carry(to_cloth(event.position + _grab))
	elif event is InputEventKey or event is InputEventJoypadButton:
		if _press(event):
			get_viewport().set_input_as_handled()


func _pick(at: Vector2, finger: int) -> void:
	var near := REACH * point
	var found := -1
	for i in tangle.knots.size():
		var gap := to_screen(tangle.knots[i]).distance_to(at)
		if gap < near:
			near = gap
			found = i
	_cursor = -1
	if found >= 0 and tangle.nails.has(found):
		refused.emit("nail")
	elif found >= 0:
		_held = found
		_finger = finger
		_from = tangle.knots[found]
		_grab = to_screen(_from) - at
		_pressed = at
		_dragged = false
	queue_redraw()


func _carry(at: Vector2) -> void:
	var edge := Vector2.ONE * Tangle.EDGE
	tangle.put(_held, at.clamp(edge, Vector2.ONE * Tangle.CLOTH - edge))
	faults = tangle.faults()
	queue_redraw()


func _drop() -> void:
	var knot := _held
	var spot := tangle.near(knot, tangle.knots[knot].round(), 50.0)
	# Close to where the hint points is meant to be right on it.
	if not hinted.is_empty():
		for half in [hinted.knot, tangle.twins.get(hinted.knot, -1)]:
			var to: Vector2 = hinted.to if half == hinted.knot else Vector2(Tangle.CLOTH - hinted.to.x, hinted.to.y)
			if half == knot and tangle.knots[knot].distance_to(to) < 60.0 and tangle.why_not(knot, to) == "":
				spot = to
	if spot == Vector2.INF:
		var why := tangle.why_not(knot, tangle.knots[knot].round())
		let_go()
		refused.emit(why)
		return
	var was := _from
	tangle.put(knot, spot)
	_held = -1
	_finger = -1
	_keyed = false
	if spot.distance_to(was) < 8.0:
		tangle.put(knot, was)
		refresh()
		return
	history.append([knot, was])
	moves += 1
	hinted = {}
	refresh()
	Variations.emit_event("knot.moved", {"crossings": faults.left})
	if faults.left == 0:
		active = false
		solved.emit()
	else:
		moved.emit()


func _press(event: InputEvent) -> bool:
	var way := Vector2.ZERO
	for pair in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if event.is_action_pressed(pair[0], true):
			way = pair[1]
	if way != Vector2.ZERO:
		if _keyed:
			var step := 8.0 if event is InputEventKey and event.shift_pressed else 26.0
			_carry(tangle.knots[_held] + way * step)
		elif _held < 0:
			_step(way)
		return true
	if event.is_action_pressed("ui_accept"):
		if _keyed:
			_drop()
		elif _held < 0 and _cursor >= 0:
			if tangle.nails.has(_cursor):
				refused.emit("nail")
			else:
				_held = _cursor
				_from = tangle.knots[_held]
				_keyed = true
				queue_redraw()
		elif _cursor < 0:
			_step(Vector2.ZERO)
		return true
	if event.is_action_pressed("ui_focus_next", true):
		if not _keyed:
			_cursor = (_cursor + 1) % tangle.knots.size()
			queue_redraw()
		return true
	if event.is_action_pressed("ui_cancel") and _held >= 0:
		let_go()
		return true
	return false


## Moves the keyboard's ring to the next knot that way.
func _step(way: Vector2) -> void:
	var here := tangle.knots[_cursor] if _cursor >= 0 else Vector2(500, 500)
	var score := INF
	var found := _cursor
	for i in tangle.knots.size():
		var gap := tangle.knots[i] - here
		if i == _cursor or (_cursor >= 0 and gap.dot(way) <= 0.0):
			continue
		var cost := gap.length() if _cursor < 0 else gap.dot(way) + absf(gap.cross(way)) * 2.0
		if cost < score:
			score = cost
			found = i
	_cursor = found
	queue_redraw()


# --- Drawing ----------------------------------------------------------------

## The knots glide into the picture and its patches are coloured in.
func reveal() -> void:
	_reveal = 1.6 if calm else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _reveal >= 0.0 and _reveal < 2.0:
		_reveal += delta
		if _reveal >= 2.0:
			shown.emit()
		queue_redraw()
	elif not hinted.is_empty() and not calm:
		_clock += delta
		queue_redraw()


func _draw_cloth() -> void:
	_cloth.draw_rect(Rect2(Vector2.ZERO, size), tint.back)
	if tangle == null:
		return
	var weave: Color = tint.cloth
	var frame := StyleBoxFlat.new()
	frame.bg_color = weave
	frame.border_color = weave.lightened(0.14)
	frame.set_border_width_all(int(2 * point))
	frame.set_corner_radius_all(int(16 * point))
	_cloth.draw_style_box(frame, field)
	# A plain weave, over and under.
	var light := Color(1, 1, 1, 0.028)
	var gap := 9.0 * point
	var inner := field.grow(-6 * point)
	var row := 0
	var y := inner.position.y
	while y < inner.end.y:
		var x := inner.position.x + (gap if row % 2 else 0.0)
		while x < inner.end.x - gap:
			_cloth.draw_rect(Rect2(x, y, gap * 0.86, gap * 0.42), light)
			x += gap * 2
		y += gap * 0.5
		row += 1
	if not tangle.twins.is_empty():
		_cloth.draw_dashed_line(to_screen(Vector2(500, 25)), to_screen(Vector2(500, 975)), Color(tint.knot, 0.35), 2 * point, 9 * point)
	for stone in tangle.stones:
		_draw_stone(stone)


func _oval(middle: Vector2, radius: float, bump := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		var turn := TAU * i / 40.0
		out.append(to_screen(middle + Vector2.from_angle(turn) * (radius + bump * sin(turn * 3.0 + middle.x))))
	return out


func _draw_stone(stone: Vector3) -> void:
	var at := Vector2(stone.x, stone.y)
	var shade := PackedVector2Array()
	for corner in _oval(at, stone.z):
		shade.append(corner + Vector2(0, 4 * point))
	_cloth.draw_colored_polygon(shade, Color(0, 0, 0, 0.35))
	_cloth.draw_colored_polygon(_oval(at, stone.z, -3.0), Color("7d8494"))
	_cloth.draw_colored_polygon(_oval(at + Vector2(-0.12, -0.16) * stone.z, stone.z * 0.74, 3.0), Color("98a0b0"))
	_cloth.draw_colored_polygon(_oval(at + Vector2(-0.28, -0.36) * stone.z, stone.z * 0.34, 3.0), Color("b9c0cc"))


func _draw() -> void:
	if tangle == null:
		return
	var glide := 0.0
	var fill := 0.0
	if _reveal >= 0.0:
		glide = smoothstep(0.15, 1.1, _reveal)
		fill = smoothstep(1.0, 1.7, _reveal)
	var at := PackedVector2Array()
	for i in tangle.knots.size():
		at.append(to_screen(tangle.knots[i].lerp(tangle.answer[i], glide)))
	if fill > 0.0:
		draw_patches(self, tangle, at, fill, point)
	for i in tangle.threads.size():
		_draw_thread(i, at[tangle.threads[i].x], at[tangle.threads[i].y], glide)
	if _reveal < 0.0:
		_draw_faults()
		_draw_hint()
	for i in at.size():
		_draw_knot(i, at[i], 1.0 - 0.45 * fill)


func _draw_thread(i: int, from: Vector2, to: Vector2, glow: float) -> void:
	var bad: bool = faults.bad.has(i) and _reveal < 0.0
	var colour: Color = tint.blue if tangle.tones[i] == 1 else tint.thread
	var two: bool = tangle.tones.has(1)
	if two and tangle.tones[i] == 0:
		colour = tint.gold
	var wide := (5.0 if bad else 4.2) * point
	if not _in_hand(i):
		# Faint, so the threads of the held knot can be followed.
		draw_line(from, to, Color(tint.crossed if bad and not two else colour, 0.3), wide * 0.7, true)
		return
	draw_line(from + Vector2(0, 2.5 * point), to + Vector2(0, 2.5 * point), Color(0, 0, 0, 0.3), wide, true)
	if bad:
		draw_line(from, to, tint.crossed, wide + (4.5 * point if two else 0.0), true)
		if not two:
			colour = tint.crossed
	draw_line(from, to, colour.lerp(Color.WHITE, 0.25 * glow), wide, true)
	# The twist of the yarn. Blue threads carry a dark core instead, so the two
	# colours differ in more than colour.
	if tangle.tones[i] == 1:
		draw_line(from, to, colour.darkened(0.6), wide * 0.34, true)
	else:
		draw_dashed_line(from, to, colour.lightened(0.45), wide * 0.3, 4.0 * point, true, true)


## Whether a thread is tied to the held knot or its twin, or nothing is held.
func _in_hand(i: int) -> bool:
	if _held < 0:
		return true
	var ends := tangle.threads[i]
	var twin: int = tangle.twins.get(_held, _held)
	return ends.x == _held or ends.y == _held or ends.x == twin or ends.y == twin


func _draw_faults() -> void:
	var few: bool = faults.cross.size() <= 30
	for crossing in faults.cross:
		if not _in_hand(crossing[0]) and not _in_hand(crossing[1]):
			continue
		var here := to_screen(crossing[2])
		if few or bold:
			var arm := (4.5 if bold else 3.2) * point
			draw_circle(here, arm * 1.75, tint.back, true, -1.0, true)
			draw_line(here - Vector2(arm, arm), here + Vector2(arm, arm), Color.WHITE, 2.0 * point, true)
			draw_line(here - Vector2(arm, -arm), here + Vector2(arm, -arm), Color.WHITE, 2.0 * point, true)
		else:
			draw_circle(here, 2.2 * point, Color.WHITE, true, -1.0, true)
	for fault in faults.touch + faults.stone:
		draw_arc(to_screen(fault[1]), 18 * point, 0, TAU, 32, Color.WHITE, 2.5 * point, true)


func _draw_hint() -> void:
	if hinted.is_empty():
		return
	var from := to_screen(tangle.knots[hinted.knot])
	var to := to_screen(hinted.to)
	var swell := 0.0 if calm else sin(_clock * 4.0) * 2.0
	draw_dashed_line(from, to, tint.held, 2.5 * point, 8 * point, true, true)
	draw_arc(from, 19 * point, 0, TAU, 32, tint.held, 3 * point, true)
	draw_arc(to, (17 + swell) * point, 0, TAU, 32, tint.held, 3 * point, true)
	draw_circle(to, 5 * point, tint.held, true, -1.0, true)


func _draw_knot(i: int, at: Vector2, grow: float) -> void:
	var held: bool = i == _held or (_held >= 0 and tangle.twins.get(_held, -1) == i)
	var wide := 12.5 * point * grow * (1.2 if held else 1.0)
	var colour: Color = tint.held if held else tint.knot
	draw_circle(at + Vector2(0, 3 * point), wide, Color(0, 0, 0, 0.35), true, -1.0, true)
	if tangle.nails.has(i):
		var head := Rect2(at - Vector2(wide, wide) * 0.9, Vector2(wide, wide) * 1.8)
		draw_rect(head, Color("aeb6c4"))
		draw_rect(head, Color("5d6678"), false, 2 * point)
		draw_line(at - Vector2(wide, wide) * 0.45, at + Vector2(wide, wide) * 0.45, Color("3a4152"), 2.4 * point, true)
		draw_line(at - Vector2(wide, -wide) * 0.45, at + Vector2(wide, -wide) * 0.45, Color("3a4152"), 2.4 * point, true)
	else:
		draw_circle(at, wide, colour.darkened(0.28), true, -1.0, true)
		draw_circle(at - Vector2(0, 1.2 * point), wide * 0.9, colour, true, -1.0, true)
		draw_circle(at, wide * 0.5, tint.back, true, -1.0, true)
		if tangle.twins.has(i) and grow == 1.0:
			var pair := mini(i, tangle.twins[i])
			var letter := String.chr(65 + tangle.twins.keys().filter(func(k: int) -> bool: return k < pair and k < tangle.twins[k]).size())
			draw_circle(at, wide * 0.66, tint.back, true, -1.0, true)
			var font := get_theme_default_font()
			draw_string(font, at + Vector2(-wide, 5 * point), letter, HORIZONTAL_ALIGNMENT_CENTER, wide * 2, int(13 * point), colour)
	if held:
		var free := tangle.why_not(_held, tangle.knots[_held].round()) == "" or tangle.near(_held, tangle.knots[_held].round(), 50.0) != Vector2.INF
		draw_arc(at, wide + 8 * point, 0, TAU, 40, tint.held if free else tint.crossed, 3 * point, true)
		if not free:
			draw_line(at - Vector2(wide, wide), at + Vector2(wide, wide), tint.crossed, 4 * point, true)
	elif i == _cursor:
		draw_arc(at, wide + 6 * point, 0, TAU, 40, Color.WHITE, 3 * point, true)


## Colours in a picture: each patch, with stitches across it.
static func draw_patches(on: CanvasItem, what: Tangle, at: PackedVector2Array, strength: float, scale_to: float) -> void:
	for patch in what.patches:
		var ring := PackedVector2Array()
		for knot in patch[1]:
			ring.append(at[knot])
		if Geometry2D.triangulate_polygon(ring).is_empty():
			continue
		var colour := Color(Content.PATCHES.get(patch[0], "ece2cf"))
		on.draw_colored_polygon(ring, Color(colour, strength * (0.72 if what.tones.has(1) else 0.95)))
		var box := Rect2(ring[0], Vector2.ZERO)
		for corner in ring:
			box = box.expand(corner)
		var lean := box.size.y * 0.35
		var x := box.position.x - lean
		var row := 0
		while x < box.end.x:
			var stitch := PackedVector2Array([Vector2(x, box.end.y), Vector2(x + lean, box.position.y)])
			for piece in Geometry2D.intersect_polyline_with_polygon(stitch, ring):
				if piece.size() >= 2:
					on.draw_line(piece[0], piece[-1], Color(colour.darkened(0.16) if row % 2 else colour.lightened(0.16), strength * 0.7), 1.4 * scale_to, true)
			x += 4.5 * scale_to
			row += 1
