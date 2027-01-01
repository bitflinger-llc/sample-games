extends Control
## Draws the pool and plays its steps slowly enough to follow: a swap slides,
## lines shrink away, shells drop into place. Takes taps, swipes and keys and
## tells the game what was asked for. Sizes come from `area`, which the game
## sets in the screen's own units.

const Board := preload("board.gd")
const SWAP_TIME := 0.13
const CLEAR_TIME := 0.18
const FALL_SPEED := 14.0          # squares a second

signal swapped(good: bool)
signal still                      # the pool has settled after a swap

var board: RefCounted
var shells: Array = []            # Color for each kind
var area := Rect2()
var u := 1.0
var selected := Vector2i(-1, -1)
var cursor := Vector2i(0, 0)
var show_cursor := false
var busy := false                 # a swap is playing out
var hint: Array = []
var hint_time := 0.0
var locked := false               # cards are up, or the pool is done
var _phase := ""                  # "", "swap", "back", "clear", "fall"
var _t := 0.0
var _swap_a := Vector2i.ZERO
var _swap_b := Vector2i.ZERO
var _shown_kind: Array[int] = []
var _shown_wave: Array[int] = []
var _clearing: Array[int] = []
var _drop := {}                   # square -> squares still to fall
var _shake := 0.0
var _press_at := Vector2i(-1, -1)
var _press_point := Vector2.ZERO
var _press_index := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func cell() -> float:
	if board == null:
		return 1.0
	return floorf(minf(area.size.x / board.across, area.size.y / board.down))


func origin() -> Vector2:
	var c := cell()
	return area.position + (area.size - Vector2(board.across, board.down) * c) / 2.0


func square_at(point: Vector2) -> Vector2i:
	var p := Vector2i(((point - origin()) / cell()).floor())
	return p if board.inside(p) else Vector2i(-1, -1)


func centre(p: Vector2i) -> Vector2:
	return origin() + (Vector2(p) + Vector2(0.5, 0.5)) * cell()


# --- Asking for swaps ---------------------------------------------------------

## A tap on a square: picks it up, or swaps it with the one picked up.
func tap(p: Vector2i) -> void:
	if locked or p.x < 0:
		return
	if selected.x >= 0 and absi(selected.x - p.x) + absi(selected.y - p.y) == 1:
		var from := selected
		selected = Vector2i(-1, -1)
		try_swap(from, p)
	elif selected == p:
		selected = Vector2i(-1, -1)
	elif board.movable(p):
		selected = p
	else:
		selected = Vector2i(-1, -1)
		_shake = 0.25
	queue_redraw()


func try_swap(a: Vector2i, b: Vector2i) -> void:
	if locked or busy or not board.movable(a) or not board.inside(b):
		if not busy and board.inside(b) and not board.movable(b):
			_shake = 0.25
		return
	hint = []
	hint_time = 0.0
	selected = Vector2i(-1, -1)
	_swap_a = a
	_swap_b = b
	_snapshot()
	busy = true
	if board.swap(a, b):
		_phase = "swap"
		_t = 0.0
		swapped.emit(true)
	else:
		_phase = "back"
		_t = 0.0
		swapped.emit(false)
	queue_redraw()


func _snapshot() -> void:
	_shown_kind = board.kind.duplicate()
	_shown_wave = board.wave.duplicate()


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		queue_redraw()
	if hint.size() == 2:
		hint_time += delta
		queue_redraw()
	if _phase == "":
		return
	_t += delta
	queue_redraw()
	match _phase:
		"swap":
			if _t >= SWAP_TIME:
				_next_step()
		"back":
			if _t >= SWAP_TIME * 2.0:
				_phase = ""
				busy = false
				_shake = 0.25
		"clear":
			if _t >= CLEAR_TIME:
				_phase = "fall"
				_t = 0.0
		"fall":
			var left := false
			for sq in _drop.keys():
				_drop[sq] = maxf(0.0, float(_drop[sq]) - FALL_SPEED * delta)
				left = left or _drop[sq] > 0.0
			if not left:
				_next_step()


## Plays the next step of the tide, or stops when the pool is still.
func _next_step() -> void:
	_snapshot()
	if board.step():
		_clearing = board.last_cleared.duplicate()
		_drop = board.last_falls.duplicate()
		_phase = "clear" if not _clearing.is_empty() else "fall"
		_t = 0.0
		return
	_phase = ""
	_drop = {}
	_clearing = []
	if not board.any_swap():
		board.stir()
		board.last_note = "No swaps were left, so the tide stirred the pool"
	busy = false
	still.emit()


# --- Drawing ------------------------------------------------------------------

func _draw() -> void:
	if board == null:
		return
	var c := cell()
	var o := origin()
	if _shake > 0.0:
		o.x += sin(_shake * 60.0) * 4.0 * u * (_shake / 0.25)
	var inks := Jewel.INK
	# The pool's floor, square by square, so its shape shows.
	for y in board.down:
		for x in board.across:
			var i: int = board.at(x, y)
			if board.hole[i]:
				continue
			var r := Rect2(o + Vector2(x, y) * c, Vector2(c, c))
			var floor_colour := Color("2c2447") if (x + y) % 2 == 0 else Color("261f3e")
			draw_rect(r, floor_colour)
			if board.sand[i] > 0:
				draw_rect(r.grow(-c * 0.04), Color("c9a25a"))
				for dot in 5:
					var dp := r.position + Vector2(fposmod(dot * 0.37 + x * 0.11, 1.0), fposmod(dot * 0.61 + y * 0.23, 1.0)) * c
					draw_circle(dp, c * 0.03, Color("a8823e"))
	var showing_old := _phase in ["swap", "back", "clear"]
	var kinds: Array[int] = _shown_kind if showing_old else board.kind
	var waves: Array[int] = _shown_wave if showing_old else board.wave
	for y in board.down:
		for x in board.across:
			var i: int = board.at(x, y)
			if board.hole[i]:
				continue
			var middle := o + (Vector2(x, y) + Vector2(0.5, 0.5)) * c
			if board.rock[i] > 0 and not (showing_old and i in _clearing):
				_rock(middle, c)
				continue
			var k: int = kinds[i] if i < kinds.size() else -1
			if k == Board.EMPTY:
				continue
			var scale := 1.0
			if _phase in ["swap", "back"]:
				var a: int = board.at(_swap_a.x, _swap_a.y)
				var b: int = board.at(_swap_b.x, _swap_b.y)
				var f := clampf(_t / SWAP_TIME, 0.0, 1.0)
				if _phase == "back":
					f = 1.0 - absf(_t / SWAP_TIME - 1.0)
				if i == a:
					middle = middle.lerp(centre(_swap_b) + (o - origin()), f)
				elif i == b:
					middle = middle.lerp(centre(_swap_a) + (o - origin()), f)
			elif _phase == "clear" and i in _clearing:
				scale = 1.0 - clampf(_t / CLEAR_TIME, 0.0, 1.0)
			elif _phase == "fall" and _drop.has(i):
				middle.y -= float(_drop[i]) * c
			if middle.y < o.y - c * 0.5:
				continue
			_shell(middle, c * 0.42 * scale, k, waves[i] if i < waves.size() else 0)
			if board.barnacle[i] > 0 and not (showing_old and i in _clearing):
				_barnacle(middle, c)
	# The picked-up shell, the keyboard's ring and a hint.
	if selected.x >= 0:
		var r := Rect2(o + Vector2(selected) * c, Vector2(c, c)).grow(-2.0 * u)
		draw_rect(r, Color(Jewel.CITRINE, 0.35))
		draw_rect(r, Jewel.CITRINE, false, 3.0 * u)
	if show_cursor:
		var r := Rect2(o + Vector2(cursor) * c, Vector2(c, c)).grow(-1.0 * u)
		draw_rect(r, Jewel.PEARL, false, 2.5 * u)
	if hint.size() == 2:
		var pulse := 0.5 + 0.5 * sin(hint_time * 6.0)
		for p in hint:
			var r := Rect2(o + Vector2(p) * c, Vector2(c, c)).grow(-3.0 * u)
			draw_rect(r, Color(Jewel.AQUA, 0.4 + 0.5 * pulse), false, 3.0 * u)
		var a := centre(hint[0]) + (o - origin())
		var b := centre(hint[1]) + (o - origin())
		draw_line(a, b, Color(Jewel.AQUA, 0.6 + 0.4 * pulse), 4.0 * u)
	draw_rect(Rect2(o, Vector2(board.across, board.down) * c).grow(2.0), Color(inks, 0.0), false)


## Each kind has its own shape as well as its own colour, so no one needs
## to tell colours apart.
func _shell(at: Vector2, r: float, k: int, wave: int) -> void:
	if r <= 0.5:
		return
	if k == Board.PEARL_ITEM:
		draw_circle(at + Vector2(0, r * 0.35), r * 0.95, Color("3a2f5c"))
		draw_arc(at + Vector2(0, r * 0.35), r * 0.95, PI, TAU, 16, Color("8f7bd1"), 2.0 * u)
		draw_circle(at, r * 0.55, Jewel.PEARL)
		draw_circle(at - Vector2(r * 0.18, r * 0.18), r * 0.16, Color.WHITE)
		return
	if k == Board.WHIRL:
		for n in 6:
			var col: Color = shells[n % shells.size()] if not shells.is_empty() else Jewel.PEARL
			draw_arc(at, r * (0.35 + n * 0.11), n * 1.1, n * 1.1 + PI * 1.3, 14, col, 3.0 * u)
		draw_circle(at, r * 0.22, Jewel.PEARL)
		return
	var colour: Color = shells[k % shells.size()] if not shells.is_empty() else Jewel.PEARL
	var dark := colour.darkened(0.45)
	match k % 6:
		0:
			_poly(at, r * 1.12, 3, -PI / 2.0, colour, dark)
		1:
			_poly(at, r * 1.05, 4, PI / 4.0, colour, dark)
		2:
			_poly(at, r * 1.05, 5, -PI / 2.0, colour, dark)
		3:
			_poly(at, r * 1.0, 6, 0.0, colour, dark)
		4:
			draw_circle(at, r * 0.95, dark)
			draw_circle(at, r * 0.82, colour)
		5:
			draw_circle(at, r * 0.95, dark)
			draw_circle(at, r * 0.82, colour)
			draw_circle(at, r * 0.36, dark)
	draw_circle(at - Vector2(r * 0.25, r * 0.3), r * 0.14, Color(1, 1, 1, 0.55))
	if wave == Board.WAVE_ROW:
		draw_line(at - Vector2(r, 0), at + Vector2(r, 0), Jewel.PEARL, 3.0 * u)
		_poly(at - Vector2(r * 1.05, 0), r * 0.25, 3, PI, Jewel.PEARL, Jewel.PEARL)
		_poly(at + Vector2(r * 1.05, 0), r * 0.25, 3, 0.0, Jewel.PEARL, Jewel.PEARL)
	elif wave == Board.WAVE_COLUMN:
		draw_line(at - Vector2(0, r), at + Vector2(0, r), Jewel.PEARL, 3.0 * u)
		_poly(at - Vector2(0, r * 1.05), r * 0.25, 3, -PI / 2.0, Jewel.PEARL, Jewel.PEARL)
		_poly(at + Vector2(0, r * 1.05), r * 0.25, 3, PI / 2.0, Jewel.PEARL, Jewel.PEARL)


func _poly(at: Vector2, r: float, sides: int, turn: float, colour: Color, edge: Color) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for n in sides:
		var d := Vector2.from_angle(turn + TAU * n / sides)
		outer.append(at + d * r)
		inner.append(at + d * r * 0.8)
	draw_colored_polygon(outer, edge)
	draw_colored_polygon(inner, colour)


func _rock(at: Vector2, c: float) -> void:
	var r := c * 0.46
	var pts := PackedVector2Array()
	for n in 7:
		pts.append(at + Vector2.from_angle(TAU * n / 7.0 + 0.3) * r * (0.85 + 0.15 * float(n % 2)))
	draw_colored_polygon(pts, Color("5b556e"))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color("8a83a3"), 2.0 * u)
	draw_line(at + Vector2(-r * 0.4, -r * 0.2), at + Vector2(r * 0.1, r * 0.1), Color("2f2a40"), 2.0 * u)
	draw_line(at + Vector2(r * 0.1, r * 0.1), at + Vector2(r * 0.3, -r * 0.35), Color("2f2a40"), 2.0 * u)


func _barnacle(at: Vector2, c: float) -> void:
	var r := c * 0.46
	draw_arc(at, r, 0.0, TAU, 20, Color("e9e3d2"), 3.0 * u)
	for n in 4:
		var d := Vector2.from_angle(TAU * n / 4.0 + PI / 4.0)
		draw_circle(at + d * r * 0.7, r * 0.2, Color("d8d0bb"))
		draw_circle(at + d * r * 0.7, r * 0.09, Color("6f6656"))


## A small shell drawn on another canvas, for the goals.
func _shell_at_canvas(canvas: CanvasItem, at: Vector2, r: float, k: int) -> void:
	var colour: Color = shells[k % shells.size()] if not shells.is_empty() else Jewel.PEARL
	var sides: int = [3, 4, 5, 6, 0, 0][k % 6]
	if sides == 0:
		canvas.draw_circle(at, r, colour)
		if k % 6 == 5:
			canvas.draw_circle(at, r * 0.4, colour.darkened(0.5))
		return
	var pts := PackedVector2Array()
	var turn: float = [-PI / 2.0, PI / 4.0, -PI / 2.0, 0.0][k % 6]
	for n in sides:
		pts.append(at + Vector2.from_angle(turn + TAU * n / sides) * r * 1.1)
	canvas.draw_colored_polygon(pts, colour)
