extends Node
## Gap Glider: a one-button game built on Paper Run. The course zone, the hero
## slot and the backdrop slot are all replaced, and the parent's
## `hero.physics` hook turns running into flying: forward on its own, up on a
## tap. Gravity is the parent's and stays sealed.
##
## Ten flights, each a set run of gates that ends on a landing strip, teach
## one thing at a time: gaps, climbs and dives, moving gates, wind, speed,
## then a narrow winding canyon, gaps that open and close, a night flight
## where gates show only when near, and a long last flight of everything.
## Endless flies gates until you touch one, and keeps your best. Practice
## lets you bump through a flight without it ending. Pause, the cards and
## saving are the parent's; this game sets `menu` to "none".

const Kit := preload("res://layers/paper-run/kit.gd")
const PaperPlane := preload("res://layers/gap-glider/plane.gd")
const Dusk := preload("res://layers/gap-glider/dusk.gd")
const SEA := 660.0
const SAVE_VERSION := 1
const PILLAR := 90.0
## Each flight: how many gates, how wide the gaps, and what it adds.
const FLIGHTS := [
	{"id": "first", "name": "First Flight", "about": "Tap to climb, let go to sink. Wide gaps.", "gates": 12, "gap": 270.0, "spread": 200.0, "pace": 220.0, "spacing": 430.0, "seed": 3},
	{"id": "waves", "name": "Up and Down", "about": "Gaps high, then low. Climb early.", "gates": 16, "gap": 240.0, "spread": 330.0, "pace": 230.0, "spacing": 430.0, "seed": 5, "zigzag": true},
	{"id": "movers", "name": "Moving Gates", "about": "These gates slide. Aim where the gap will be.", "gates": 16, "gap": 245.0, "spread": 200.0, "pace": 225.0, "spacing": 450.0, "seed": 7, "move": 70.0},
	{"id": "wind", "name": "Updraft", "about": "Streaks mean wind: up lifts you, down pulls you.", "gates": 16, "gap": 240.0, "spread": 220.0, "pace": 230.0, "spacing": 460.0, "seed": 11, "wind": 700.0},
	{"id": "fast", "name": "Fast Lane", "about": "Quicker now. Short taps.", "gates": 20, "gap": 240.0, "spread": 240.0, "pace": 300.0, "spacing": 500.0, "seed": 13},
	{"id": "storm", "name": "Storm", "about": "Everything at once.", "gates": 24, "gap": 225.0, "spread": 260.0, "pace": 250.0, "spacing": 480.0, "seed": 17, "move": 60.0, "wind": 600.0, "faster": true},
	{"id": "canyon", "name": "Canyon", "about": "Gates close together make a winding canyon. Small taps, often.", "gates": 30, "gap": 270.0, "spread": 300.0, "pace": 210.0, "spacing": 170.0, "seed": 19, "tunnel": true},
	{"id": "breathe", "name": "Breathing Gates", "about": "Pink gates open and close. Time it so you pass them open.", "gates": 18, "gap": 250.0, "spread": 220.0, "pace": 225.0, "spacing": 470.0, "seed": 23, "breathe": 45.0},
	{"id": "night", "name": "Night Flight", "about": "Dark now. Gates show only when they are near.", "gates": 20, "gap": 250.0, "spread": 240.0, "pace": 220.0, "spacing": 460.0, "seed": 29, "dark": true},
	{"id": "long", "name": "Long Way Home", "about": "The last flight: a bit of everything, and a long way.", "gates": 44, "gap": 235.0, "spread": 260.0, "pace": 235.0, "spacing": 440.0, "seed": 31, "move": 55.0, "wind": 550.0, "breathe": 35.0, "canyon_at": [14, 30]},
]

var game: Node
var hero: CharacterBody2D
var mode := ""           # "flight" or "endless"
var flight := 0
var practice := false
var flying := false
var waiting := false
var score := 0
var bumps := 0
var done := {}           # flight id -> {"done": true, "bumps": n}
var endless_best := 0
var _gates: Node2D
var _plan: Array = []    # the gates of this run: {x, y, gap, move, wind, pace}
var _next := 0           # next gate in _plan to place
var _time := 0.0
var _pace := 220.0
var _finish_x := INF
var _rng := RandomNumberGenerator.new()
var _blocked: Variant = null
var _notice := ""
var _endless_runs := 0


func _ready() -> void:
	Variations.set_rule("glider.pace", 240.0)
	Variations.set_rule("glider.flap", 480.0)
	Variations.set_rule("glider.gap", 210.0)
	Variations.set_rule("glider.spacing", 380.0)
	Variations.set_rule("hero.spawn", Vector2(200, 330))
	Variations.set_rule("world.fall_limit", 5000.0)
	Variations.set_rule("camera.y", 330.0)
	Variations.set_rule("camera.width", 760.0)
	Variations.set_rule("menu", "none")
	Variations.set_rule("title", "Gap Glider")
	Variations.fill_slot("hero", func() -> Node2D: return PaperPlane.new())
	Variations.fill_slot("backdrop", func() -> Node2D: return Dusk.new())
	Variations.register_zone("course", func() -> Node2D:
		_gates = Node2D.new()
		_gates.draw.connect(_draw_gates)
		return _gates)
	Variations.save_part("gap-glider", _snapshot)
	_load()
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"game.ready":
			game = payload.game
		"world.ready":
			if hero != null:
				return
			hero = payload.hero
			payload.pad.use_stick = false
			payload.pad.jump_label = "Climb"
			_title()
		"hero.physics":
			_fly(payload)
		"ui.chose":
			_chose(str(payload.id))
		"game.restart":
			if mode != "":
				_start()


# --- Cards -------------------------------------------------------------------

func _title() -> void:
	flying = false
	waiting = false
	mode = ""
	_clear()
	var cleared := 0
	for entry in FLIGHTS:
		if done.has(entry.id):
			cleared += 1
	var body := "One button: tap to climb, let go to sink."
	if _notice != "":
		body = _notice + "\n" + body
		_notice = ""
	Variations.emit_event("hud.status", {"title": "Gap Glider", "goal": "", "stars": ""})
	Variations.emit_event("ui.open", {"kind": "title", "title": "Gap Glider", "body": body, "choices": [
		{"id": "flights", "text": "Flights (%d of %d flown)" % [cleared, FLIGHTS.size()]},
		{"id": "endless", "text": "Endless (best %d)" % endless_best},
		{"id": "practice", "text": "Practice: %s" % ("on, bumps don't end a flight" if practice else "off")},
	]})


func _flights() -> void:
	var choices := []
	for i in FLIGHTS.size():
		var entry: Dictionary = FLIGHTS[i]
		var open := i == 0 or done.has(FLIGHTS[i - 1].id)
		var mark := "Flown" if done.has(entry.id) else ("New" if open else "Locked")
		if done.has(entry.id) and int(done[entry.id].get("bumps", 0)) == 0:
			mark = "Flown clean"
		choices.append({"id": "flight:%d" % i, "text": "%d  %s\n%s" % [i + 1, entry.name, mark], "enabled": open})
	choices.append({"id": "title", "text": "Back"})
	Variations.emit_event("ui.open", {"kind": "flights", "title": "Flights", "body": "Each ends on a landing strip.", "choices": choices})


func _chose(id: String) -> void:
	if id.begins_with("flight:"):
		mode = "flight"
		flight = int(id.get_slice(":", 1))
		_start()
		return
	match id:
		"flights":
			_flights()
		"endless":
			mode = "endless"
			_start()
		"practice":
			practice = not practice
			_title()
		"title":
			_title()
		"again":
			_start()
		"next":
			flight = mini(flight + 1, FLIGHTS.size() - 1)
			_start()


# --- Flying ------------------------------------------------------------------

func _start() -> void:
	_clear()
	score = 0
	bumps = 0
	_time = 0.0
	waiting = true
	flying = false
	hero.position = Vector2(200, 330)
	hero.velocity = Vector2.ZERO
	_plan = []
	_next = 0
	_finish_x = INF
	if mode == "flight":
		var entry: Dictionary = FLIGHTS[flight]
		_plan = flight_gates(entry)
		_pace = float(entry.pace)
		_finish_x = float(_plan[-1].x) + 600.0
		Variations.emit_event("hud.status", {"title": "%d  %s" % [flight + 1, entry.name], "goal": str(entry.about) + (" (practice)" if practice else ""), "stars": "0/%d" % _plan.size()})
	else:
		_endless_runs += 1
		_rng.seed = 900 + _endless_runs
		_pace = float(Variations.rule("glider.pace", 240.0))
		Variations.emit_event("hud.status", {"title": "Endless", "goal": "Best %d" % endless_best, "stars": "0"})
	Variations.emit_event("hud.message", {"text": "Tap to fly" if game.pad.touch() else "Press Space to fly", "seconds": 2.5})
	_gates.queue_redraw()


func _clear() -> void:
	if _gates:
		for child in _gates.get_children():
			child.queue_free()
	_plan = []


## The gates of a flight, worked out from its numbers the same way each time.
static func flight_gates(entry: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(entry.seed)
	var out := []
	var x := 900.0
	var middle := 330.0
	# A canyon: a stretch of gates close together along a smooth curve.
	var canyon: Array = entry.get("canyon_at", [])
	var phase := rng.randf_range(0.0, TAU)
	for i in int(entry.gates):
		var spread := float(entry.spread)
		var in_canyon: bool = entry.get("tunnel", false) or (canyon.size() == 2 and i >= int(canyon[0]) and i < int(canyon[0]) + 8)
		var target := rng.randf_range(330.0 - spread / 2.0, 330.0 + spread / 2.0)
		if entry.get("zigzag", false):
			target = 330.0 + (spread / 2.0 if i % 2 == 0 else -spread / 2.0) * rng.randf_range(0.7, 1.0)
		if in_canyon:
			target = 330.0 + sin(phase + i * 0.42) * spread / 2.0
		# No gate asks for more than a fair climb or dive from the one before.
		var most := 70.0 if in_canyon else 170.0
		middle = clampf(target, middle - most, middle + most)
		var gate := {"x": x, "y": clampf(middle, 170.0, 500.0), "gap": float(entry.gap), "move": 0.0, "wind": 0.0, "breathe": 0.0, "pace": float(entry.pace)}
		if in_canyon:
			gate.gap = maxf(float(entry.gap), 260.0)
		elif entry.has("move") and i % 2 == 1:
			gate.move = float(entry.move)
		elif entry.has("breathe") and i % 2 == 0 and i > 0:
			gate.breathe = float(entry.breathe)
		if entry.has("wind") and i % 3 == 2 and not in_canyon:
			gate.wind = float(entry.wind) * (-1.0 if i % 2 == 0 else 1.0)
		if entry.get("faster", false):
			gate.pace = float(entry.pace) + 40.0 * (i / 8)
		gate.dark = entry.get("dark", false)
		out.append(gate)
		var next_canyon: bool = entry.get("tunnel", false) or (canyon.size() == 2 and i + 1 >= int(canyon[0]) and i + 1 < int(canyon[0]) + 8)
		x += 170.0 if in_canyon and next_canyon else float(entry.spacing)
	return out


func _endless_gate(i: int, x: float, last_y: float) -> Dictionary:
	var gap := maxf(190.0, float(Variations.rule("glider.gap", 210.0)) + 60.0 - i * 2.0)
	var y := clampf(_rng.randf_range(last_y - 160.0, last_y + 160.0), 170.0, 500.0)
	var gate := {"x": x, "y": y, "gap": gap, "move": 0.0, "wind": 0.0, "breathe": 0.0, "pace": float(Variations.rule("glider.pace", 240.0)) + minf(80.0, i * 2.0)}
	if i > 10 and i % 3 == 1:
		gate.move = 50.0
	if i > 20 and i % 4 == 2:
		gate.wind = 600.0 * (-1.0 if i % 8 == 2 else 1.0)
	return gate


## Where a gate's gap is at this moment: moving gates slide up and down.
func gap_middle(gate: Dictionary) -> float:
	if float(gate.move) == 0.0:
		return float(gate.y)
	return float(gate.y) + sin(_time * 1.6 + float(gate.x) * 0.01) * float(gate.move)


## Half the height of a gate's gap at this moment: breathing gates open and
## close, never narrower than 190 px across.
func gap_half(gate: Dictionary) -> float:
	var half := float(gate.gap) / 2.0
	var breathe := float(gate.get("breathe", 0.0))
	if breathe == 0.0:
		return half
	return maxf(95.0, half - breathe * (0.5 + 0.5 * sin(_time * 2.2 + float(gate.x) * 0.013)))


func _fly(payload: Dictionary) -> void:
	var plane: CharacterBody2D = payload.hero
	if mode == "" or game.state != "own":
		plane.velocity = Vector2.ZERO
		return
	var delta: float = payload.delta
	if waiting:
		plane.velocity = Vector2.ZERO
		plane.position.y = 330.0 + sin(_time * 4.0) * 12.0
		_time += delta
		if not payload.jump_pressed:
			return
		waiting = false
		flying = true
	if not flying:
		plane.velocity = Vector2.ZERO
		return
	_time += delta
	_place_gates(plane.position.x)
	var gate := _gate_at(plane.position.x)
	if not gate.is_empty():
		_pace = move_toward(_pace, float(gate.pace), 60.0 * delta)
	plane.velocity.x = _pace
	if payload.jump_pressed:
		plane.velocity.y = -float(Variations.rule("glider.flap", 480.0))
	var wind := _wind_at(plane.position.x)
	plane.velocity.y = minf(plane.velocity.y + wind * delta, 780.0)
	_gates.queue_redraw()
	if plane.position.y > SEA - 10.0 or plane.position.y < 20.0 or _touching(plane):
		_crash(plane)
		return
	_count(plane.position.x)
	if plane.position.x > _finish_x:
		_landed()


func _place_gates(x: float) -> void:
	if mode == "endless":
		while _plan.size() < score + 8:
			var i := _plan.size()
			var gx := 900.0 + i * float(Variations.rule("glider.spacing", 380.0)) * 1.15
			_plan.append(_endless_gate(i, gx, 330.0 if _plan.is_empty() else float(_plan[-1].y)))


## The next gate ahead of (or under) the plane, or {}.
func _gate_at(x: float) -> Dictionary:
	for gate in _plan:
		if float(gate.x) + PILLAR / 2.0 + 20.0 > x:
			return gate
	return {}


func _wind_at(x: float) -> float:
	for gate in _plan:
		var gx := float(gate.x)
		if float(gate.wind) != 0.0 and x > gx - 330.0 and x < gx - 70.0:
			return float(gate.wind)
	return 0.0


func _touching(plane: CharacterBody2D) -> bool:
	var body := Rect2(plane.position - Vector2(15, 24), Vector2(30, 20))
	for gate in _plan:
		var gx := float(gate.x)
		if absf(gx - plane.position.x) > 120.0:
			continue
		var mid := gap_middle(gate)
		var half := gap_half(gate)
		var top := Rect2(gx - PILLAR / 2.0, -400.0, PILLAR, mid - half + 400.0)
		var bottom := Rect2(gx - PILLAR / 2.0, mid + half, PILLAR, 1200.0)
		if body.intersects(top) or body.intersects(bottom):
			return true
	return false


func _count(x: float) -> void:
	while score < _plan.size() and float(_plan[score].x) + PILLAR / 2.0 < x:
		score += 1
		Variations.emit_event("collected", {"item": "gate"})
		var total := str(_plan.size()) if mode == "flight" else ""
		Variations.emit_event("hud.status", {"title": _title_text(), "goal": _goal_text(), "stars": ("%d/%s" % [score, total]) if total != "" else str(score)})


func _title_text() -> String:
	return "%d  %s" % [flight + 1, FLIGHTS[flight].name] if mode == "flight" else "Endless"


func _goal_text() -> String:
	if mode == "flight":
		return str(FLIGHTS[flight].about) + (" Practice: %d bumps" % bumps if practice else "")
	return "Best %d" % endless_best


func _crash(plane: CharacterBody2D) -> void:
	_landed_last = false
	if practice and mode == "flight":
		bumps += 1
		var gate := _gate_at(plane.position.x)
		plane.position.y = gap_middle(gate) if not gate.is_empty() else 330.0
		plane.velocity.y = -200.0
		plane.position.x += 4.0
		Variations.emit_event("hud.message", {"text": "Bump", "seconds": 0.6})
		Variations.emit_event("hud.status", {"title": _title_text(), "goal": _goal_text(), "stars": "%d/%d" % [score, _plan.size()]})
		return
	flying = false
	plane.velocity = Vector2.ZERO
	Variations.emit_event("hero.hurt", {"hero": plane})
	if mode == "endless":
		var best := score > endless_best
		endless_best = maxi(endless_best, score)
		Variations.checkpoint("Gap Glider: best %d" % endless_best)
		Variations.emit_event("flight.over", {"mode": mode, "gates": score, "landed": false})
		Variations.emit_event("ui.open", {"kind": "result", "title": "%d gates%s" % [score, "! A new best" if best and score > 0 else ""],
			"body": "Best %d" % endless_best, "choices": [{"id": "again", "text": "Fly again"}, {"id": "title", "text": "Menu"}]})
	else:
		Variations.emit_event("flight.over", {"mode": mode, "gates": score, "landed": false})
		Variations.emit_event("ui.open", {"kind": "result", "title": "Down at gate %d of %d" % [score + 1, _plan.size()],
			"body": str(FLIGHTS[flight].about) + "\nPractice mode lets you bump through and learn the flight.",
			"choices": [{"id": "again", "text": "Try again"}, {"id": "flights", "text": "Flights"}, {"id": "title", "text": "Menu"}]})


## Whether the last flight ended on the landing strip, for tests.
func hud_landed() -> bool:
	return _landed_last


var _landed_last := false


func _landed() -> void:
	_landed_last = true
	flying = false
	hero.velocity = Vector2.ZERO
	var entry: Dictionary = FLIGHTS[flight]
	var lines := ["Gates %d of %d" % [score, _plan.size()]]
	var title := "%s flown!" % entry.name
	if practice:
		lines.append("Practice: %d bump%s. Fly it with practice off to mark it flown." % [bumps, "" if bumps == 1 else "s"])
		title = "Practice flight done"
	else:
		var before: Dictionary = done.get(entry.id, {})
		done[entry.id] = {"done": true, "bumps": 0}
		if before.is_empty():
			lines.append("Flown for the first time.")
		Variations.checkpoint("Gap Glider: %s flown" % entry.name)
	var choices := []
	if flight < FLIGHTS.size() - 1 and done.has(entry.id):
		choices.append({"id": "next", "text": "Next flight"})
	choices.append({"id": "again", "text": "Fly it again"})
	choices.append({"id": "flights", "text": "Flights"})
	Variations.emit_event("flight.over", {"mode": mode, "gates": score, "landed": true})
	Variations.emit_event("ui.open", {"kind": "result", "title": title, "body": "\n".join(lines), "choices": choices})


# --- Saving ------------------------------------------------------------------------

func _snapshot() -> Variant:
	if _blocked != null:
		return _blocked
	return {"version": SAVE_VERSION, "flights": done.duplicate(true), "endless_best": endless_best}


func _load() -> void:
	if not Variations.has_save():
		return
	var saved: Variant = Variations.loaded("gap-glider", null)
	if saved == null:
		return
	if not saved is Dictionary or not saved.get("version") is int:
		_notice = "The save couldn't be read, so this is a fresh start."
		return
	if saved.version > SAVE_VERSION:
		_blocked = saved
		_notice = "This save is from a newer Gap Glider. It is left as it is."
		return
	if saved.get("flights") is Dictionary:
		for id in saved.flights:
			for entry in FLIGHTS:
				if entry.id == id:
					done[id] = {"done": true, "bumps": 0}
	endless_best = maxi(0, int(saved.get("endless_best", 0)))


# --- Drawing -----------------------------------------------------------------------

## Gates are drawn, not built: dark pillars with bright edges so the gap
## stands out against the dusk, and streaks where the wind blows.
func _draw_gates() -> void:
	var font := ThemeDB.fallback_font
	var near := hero.position.x if hero else 0.0
	# A night flight draws the dark over the dusk sky, behind the gates.
	if mode == "flight" and FLIGHTS[flight].get("dark", false):
		_gates.draw_rect(Rect2(near - 1400.0, -600.0, 3400.0, 1800.0), Color("07061a", 0.78))
	for gate in _plan:
		var gx := float(gate.x)
		if absf(gx - near) > 1600.0:
			continue
		var mid := gap_middle(gate)
		var half := gap_half(gate)
		# At night a gate fades in only as the plane comes near.
		var seen := 1.0
		if gate.get("dark", false):
			seen = clampf(1.0 - (gx - near - 330.0) / 300.0, 0.0, 1.0)
			if seen <= 0.0:
				continue
		for part in [[-400.0, mid - half], [mid + half, SEA + 60.0]]:
			var rect := Rect2(gx - PILLAR / 2.0, part[0], PILLAR, part[1] - part[0])
			_gates.draw_rect(Rect2(rect.position + Vector2(8, 8), rect.size), Color(Kit.INK, 0.35 * seen))
			_gates.draw_rect(rect, Color("14132b", seen))
			_gates.draw_rect(rect, Color("f0ecfa", seen), false, 4.0)
		var lip := Color("f6b93b")
		if float(gate.move) != 0.0:
			lip = Color("2ee6c5")
		elif float(gate.get("breathe", 0.0)) != 0.0:
			lip = Color("ff6fa8")
		lip.a = seen
		_gates.draw_rect(Rect2(gx - PILLAR / 2.0 - 10.0, mid - half - 14.0, PILLAR + 20.0, 14.0), lip)
		_gates.draw_rect(Rect2(gx - PILLAR / 2.0 - 10.0, mid + half, PILLAR + 20.0, 14.0), lip)
		if float(gate.wind) != 0.0:
			var up := float(gate.wind) < 0.0
			for i in 7:
				var sx := gx - 320.0 + i * 38.0
				var sy := fposmod(_time * (-160.0 if up else 160.0) + i * 83.0, 560.0) + 60.0
				_gates.draw_line(Vector2(sx, sy), Vector2(sx, sy + (-40.0 if up else 40.0)), Color("f0ecfa", 0.6), 3.0)
				var tip := Vector2(sx, sy + (-40.0 if up else 40.0))
				_gates.draw_colored_polygon(PackedVector2Array([tip + Vector2(-6, 8 if up else -8), tip + Vector2(6, 8 if up else -8), tip]), Color("f0ecfa", 0.6))
	if mode == "flight" and _finish_x < INF and absf(_finish_x - near) < 1600.0:
		_gates.draw_rect(Rect2(_finish_x, SEA - 30.0, 400.0, 30.0), Color("12a87e"))
		for i in 8:
			_gates.draw_rect(Rect2(_finish_x + i * 50.0, SEA - 30.0, 25.0, 6.0), Color("f0ecfa"))
		_gates.draw_string(font, Vector2(_finish_x + 20.0, SEA - 44.0), "Landing strip", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f0ecfa"))
