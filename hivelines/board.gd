extends Control
## The Hivelines board: state, rules, the rival and all the drawing.

const BOARD := Vector2(1280, 720)

var hives: Array[Dictionary] = []
var swarms: Array[Dictionary] = []
var _picked := -1
var _dragging := false
var _finger := Vector2.ZERO
var _think := 0.0
var _time := 0.0
var _banner := "Drag from a hive of yours to send half its swarm"
var _banner_time := 6.0
var _over := false
var _tint := {}


func _ready() -> void:
	var colours: Dictionary = Variations.rule("colours")
	_tint = {0: Color(colours.nobody), 1: Color(colours.you), 2: Color(colours.rival), "back": Color(colours.back), "grid": Color(colours.grid)}
	_reset()


func _reset() -> void:
	hives.clear()
	swarms.clear()
	for entry in Variations.rule("map.nodes"):
		hives.append({"at": Vector2(entry[0], entry[1]), "owner": int(entry[2]), "units": float(entry[3]), "size": float(entry[4])})
	_picked = -1
	_over = false


func _radius(hive: Dictionary) -> float:
	return 34.0 * hive.size


## Board space is 1280 by 720, centred in whatever shape the screen is.
func _origin() -> Vector2:
	return (size - BOARD) / 2.0


func _hive_at(point: Vector2) -> int:
	for i in hives.size():
		if hives[i].at.distance_to(point) < _radius(hives[i]) + 22.0:
			return i
	return -1


func _input(event: InputEvent) -> void:
	if _over:
		return
	if event is InputEventScreenTouch:
		var point: Vector2 = event.position - _origin()
		var hit := _hive_at(point)
		_finger = point
		if event.pressed:
			if _picked >= 0 and hit >= 0 and hit != _picked:
				send(_picked, hit)
				_picked = -1
			elif hit >= 0 and hives[hit].owner == 1:
				_picked = hit
				_dragging = true
			else:
				_picked = -1
		else:
			if _dragging and _picked >= 0 and hit >= 0 and hit != _picked:
				send(_picked, hit)
				_picked = -1
			_dragging = false
	elif event is InputEventScreenDrag:
		_finger = event.position - _origin()


## Half of a hive's swarm sets off for another hive.
func send(from: int, to: int) -> void:
	var count: float = floorf(hives[from].units / 2.0)
	if count < 1.0:
		return
	hives[from].units -= count
	var distance: float = hives[from].at.distance_to(hives[to].at)
	swarms.append({"from": from, "to": to, "owner": hives[from].owner, "count": count, "gone": 0.0,
		"seconds": distance / float(Variations.rule("swarm.speed"))})
	Variations.emit_event("swarm.sent", {"from": from, "to": to, "count": count})


func _process(delta: float) -> void:
	_time += delta
	_banner_time -= delta
	if not _over:
		_grow(delta)
		_fly(delta)
		_think += delta
		if _think > float(Variations.rule("rival.pace")):
			_think = 0.0
			_rival()
		_judge()
	queue_redraw()


func _grow(delta: float) -> void:
	var rate: float = Variations.rule("growth.rate")
	for hive in hives:
		var room: float = 40.0 * hive.size
		if hive.owner != 0 and hive.units < room:
			hive.units = minf(room, hive.units + rate * hive.size * delta)


func _fly(delta: float) -> void:
	for swarm in swarms.duplicate():
		swarm.gone += delta
		if swarm.gone < swarm.seconds:
			continue
		swarms.erase(swarm)
		var hive: Dictionary = hives[swarm.to]
		if hive.owner == swarm.owner:
			hive.units += swarm.count
		else:
			hive.units -= swarm.count
			if hive.units < 0.0:
				hive.units = -hive.units
				hive.owner = swarm.owner
				Variations.emit_event("hive.taken", {"hive": swarm.to, "owner": swarm.owner})


## The rival looks for the cheapest hive it can take with half of one swarm.
func _rival() -> void:
	var best_from := -1
	var best_to := -1
	var best_cost := INF
	for from in hives.size():
		if hives[from].owner != 2 or hives[from].units < 10.0:
			continue
		for to in hives.size():
			if hives[to].owner == 2:
				continue
			var force: float = floorf(hives[from].units / 2.0)
			if force <= hives[to].units + 1.0:
				continue
			var cost: float = hives[to].units + hives[from].at.distance_to(hives[to].at) * 0.03 - hives[to].size * 4.0
			if cost < best_cost:
				best_cost = cost
				best_from = from
				best_to = to
	if best_from >= 0:
		send(best_from, best_to)


func _judge() -> void:
	var holds := {1: 0, 2: 0}
	for hive in hives:
		if holds.has(hive.owner):
			holds[hive.owner] += 1
	for swarm in swarms:
		holds[swarm.owner] += 1
	if holds[1] > 0 and holds[2] > 0:
		return
	_over = true
	_banner = "The map is yours" if holds[1] > 0 else "The rival took the map"
	_banner_time = 4.0
	Variations.emit_event("match.over", {"won": holds[1] > 0})
	await get_tree().create_timer(4.0).timeout
	_reset()
	_banner = "Again"
	_banner_time = 2.0


func _draw() -> void:
	# No fill: the sky Jewel draws behind every game is the board's ground.
	var origin := _origin()
	var x := fmod(origin.x, 64.0)
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(_tint.grid, 0.5), 1.0)
		x += 64.0
	var y := fmod(origin.y, 64.0)
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(_tint.grid, 0.5), 1.0)
		y += 64.0
	draw_set_transform(origin)
	for a in hives.size():
		for b in range(a + 1, hives.size()):
			if hives[a].at.distance_to(hives[b].at) < 340.0:
				draw_line(hives[a].at, hives[b].at, Color(_tint.grid, 0.9), 2.0, true)
	if _picked >= 0:
		var from: Vector2 = hives[_picked].at
		draw_arc(from, _radius(hives[_picked]) + 12.0 + sin(_time * 6.0) * 3.0, 0, TAU, 48, _tint[1], 3.0, true)
		if _dragging:
			draw_dashed_line(from, _finger, _tint[1], 3.0, 12.0)
	var font := ThemeDB.fallback_font
	for hive in hives:
		var colour: Color = _tint[hive.owner]
		var radius := _radius(hive)
		draw_circle(hive.at, radius + 10.0, Color(colour, 0.08))
		draw_circle(hive.at, radius, _tint.back)
		draw_circle(hive.at, radius * sqrt(clampf(hive.units / (40.0 * hive.size), 0.05, 1.0)), Color(colour, 0.35))
		draw_arc(hive.at, radius, 0, TAU, 48, colour, 4.0, true)
		draw_string(font, hive.at + Vector2(-radius, 9), str(int(hive.units)), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 24, Color.WHITE)
	for swarm in swarms:
		var from: Vector2 = hives[swarm.from].at
		var to: Vector2 = hives[swarm.to].at
		var head := from.lerp(to, swarm.gone / swarm.seconds)
		var along := (to - from).normalized()
		var across := along.orthogonal()
		var dots := mini(int(swarm.count), 14)
		for i in dots:
			var wobble := sin(_time * 9.0 + i * 2.1) * 7.0
			draw_circle(head - along * (i * 7.0) + across * wobble, 4.0, _tint[swarm.owner])
		draw_string(font, head + Vector2(-30, -16), str(int(swarm.count)), HORIZONTAL_ALIGNMENT_CENTER, 60, 18, _tint[swarm.owner])
	draw_set_transform(Vector2.ZERO)
	if _banner_time > 0.0:
		draw_string(font, Vector2(0, 54), _banner, HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color(1, 1, 1, clampf(_banner_time, 0.0, 1.0)))
