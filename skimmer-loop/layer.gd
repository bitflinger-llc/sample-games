extends Node
## Skimmer Loop: hover-craft races round a short glowing loop, for two to
## eight players online, or you against bots. Races are a few laps, about a
## minute, and the next one starts by itself.
##
## Online, each device drives its own skimmer and tells the others where it
## is; the host (the lowest seat) starts each race, counts down and keeps the
## finish order. room.gd is where all of that is sent and heard. Alone in a
## room, or offline, the host's device fills the grid with bots.

const Track := preload("res://layers/skimmer-loop/track.gd")
const Craft := preload("res://layers/skimmer-loop/craft.gd")
const Room := preload("res://layers/skimmer-loop/room.gd")
const Hud := preload("res://layers/skimmer-loop/hud.gd")

const COLOURS := [Color("e3386b"), Color("2f6bea"), Color("f6b93b"), Color("12a87e"), Color("2ee6c5"), Color("7b4fe0"), Color("f0ecfa"), Color("ff8a3d")]
const BOT_NAMES := ["Bolt", "Comet", "Pebble", "Zip", "Wisp", "Nova", "Dash"]
const BOT_IDS := 100          # bots are 100, 101, ...; seats are 0 to 7
const SEND_EVERY := 1.0 / 12.0
const RACE_EVERY := 0.5

var longest := 150.0          # a race ends after this many seconds whatever happens
var after_winner := 25.0      # ...or this long after the winner finishes

var world: Node3D
var room: Node
var hud: CanvasLayer
var camera: Camera3D
var me: Node3D
var crafts := {}              # id -> Craft: seats, bots, and the practice echo
var names := {}               # id -> name
var race := {"round": 0, "phase": "wait", "clock": 2.0, "laps": 4, "racers": [], "order": [], "times": []}
var autopilot := false        # drives your skimmer for you: tests, and a demo
var menu_open := false

var _me_id := 0
var _send_in := 0.0
var _race_in := 0.0
var _touches := {}            # touch index -> x
var _mouse_x := -1.0
var _bot_pace := {}
var _go_shown := 0.0
var _finished_sent := -1


func _ready() -> void:
	# Laps in a race.
	Variations.set_rule("loop.laps", 4)
	# Top speed on the track, metres a second. Off the track is half that.
	Variations.set_rule("loop.speed", 26.0)
	# How many bots race you when nobody else is in the room.
	Variations.set_rule("loop.bots", 3)
	# The hour the shared jewel sky shows.
	Variations.set_rule("sky.hour", 17.0)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


# --- The world ---------------------------------------------------------------

func _build() -> void:
	world = Node3D.new()
	add_child(world)
	var hour := float(Variations.rule("sky.hour", 17.0))
	var light: Dictionary = Jewel.light(hour)
	var environment := Environment.new()
	var heavens := Sky.new()
	heavens.sky_material = Jewel.new_sky_material(hour)
	environment.background_mode = Environment.BG_SKY
	environment.sky = heavens
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = light.ambient
	environment.ambient_light_energy = 1.8
	environment.fog_enabled = true
	environment.fog_light_color = Color(light.ambient).darkened(0.3)
	environment.fog_density = 0.006
	var surroundings := WorldEnvironment.new()
	surroundings.environment = environment
	world.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_color = light.sun
	sun.light_energy = float(light.sun_energy) * 2.2
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, -150, 0)
	fill.light_color = light.fill
	fill.light_energy = 0.5
	world.add_child(fill)
	_lay_track()
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 400.0
	world.add_child(camera)
	hud = Hud.new()
	add_child(hud)
	hud.emote_picked.connect(_emote)
	hud.report_picked.connect(func(seat: int, reason: String) -> void: room.report(seat, reason))
	hud.block_picked.connect(func(seat: int) -> void:
		room.block(seat)
		hud.say("Blocked. You won't be matched with them again."))
	hud.menu_changed.connect(func(open: bool) -> void: menu_open = open)
	me = _add_craft(0, "", false)
	me.put(Track.grid(0), Track.heading_at(Track.nearest(Track.grid(0))))
	race.laps = int(Variations.rule("loop.laps", 4))
	room = Room.new()
	add_child(room)
	room.started.connect(_on_started)
	room.person_in.connect(_on_person_in)
	room.person_out.connect(_on_person_out)
	room.craft_heard.connect(_on_craft_heard)
	room.race_heard.connect(_on_race_heard)
	room.finish_heard.connect(_on_finish_heard)
	room.emote_heard.connect(_on_emote_heard)
	room.closed.connect(_on_closed)
	if not room.open():
		hud.say("Racing the bots")
	hud.note.text = "Hold the left or right side to steer. Arrow keys or A and D work too"
	Variations.emit_event("world.ready", {"game": self, "world": world, "environment": environment, "sky": heavens.sky_material, "sun": sun, "fill": fill})


func _lay_track() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(300, 240)
	world.add_child(_mesh(ground, Color("4b3a8c"), Vector3(0, -0.02, 0)))
	# The road and its kerbs are three ribbons, one mesh each: light for phones.
	world.add_child(_ribbon(-Track.HALF_WIDTH, Track.HALF_WIDTH, 0.02, func(_i: int) -> Color: return Color("2b2250")))
	for side in [-1.0, 1.0]:
		var inner: float = side * Track.HALF_WIDTH
		world.add_child(_ribbon(minf(inner, inner + side * 0.9), maxf(inner, inner + side * 0.9), 0.05, func(i: int) -> Color:
			return Jewel.RUBY if (i / 2) % 2 == 0 else Jewel.PEARL, 0.4))
	world.add_child(_ribbon(-0.15, 0.15, 0.04, func(i: int) -> Color:
		return Jewel.AMETHYST if i % 4 < 2 else Color("241c3d"), 0.8))
	# The start line, under a glowing gantry.
	for i in 14:
		var tile := BoxMesh.new()
		tile.size = Vector3(1.0, 0.04, 1.0)
		var at := Track.point(0.0, -6.5 + i)
		var square := _mesh(tile, Jewel.PEARL if i % 2 == 0 else Jewel.INK, at + Vector3(0, 0.06, 0))
		square.rotation.y = Track.heading_at(0.0)
		world.add_child(square)
	for side in [-1.0, 1.0]:
		var post := BoxMesh.new()
		post.size = Vector3(0.6, 7.0, 0.6)
		world.add_child(_mesh(post, Color("8a7fb8"), Track.point(0.0, side * (Track.HALF_WIDTH + 1.5)) + Vector3(0, 3.5, 0)))
	var bar := BoxMesh.new()
	bar.size = Vector3(Track.HALF_WIDTH * 2.0 + 3.6, 1.0, 0.8)
	var gantry := _mesh(bar, Jewel.AQUA, Track.point(0.0) + Vector3(0, 7.2, 0), 1.5)
	gantry.rotation.y = Track.heading_at(0.0)
	world.add_child(gantry)
	# Boost pads: glowing arrows on the road.
	for t in Track.PADS:
		var arrow := PrismMesh.new()
		arrow.size = Vector3(3.0, 2.6, 0.1)
		var pad := _mesh(arrow, Jewel.AQUA, Track.point(t) + Vector3(0, 0.08, 0), 2.0)
		pad.rotation = Vector3(-PI / 2.0, Track.heading_at(t), 0)
		world.add_child(pad)
	# Crystals round about, a few in the middle.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var jewels := [Jewel.AMETHYST, Jewel.AQUA, Jewel.SAPPHIRE, Jewel.RUBY, Jewel.CITRINE, Jewel.EMERALD]
	for i in 22:
		var t := float(i) / 22.0 + rng.randf() * 0.02
		var out := (Track.HALF_WIDTH + 6.0 + rng.randf() * 18.0) * (1.0 if i % 3 != 0 else -1.0)
		var at := Track.point(t, out)
		if Track.off_centre(at) < Track.HALF_WIDTH + 4.0:
			continue
		var shard := CylinderMesh.new()
		shard.top_radius = 0.0
		shard.bottom_radius = 0.8 + rng.randf() * 1.2
		shard.height = 3.0 + rng.randf() * 7.0
		shard.radial_segments = 5
		shard.rings = 1
		var crystal := _mesh(shard, jewels[i % jewels.size()], at + Vector3(0, shard.height / 2.0 - 0.3, 0), 0.6)
		crystal.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		world.add_child(crystal)


func _mesh(shape: Mesh, colour: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.position = at
	return node


## A flat band round the whole loop from `from` to `to` metres off the centre.
func _ribbon(from: float, to: float, height: float, colour_of: Callable, glow := 0.0) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Track.SAMPLES:
		var t0 := float(i) / Track.SAMPLES
		var t1 := float(i + 1) / Track.SAMPLES
		var a := Track.point(t0, from)
		var b := Track.point(t0, to)
		var c := Track.point(t1, from)
		var d := Track.point(t1, to)
		var colour: Color = colour_of.call(i)
		for corner in [a, c, b, b, c, d]:
			tool.set_color(colour)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner + Vector3(0, height, 0))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		material.emission_enabled = true
		material.emission_energy_multiplier = glow
		material.emission = Color(0.3, 0.2, 0.5)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	return node


# --- Who's racing ------------------------------------------------------------

func _add_craft(id: int, tag: String, ghost: bool) -> Node3D:
	if crafts.has(id):
		return crafts[id]
	var colour: Color = COLOURS[(id - BOT_IDS + 1) % COLOURS.size()] if id >= BOT_IDS else COLOURS[id % COLOURS.size()]
	var craft := Craft.new(colour, tag, ghost)
	world.add_child(craft)
	crafts[id] = craft
	return craft


func _drop_craft(id: int) -> void:
	if crafts.has(id) and crafts[id] != me:
		crafts[id].queue_free()
		crafts.erase(id)


func _people() -> Array:
	if room.inside:
		return room.people()
	return [{"seat": _me_id, "name": "You", "avatar": 0, "me": true}]


func am_host() -> bool:
	return not room.inside or room.host() == _me_id


func _on_started() -> void:
	# Your skimmer takes your seat's number and colour.
	var seat: int = room.seat()
	if seat != _me_id:
		crafts.erase(_me_id)
		_me_id = seat
		crafts[seat] = me
	for person: Dictionary in _people():
		names[person.seat] = person.name
	hud.set_people(_people())
	if room.practice():
		hud.say("Practice: your echo copies you, and bots race you")
	else:
		hud.say("You're in seat %d. %d here" % [seat + 1, _people().size()])
	race.phase = "wait"
	race.clock = 1.5


func _on_person_in(seat: int, who: String, _avatar: int) -> void:
	if seat == room.echo_seat():
		_add_craft(seat, "", true)
		return
	names[seat] = who
	var craft := _add_craft(seat, who, false)
	craft.put(Track.grid(7), Track.heading_at(Track.nearest(Track.grid(7))))
	hud.set_people(_people())
	hud.say("%s is here" % who)
	if am_host():
		room.send_race(race)


func _on_person_out(seat: int) -> void:
	_drop_craft(seat)
	hud.set_people(_people())
	if names.has(seat):
		hud.say("%s left" % names[seat])


func _on_closed(why: String) -> void:
	for id in crafts.keys():
		if id < BOT_IDS and crafts[id] != me:
			_drop_craft(id)
	hud.set_people(_people())
	var words := {"match_over": "The match is over", "removed": "The host took you out of the room", "room_full": "That room is full"}
	hud.say("%s. Racing the bots now" % words.get(why, "The room closed"))
	if race.phase == "go" or race.phase == "count":
		race.phase = "done"
		race.clock = 3.0


func _on_craft_heard(seat: int, at: Vector3, heading: float, speed: float, lap: int) -> void:
	if seat == _me_id:
		return
	var craft: Node3D = crafts.get(seat)
	if craft == null:
		craft = _add_craft(seat, "", true) if seat == room.echo_seat() else _add_craft(seat, names.get(seat, "Racer"), false)
	craft.heard(at, heading, speed, lap)


func _on_emote_heard(seat: int, id: int) -> void:
	var words: String = Hud.WORDS[id]
	if crafts.has(seat):
		crafts[seat].say(words)
	var who: String = "Your echo" if seat == room.echo_seat() else names.get(seat, "Someone")
	hud.say("%s: %s" % [who, words])


func _emote(id: int) -> void:
	if room.emote(id):
		me.say(Hud.WORDS[id])


# --- The race ----------------------------------------------------------------

## The host starts a race: everyone here on the grid, bots if you're alone.
func _new_round() -> void:
	race.round += 1
	race.phase = "count"
	race.clock = 3.0
	race.laps = int(Variations.rule("loop.laps", 4))
	race.order = []
	race.times = []
	var racers := []
	for person: Dictionary in _people():
		racers.append(person.seat)
	racers.sort()
	for id in crafts.keys():
		if id >= BOT_IDS:
			_drop_craft(id)
	if racers.size() == 1:
		for i in clampi(int(Variations.rule("loop.bots", 3)), 0, 7):
			racers.append(BOT_IDS + i)
			names[BOT_IDS + i] = BOT_NAMES[i]
			_add_craft(BOT_IDS + i, BOT_NAMES[i], false)
			_bot_pace[BOT_IDS + i] = 0.8 + 0.05 * i + randf() * 0.04
	race.racers = racers
	for i in racers.size():
		if crafts.has(racers[i]) and (racers[i] >= BOT_IDS or racers[i] == _me_id):
			crafts[racers[i]].put(Track.grid(i), Track.heading_at(Track.nearest(Track.grid(i))))
	room.send_race(race)
	_race_in = RACE_EVERY


func _on_race_heard(from: int, heard: Dictionary) -> void:
	if from != room.host() or from == _me_id:
		return
	var fresh: bool = heard.round != race.round
	race = heard
	if fresh:
		for id in crafts.keys():
			if id >= BOT_IDS:
				_drop_craft(id)
		var slot: int = race.racers.find(_me_id)
		var spot := Track.grid(slot if slot >= 0 else 7)
		me.put(spot, Track.heading_at(Track.nearest(spot)))
		if slot < 0:
			hud.say("You're in the next race. Warm up for now!")


func _on_finish_heard(from: int, round_number: int, seconds: float) -> void:
	if am_host() and round_number == race.round:
		_record(from, seconds)


func _record(id: int, seconds: float) -> void:
	if race.phase != "go" or not id in race.racers or id in race.order:
		return
	race.order.append(id)
	race.times.append(seconds)
	if id == _me_id:
		Variations.emit_event("race.finished", {"place": race.order.size(), "seconds": seconds})
	room.send_race(race)


func _still_here(id: int) -> bool:
	return id == _me_id or crafts.has(id)


func _run_race(delta: float) -> void:
	match race.phase:
		"wait":
			race.clock -= delta
			if race.clock <= 0.0 and am_host():
				_new_round()
		"count":
			race.clock -= delta
			if race.clock <= 0.0 and am_host():
				race.phase = "go"
				race.clock = 0.0
				room.send_race(race)
		"go":
			race.clock += delta
			if am_host():
				var waiting := 0
				for id in race.racers:
					if not id in race.order and _still_here(id):
						waiting += 1
				var first: float = race.times[0] if not race.times.is_empty() else INF
				if waiting == 0 or race.clock > longest or race.clock > first + after_winner:
					race.phase = "done"
					race.clock = 7.0
					room.send_race(race)
		"done":
			race.clock -= delta
			if race.clock <= 0.0 and am_host():
				_new_round()
	if am_host() and room.inside:
		_race_in -= delta
		if _race_in <= 0.0:
			_race_in = RACE_EVERY
			room.send_race(race)


func _process(delta: float) -> void:
	if world == null:
		return
	var was: String = race.phase
	_run_race(delta)
	if was == "count" and race.phase == "go":
		_go_shown = 1.0
	var others: Array = crafts.values()
	var top := float(Variations.rule("loop.speed", 26.0))
	# Your skimmer.
	var steer := _steer_input()
	var racing: bool = race.phase == "go" or (race.phase != "count" and not _me_id in race.racers)
	var brake := 1.0 if not racing or menu_open else _brake_input()
	if autopilot or (me.finished and race.phase == "go"):
		steer = _bot_steer(me, 0.0)
	var lapped: bool = me.drive(delta, steer, 0.0 if brake > 0.0 else 1.0, brake, top, others)
	if lapped and race.phase == "go" and _me_id in race.racers and me.lap >= race.laps and _finished_sent != race.round:
		_finished_sent = race.round
		me.finished = true
		if am_host():
			_record(_me_id, race.clock)
		else:
			room.send_finish(race.round, race.clock)
			Variations.emit_event("race.finished", {"place": race.order.size() + 1, "seconds": race.clock})
	# Bots, on the host's device only.
	for id in crafts.keys():
		var craft: Node3D = crafts[id]
		if id >= BOT_IDS:
			var go: bool = race.phase == "go" or race.phase == "done"
			var bot_lapped: bool = craft.drive(delta, _bot_steer(craft, 2.5 * sin(id)), 1.0 if go else 0.0, 0.0 if go else 1.0, top * float(_bot_pace.get(id, 0.85)), others)
			if bot_lapped and craft.lap >= race.laps and race.phase == "go":
				_record(id, race.clock)
		elif craft != me:
			craft.follow(delta)
	# Tell the others where you are.
	if room.inside:
		_send_in -= delta
		if _send_in <= 0.0:
			_send_in = SEND_EVERY
			room.send_craft(me.position, me.heading, me.speed, me.lap)
	_follow_camera(delta)
	_show_board(delta)


func _bot_steer(craft: Node3D, lane: float) -> float:
	var aim := Track.point(Track.nearest(craft.position) + 0.035, lane)
	var to := aim - craft.position
	var want := atan2(-to.x, -to.z)
	return clampf(-wrapf(want - craft.heading, -PI, PI) * 2.5, -1.0, 1.0)


func _steer_input() -> float:
	var steer := 0.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		steer -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		steer += 1.0
	var width := get_viewport().get_visible_rect().size.x
	var left := false
	var right := false
	var xs: Array = _touches.values()
	if _mouse_x >= 0.0:
		xs.append(_mouse_x)
	for x: float in xs:
		if x < width * 0.4:
			left = true
		elif x > width * 0.6:
			right = true
	hud.show_steer(left, right)
	if left and not right:
		steer -= 1.0
	elif right and not left:
		steer += 1.0
	return clampf(steer, -1.0, 1.0)


func _brake_input() -> float:
	var thumbs := _touches.size() >= 2
	return 1.0 if thumbs or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S) else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if hud == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			hud.show_menu(not menu_open)
		elif event.keycode >= KEY_1 and event.keycode <= KEY_8:
			_emote(event.keycode - KEY_1)
	if menu_open:
		_touches.clear()
		_mouse_x = -1.0
		return
	# The strip along the top holds the Menu button: touches there don't steer.
	if event is InputEventScreenTouch:
		if event.pressed and event.position.y > 90.0:
			_touches[event.index] = event.position.x
		else:
			_touches.erase(event.index)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_touches[event.index] = event.position.x
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_x = event.position.x if event.pressed and event.position.y > 90.0 else -1.0
	elif event is InputEventMouseMotion and _mouse_x >= 0.0:
		_mouse_x = event.position.x


func _follow_camera(delta: float) -> void:
	# Upright phones see a wider strip of the loop, not a taller one.
	var screen := get_viewport().get_visible_rect().size
	camera.keep_aspect = Camera3D.KEEP_WIDTH if screen.y > screen.x else Camera3D.KEEP_HEIGHT
	camera.fov = 88.0 if screen.y > screen.x else 68.0
	var behind: Vector3 = me.position - me.forward() * 7.5 + Vector3(0, 4.8, 0)
	camera.position = behind if camera.position == Vector3.ZERO else camera.position.lerp(behind, 1.0 - exp(-6.0 * delta))
	camera.look_at(me.position + me.forward() * 9.0, Vector3.UP)


# --- The board ---------------------------------------------------------------

## Where everyone is, as laps and a bit: finishers first, in order.
func standings() -> Array:
	var ranked: Array = race.racers.filter(func(id: int) -> bool: return _still_here(id) and not id in race.order)
	ranked.sort_custom(func(a: int, b: int) -> bool: return _progress(a) > _progress(b))
	return race.order + ranked


func _progress(id: int) -> float:
	var craft: Node3D = crafts.get(id)
	if craft == null:
		return -1.0
	var t: float = Track.nearest(craft.position)
	if t > 0.75 and not craft.halfway:
		t -= 1.0
	return craft.lap + t


func _show_board(delta: float) -> void:
	var place: int = standings().find(_me_id) + 1
	var racing: bool = _me_id in race.racers
	match race.phase:
		"wait":
			hud.board.text = "Getting ready"
			hud.big.text = ""
		"count":
			hud.board.text = "%d laps   %d racing" % [race.laps, race.racers.size()]
			hud.big.add_theme_font_size_override("font_size", 120)
			hud.big.text = str(ceili(race.clock))
		"go":
			if not racing:
				hud.board.text = "Warming up   %s" % _time(race.clock)
			elif me.finished:
				hud.board.text = "Finished %s   %s" % [_ordinal(place), _time(race.clock)]
			else:
				hud.board.text = "Lap %d of %d   %s   %s of %d" % [mini(me.lap + 1, race.laps), race.laps, _time(race.clock), _ordinal(place), race.racers.size()]
			_go_shown -= delta
			hud.big.text = "GO!" if _go_shown > 0.0 else ""
		"done":
			hud.board.text = "Next race in %d" % ceili(race.clock)
			var lines := []
			for i in race.order.size():
				lines.append("%s  %s  %s" % [_ordinal(i + 1), "You" if race.order[i] == _me_id else names.get(race.order[i], "Racer"), _time(race.times[i])])
			hud.big.add_theme_font_size_override("font_size", 40)
			hud.big.text = "\n".join(lines) if not lines.is_empty() else "Nobody finished"
	if race.phase == "go" and race.clock > 6.0:
		hud.note.text = ""


func _time(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


func _ordinal(place: int) -> String:
	if place <= 0:
		return "-"
	return ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th"][mini(place, 8) - 1]
