extends Node
## Breachline: a tactical shooter root for one player against bots. It is
## slow and sharp on purpose: three hits put you down, the magazine is small,
## and a bot that sees you needs a moment before it fires, so peeking a
## corner and stepping back is the whole game.
##
## Nothing uses the physics engine. Walls are squares on a grid; walking,
## seeing and shooting are all sums on that grid.

const SQUARE := 2.0
const BODY := 0.35

var compound: Node3D
var _camera: Camera3D
var _rows: Array = []
var _at := Vector2.ZERO             # the player, in metres on the flat
var _yaw := 0.0
var _start := Vector2.ZERO
var _posts: Array[Vector2] = []
var _bots: Array[Dictionary] = []   # {node, at, health, seen, wait, goal}
var _tracers: Array[Dictionary] = []
var _health := 0
var _shots := 0
var _reload := 0.0
var _round := 0
var _won := 0
var _lost := 0
var _pause := 0.0                   # between rounds
var _match_over := false
var _label: Label
var _note: Label
var _hurt: ColorRect
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _look_touch := -1
var _look_from := Vector2.ZERO
var _look_at := 0
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Variations.set_rule("map", [
		"####################",
		"#P...#.....#......B#",
		"#....#.....#...##..#",
		"#..........#...##..#",
		"#....#..B..........#",
		"###.###....####.####",
		"#......##.....#....#",
		"#..##..##..B..#..B.#",
		"#..##.........#....#",
		"#......B...#.......#",
		"####################",
	])
	Variations.set_rule("sky.hour", 14.0)
	Variations.set_rule("rounds.to_win", 3)
	Variations.set_rule("bots.count", 3)
	Variations.set_rule("bots.health", 100)
	Variations.set_rule("bots.reaction", 0.7)
	Variations.set_rule("bots.pace", 0.8)
	Variations.set_rule("bots.aim", 0.75)
	Variations.set_rule("bots.harm", 34)
	Variations.set_rule("bots.speed", 2.2)
	Variations.set_rule("player.health", 100)
	Variations.set_rule("player.speed", 4.5)
	Variations.set_rule("weapon.harm", 50)
	Variations.set_rule("weapon.magazine", 6)
	Variations.set_rule("weapon.reload", 1.4)
	Variations.set_rule("colours", {"sky": "17141f", "floor": "2c2447", "wall": "4a3c96", "bot": "e3386b", "tracer": "f6b93b"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _wall(square: Vector2i) -> bool:
	if square.y < 0 or square.y >= _rows.size() or square.x < 0 or square.x >= str(_rows[square.y]).length():
		return true
	return str(_rows[square.y])[square.x] == "#"


func _solid(point: Vector2) -> bool:
	return _wall(Vector2i((point / SQUARE).floor()))


## True when a body of this size can stand at a point.
func _fits(point: Vector2) -> bool:
	for corner in [Vector2(-BODY, -BODY), Vector2(BODY, -BODY), Vector2(-BODY, BODY), Vector2(BODY, BODY)]:
		if _solid(point + corner):
			return false
	return true


func _walk(from: Vector2, step: Vector2) -> Vector2:
	var to := from
	if _fits(Vector2(from.x + step.x, from.y)):
		to.x += step.x
	if _fits(Vector2(to.x, from.y + step.y)):
		to.y += step.y
	return to


## How far a line runs from a point before it meets a wall, up to a limit.
func _reach(from: Vector2, way: Vector2, limit: float) -> float:
	var gone := 0.0
	while gone < limit:
		if _solid(from + way * gone):
			return gone
		gone += 0.15
	return limit


func _sees(from: Vector2, to: Vector2) -> bool:
	var gap := from.distance_to(to)
	return gap < 0.01 or _reach(from, (to - from) / gap, gap) >= gap


func _box(size: Vector3, at: Vector3, colour: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	mesh.material = material
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.position = at
	compound.add_child(box)
	return box


func _build() -> void:
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rows = Variations.rule("map")
	_rng.randomize()
	compound = Node3D.new()
	add_child(compound)
	var sky := Environment.new()
	# The faceted sky every game shares, at the hour the rule says.
	var heavens := Sky.new()
	heavens.sky_material = Jewel.new_sky_material(float(Variations.rule("sky.hour", 14.0)))
	# Most rules are read again every time they're used, so a change during
	# the match counts at once. The sky is built once, so it listens for its
	# rule changing and moves to the new hour.
	Variations.rule_changed.connect(func(key: String, value: Variant) -> void:
		if key == "sky.hour":
			Jewel.set_sky_hour(heavens.sky_material, float(value)))
	sky.background_mode = Environment.BG_SKY
	sky.sky = heavens
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("8f7fe0")
	sky.ambient_light_energy = 0.7
	var surroundings := WorldEnvironment.new()
	surroundings.environment = sky
	compound.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color("d8d0ff")
	compound.add_child(sun)
	# A second light from the other side, so no face is black.
	var fill := DirectionalLight3D.new()
	fill.light_color = Jewel.SAPPHIRE
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-30, -140, 0)
	compound.add_child(fill)
	var across := str(_rows[0]).length()
	var down := _rows.size()
	_box(Vector3(across * SQUARE, 0.2, down * SQUARE), Vector3(across * SQUARE / 2.0, -0.1, down * SQUARE / 2.0), _tint.floor)
	for y in down:
		for x in str(_rows[y]).length():
			var mark: String = str(_rows[y])[x]
			var middle := Vector2(x + 0.5, y + 0.5) * SQUARE
			if mark == "#":
				var wall: Color = _tint.wall
				_box(Vector3(SQUARE, 3.0, SQUARE), Vector3(middle.x, 1.5, middle.y), wall.darkened(0.12 * ((x + y) % 2)))
			elif mark == "P":
				_start = middle
			elif mark == "B":
				_posts.append(middle)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	compound.add_child(_camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	_hurt = ColorRect.new()
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt.color = Color(0.8, 0.1, 0.1, 0.0)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hurt)
	var sight := ColorRect.new()
	sight.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	sight.size = Vector2(6, 6)
	sight.position -= Vector2(3, 3)
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sight)
	_label = Label.new()
	_label.position = Vector2(28, 18)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color("f0ecfa"))
	layer.add_child(_label)
	_note = Label.new()
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -70
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", 26)
	_note.add_theme_color_override("font_color", Color("f0ecfa"))
	layer.add_child(_note)
	Variations.emit_event("world.ready", {"compound": compound})
	_begin_round()


func _begin_round() -> void:
	for bot in _bots:
		bot.node.queue_free()
	_bots.clear()
	_round += 1
	_at = _start
	# Face the longest clear run, so a round never starts nose to a wall.
	var longest := 0.0
	for quarter in [2, 3, 0, 1]:
		_yaw = quarter * PI / 2.0
		var run := _reach(_at, _facing(), 60.0)
		if run > longest + 0.5:
			longest = run
	for quarter in [2, 3, 0, 1]:
		_yaw = quarter * PI / 2.0
		if _reach(_at, _facing(), 60.0) >= longest - 0.01:
			break
	_health = int(Variations.rule("player.health", 100))
	_shots = int(Variations.rule("weapon.magazine", 6))
	_reload = 0.0
	var posts := _posts.duplicate()
	for i in mini(int(Variations.rule("bots.count", 3)), posts.size()):
		var at: Vector2 = posts.pop_at(_rng.randi() % posts.size())
		var body := CapsuleMesh.new()
		body.radius = 0.4
		body.height = 1.8
		var material := StandardMaterial3D.new()
		material.albedo_color = _tint.bot
		material.emission_enabled = true
		material.emission = _tint.bot
		material.emission_energy_multiplier = 0.5
		body.material = material
		var node := MeshInstance3D.new()
		node.mesh = body
		compound.add_child(node)
		_bots.append({"node": node, "at": at, "health": int(Variations.rule("bots.health", 100)), "seen": 0.0, "wait": 0.0, "goal": at})
	_note.text = "Round %d. %d bots hold the compound" % [_round, _bots.size()]
	Variations.emit_event("round.began", {"round": _round})


func _unhandled_input(event: InputEvent) -> void:
	if compound == null:
		return
	if _match_over:
		var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
		if pressed and _pause <= 0.0:
			_match_over = false
			_round = 0
			_won = 0
			_lost = 0
			_begin_round()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_fire()
		elif event.keycode == KEY_R:
			_start_reload()
	elif event is InputEventScreenTouch:
		var left: bool = event.position.x < get_viewport().get_visible_rect().size.x / 2.0
		if event.pressed and left and _stick_touch == -1:
			_stick_touch = event.index
			_stick_from = event.position
		elif event.pressed and not left and _look_touch == -1:
			_look_touch = event.index
			_look_from = event.position
			_look_at = Time.get_ticks_msec()
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
		elif not event.pressed and event.index == _look_touch:
			_look_touch = -1
			if Time.get_ticks_msec() - _look_at < 300 and event.position.distance_to(_look_from) < 18.0:
				_fire()
	elif event is InputEventScreenDrag:
		if event.index == _stick_touch:
			_stick = ((event.position - _stick_from) / 90.0).limit_length(1.0)
		elif event.index == _look_touch:
			_yaw -= event.relative.x * 0.006


func _start_reload() -> void:
	if _reload <= 0.0 and _shots < int(Variations.rule("weapon.magazine", 6)):
		_reload = float(Variations.rule("weapon.reload", 1.4))


func _facing() -> Vector2:
	return Vector2(-sin(_yaw), -cos(_yaw))


func _trace(from: Vector2, to: Vector2) -> void:
	var gap := from.distance_to(to)
	var beam := _box(Vector3(0.04, 0.04, gap), Vector3((from.x + to.x) / 2.0, 1.35, (from.y + to.y) / 2.0), _tint.tracer, 2.0)
	beam.rotation.y = atan2(to.x - from.x, to.y - from.y)
	_tracers.append({"node": beam, "left": 0.08})


func _fire() -> void:
	if _pause > 0.0 or _reload > 0.0:
		return
	if _shots <= 0:
		_start_reload()
		return
	_shots -= 1
	var way := _facing()
	var limit := _reach(_at, way, 60.0)
	# The nearest bot the line passes through before it meets a wall.
	var struck: Variant = null
	for bot in _bots:
		var along: float = (bot.at - _at).dot(way)
		if along > 0.0 and along < limit and absf((bot.at - _at).cross(way)) < 0.45:
			struck = bot
			limit = along
	_trace(_at + way * 0.6, _at + way * limit)
	Variations.emit_event("shot.fired", {"hit": struck != null})
	if struck != null:
		struck.health -= int(Variations.rule("weapon.harm", 50))
		struck.seen = maxf(struck.seen, float(Variations.rule("bots.reaction", 0.7)) * 0.5)
		struck.goal = _at
		if struck.health <= 0:
			struck.node.queue_free()
			_bots.erase(struck)
			Variations.emit_event("bot.down", {"left": _bots.size()})
			_note.text = "Bot down. %d left" % _bots.size()
			if _bots.is_empty():
				_end_round(true)
	if _shots <= 0:
		_start_reload()


func _end_round(won: bool) -> void:
	if won:
		_won += 1
	else:
		_lost += 1
	_pause = 2.5
	var need := int(Variations.rule("rounds.to_win", 3))
	Variations.emit_event("round.ended", {"won": won, "you": _won, "bots": _lost})
	if _won >= need or _lost >= need:
		_match_over = true
		_note.text = ("You took the match %d to %d. Touch to play again" if won else "The bots took the match %d to %d. Touch to play again") % [maxi(_won, _lost), mini(_won, _lost)]
		Variations.emit_event("match.ended", {"won": won})
	else:
		_note.text = "Round to you" if won else "You are down. Round to the bots"


func _process(delta: float) -> void:
	if compound == null:
		return
	for tracer in _tracers.duplicate():
		tracer.left -= delta
		if tracer.left <= 0.0:
			tracer.node.queue_free()
			_tracers.erase(tracer)
	_hurt.color.a = maxf(0.0, _hurt.color.a - delta * 0.9)
	_label.text = "Health %d     Shots %s     Rounds %d to %d" % [maxi(_health, 0), "reloading" if _reload > 0.0 else str(_shots), _won, _lost]
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0 and not _match_over:
			_begin_round()
		return
	if _match_over:
		return
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			_shots = int(Variations.rule("weapon.magazine", 6))
	_yaw += (float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_E))) * 2.2 * delta
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var push := (keys + _stick).limit_length(1.0)
	var forward := _facing()
	var right := Vector2(-forward.y, forward.x)
	_at = _walk(_at, (right * push.x - forward * push.y) * float(Variations.rule("player.speed", 4.5)) * delta)
	_camera.position = Vector3(_at.x, 1.5, _at.y)
	_camera.rotation = Vector3(0, _yaw, 0)
	_think(delta)


## Each bot: watch, and fire once it has watched long enough; when it loses
## you, walk to where it last saw you.
func _think(delta: float) -> void:
	for bot in _bots:
		var gap: float = bot.at.distance_to(_at)
		if gap < 40.0 and _sees(bot.at, _at):
			bot.seen += delta
			bot.goal = _at
			bot.node.rotation.y = atan2(_at.x - bot.at.x, _at.y - bot.at.y)
			if bot.seen >= float(Variations.rule("bots.reaction", 0.7)):
				bot.wait -= delta
				if bot.wait <= 0.0:
					bot.wait = float(Variations.rule("bots.pace", 0.8))
					var lands := _rng.randf() < float(Variations.rule("bots.aim", 0.75)) * clampf(1.2 - gap / 30.0, 0.25, 1.0)
					var miss := Vector2.ZERO if lands else Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8))
					_trace(bot.at, _at + miss)
					if lands:
						_health -= int(Variations.rule("bots.harm", 34))
						_hurt.color.a = 0.5
						if _health <= 0:
							_end_round(false)
							return
		else:
			bot.seen = 0.0
			bot.wait = 0.0
			if bot.at.distance_to(bot.goal) > 0.6:
				var heading: Vector2 = (bot.goal - bot.at).normalized()
				var next := _walk(bot.at, heading * float(Variations.rule("bots.speed", 2.2)) * delta)
				if next.distance_to(bot.at) < 0.001:
					bot.goal = bot.at
				bot.at = next
		bot.node.position = Vector3(bot.at.x, 0.9, bot.at.y)
