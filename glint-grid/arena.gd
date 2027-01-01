extends Control
## The grid, drawn as cut gems, and the players gliding over it. Reads the
## keys and touches that steer; the game decides what they do.

signal steer(dir: int)

const KEYS := {
	KEY_UP: 1, KEY_W: 1, KEY_RIGHT: 2, KEY_D: 2, KEY_DOWN: 3, KEY_S: 3, KEY_LEFT: 4, KEY_A: 4,
}

var game: Node
var board := Rect2()
var cell := 10.0
var _flashes: Array = []   # [tile, seat, age]
var _clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_fit)
	_fit()


## Where the HUD goes and where the grid goes, for a tall or a wide screen.
func layout() -> Dictionary:
	var u := minf(size.x, size.y) / 720.0
	var tall := size.y > size.x * 1.05
	var free: Rect2
	if tall:
		free = Rect2(12 * u, 170 * u, size.x - 24 * u, size.y - 170 * u - 150 * u)
	else:
		free = Rect2(300 * u, 80 * u, size.x - 300 * u - 170 * u, size.y - 100 * u)
	return {"u": u, "tall": tall, "free": free}


func _fit() -> void:
	if game == null:
		return
	var free: Rect2 = layout().free
	var side := maxf(80.0, minf(free.size.x, free.size.y))
	board = Rect2(free.position + (free.size - Vector2(side, side)) / 2.0, Vector2(side, side))
	cell = side / game.n
	if game.hud != null:
		game.hud.fit()


func flash(tile: int, seat: int) -> void:
	_flashes.append([tile, seat, 0.0])


## A tile's middle on the screen.
func centre(tile: int) -> Vector2:
	return board.position + (Vector2(tile % game.n, tile / game.n) + Vector2(0.5, 0.5)) * cell


func _process(delta: float) -> void:
	_clock += delta
	for f in _flashes:
		f[2] += delta
	_flashes = _flashes.filter(func(f: Array) -> bool: return f[2] < 0.6)


# --- Steering ----------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_towards(event.position)
		accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_towards(event.position)
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if KEYS.has(event.keycode):
			steer.emit(KEYS[event.keycode])
			get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_8:
			game.emote(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()


## Towards the finger, along whichever way is further.
func _towards(point: Vector2) -> void:
	var me: int = game.room.me() if game.room != null else -1
	if me < 0 or game.at[me] < 0:
		return
	var d := point - centre(game.at[me])
	if d.length() < cell * 0.45:
		return
	if absf(d.x) > absf(d.y):
		steer.emit(2 if d.x > 0 else 4)
	else:
		steer.emit(3 if d.y > 0 else 1)


# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Jewel.INK)
	if game == null or board.size.x <= 0:
		return
	var u: float = layout().u
	draw_rect(board.grow(10 * u), Color("2a2142"))
	draw_rect(board.grow(10 * u), Color(Jewel.AMETHYST, 0.7), false, 3 * u)
	var gap := maxf(1.0, cell * 0.06)
	for tile in game.cells.size():
		var r := Rect2(board.position + Vector2(tile % game.n, tile / game.n) * cell, Vector2(cell, cell)).grow(-gap)
		var owner: int = game.cells[tile]
		_gem_tile(r, game.COLOURS[owner - 1] if owner > 0 else Color("352b52"), owner > 0)
	if game.gem >= 0:
		_glint(centre(game.gem))
	for f in _flashes:
		var grow: float = f[2] / 0.6
		draw_arc(centre(f[0]), cell * (0.5 + grow * (game.radius + 0.5)), 0, TAU, 40, Color(game.COLOURS[f[1]], 1.0 - grow), 6 * u)
	var t := clampf(game.since_step / game.step_seconds, 0.0, 1.0)
	var me: int = game.room.me() if game.room != null else -1
	for seat in game.MOST:
		if game.at[seat] < 0:
			continue
		var from: int = game.was[seat] if game.was[seat] >= 0 else game.at[seat]
		var p := centre(from).lerp(centre(game.at[seat]), t)
		var heading := (centre(game.at[seat]) - centre(from)).normalized()
		_blob(p, seat, heading, seat == me)


func _gem_tile(r: Rect2, colour: Color, lit: bool) -> void:
	var a := r.position
	var b := r.position + Vector2(r.size.x, 0)
	var c := r.end
	var d := r.position + Vector2(0, r.size.y)
	var inset := r.grow(-r.size.x * 0.18)
	draw_colored_polygon(PackedVector2Array([a, b, inset.position + Vector2(inset.size.x, 0), inset.position, inset.position + Vector2(0, inset.size.y), d]), colour.lightened(0.28 if lit else 0.08))
	draw_colored_polygon(PackedVector2Array([b, c, d, inset.position + Vector2(0, inset.size.y), inset.end, inset.position + Vector2(inset.size.x, 0)]), colour.darkened(0.25 if lit else 0.2))
	draw_rect(inset, colour)


func _glint(p: Vector2) -> void:
	var s := cell * (0.34 + 0.05 * sin(_clock * 6.0))
	var points := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.75, 0), p + Vector2(0, s), p + Vector2(-s * 0.75, 0)])
	draw_colored_polygon(points, Jewel.CITRINE)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.75, 0), p]), Jewel.CITRINE.lightened(0.5))
	for i in 4:
		var angle := _clock * 2.0 + i * TAU / 4.0
		draw_line(p + Vector2.from_angle(angle) * s * 1.1, p + Vector2.from_angle(angle) * s * 1.5, Jewel.PEARL, maxf(1.0, cell * 0.05))


func _blob(p: Vector2, seat: int, heading: Vector2, mine: bool) -> void:
	var colour: Color = game.COLOURS[seat]
	var r := cell * 0.42
	if mine:
		draw_arc(p, r * (1.25 + 0.08 * sin(_clock * 5.0)), 0, TAU, 32, Jewel.PEARL, maxf(2.0, cell * 0.08))
	draw_circle(p + Vector2(0, r * 0.12), r, colour.darkened(0.45))
	draw_circle(p, r, colour.lightened(0.15))
	draw_circle(p - Vector2(r, r) * 0.3, r * 0.3, colour.lightened(0.55))
	var look := heading * r * 0.25
	for side in [-1, 1]:
		var eye := p + Vector2(side * r * 0.36, -r * 0.05) + look
		draw_circle(eye, r * 0.2, Jewel.PEARL)
		draw_circle(eye + look * 0.5, r * 0.1, Jewel.INK)
