extends Node
## Glint Grid: everyone glides over one grid of gems at once, and every tile
## they cross turns their colour. Grab the glint for a burst. Most tiles when
## the time is up wins.
##
## room.gd is the room: who is playing, and what goes over Bitflinger.net.
## arena.gd draws the grid and reads touches and keys; hud.gd is the words
## and buttons over it. This is the game itself, the same on every device.
##
## One device runs the room: the lowest seat there. It moves everyone, a step
## at a time, and sends each step. Every other device sends only which way
## its player wants to go, and paints what each step says. See
## docs/guide/ways-to-extend/one-player-runs-the-room.md.

const Arena := preload("arena.gd")
const Hud := preload("hud.gd")
const Room := preload("room.gd")

const MOST := 8
const COUNT_SECONDS := 3.0
const OVER_SECONDS := 6.0
const GLINT_EVERY := 4.0
## 0 still, then up, right, down, left.
const DIRS := [Vector2i.ZERO, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const COLOURS := [
	Color("e3386b"), Color("2ee6c5"), Color("f6b93b"), Color("9b72ff"),
	Color("12a87e"), Color("4f86ff"), Color("ff8a4c"), Color("f0ecfa"),
]
const COLOUR_NAMES := ["Ruby", "Aqua", "Citrine", "Amethyst", "Emerald", "Sapphire", "Amber", "Pearl"]
const BOT_NAMES := ["Pip", "Zed", "Moss", "Juno", "Kit", "Bo", "Tam", "Rue"]

var n := 12
var cells := PackedInt32Array()      # 0 empty, else the painter's seat + 1
var at: Array = []                   # each seat's tile, or -1
var was: Array = []                  # where each seat was a step ago, to draw the glide
var bots: Array = []                 # 1 where a seat is played by a bot
var wants: Array = []                # which way each seat asked to go
var gem := -1
var burst := -1
var phase := "wait"
var left := 0.0
var steps := 0
var since_step := 0.0
var step_seconds := 0.16
var round_seconds := 90.0
var radius := 2
var auto := false                    # a bot plays for you too (the tests use it)

var room: Room
var arena: Arena
var hud: Hud

var _gem_in := 1.0
var _alone_for := 0.0
var _last_sent_dir := -1
var _dir_wait := 0.0
var _my_dir := 0


func _ready() -> void:
	Variations.set_rule("grid.size", 12)
	Variations.set_rule("round.seconds", 90.0)
	Variations.set_rule("step.seconds", 0.16)
	Variations.set_rule("glint.radius", 2)
	Variations.set_rule("bots", 2)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_begin())


func _begin() -> void:
	n = clampi(int(Variations.rule("grid.size", 12)), 8, 12)
	round_seconds = float(Variations.rule("round.seconds", 90.0))
	step_seconds = clampf(float(Variations.rule("step.seconds", 0.16)), 0.08, 0.5)
	radius = int(Variations.rule("glint.radius", 2))
	_clear()
	var under := CanvasLayer.new()
	add_child(under)
	arena = Arena.new()
	arena.game = self
	arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	under.add_child(arena)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	arena.steer.connect(steer)
	hud.emote_asked.connect(emote)
	room = Room.new()
	room.game = self
	add_child(room)
	room.open()
	Variations.emit_event("world.ready", {"arena": arena})


func _clear() -> void:
	cells.resize(n * n)
	cells.fill(0)
	at.resize(MOST)
	at.fill(-1)
	was.resize(MOST)
	was.fill(-1)
	bots.resize(MOST)
	bots.fill(0)
	wants.resize(MOST)
	wants.fill(0)


# --- Who is playing -------------------------------------------------------------

## Seats with a player or a bot in them.
func playing() -> Array:
	var out := []
	for seat in MOST:
		if room.has_seat(seat) or bots[seat] == 1:
			out.append(seat)
	return out


func name_of(seat: int) -> String:
	if bots[seat] == 1:
		return "Bot " + BOT_NAMES[seat]
	return room.name_of(seat)


func count(seat: int) -> int:
	var sum := 0
	for c in cells:
		if c == seat + 1:
			sum += 1
	return sum


func leader() -> int:
	var best := -1
	var most := 0
	for seat in playing():
		var c := count(seat)
		if c > most:
			most = c
			best = seat
		elif c == most:
			best = -1
	return best


# --- Steering -----------------------------------------------------------------

## The player on this device wants to go `dir` (0 to 4).
func steer(dir: int) -> void:
	_my_dir = dir


func emote(id: int) -> void:
	if room.emote(id):
		hud.bubble(room.me(), id)


func _process(delta: float) -> void:
	if room == null:
		return
	if not room.connected():
		arena.queue_redraw()
		hud.tick()
		return
	var me := room.me()
	if auto and me >= 0 and at[me] >= 0:
		_my_dir = _bot_dir(me)
	if room.runs_it():
		if me >= 0:
			wants[me] = _my_dir
		_run(delta)
	else:
		# Tell whoever runs the room which way to go, no more than
		# twenty times a second.
		_dir_wait -= delta
		if _my_dir != _last_sent_dir and _dir_wait <= 0.0 and room.send_dir(_my_dir):
			_last_sent_dir = _my_dir
			_dir_wait = 0.05
		left = maxf(0.0, left - delta)
	since_step += delta
	arena.queue_redraw()
	hud.tick()


# --- Running the room (the lowest seat only) --------------------------------

func _run(delta: float) -> void:
	left = maxf(0.0, left - delta)
	_fill_with_bots(delta)
	for seat in playing():
		if at[seat] < 0:
			at[seat] = _spawn_tile()
			was[seat] = at[seat]
	match phase:
		"wait":
			if playing().size() >= 2:
				_phase("count", COUNT_SECONDS)
		"count":
			if left <= 0.0:
				_start_round()
		"play":
			_gem_in -= delta
			if gem < 0 and _gem_in <= 0.0:
				gem = _free_tile()
			if left <= 0.0:
				_phase("over", OVER_SECONDS)
				_end_round()
		"over":
			if left <= 0.0:
				_phase("count" if playing().size() >= 2 else "wait", COUNT_SECONDS)
	if since_step >= step_seconds or phase != "play" and since_step >= 0.25:
		_step()


func _phase(next: String, seconds: float) -> void:
	phase = next
	left = seconds


func _start_round() -> void:
	# Online, bots only keep someone company who is alone.
	if not room.offline() and room.humans() >= 2:
		bots.fill(0)
	cells.fill(0)
	at.fill(-1)
	var i := 0
	for seat in playing():
		at[seat] = _spawn_point(i)
		i += 1
	was = at.duplicate()
	gem = -1
	_gem_in = 1.5
	_phase("play", round_seconds)
	room.send_board()
	Variations.emit_event("round.began", {"players": playing().size()})


func _end_round() -> void:
	room.send_board()


## Everyone moves one tile, the tiles under them change colour, and the step
## goes to the room.
func _step() -> void:
	since_step = 0.0
	steps += 1
	var moved := at.duplicate()
	burst = -1
	if phase == "play":
		for seat in playing():
			if bots[seat] == 1 or room.bot_drives(seat):
				wants[seat] = _bot_dir(seat)
			var from: int = at[seat]
			if from < 0 or wants[seat] == 0:
				continue
			var to := _next(from, wants[seat])
			if to < 0 or to in moved:
				continue
			moved[seat] = to
			if to == gem:
				burst = seat
				gem = -1
				_gem_in = GLINT_EVERY
	apply_step(moved, gem, burst, phase)
	room.send_step()


## What every device does with a step: everyone's new tile, the glint, a
## burst, and the phase.
func apply_step(tiles: Array, glint: int, burst_by: int, next_phase: String) -> void:
	was = at.duplicate()
	for seat in MOST:
		at[seat] = tiles[seat] if seat < tiles.size() else -1
		if was[seat] < 0:
			was[seat] = at[seat]
	since_step = 0.0
	gem = glint
	burst = burst_by
	var ended := phase == "play" and next_phase == "over"
	# From the countdown only: someone who joins in the middle of a round keeps
	# the board they were sent.
	var began := phase == "count" and next_phase == "play"
	phase = next_phase
	if began and not room.runs_it():
		cells.fill(0)
	if phase == "play":
		for seat in MOST:
			if at[seat] >= 0:
				cells[at[seat]] = seat + 1
		if burst >= 0 and at[burst] >= 0:
			_paint_burst(at[burst], burst)
			arena.flash(at[burst], burst)
	if ended:
		var tiles_by := {}
		for seat in playing():
			tiles_by[seat] = count(seat)
		Variations.emit_event("round.ended", {"tiles": tiles_by, "winner": leader()})


func _paint_burst(centre: int, seat: int) -> void:
	var c := Vector2i(centre % n, centre / n)
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			if absi(x) + absi(y) > radius:
				continue
			var p: Vector2i = c + Vector2i(x, y)
			if p.x >= 0 and p.y >= 0 and p.x < n and p.y < n:
				cells[p.y * n + p.x] = seat + 1


func _next(from: int, dir: int) -> int:
	var p: Vector2i = Vector2i(from % n, from / n) + DIRS[dir]
	if p.x < 0 or p.y < 0 or p.x >= n or p.y >= n:
		return -1
	return p.y * n + p.x


func _spawn_point(i: int) -> int:
	var e := n - 2
	var h := n / 2
	var points := [Vector2i(1, 1), Vector2i(e, e), Vector2i(e, 1), Vector2i(1, e), Vector2i(h, 1), Vector2i(h - 1, e), Vector2i(1, h - 1), Vector2i(e, h)]
	var p: Vector2i = points[i % points.size()]
	var tile := p.y * n + p.x
	return tile if not tile in at else _free_tile()


func _spawn_tile() -> int:
	var used := 0
	for seat in MOST:
		if at[seat] >= 0:
			used += 1
	return _spawn_point(used)


func _free_tile() -> int:
	for i in 50:
		var tile := randi() % (n * n)
		if not tile in at:
			return tile
	return -1


func _fill_with_bots(delta: float) -> void:
	if room.offline():
		# Alone, with no practice partner, one more bot takes the partner's place.
		var want := int(Variations.rule("bots", 2)) + (1 if room.solo else 0)
		var have := 0
		for seat in MOST:
			if room.has_seat(seat):
				continue
			if have < want:
				bots[seat] = 1
				have += 1
			elif bots[seat] == 1:
				bots[seat] = 0
				at[seat] = -1
		return
	# Online and alone for a while: two bots keep you company until someone comes.
	if room.humans() < 2 and phase == "wait":
		_alone_for += delta
		if _alone_for > 6.0:
			var added := 0
			for seat in MOST:
				if added < 2 and not room.has_seat(seat):
					bots[seat] = 1
					added += 1
	else:
		_alone_for = 0.0
	for seat in MOST:
		if bots[seat] == 1 and room.has_seat(seat):
			bots[seat] = 0   # a person took the seat


## A bot's way: towards tiles that aren't its colour, and the glint.
func _bot_dir(seat: int) -> int:
	var from: int = at[seat]
	if from < 0:
		return 0
	var best := 0
	var best_score := -INF
	for dir in range(1, 5):
		var to := _next(from, dir)
		if to < 0 or to in at:
			continue
		var score := randf() * 1.2
		if cells[to] != seat + 1:
			score += 2.0
		if dir == wants[seat]:
			score += 0.8
		if gem >= 0:
			var g := Vector2(gem % n, gem / n)
			var before := g.distance_to(Vector2(from % n, from / n))
			var after := g.distance_to(Vector2(to % n, to / n))
			if after < before:
				score += 1.5
		if score > best_score:
			best_score = score
			best = dir
	return best


# --- The board as whole numbers, six tiles to one ---------------------------

func packed() -> Array:
	var out := []
	var i := 0
	while i < cells.size():
		var v := 0
		for k in range(5, -1, -1):
			v = v * 9 + (cells[i + k] if i + k < cells.size() else 0)
		out.append(v)
		i += 6
	return out


func unpack(values: Array) -> void:
	for j in values.size():
		var v: int = values[j]
		for k in 6:
			var i := j * 6 + k
			if i < cells.size():
				cells[i] = v % 9
			v /= 9
