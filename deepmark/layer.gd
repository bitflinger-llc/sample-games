extends Node
## Deepmark: a metroidvania three layers deep (Paper Run, Inkspire, this). It
## writes no movement code. Inkspire made the dash and the climb, and Paper
## Run the double jump, so this layer switches them off at the start and
## lets relics switch them on. The cave is one course on Paper Run's course
## rule, with relics, a beacon, a lever and a door added to the legend, so
## each power opens the way to the next thing.
##
## What is found is saved with the run: relics, the rooms seen, the door.

const Kit := preload("res://layers/paper-run/kit.gd")
const Relic := preload("res://layers/deepmark/relic.gd")
const Cave := preload("res://layers/deepmark/cave.gd")
const MapView := preload("res://layers/deepmark/map.gd")

const POWERS := {"dash": "climber.dash", "climb": "climber.climb", "lift": "hero.double_jump"}
const TELL := {
	"dash": "The dash! {dash} in the air, aimed with the arrows. The gap to the east is no longer too wide.",
	"climb": "The climb! Slide down walls and jump off them. The shaft to the east goes up.",
	"lift": "The lift! Jump again in the air. Now the beacon is in reach.",
}
const ROOM := Vector2(1200, 750)
const SAVE_VERSION := 1

var game: Node
var hero: CharacterBody2D
var found: Array = []
var rooms := {}
var opened: Array = []
var _map: Control
var _loaded: Variant = null
var _fresh := true


func _ready() -> void:
	for power in POWERS:
		Variations.set_rule(POWERS[power], false)
	Variations.set_rule("courses", [Cave.COURSE.duplicate(true)])
	Variations.set_rule("course.legend", Cave.LEGEND.duplicate())
	Variations.set_rule("course.colours", {"ground": "4a3c96", "lip": "c9bfff", "ledge": "3a2f6e", "ledge_lip": "9d8cf0"})
	Variations.set_rule("menu", "single")
	Variations.set_rule("title", "Deepmark")
	Variations.set_rule("camera.height", 820.0)
	Variations.set_rule("ready.extra", "Find the relics: each is a new move. {map} opens the map.")
	Variations.fill_slot("backdrop", _cave)
	Variations.register_item("relic", func() -> Node2D: return Relic.new())
	Variations.register_item("beacon", _beacon)
	Variations.register_item("door", _door)
	Variations.register_item("lever", _lever)
	Variations.save_part("deepmark", _snapshot)
	if Variations.has_save():
		_loaded = Variations.loaded("deepmark", null)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"game.ready":
			game = payload.game
			payload.pad.add_button("map", "Map", KEY_M)
			var layer := CanvasLayer.new()
			layer.layer = 4
			layer.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(layer)
			_map = MapView.new()
			_map.room_size = ROOM
			layer.add_child(_map)
		"world.ready":
			hero = payload.hero
			# A run that starts from nothing starts with nothing found; one
			# carried on from a save gets back what it had.
			if game.ticks == 0:
				found = []
				rooms = {}
				opened = []
			elif _loaded is Dictionary and int(_loaded.get("version", 0)) == SAVE_VERSION:
				found = []
				for power in _loaded.get("found", []):
					if POWERS.has(power) and not power in found:
						found.append(power)
				rooms = {}
				for room in _loaded.get("rooms", []):
					rooms[str(room)] = true
				opened = []
				for id in _loaded.get("opened", []):
					opened.append(str(id))
			_loaded = null
			for power in POWERS:
				Variations.set_rule(POWERS[power], power in found)
			var course: Node2D = payload.course
			for node in course.get_children():
				if node.is_in_group("relic") and node.power in found:
					node.queue_free()
				if node.is_in_group("door") and str(node.get_meta("arg", "")) in opened:
					node.queue_free()
			_map.cave = course.bounds
			_map.marks = []
			for node in course.get_children():
				if node.is_in_group("relic"):
					_map.marks.append({"at": node.position, "kind": "relic", "power": node.power})
				elif node.is_in_group("goal"):
					_map.marks.append({"at": node.position, "kind": "beacon", "power": ""})
				elif node.is_in_group("checkpoint"):
					_map.marks.append({"at": node.position, "kind": "checkpoint", "power": ""})
			_goal()
		"relic.found":
			var power := str(payload.power)
			if POWERS.has(power) and not power in found:
				found.append(power)
				Variations.set_rule(POWERS[power], true)
			Variations.emit_event("hud.message", {"text": game._words(TELL.get(power, "")), "seconds": 7.0})
			_goal()
			game.save_now("Found the %s" % power)


## What the top bar says to do next.
func _goal() -> void:
	var left := []
	for power in POWERS:
		if not power in found:
			left.append(power)
	var goal := "Find the relics (%d of 3), then light the beacon" % found.size()
	if left.is_empty():
		goal = "Light the beacon, high in the east"
	if game and game.course and "data" in game.course:
		game.course.data["goal"] = goal
		game._show_status()
	if _map:
		_map.found = found
		_map.queue_redraw()


func _process(_delta: float) -> void:
	if hero == null or not is_instance_valid(hero) or _map == null:
		return
	var key := "%d,%d" % [int(hero.position.x / ROOM.x), int(hero.position.y / ROOM.y)]
	if not rooms.has(key):
		rooms[key] = true
	_map.rooms = rooms
	_map.hero_at = hero.position
	if game.state == "play" and game.pad.take("map"):
		_show_map(true)


func _show_map(show: bool) -> void:
	_map.open = show
	_map.queue_redraw()
	if show:
		game.state = "map"
		get_tree().paused = true
		game.pad.clear()
		_map.set_meta("opened", Time.get_ticks_msec())
	else:
		game.state = "play"
		get_tree().paused = false
		game.pad.clear()


func _input(event: InputEvent) -> void:
	if game == null or game.state != "map":
		return
	if Time.get_ticks_msec() - int(_map.get_meta("opened", 0)) < 250:
		return
	var close: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventScreenTouch and event.pressed)
	if close:
		get_viewport().set_input_as_handled()
		_show_map(false)


func map_open() -> bool:
	return _map != null and _map.open


func _snapshot() -> Variant:
	var list := []
	for room in rooms:
		list.append(room)
	return {"version": SAVE_VERSION, "found": found.duplicate(), "rooms": list, "opened": opened.duplicate()}


# --- Items -------------------------------------------------------------------

## The goal: it lights when touched and ends the run.
func _beacon() -> Node2D:
	var beacon := Node2D.new()
	beacon.add_to_group("goal")
	beacon.add_child(Kit.shape(Kit.rect_points(Vector2(14, 70)), Color("c9bfff"), Vector2(-7, -70)))
	var flame := Kit.shape(PackedVector2Array([Vector2(0, -120), Vector2(22, -78), Vector2(0, -66), Vector2(-22, -78)]), Color("3a2f6e"))
	beacon.add_child(flame)
	var touch := Kit.trigger(Vector2(60, 120), func(_hero: Node) -> void:
		if flame.color != Jewel.AQUA:
			flame.color = Jewel.AQUA
			Variations.emit_event("beacon.lit", {})
			Variations.emit_event("course.done", {}))
	touch.position = Vector2(0, -60)
	beacon.add_child(touch)
	return beacon


## A tile of rock that a lever takes away. Its `arg` names its lever.
func _door() -> Node2D:
	var door := StaticBody2D.new()
	door.add_to_group("door")
	door.add_child(Kit.shape(Kit.rect_points(Vector2(50, 50)), Color("2c2447"), Vector2(-25, -50)))
	door.add_child(Kit.shape(Kit.rect_points(Vector2(40, 6)), Color("c9bfff", 0.5), Vector2(-20, -28)))
	var box := RectangleShape2D.new()
	box.size = Vector2(50, 50)
	var collider := CollisionShape2D.new()
	collider.shape = box
	collider.position = Vector2(0, -25)
	door.add_child(collider)
	return door


## A lever. Stand by it and press down: the doors with its name open.
func _lever() -> Node2D:
	var lever := Node2D.new()
	lever.add_to_group("lever")
	lever.add_child(Kit.shape(Kit.rect_points(Vector2(30, 10)), Color("2c2447"), Vector2(-15, -10)))
	var arm := Kit.shape(Kit.rect_points(Vector2(6, 40)), Color("c9bfff"), Vector2(-3, -48))
	arm.rotation = -0.5
	lever.add_child(arm)
	var near := [null]
	var touch := Kit.trigger(Vector2(90, 80), func(body: Node) -> void: near[0] = body)
	touch.body_exited.connect(func(body: Node) -> void:
		if body == near[0]:
			near[0] = null)
	touch.position = Vector2(0, -40)
	lever.add_child(touch)
	var watch := Timer.new()
	watch.wait_time = 0.05
	watch.autostart = true
	watch.timeout.connect(func() -> void:
		var body: Node = near[0]
		var id := str(lever.get_meta("arg", ""))
		if body == null or id in opened or body.pad == null or body.pad.y < 0.5:
			return
		arm.rotation = 0.5
		opened.append(id)
		for door in get_tree().get_nodes_in_group("door"):
			if str(door.get_meta("arg", "")) == id:
				door.queue_free()
		Variations.emit_event("hud.message", {"text": "The way down is open.", "seconds": 3.0})
		game.save_now("Opened a way down"))
	lever.add_child(watch)
	return lever


## The backdrop slot, filled with a dark wall so the paper hills are gone.
func _cave() -> Node2D:
	var cave := Node2D.new()
	cave.add_child(Kit.shape(Kit.rect_points(Vector2(4000, 2000)), Color("211b33"), Vector2(-1000, -600)))
	for i in 14:
		cave.add_child(Kit.shape(Kit.rect_points(Vector2(60 + (i * 37) % 90, 300 + (i * 53) % 260)), Color("2c2447"), Vector2(i * 110 - 60, -40)))
	return cave
