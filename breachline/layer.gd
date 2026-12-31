extends Node
## A stylized robot arcade, with the original fast Quick Play and a guided tour.
## All movement and scoring are in the game's abstract two-dimensional grid.

const SQUARE := 2.0
const BODY := 0.35
const SAVE_SCHEMA := 1
const STAGES := 6
const ZONE_LABELS := ["A", "B", "C", "D"]
const STATION_NUMBERS := ["1", "2", "3", "4"]
const GLYPHS := ["○", "△", "□"]
const STATION_TINT := Color("#ff8ba5")
const STATION_IDLE := Color("#c7cbd4")
const PRESS_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_Q, KEY_E, KEY_SPACE, KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_M]
enum Phase { TITLE, READY, LIVE, RESULT, PAUSED }

var compound: Node3D
var _camera: Camera3D
var _world_env: Environment
var _horizon: ShaderMaterial
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _rows: Array = []
var _at := Vector2.ZERO
var _yaw := 0.0
var _start := Vector2.ZERO
var _posts: Array[Vector2] = []
var _bots: Array[Dictionary] = []
var _beacons: Array[Dictionary] = []
var _tracers: Array[Dictionary] = []
var _health := 100
var _shots := 6
var _reload := 0.0
var _round := 0
var _won := 0
var _lost := 0
var _phase := Phase.TITLE
var _grace := 0.0
var _mission := -1
var _stage := 0
var _stage_time := 0.0
var _course_time := 0.0
var _stage_kind := "tag"
var _stage_name := "Quick Play"
var _goal_total := 0
var _goal_done := 0
var _result_won := false
var _result_terminal := false
var _difficulty := 0
var _unlocked := 0
var _resume_stage := 0
var _resume_seconds := 0.0
var _records: Dictionary = {}
var _stage_records: Dictionary = {}
var _save_text := ""
var _future_save := false
var _unknown_progress: Variant = {}
var _title_name := "Breachline"
var _night := false
var _base_rows: Array = []
var _tint := {}
var _rng := RandomNumberGenerator.new()
var _station_rng := RandomNumberGenerator.new()
var _attempt := 0
var _stick_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _look_touch := -1
var _look_from := Vector2.ZERO
var _look_at := 0
var _look_map_start := false
var _touch_down: Dictionary = {}
var _blocked_touches: Dictionary = {}
var _blocked_keys: Dictionary = {}
var _status := ""
var _status_time := 0.0
var _hurt_time := 0.0
var _reduced_flash := true
var _show_map := false
var _boundary_time := 0.0
var _signal_near := -1
var _choice_groups := 0
var _groups_done: Dictionary = {}
var _dial := 0
var _signal_mistakes := 0
var _travelled := 0.0
var _route_par := 0.0
var _route_limit := 0.0

var _hud: CanvasLayer
var _overlay: Control
var _panel: VBoxContainer
var _heading: Label
var _description: Label
var _buttons: VBoxContainer
var _summary: Label
var _objective: Label
var _note: Label
var _hint: Label
var _hurt: ColorRect
var _map: Control
var _touch_actions: HBoxContainer
var _main_action: Callable
var _difficulty_button: Button
var _charge_button: Button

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
	Variations.set_rule("tour.night", false)
	Variations.set_rule("tour.seed", 314159)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())
	Variations.rule_changed.connect(_sky_changed)
	Variations.save_part("breachline.progress", _progress_snapshot)
	Variations.saved.connect(_on_saved)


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


# Eight authored challenge courses. Each has six short, different passes
# (relay lights, robot tag, checkpoint circuit, mixed objective, signal chain and return route). Timed medals
# are optional, not artificial playtime gates.
const COURSES := [
	["First Light", "Learn motion, turning, pulse and charging.", 0, ["relay", "tag", "circuit", "mixed", "signal", "return"]],
	["Prism Plaza", "Follow colored lanes across the plaza.", 1, ["circuit", "relay", "mixed", "tag", "return", "signal"]],
	["Amber Foundry", "Find numbered glow stations among the panels.", 2, ["relay", "mixed", "tag", "circuit", "signal", "return"]],
	["Canal Circuit", "Walk the blue channels and keep your place.", 3, ["circuit", "relay", "tag", "mixed", "return", "signal"]],
	["Glass Garden", "Trace green paths through the gardens.", 4, ["relay", "circuit", "mixed", "tag", "signal", "return"]],
	["Lantern Arcade", "Reconnect scattered glow stations.", 5, ["mixed", "relay", "circuit", "tag", "return", "signal"]],
	["Violet Junction", "Visit each marked junction and score.", 6, ["tag", "mixed", "circuit", "relay", "signal", "return"]],
	["Grand Prism", "Put every skill together in the final tour.", 7, ["circuit", "tag", "mixed", "relay", "return", "signal"]],
]
const NIGHT_NAMES := ["Twilight Walk", "Moonlit Plaza", "Glow Foundry", "Star Canal", "Firefly Garden", "Lantern Chain", "Night Junction", "Last Light Festival"]
const MAPS := [
	["###############", "#P.....L.....B#", "#..###...###..#", "#L...........L#", "#..#.......#..#", "#..#...L...#..#", "#..#.......#..#", "#L...........L#", "#..###...###..#", "#B.....L.....B#", "###############"],
	["#############################", "#P............L.............#", "#.....................L....L#", "#..L...B...###..............#", "#...#####.B###.....#####....#", "#...#####..###..B..#####B...#", "#...#####..###.....#####....#", "#.......L..###............L.#", "#......................L....#", "#....L....L....L............#", "#..B......L.....L...........#", "#...#####....B###...........#", "#...#####.....###.......L...#", "#...#####.....###.....###...#", "#..L....L.....###.B...###...#", "#.............###.....###...#", "#.............B.......###L..#", "#....L......................#", "#..................L........#", "#.L........................L#", "#############################"],
	["###############################", "#P.............L..............#", "#........................L...L#", "#.B..###...........###........#", "#....###.L....L....###.L...B..#", "#....###...........###........#", "#....###...........###...B....#", "#....###L...###....###....##..#", "#....###....###...L###....##..#", "#.L..###..B.###....###.L..##..#", "#....###....###....###....##..#", "#...........###..L.....L..##..#", "#.......L...###...........##..#", "#...........###...........##..#", "#...........###.....L.....##..#", "#..L..........L..L........##..#", "#....#######..............B...#", "#....#######......######......#", "#....#######......######......#", "#...L......B......######......#", "#......B..........B...........#", "#.L..........................L#", "###############################"],
	["###################################", "#P...............L................#", "#.......B........##.........B....L#", "#....#######.....##......#####....#", "#....#######.....##......#####....#", "#....#######.....##B...L.#####....#", "#...L....L...B...##........L......#", "#................##...............#", "#................##...........L...#", "#....L.....L.........L............#", "#....###...#######...##...........#", "#....###...#######...##L..........#", "#...L###.............##....L###...#", "#....###..........B..##.....###...#", "#....###.............##.....###...#", "#..B.###.B...........##.....###...#", "#....###.............##...L.###...#", "#.........######..................#", "#.......L.######....L.............#", "#.........######.........######...#", "#..L.........L...........######B..#", "#.L..............................L#", "###################################"],
	["#################################", "#P..............L...............#", "#....L.........L...............L#", "#..........L....L...............#", "#...####....####....####....##..#", "#...####....####..L.####...B##..#", "#...####....####....####....##..#", "#...####....####....####....##..#", "#.....................L.....##..#", "#......L.....B..................#", "#.........B........B........L...#", "#.......................#####...#", "#...####....########..L.#####...#", "#...####....########....#####...#", "#...####.......L...L....#####...#", "#...####................#####.B.#", "#.....L....L..........L.........#", "#...............................#", "#...B...........................#", "#.......#####.......#####.....B.#", "#.....L.#####....L..#####.......#", "#.......#####B......#####.......#", "#...............................#", "#.L............................L#", "#################################"],
	["###################################", "#P...............L................#", "#...........B.................L..L#", "#...##########.....L#########.....#", "#...##########..B...#########.....#", "#.....L..........B................#", "#.........L.......................#", "#...##....................L.......#", "#...##....#########....##....##...#", "#...##....#########....##....##...#", "#...##................L##....##...#", "#.L.##.....L...........##B...##...#", "#..L##..B..............##....##...#", "#...##......B........B.##...B##...#", "#...##.................##....##...#", "#...##...#########.....##....##...#", "#...##..L#########.....##....##...#", "#......................##....##...#", "#........................L....L...#", "#................L................#", "#...L....#################..L.....#", "#........#################........#", "#..............L..................#", "#.L..............................L#", "###################################"],
	["#####################################", "#P................L.................#", "#..................................L#", "#....####L...####......####.........#", "#.L..####....####..L...####....##...#", "#....####....####......####....##...#", "#....####....####......####....##...#", "#....####....####.B....####....##...#", "#....................B.......L.##...#", "#...L...............................#", "#............B..........L.........L.#", "#.....B..........L..................#", "#....####....####......####.L.......#", "#....####.L..####..L...####....##...#", "#....####....####......####...L##...#", "#....####....####......####....##.B.#", "#...L####....####......####....##...#", "#.........B............B.......##...#", "#................................L..#", "#...........L.......................#", "#.......B#####.......#######........#", "#........#####...L...#######........#", "#........#####.......#######........#", "#.L................................L#", "#####################################"],
	["#######################################", "#P.................L..................#", "#.L......................B..........LL#", "#......L.......###.L.............##...#", "#....######....###.......######..##...#", "#....######....###.......######..##...#", "#....######.B..###.......######..##...#", "#......B.......###...............##...#", "#..............###...............##...#", "#..............###........L......##...#", "#...L......L......................B...#", "#.......................###...........#", "#....###...............L###...........#", "#....###.B..########...B###L..........#", "#...L###....########....###.....###...#", "#....###....########....###.....###...#", "#....###.......L........###.....###B..#", "#..L.###................###..L..###...#", "#....###................###.....###...#", "#....###..............L...............#", "#........B...............L............#", "#............L........................#", "#...........########.....########.....#", "#...........########.....########.....#", "#.....................................#", "#.L..................................L#", "#######################################"],
]
const PALETTES := [Color("#5c79a3"), Color("#8a609c"), Color("#55989c"), Color("#a9796c")]
const COURSE_GROUND := [Color("#263b56"), Color("#344b64"), Color("#4b3549"), Color("#234a57"), Color("#304b4b"), Color("#453451"), Color("#303554"), Color("#51445c")]
const ACCENTS := [Color("#8ef0e0"), Color("#f5cc7c"), Color("#d2a3ff"), Color("#91c7ff")]

class Overview extends Control:
	var rows: Array = []
	var point := Vector2.ZERO
	var yaw := 0.0
	var markers: Array = []
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.045, 0.1, 0.96))
		if rows.is_empty():
			return
		var width := str(rows[0]).length()
		var height := rows.size()
		var scale_px := minf((size.x - 24.0) / width, (size.y - 62.0) / height)
		var origin := Vector2((size.x - width * scale_px) / 2.0, 25.0)
		var tints := [Color("#3b7e80"), Color("#98723f"), Color("#77559c"), Color("#426eaa")]
		for y in height:
			for x in str(rows[y]).length():
				var p := origin + Vector2(x, y) * scale_px
				var zone := (0 if x < width / 2.0 else 1) + (0 if y < height / 2.0 else 2)
				var tint: Color = tints[zone]
				draw_rect(Rect2(p, Vector2.ONE * scale_px), tint.lightened(0.30) if str(rows[y])[x] == "#" else tint.darkened(0.48))
		# A visibly separate zone legend and cross-grid labels let players
		# match the map to the objective's text even without colour vision.
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(12, 18), "ZONES: A AQUA  B AMBER  C VIOLET  D BLUE", HORIZONTAL_ALIGNMENT_CENTER, size.x - 24.0, 17, Color.WHITE)
		var mid := origin + Vector2(width, height) * scale_px / 2.0
		draw_line(Vector2(mid.x, origin.y), Vector2(mid.x, origin.y + height * scale_px), Color.WHITE, 1.4)
		draw_line(Vector2(origin.x, mid.y), Vector2(origin.x + width * scale_px, mid.y), Color.WHITE, 1.4)
		for zone in 4:
			var label_at := origin + Vector2((0.25 if zone % 2 == 0 else 0.75) * width * scale_px, (0.25 if zone < 2 else 0.75) * height * scale_px)
			draw_circle(label_at, 10, Color(0.025, 0.045, 0.1, 0.85))
			draw_string(font, label_at + Vector2(-10, 6), ZONE_LABELS[zone], HORIZONTAL_ALIGNMENT_CENTER, 20, 19, Color.WHITE)
		var center := origin + point / 2.0 * scale_px
		draw_circle(center, maxf(3.0, scale_px * 0.34), Color.WHITE)
		draw_line(center, center + Vector2(-sin(yaw), -cos(yaw)) * scale_px * 0.88, Color.WHITE, 2.0)
		# Stations render ABOVE zone discs. Reserve dots first, then put their
		# numbered captions in contrasting pills with a short connector.
		var occupied: Array[Rect2] = []
		var positions: Array[Vector2] = []
		var radius := maxf(3.0, minf(6.0, scale_px * 0.37))
		for mark in markers:
			var p := origin + Vector2(mark.at) / 2.0 * scale_px
			positions.append(p)
			occupied.append(Rect2(p - Vector2.ONE * (radius + 2), Vector2.ONE * (radius + 2) * 2.0))
			if mark.active:
				draw_rect(Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), STATION_TINT)
				draw_rect(Rect2(p - Vector2.ONE * (radius + 1), Vector2.ONE * (radius + 1) * 2.0), Color.WHITE, false, 1.5)
			else:
				draw_circle(p, radius, STATION_IDLE)
		for i in markers.size():
			var mark: Dictionary = markers[i]
			var p := positions[i]
			var badge_size := Vector2(28 if mark.caption == "Dk" else 22, 22)
			var badge := Rect2(p + Vector2(radius + 4, -badge_size.y / 2), badge_size)
			for offset in [Vector2(radius + 4, -badge_size.y - 3), Vector2(radius + 4, 3), Vector2(-badge_size.x - radius - 4, -badge_size.y - 3), Vector2(-badge_size.x - radius - 4, 3), Vector2(-badge_size.x / 2, -badge_size.y - radius - 4), Vector2(-badge_size.x / 2, radius + 4)]:
				var candidate := Rect2(p + offset, badge_size)
				if candidate.position.x < 4 or candidate.end.x > size.x - 4 or candidate.position.y < 23 or candidate.end.y > size.y - 25:
					continue
				var clear := true
				for reserved in occupied:
					if candidate.grow(2).intersects(reserved):
						clear = false
						break
				if clear:
					badge = candidate
					break
			badge.position.x = clampf(badge.position.x, 4, size.x - badge.size.x - 4)
			badge.position.y = clampf(badge.position.y, 23, size.y - badge.size.y - 25)
			occupied.append(badge)
			var ink := STATION_TINT if mark.active else STATION_IDLE
			draw_line(p, badge.get_center(), ink, 1.5)
			draw_rect(badge, Color("#121321"))
			draw_rect(badge, ink, false, 1.5)
			draw_string(font, badge.position + Vector2(0, 17), str(mark.caption), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 18, ink)
		draw_string(font, Vector2(8, size.y - 8), "YOU  •  STATION NUMBERS  •  □ ACTIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#d2ecff"))


func _build() -> void:
	_night = bool(Variations.rule("tour.night", false))
	_title_name = "Breachline • Last Light" if _night else "Breachline"
	_base_rows = Variations.rule("map").duplicate()
	_rng.randomize()
	_restore_progress()
	_make_hud()
	_world(_base_rows)
	_show_title()


func _course_name(index: int) -> String:
	return str(NIGHT_NAMES[index] if _night else COURSES[index][0])


func _stage_type(index: int, stage: int) -> String:
	# Last Light's tour emphasizes visual navigation and light collection.
	if _night and index >= 1:
		var variants := ["signal", "circuit", "mixed", "tag", "relay", "return"] if index % 2 == 1 else ["circuit", "signal", "tag", "mixed", "return", "relay"]
		return variants[stage]
	return COURSES[index][3][stage]


func _world(rows: Array) -> void:
	if is_instance_valid(compound):
		remove_child(compound)
		compound.queue_free()
	_bots.clear()
	_beacons.clear()
	_tracers.clear()
	_posts.clear()
	_rows = rows.duplicate()
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	compound = Node3D.new()
	add_child(compound)
	_world_env = Environment.new()
	var sky := Sky.new()
	_horizon = Jewel.new_sky_material(float(Variations.rule("sky.hour", 14.0)))
	sky.sky_material = _horizon
	_world_env.background_mode = Environment.BG_SKY
	_world_env.sky = sky
	_world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var surroundings := WorldEnvironment.new()
	surroundings.environment = _world_env
	compound.add_child(surroundings)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-54, 32, 0)
	compound.add_child(_sun)
	_fill = DirectionalLight3D.new()
	_fill.rotation_degrees = Vector3(-32, -144, 0)
	compound.add_child(_fill)
	_sky_changed("sky.hour", Variations.rule("sky.hour", 14.0))
	var across := str(_rows[0]).length()
	var down := _rows.size()
	_box(Vector3(across * SQUARE, 0.2, down * SQUARE), Vector3(across * SQUARE / 2.0, -0.1, down * SQUARE / 2.0), (COURSE_GROUND[_mission] if _mission >= 0 else Color("#263b56")).lerp(Color("#223155"), 0.55 if _night else 0.0))
	var blocks: Array = [[], [], [], []]
	var trim: Array = [[], [], [], []]
	var tiles: Array = [[], [], [], []]
	var labels: Array[bool] = [false, false, false, false]
	for y in down:
		for x in str(_rows[y]).length():
			var mark: String = str(_rows[y])[x]
			var middle := Vector2(x + 0.5, y + 0.5) * SQUARE
			var zone := (0 if x < across / 2.0 else 1) + (0 if y < down / 2.0 else 2)
			if mark == "#":
				blocks[zone].append(Vector3(middle.x, 1.45, middle.y))
				trim[zone].append(Vector3(middle.x, 2.83, middle.y))
			else:
				if (x + y) % 2 == 0:
					tiles[zone].append(Vector3(middle.x, 0.012, middle.y))
				if mark == "P":
					_start = middle
				elif mark == "B":
					_posts.append(middle)
				if not labels[zone] and x > 2 and y > 2 and x < across - 2 and y < down - 2:
					labels[zone] = true
					_zone_label(middle, zone)
	for zone in 4:
		var tint: Color = PALETTES[zone] if _mission < 0 else PALETTES[zone].lerp(COURSE_GROUND[_mission].lightened(0.18), 0.24)
		_batch_boxes(blocks[zone], Vector3(SQUARE + 0.005, 2.9, SQUARE + 0.005), tint.darkened(0.2 if _night else 0.0))
		_batch_boxes(trim[zone], Vector3(SQUARE + 0.025, 0.15, SQUARE + 0.025), ACCENTS[zone].darkened(0.35), 0.16)
		_batch_boxes(tiles[zone], Vector3(1.65, 0.024, 1.65), PALETTES[zone].darkened(0.4))
	_camera = Camera3D.new()
	_camera.fov = 75.0
	compound.add_child(_camera)
	_camera.make_current()
	_spawn_player()
	Variations.emit_event("world.ready", {"compound": compound})


func _sky_changed(key: String, value: Variant) -> void:
	if key != "sky.hour" or not is_instance_valid(_sun):
		return
	var hour := float(value)
	Jewel.set_sky_hour(_horizon, hour)
	var day := Jewel.daylight(hour)
	_world_env.ambient_light_color = Color("#95b2ed").lerp(Color("#c9d9f6"), day)
	_world_env.ambient_light_energy = lerpf(0.65, 0.85, day)
	_sun.light_color = Color("#8edcf4").lerp(Color("#ffe3ac"), day)
	_sun.light_energy = lerpf(0.45, 0.9, day)
	_fill.light_color = Color("#a7a5f7")
	_fill.light_energy = 0.42


func _batch_boxes(positions: Array, dimensions: Vector3, colour: Color, glow := 0.0) -> void:
	if positions.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	mesh.material = mat
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = positions.size()
	for i in positions.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = multimesh
	compound.add_child(batch)


func _zone_label(pos: Vector2, zone: int) -> void:
	var marker := Label3D.new()
	marker.text = ["A • AQUA", "B • AMBER", "C • VIOLET", "D • BLUE"][zone]
	marker.font_size = 30
	marker.pixel_size = 0.006
	marker.modulate = ACCENTS[zone]
	marker.outline_size = 8
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.position = Vector3(pos.x, 2.38, pos.y)
	compound.add_child(marker)


func _spawn_player() -> void:
	_at = _start
	var longest := -1.0
	var best := 0.0
	for quarter in [0, 1, 2, 3]:
		_yaw = quarter * PI / 2.0
		var run := _reach(_at, _facing(), 60.0)
		if run > longest:
			longest = run
			best = _yaw
	_yaw = best
	_camera.position = Vector3(_at.x, 1.5, _at.y)
	_camera.rotation = Vector3(0, _yaw, 0)


func _robot_piece(parent: Node3D, dimensions: Vector3, pos: Vector3, colour: Color, glow := 0.0) -> void:
	var shape := BoxMesh.new()
	shape.size = dimensions
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	shape.material = mat
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position = pos
	parent.add_child(piece)


func _new_robot(pos: Vector2, index: int) -> Dictionary:
	var robot := Node3D.new()
	var shell := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.41
	body.height = 1.75
	body.radial_segments = 12
	body.rings = 5
	var material := StandardMaterial3D.new()
	material.albedo_color = _tint.bot.lerp(Color("#f6a5c2"), 0.36)
	material.roughness = 0.65
	material.emission_enabled = true
	material.emission = Color("#7a234d")
	material.emission_energy_multiplier = 0.25
	body.material = material
	shell.mesh = body
	robot.add_child(shell)
	_robot_piece(robot, Vector3(0.65, 0.35, 0.15), Vector3(0, 0.28, 0.39), Color("#193452"))
	_robot_piece(robot, Vector3(0.14, 0.15, 0.05), Vector3(-0.16, 0.3, 0.48), Color("#a7fff0"), 1.2)
	_robot_piece(robot, Vector3(0.14, 0.15, 0.05), Vector3(0.16, 0.3, 0.48), Color("#a7fff0"), 1.2)
	_robot_piece(robot, Vector3(0.15, 0.2, 0.15), Vector3(0, 0.89, 0), Color("#ffd479"), 0.5)
	robot.position = Vector3(pos.x, 0.9, pos.y)
	compound.add_child(robot)
	return {"node": robot, "at": pos, "health": int(Variations.rule("bots.health", 100)), "seen": 0.0, "wait": 0.0, "goal": pos, "index": index}


func _fresh_targets() -> void:
	for item in _bots:
		item.node.queue_free()
	for item in _beacons:
		item.node.queue_free()
	_bots.clear()
	_beacons.clear()
	_goal_done = 0
	_choice_groups = 0
	_groups_done.clear()
	_dial = 0
	_signal_mistakes = 0
	_travelled = 0.0
	_route_par = 0.0
	_route_limit = 0.0
	var tag := _stage_kind == "tag" or _stage_kind == "mixed"
	var count := int(Variations.rule("bots.count", 3)) if _mission < 0 else (1 if _mission == 0 else mini(5, 2 + _mission / 2))
	if tag:
		var posts := _posts.duplicate()
		# Prefer posts not already in sight of the initial position.
		var hidden: Array[Vector2] = []
		var visible_posts: Array[Vector2] = []
		for pos in posts:
			if _sees(_start, pos):
				visible_posts.append(pos)
			else:
				hidden.append(pos)
		while _bots.size() < mini(count, posts.size()):
			var pool: Array[Vector2] = hidden if not hidden.is_empty() else visible_posts
			if pool.is_empty():
				break
			var pos: Vector2 = pool.pop_at(_rng.randi_range(0, pool.size() - 1))
			_bots.append(_new_robot(pos, _bots.size()))
	if _mission >= 0 and _stage_kind != "tag":
		var stations: Array[Vector2] = []
		for y in _rows.size():
			for x in str(_rows[y]).length():
				if str(_rows[y])[x] == "L":
					stations.append(Vector2(x + 0.5, y + 0.5) * SQUARE)
		var desired := mini(stations.size(), 4 + (_stage % 2) if _mission == 0 else 6 + _mission / 2 + (_stage % 2))
		if _stage_kind == "mixed":
			desired = mini(desired, 4 + _mission / 2)
		# Beyond practice, station stages are alternate-route puzzles: choose
		# one of two stations per number, not every distant station.
		if _mission > 0 and not tag:
			_choice_groups = mini(4 if _mission >= 4 else 3, stations.size() / 2)
			desired = _choice_groups * 2
		for i in desired:
			var spot: Vector2 = stations.pop_at(_station_rng.randi_range(0, stations.size() - 1))
			var group := i % _choice_groups if _choice_groups > 0 else -1
			_add_station(spot, STATION_NUMBERS[group] if group >= 0 else str(i + 1), group)
		if _stage_kind == "return":
			_add_station(_start, "DOCK")
	_goal_total = _bots.size() + (_choice_groups + (1 if _stage_kind == "return" else 0) if _choice_groups > 0 else _beacons.size())
	if _choice_groups > 0 and _stage_kind in ["relay", "return"]:
		_set_route_par()
	_update_stations()


func _add_station(spot: Vector2, caption: String, group := -1) -> void:
	var ring := _box(Vector3(1.12, 0.09, 1.12), Vector3(spot.x, 0.07, spot.y), STATION_TINT, 0.5)
	var pole := Label3D.new()
	pole.text = "STN " + caption if caption.is_valid_int() else caption
	pole.font_size = 48
	pole.pixel_size = 0.006
	pole.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pole.modulate = STATION_TINT
	pole.outline_size = 5
	pole.position = Vector3(0, 0.72, 0)
	ring.add_child(pole)
	var pattern: Array[int] = []
	if _stage_kind == "signal" and group >= 0:
		for i in (3 if _mission >= 4 else 2):
			pattern.append(_station_rng.randi_range(0, GLYPHS.size() - 1))
	_beacons.append({"node": ring, "at": spot, "index": _beacons.size(), "done": false, "caption": caption, "label": pole, "group": group, "pattern": pattern, "link_step": 0})


func _station_active(index: int) -> bool:
	if _beacons[index].done:
		return false
	if _choice_groups > 0:
		var group: int = _beacons[index].group
		if group < 0: # dock
			return _groups_done.size() == _choice_groups
		if _groups_done.has(group):
			return false
		if _stage_kind in ["circuit", "signal"]:
			return group == _groups_done.size()
		return true
	if _stage_kind == "signal" or (_stage_kind == "return" and index == _beacons.size() - 1):
		for i in index:
			if not _beacons[i].done:
				return false
	return true


func _update_stations() -> void:
	var first := -1
	for i in _beacons.size():
		if not _beacons[i].done:
			first = i
			break
	for i in _beacons.size():
		var b: Dictionary = _beacons[i]
		var active := _station_active(i)
		if _choice_groups > 0:
			# Keep upcoming choices visible in the world and map, but hide
			# the second alternative as soon as its group is collected.
			b.node.visible = not b.done and not _groups_done.has(b.group)
			b.label.modulate = STATION_TINT if active else STATION_IDLE
		else:
			b.node.visible = active
			if not b.done:
				b.label.modulate = STATION_TINT if _stage_kind != "circuit" or i == first else STATION_IDLE
	_update_minimap()


func _collect_station(index: int) -> void:
	var b: Dictionary = _beacons[index]
	if not _station_active(index):
		return
	b.done = true
	if b.group >= 0:
		_groups_done[b.group] = true
	_goal_done += 1
	if _stage_kind == "mixed":
		var before := _health
		_health = mini(int(Variations.rule("player.health", 100)), _health + 18)
		_toast("Station collected • +%d energy" % (_health - before))
	elif _stage_kind == "signal":
		_toast("Station " + b.caption + " connected • follow the next light")
	elif b.group >= 0:
		_toast("Station " + STATION_NUMBERS[b.group] + " collected • alternate now closed")
	else:
		_toast("Dock reached!" if _stage_kind == "return" and index == _beacons.size() - 1 else "Station collected!")
	_signal_near = -1
	_update_stations()
	_check_objective()


func _visit_beacons() -> void:
	_signal_near = -1
	var order := _choice_groups == 0 and (_stage_kind == "circuit" or _stage_kind == "signal")
	for i in _beacons.size():
		var b: Dictionary = _beacons[i]
		if not _station_active(i):
			continue
		if _at.distance_to(b.at) < 0.85:
			if _stage_kind == "signal":
				_signal_near = i
				return
			_collect_station(i)
			break
		if order:
			break


func _cell_dist(from: Vector2i, to: Vector2i) -> int:
	# A short grid distance for the optional puzzle's route-budget estimate.
	var queue: Array[Vector2i] = [from]
	var dist := {from: 0}
	var read := 0
	while read < queue.size():
		var point := queue[read]
		read += 1
		if point == to:
			return int(dist[point])
		for shift in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = point + shift
			if not dist.has(next) and not _wall(next):
				dist[next] = int(dist[point]) + 1
				queue.append(next)
	return 9999


func _set_route_par() -> void:
	# Conservative reference: nearest uncollected station number each time, then
	# back to dock if required. Players can beat this by planning alternatives.
	var picked := {}
	var here := Vector2i((_start / SQUARE).floor())
	var total := 0
	while picked.size() < _choice_groups:
		var best := 9999
		var choice := -1
		for i in _beacons.size():
			var b: Dictionary = _beacons[i]
			if b.group < 0 or picked.has(b.group):
				continue
			var steps := _cell_dist(here, Vector2i((b.at / SQUARE).floor()))
			if steps < best:
				best = steps
				choice = i
		if choice < 0:
			return
		picked[_beacons[choice].group] = true
		here = Vector2i((_beacons[choice].at / SQUARE).floor())
		total += best
	if _stage_kind == "return":
		total += _cell_dist(here, Vector2i((_start / SQUARE).floor()))
	_route_par = maxf(20.0, ceil((total * SQUARE + 4.0) * 1.12))
	_route_limit = ceil(_route_par * (1.6 if _difficulty == 1 else 1.32))


func _account_travel(distance: float) -> void:
	if _route_par <= 0.0:
		return
	_travelled += distance
	if _difficulty > 0 and _travelled > _route_limit and _phase == Phase.LIVE:
		_end_round(false)


func _signal_pattern(b: Dictionary) -> String:
	var result := ""
	for mark in b.pattern:
		result += GLYPHS[int(mark)] + " "
	return result.strip_edges()


func _charge_or_dial() -> void:
	if _phase != Phase.LIVE:
		return
	if _stage_kind == "signal" and _choice_groups > 0:
		_dial = (_dial + 1) % GLYPHS.size()
		return
	_start_reload()


func _link_glyph() -> void:
	# A symbol-matching arcade puzzle, not the quickplay pulse action.
	if _signal_near < 0 or not _station_active(_signal_near) or _at.distance_to(_beacons[_signal_near].at) >= 1.0:
		_toast("Walk to an active numbered station first")
		return
	var b: Dictionary = _beacons[_signal_near]
	if _dial != int(b.pattern[b.link_step]):
		_signal_mistakes += 1
		b.link_step = 0
		_toast("Wrong glyph • restart the code")
		return
	b.link_step += 1
	if b.link_step == b.pattern.size():
		_collect_station(_signal_near)
	else:
		_toast("Glyph matched • match the next one")


func _facing() -> Vector2:
	return Vector2(-sin(_yaw), -cos(_yaw))


func _pulse_line(from: Vector2, to: Vector2) -> void:
	var gap := from.distance_to(to)
	if gap < 0.05:
		return
	var beam := _box(Vector3(0.025, 0.025, gap), Vector3((from.x + to.x) / 2.0, 1.35, (from.y + to.y) / 2.0), _tint.tracer, 0.8)
	beam.rotation.y = atan2(to.x - from.x, to.y - from.y)
	_tracers.append({"node": beam, "left": 0.08})


func _start_reload() -> void:
	if _phase == Phase.LIVE and _reload <= 0.0 and _shots < int(Variations.rule("weapon.magazine", 6)):
		_reload = float(Variations.rule("weapon.reload", 1.4))
		_toast("Charging pulse…")


func _fire() -> void:
	if _phase == Phase.LIVE and _stage_kind == "signal" and _choice_groups > 0:
		_link_glyph()
		return
	if _phase != Phase.LIVE or _reload > 0.0:
		return
	if _shots <= 0:
		_start_reload()
		return
	_shots -= 1
	# Signal stages use the same arcade pulse action to intentionally connect
	# a nearby active beacon; walking onto it is not enough.
	if _stage_kind == "signal" and _signal_near >= 0 and _station_active(_signal_near) and _at.distance_to(_beacons[_signal_near].at) < 1.0:
		_collect_station(_signal_near)
		if _shots <= 0:
			_start_reload()
		return
	var way := _facing()
	var limit := _reach(_at, way, 60.0)
	var struck: Variant = null
	for bot in _bots:
		var along: float = (bot.at - _at).dot(way)
		if along > 0.0 and along < limit and absf((bot.at - _at).cross(way)) < 0.45:
			struck = bot
			limit = along
	_pulse_line(_at + way * 0.6, _at + way * limit)
	Variations.emit_event("shot.fired", {"hit": struck != null})
	if struck != null:
		struck.health -= int(Variations.rule("weapon.harm", 50))
		_toast("Tag!")
		if struck.health <= 0:
			struck.node.queue_free()
			_bots.erase(struck)
			_goal_done += 1
			Variations.emit_event("bot.down", {"left": _bots.size()})
			_toast("Robot tagged out • %d left" % _bots.size())
			_check_objective()
	if _shots <= 0:
		_start_reload()


func _check_objective() -> void:
	if _phase == Phase.LIVE and _goal_done >= _goal_total:
		_end_round(true)


func _think(delta: float) -> void:
	# Friendly arcade opponents use the old gameplay rules; a ready/grace window
	# and comfortable difficulty keep the opening fair.
	if _grace > 0.0:
		return
	var difficulty_adjust: float = [1.7, 1.0, 0.82][_difficulty]
	var practice := _mission == 0
	for bot in _bots:
		var gap: float = bot.at.distance_to(_at)
		if gap < 40.0 and _sees(bot.at, _at):
			bot.seen += delta
			bot.goal = _at
			bot.node.rotation.y = atan2(_at.x - bot.at.x, _at.y - bot.at.y)
			if not practice and bot.seen >= float(Variations.rule("bots.reaction", 0.7)) * difficulty_adjust:
				bot.wait -= delta
				if bot.wait <= 0.0:
					bot.wait = float(Variations.rule("bots.pace", 0.8)) * difficulty_adjust
					var chance := float(Variations.rule("bots.aim", 0.75)) * clampf(1.2 - gap / 30.0, 0.25, 1.0)
					if _difficulty == 0:
						chance *= 0.62
					_pulse_line(bot.at, _at)
					if _rng.randf() < chance:
						_health = maxi(0, _health - int(float(Variations.rule("bots.harm", 34)) * (0.45 if _difficulty == 0 else 1.0)))
						_hurt_time = 1.2
						_hurt.color.a = 0.08 if _reduced_flash else 0.23
						if _health <= 0:
							_end_round(false)
							return
		else:
			bot.seen = 0.0
			bot.wait = 0.0
			if not practice and bot.at.distance_to(bot.goal) > 0.6:
				var heading: Vector2 = (bot.goal - bot.at).normalized()
				var next := _walk(bot.at, heading * float(Variations.rule("bots.speed", 2.2)) * delta)
				if next.distance_to(bot.at) < 0.001:
					bot.goal = bot.at
				bot.at = next
		bot.node.position = Vector3(bot.at.x, 0.9, bot.at.y)

# Menu, progression and safe input lifecycle --------------------------------
func _make_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_hurt = ColorRect.new()
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt.color = Color(0.9, 0.35, 0.38, 0.0)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_hurt)
	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 32)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.offset_left = -24
	cross.offset_top = -24
	cross.offset_right = 24
	cross.offset_bottom = 24
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(cross)
	_summary = _hud_label(Control.PRESET_TOP_WIDE, 27, 18, 14, -18, 52)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_objective = _hud_label(Control.PRESET_TOP_WIDE, 25, 18, 54, -18, 91)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_note = _hud_label(Control.PRESET_BOTTOM_WIDE, 25, 16, -96, -16, -60)
	_hint = _hud_label(Control.PRESET_BOTTOM_WIDE, 20, 12, -48, -12, -8)
	_map = Overview.new()
	_map.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_map.offset_left = -264
	_map.offset_top = 125
	_map.offset_right = -12
	_map.offset_bottom = 300
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_map)
	_map.visible = false
	_touch_actions = HBoxContainer.new()
	_touch_actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_touch_actions.offset_left = -410
	_touch_actions.offset_top = 12
	_touch_actions.offset_right = -12
	_touch_actions.offset_bottom = 58
	_touch_actions.alignment = BoxContainer.ALIGNMENT_END
	_hud.add_child(_touch_actions)
	for data in [["Charge", _charge_or_dial], ["Map", _toggle_map], ["Pause", _pause_game]]:
		var btn := Button.new()
		btn.text = data[0]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(118, 48)
		btn.add_theme_font_size_override("font_size", 22)
		btn.pressed.connect(data[1])
		_touch_actions.add_child(btn)
		if data[0] == "Charge":
			_charge_button = btn
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.014, 0.025, 0.065, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 50
	frame.offset_right = -50
	frame.offset_top = 24
	frame.offset_bottom = -24
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#172843")
	style.border_color = Color("#659abc")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	frame.add_theme_stylebox_override("panel", style)
	_overlay.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	_panel = VBoxContainer.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_theme_constant_override("separation", 12)
	scroll.add_child(_panel)
	_heading = Label.new()
	_heading.add_theme_font_size_override("font_size", 48)
	_heading.add_theme_color_override("font_color", Color("#b7f4e8"))
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_heading)
	_description = Label.new()
	_description.add_theme_font_size_override("font_size", 26)
	_description.add_theme_color_override("font_color", Color("#edf3ff"))
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_description)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_child(_buttons)
	get_window().focus_exited.connect(_lost_focus)


func _hud_label(preset: int, font: int, l: float, t: float, r: float, b: float) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(preset)
	label.offset_left = l
	label.offset_top = t
	label.offset_right = r
	label.offset_bottom = b
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", Color("#f3f8ff"))
	label.add_theme_color_override("font_outline_color", Color("#10223d"))
	label.add_theme_constant_override("outline_size", 5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(label)
	return label


func _open_menu(title: String, description: String, primary: Callable) -> void:
	_reset_input()
	_overlay.visible = true
	_touch_actions.visible = false
	_map.visible = false
	_heading.text = title
	_description.text = description
	_main_action = primary
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()


func _button(title: String, action: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 27)
	b.disabled = not enabled
	b.pressed.connect(func():
		if is_instance_valid(b) and b.is_inside_tree() and not b.disabled:
			action.call())
	_buttons.add_child(b)
	return b


func _controls_text() -> String:
	if _phase != Phase.TITLE and _choice_groups > 0 and _stage_kind == "signal":
		return "WASD / ↑↓: move  •  Q/E or ←→: turn  •  R: glyph  •  Space: match\nTouch: drag left to move, drag right to turn, tap right to match. M: map (zones A–D; stations numbered) • Esc: pause."
	return "WASD / ↑↓: move  •  Q/E or ←→: turn  •  Space: pulse  •  R: charge\nTouch: drag left to move, drag right to turn, tap right to pulse. M: map (zones A–D; stations numbered) • Esc: pause."


func _difficulty_name() -> String:
	return ["Relaxed", "Classic", "Challenge"][_difficulty]


func _show_title() -> void:
	_phase = Phase.TITLE
	var tour_label := ("Start tour • " if _unlocked == 0 and _resume_stage == 0 else "Continue tour • ") + _course_name(_unlocked) + " / stage %d" % (_resume_stage + 1) if _unlocked < COURSES.size() else "Replay tour • all courses unlocked"
	_open_menu(_title_name, "A bright robot arcade. Take a short match or explore eight challenge courses.\n" + _controls_text() + "\n" + _save_text, _continue_tour)
	_button(tour_label, _continue_tour)
	_button("Choose course • %d / %d complete" % [_unlocked, COURSES.size()], _course_menu)
	_button("Quick Play • first to %d" % int(Variations.rule("rounds.to_win", 3)), _quick_play)
	_difficulty_button = _button("Difficulty: " + _difficulty_name(), func():
		_difficulty = (_difficulty + 1) % 3
		_checkpoint("Arcade settings")
		_show_title())
	_button("Flash effects: " + ("reduced" if _reduced_flash else "standard"), func():
		_reduced_flash = not _reduced_flash
		_checkpoint("Arcade settings")
		_show_title())


func _course_menu() -> void:
	_phase = Phase.TITLE
	_open_menu("Challenge tour", "Each course has six bite-size stages. Finish one to unlock the next; optional time records reward replay.\n" + _save_text, _continue_tour)
	for i in COURSES.size():
		var idx := i
		var unlocked := idx <= _unlocked
		var title := "%02d  %s" % [idx + 1, _course_name(idx)]
		if _records.has(str(idx)):
			title += "  •  best " + _format_time(float(_records[str(idx)]))
		if not unlocked:
			title += "  •  locked"
		_button(title, func(): _start_course(idx), unlocked)
	_button("Back", _show_title)


func _continue_tour() -> void:
	_start_course(0 if _unlocked >= COURSES.size() else _unlocked)


func _after_course() -> void:
	if _unlocked >= COURSES.size() and _mission + 1 < COURSES.size():
		_start_course(_mission + 1)
	else:
		_continue_tour()


func _start_course(index: int) -> void:
	if index < 0 or index >= COURSES.size() or index > _unlocked:
		return
	_mission = index
	_attempt = 0
	_stage = _resume_stage if index == _unlocked else 0
	_course_time = _resume_seconds if index == _unlocked else 0.0
	_won = 0
	_lost = 0
	_prepare_round()


func _quick_play() -> void:
	_mission = -1
	_attempt = 0
	_round = 0
	_won = 0
	_lost = 0
	_course_time = 0.0
	_world(_base_rows)
	_prepare_round()


func _prepare_round() -> void:
	_phase = Phase.READY
	_reset_input()
	for entry in _tracers:
		entry.node.queue_free()
	_tracers.clear()
	_hurt_time = 0.0
	_hurt.color.a = 0.0
	_status = ""
	_status_time = 0.0
	_reload = 0.0
	_health = int(Variations.rule("player.health", 100))
	_shots = int(Variations.rule("weapon.magazine", 6))
	_stage_time = 0.0
	_signal_near = -1
	_boundary_time = 0.0
	_grace = 2.2
	if _mission < 0:
		_round += 1
		_stage_kind = "tag"
		_stage_name = "Quick Play • round %d" % _round
	else:
		_round = _stage + 1
		_stage_kind = _stage_type(_mission, _stage)
		_stage_name = "%s • stage %d / %d" % [_course_name(_mission), _stage + 1, STAGES]
		var base_seed := int(Variations.rule("tour.seed", 314159)) + _mission * 137 + _stage * 827 + (90001 if _night else 0)
		_station_rng.seed = base_seed
		_rng.seed = base_seed + _attempt * 104729
		_world(MAPS[int(COURSES[_mission][2])])
	_spawn_player()
	_fresh_targets()
	Variations.emit_event("round.began", {"round": _round})
	_charge_button.text = "Glyph" if _choice_groups > 0 and _stage_kind == "signal" else "Charge"
	var extra := "Approach the active station, then tap right or press Space to connect it. Charge when needed.\n" if _stage_kind == "signal" else ("Glow stations restore energy: choose your route.\n" if _stage_kind == "mixed" else "")
	if _choice_groups > 0:
		extra = "Choose ONE station for each number; its alternate closes. Zones use letters A–D.\n"
		if _stage_kind == "circuit":
			extra += "Follow station numbers in order; choose either active station.\n"
		elif _stage_kind == "signal":
			extra += "At each active station, copy the shown glyph code. Glyph/R cycles; Space or tap right confirms.\n"
		elif _stage_kind == "return":
			extra += "Collect each station number, then return to the dock.\n"
		if _route_par > 0.0:
			extra += ("Try the optional route par. No distance limit in Relaxed.\n" if _difficulty == 0 else "Route budget uses distance only. Plan alternatives, not speed.\n")
	_open_menu(_stage_name, _goal_text() + "\n" + extra + ("Practice area: no incoming pulses.\n" if _mission == 0 else "") + _controls_text() + "\nStart when ready. A short safe window follows.", _begin_live)
	_button("Ready • start", _begin_live)
	_button("Return to menu", _show_title)


func _begin_live() -> void:
	if _phase != Phase.READY:
		return
	_reset_input()
	_phase = Phase.LIVE
	_overlay.visible = false
	_touch_actions.visible = true
	_map.visible = _show_map
	_toast("Get ready • safe for a moment")
	_check_objective()


func _pause_game() -> void:
	if _phase != Phase.LIVE:
		return
	_phase = Phase.PAUSED
	_open_menu("Paused", _stage_name + "\n" + _goal_text() + "\nOnly completed tour stages are saved. Resume or return to the last checkpoint.", _resume_game)
	_button("Resume", _resume_game)
	_button("Return to menu", _show_title)


func _resume_game() -> void:
	if _phase != Phase.PAUSED:
		return
	_reset_input()
	_phase = Phase.LIVE
	_overlay.visible = false
	_touch_actions.visible = true
	_map.visible = _show_map


func _end_round(won: bool) -> void:
	if _phase != Phase.LIVE:
		return
	_phase = Phase.RESULT
	_reset_input()
	_result_won = won
	_result_terminal = false
	if _mission < 0:
		if won:
			_won += 1
		else:
			_lost += 1
		Variations.emit_event("round.ended", {"won": won, "you": _won, "bots": _lost})
		var need := int(Variations.rule("rounds.to_win", 3))
		_result_terminal = _won >= need or _lost >= need
		if _result_terminal:
			Variations.emit_event("match.ended", {"won": _won >= need})
			_open_menu("Match complete", "You %d • Robots %d\n%s" % [_won, _lost, "Well played!" if _won >= need else "Try again when ready."], _quick_play)
			_button("Replay match", _quick_play)
		else:
			_open_menu("Round complete", ("Round to you!" if won else "Round to the robots.") + "\nYou %d • Robots %d" % [_won, _lost], _prepare_round)
			_button("Next round", _prepare_round)
	else:
		if won:
			var stage_key := "%d-%d" % [_mission, _stage]
			var new_best := not _stage_records.has(stage_key) or _stage_time < float(_stage_records[stage_key])
			if new_best:
				_stage_records[stage_key] = _stage_time
			_course_time += _stage_time
			_result_terminal = _stage + 1 >= STAGES
			if _result_terminal:
				var key := str(_mission)
				if not _records.has(key) or _course_time < float(_records[key]):
					_records[key] = _course_time
				if _mission == _unlocked:
					_unlocked = mini(_unlocked + 1, COURSES.size())
					_resume_stage = 0
					_resume_seconds = 0.0
				_checkpoint(_course_name(_mission) + " complete")
			elif _mission == _unlocked:
				_resume_stage = _stage + 1
				_resume_seconds = _course_time
				_checkpoint(_course_name(_mission) + " • stage %d complete" % (_stage + 1))
			elif new_best:
				_checkpoint(_course_name(_mission) + " • stage %d best" % (_stage + 1))
			Variations.emit_event("round.ended", {"won": true, "you": _stage + 1, "bots": 0})
			var next := _after_course if _result_terminal else _next_stage
			var route_result := ("\nRoute %d / par %d • %s" % [roundi(_travelled), roundi(_route_par), "route star!" if _travelled <= _route_par else "finish earned"]) if _route_par > 0.0 else (("\nSignal mistakes: %d" % _signal_mistakes) if _choice_groups > 0 and _stage_kind == "signal" else "")
			_open_menu("Course complete!" if _result_terminal else "Stage complete!", _stage_name + "\nTime " + _format_time(_stage_time) + " • tour " + _format_time(_course_time) + (" • personal best!" if new_best else "") + route_result + "\n" + _save_text, next)
			if _result_terminal:
				_button("Continue tour" if _unlocked < COURSES.size() else ("Next course" if _mission + 1 < COURSES.size() else "Replay tour"), _after_course)
				_button("Choose course", _course_menu)
			else:
				_button("Next stage", _next_stage)
		else:
			Variations.emit_event("round.ended", {"won": false, "you": _stage, "bots": 1})
			var reason := "\nRoute budget used. Choose different station locations or switch to Relaxed." if _route_par > 0.0 and _travelled > _route_limit else ""
			_open_menu("Try this stage again", _stage_name + reason + "\nCompleted stages are retained. Change difficulty from the menu if you prefer.", _retry_stage)
			_button("Retry stage", _retry_stage)
	_button("Return to menu", _show_title)


func _retry_stage() -> void:
	if _phase == Phase.RESULT and not _result_won:
		_attempt += 1
		_prepare_round()


func _next_stage() -> void:
	if _mission >= 0 and _stage + 1 < STAGES and _phase == Phase.RESULT and _result_won:
		_stage += 1
		_attempt = 0
		_prepare_round()


func _format_time(seconds: float) -> String:
	var whole := int(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


func _goal_text() -> String:
	if _choice_groups > 0:
		var numbers: Array[String] = []
		for i in _choice_groups:
			if not _groups_done.has(i):
				numbers.append(STATION_NUMBERS[i])
		var goal := "Choose stations " + " ".join(numbers)
		if _stage_kind in ["circuit", "signal"]:
			goal = ("Link" if _stage_kind == "signal" else "Next") + " station " + (numbers[0] if not numbers.is_empty() else "✓")
		elif _stage_kind == "return" and numbers.is_empty():
			goal = "Return to dock"
		var route := (" • Route %d/%d" % [roundi(_travelled), roundi(_route_par if _difficulty == 0 else _route_limit)]) if _route_par > 0.0 else ""
		return goal + " • %d/%d" % [_goal_done, _goal_total] + route
	if _stage_kind == "tag":
		var sectors: Array[String] = []
		for bot in _bots:
			var zone := (0 if bot.at.x < str(_rows[0]).length() * SQUARE / 2.0 else 1) + (0 if bot.at.y < _rows.size() * SQUARE / 2.0 else 2)
			var label: String = ZONE_LABELS[zone]
			if not sectors.has(label):
				sectors.append(label)
		var hint := " • zones " + ", ".join(sectors) if _mission >= 0 and not sectors.is_empty() else ""
		return "Tag the robots • %d / %d" % [_goal_done, _goal_total] + hint
	if _stage_kind == "relay":
		return "Collect the glow stations • %d / %d" % [_goal_done, _goal_total]
	if _stage_kind == "circuit":
		return "Collect numbered stations in order • %d / %d" % [_goal_done, _goal_total]
	if _stage_kind == "signal":
		return "Connect the active glow signal • %d / %d" % [_goal_done, _goal_total]
	if _stage_kind == "return":
		return ("Return to the dock" if _goal_done == _goal_total - 1 else "Collect stations, then return to the dock") + " • %d / %d" % [_goal_done, _goal_total]
	return "Collect stations and tag robots • %d / %d" % [_goal_done, _goal_total]


func _progress_snapshot() -> Variant:
	if _future_save:
		return _unknown_progress.duplicate(true) if _unknown_progress is Dictionary or _unknown_progress is Array else _unknown_progress
	return {"schema": SAVE_SCHEMA, "unlocked": _unlocked, "resume_stage": _resume_stage, "resume_seconds": _resume_seconds, "records": _records.duplicate(), "stage_records": _stage_records.duplicate(), "difficulty": _difficulty, "reduced_flash": _reduced_flash}


func _valid_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _restore_progress() -> void:
	_save_text = "Progress saves after each completed stage." if Variations.save_slot() > 0 else "Session only • no save slot available."
	var data: Variant = Variations.loaded("breachline.progress", {})
	if not data is Dictionary:
		_future_save = true
		_unknown_progress = data
		_save_text = "Unknown save format • playing without overwriting it."
		return
	if data.is_empty():
		return
	if not _valid_number(data.get("schema")) or int(data.schema) != SAVE_SCHEMA:
		_future_save = true
		_unknown_progress = data.duplicate(true)
		_save_text = "Unknown save format • playing without overwriting it."
		return
	var unlocked: Variant = data.get("unlocked", 0)
	var stage: Variant = data.get("resume_stage", 0)
	var seconds: Variant = data.get("resume_seconds", 0)
	if _valid_number(unlocked):
		_unlocked = clampi(int(unlocked), 0, COURSES.size())
	if _valid_number(stage) and _unlocked < COURSES.size():
		_resume_stage = clampi(int(stage), 0, STAGES - 1)
	if _valid_number(seconds):
		_resume_seconds = clampf(float(seconds), 0.0, 86400.0)
	if data.get("records") is Dictionary:
		for i in COURSES.size():
			var value: Variant = data.records.get(str(i))
			if _valid_number(value) and float(value) >= 0.0 and float(value) <= 86400.0:
				_records[str(i)] = float(value)
	if data.get("stage_records") is Dictionary:
		for i in COURSES.size():
			for stage_index in STAGES:
				var key := "%d-%d" % [i, stage_index]
				var value: Variant = data.stage_records.get(key)
				if _valid_number(value) and float(value) >= 0.0 and float(value) <= 86400.0:
					_stage_records[key] = float(value)
	if _valid_number(data.get("difficulty")):
		_difficulty = clampi(int(data.difficulty), 0, 2)
	_reduced_flash = bool(data.get("reduced_flash", true))


var _save_wait := 0.0
func _checkpoint(label: String) -> void:
	if _future_save or Variations.save_slot() <= 0:
		return
	_save_text = "Saving checkpoint…"
	_save_wait = 2.5
	if not Variations.checkpoint(label):
		_save_text = "Checkpoint not saved • progress remains in this session."
		_save_wait = 0.0


func _on_saved(_label: String) -> void:
	_save_wait = 0.0
	_save_text = "Checkpoint saved."
	if is_instance_valid(_description) and _description.text.contains("Saving checkpoint…"):
		_description.text = _description.text.replace("Saving checkpoint…", _save_text)


func _reset_input() -> void:
	_stick_touch = -1
	_look_touch = -1
	_look_map_start = false
	_stick = Vector2.ZERO
	_blocked_touches = _touch_down.duplicate()
	for key in PRESS_KEYS:
		if Input.is_physical_key_pressed(key):
			_blocked_keys[key] = true
		elif _blocked_keys.has(key):
			_blocked_keys.erase(key)


func _lost_focus() -> void:
	_reset_input()
	_touch_down.clear()
	_blocked_touches.clear()
	if _phase == Phase.LIVE:
		_pause_game()


func _held(key: int) -> bool:
	if _blocked_keys.has(key):
		if not Input.is_physical_key_pressed(key):
			_blocked_keys.erase(key)
		return false
	return Input.is_physical_key_pressed(key)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down[event.index] = true
		else:
			_touch_down.erase(event.index)
			_blocked_touches.erase(event.index)
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if not event.pressed:
			_blocked_keys.erase(key)
			return
		if event.echo or _blocked_keys.has(key):
			return
		if key == KEY_ESCAPE:
			if _phase == Phase.LIVE:
				_pause_game()
			elif _phase == Phase.PAUSED:
				_resume_game()
			elif _phase != Phase.TITLE:
				_show_title()
			get_viewport().set_input_as_handled()
		elif (key == KEY_ENTER or key == KEY_KP_ENTER) and _phase != Phase.LIVE and _main_action.is_valid():
			_blocked_keys[key] = true
			_main_action.call()
			get_viewport().set_input_as_handled()
		elif _phase == Phase.LIVE and key == KEY_M:
			_toggle_map()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _phase != Phase.LIVE:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if _blocked_keys.has(key):
			return
		if key == KEY_SPACE:
			_fire()
		elif key == KEY_R:
			_charge_or_dial()
	elif event is InputEventScreenTouch:
		if _blocked_touches.has(event.index):
			return
		var on_map: bool = _map.visible and _map.get_global_rect().has_point(event.position)
		var left: bool = event.position.x < get_viewport().get_visible_rect().size.x / 2.0 and not on_map
		if event.pressed and _touch_actions.get_global_rect().has_point(event.position):
			return
		if event.pressed and left and _stick_touch == -1:
			_stick_touch = event.index
			_stick_from = event.position
		elif event.pressed and not left and _look_touch == -1:
			_look_touch = event.index
			_look_from = event.position
			_look_map_start = on_map
			_look_at = Time.get_ticks_msec()
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
		elif not event.pressed and event.index == _look_touch:
			_look_touch = -1
			if not _look_map_start and Time.get_ticks_msec() - _look_at < 300 and event.position.distance_to(_look_from) < 18.0:
				_fire()
			_look_map_start = false
	elif event is InputEventScreenDrag:
		if _blocked_touches.has(event.index):
			return
		if event.index == _stick_touch:
			_stick = ((event.position - _stick_from) / 90.0).limit_length(1.0)
		elif event.index == _look_touch:
			_yaw -= event.relative.x * 0.006


func _toggle_map() -> void:
	_show_map = not _show_map
	_map.visible = _show_map and _phase == Phase.LIVE
	_update_minimap()


func _update_minimap() -> void:
	if not is_instance_valid(_map):
		return
	_map.rows = _rows
	_map.point = _at
	_map.yaw = _yaw
	_map.markers = []
	# Keep enough room for the zone legend and numbered-station map.
	_map.offset_left = -470
	_map.offset_bottom = 465
	for i in _beacons.size():
		var b: Dictionary = _beacons[i]
		var active := _station_active(i)
		var visible: bool = active or (_choice_groups > 0 and not b.done and not _groups_done.has(b.group))
		if visible:
			_map.markers.append({"at": b.at, "active": active, "caption": "Dk" if b.caption == "DOCK" else b.caption})
	_map.queue_redraw()


func _toast(message: String) -> void:
	_status = message
	_status_time = 2.0


func _process(delta: float) -> void:
	if not is_instance_valid(compound):
		return
	if _save_wait > 0.0:
		_save_wait -= delta
		if _save_wait <= 0.0:
			_save_text = "Checkpoint not confirmed • progress remains in this session."
			if _description.text.contains("Saving checkpoint…"):
				_description.text = _description.text.replace("Saving checkpoint…", _save_text)
	for tracer in _tracers.duplicate():
		tracer.left -= delta
		if tracer.left <= 0.0:
			tracer.node.queue_free()
			_tracers.erase(tracer)
	_hurt.color.a = maxf(0.0, _hurt.color.a - delta * 0.5)
	_hurt_time = maxf(0.0, _hurt_time - delta)
	_status_time = maxf(0.0, _status_time - delta)
	var charge_text: String = "Glyph " + GLYPHS[_dial] if _choice_groups > 0 and _stage_kind == "signal" else "Charge " + ("recharging" if _reload > 0.0 else str(_shots))
	_summary.text = "Energy %d%s     %s     %s" % [_health, " LOW" if _health <= 34 else "", charge_text, "You %d : %d robots" % [_won, _lost] if _mission < 0 else "Stage %d/%d • %s" % [_stage + 1, STAGES, _format_time(_stage_time)]]
	_objective.text = _goal_text()
	_note.text = "Energy hit • keep moving" if _hurt_time > 0.0 else ("Near signal • tap right / Space to connect" if _signal_near >= 0 else (_status if _status_time > 0.0 else ""))
	if _signal_near >= 0 and _choice_groups > 0:
		var b: Dictionary = _beacons[_signal_near]
		_note.text = "Code " + _signal_pattern(b) + " • Step %d/%d • Glyph %s" % [int(b.link_step) + 1, b.pattern.size(), GLYPHS[_dial]]
		if _status_time > 0.0 and _status.begins_with("Wrong"):
			_note.text += " • wrong, retry"
	_hint.text = "Safe start %.1fs" % _grace if _phase == Phase.LIVE and _grace > 0.0 else ("R/Glyph: cycle  •  Space/right tap: match  •  M: map  •  Esc: pause" if _choice_groups > 0 and _stage_kind == "signal" else "Drag left: move • right: turn/tap  |  WASD / Q E / Space / R / M / Esc")
	for key in _blocked_keys.keys():
		if not Input.is_physical_key_pressed(key):
			_blocked_keys.erase(key)
	if _phase != Phase.LIVE:
		return
	_stage_time += delta
	_grace = maxf(0.0, _grace - delta)
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			_shots = int(Variations.rule("weapon.magazine", 6))
			_toast("Charge ready")
	_yaw += (float(_held(KEY_LEFT) or _held(KEY_Q)) - float(_held(KEY_RIGHT) or _held(KEY_E))) * 2.2 * delta
	var keys := Vector2(float(_held(KEY_D)) - float(_held(KEY_A)), float(_held(KEY_S) or _held(KEY_DOWN)) - float(_held(KEY_W) or _held(KEY_UP)))
	var push := (keys + _stick).limit_length(1.0)
	var forward := _facing()
	var right := Vector2(-forward.y, forward.x)
	var previous := _at
	_at = _walk(_at, (right * push.x - forward * push.y) * float(Variations.rule("player.speed", 4.5)) * delta)
	_account_travel(previous.distance_to(_at))
	if _phase != Phase.LIVE:
		return
	if push.length() > 0.5 and _at.distance_to(previous) < 0.005:
		_boundary_time += delta
		if _boundary_time > 0.35 and _status_time <= 0.0:
			_toast("Boundary • turn or move sideways")
	else:
		_boundary_time = 0.0
	_camera.position = Vector3(_at.x, 1.5, _at.y)
	_camera.rotation = Vector3(0, _yaw, 0)
	if _map.visible:
		_update_minimap()
	_visit_beacons()
	if _phase == Phase.LIVE:
		_think(delta)
