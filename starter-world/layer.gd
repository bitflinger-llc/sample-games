extends Node
## Starter World: the root every other game is built on. A small open world
## with a character, a camera, things to collect and a sky that follows the
## clock. It is deliberately plain. Everything it does goes through the same
## `Variations` API a child layer gets.

const Kit := preload("res://layers/starter-world/kit.gd")
const Player := preload("res://layers/starter-world/player.gd")
const Hud := preload("res://layers/starter-world/hud.gd")

var world: Node3D
var hud: CanvasLayer
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _sky: ShaderMaterial
var _env: Environment
var _collected := 0
var _goal := 0


func _ready() -> void:
	Variations.set_rule("player.speed", 7.0)
	Variations.set_rule("player.jump_height", 2.6)
	Variations.set_rule("player.double_jump", true)
	Variations.set_rule("world.gravity", 24.0)
	Variations.set_rule("world.fall_limit", -40.0)
	Variations.set_rule("sky.time", 14.0)
	Variations.fill_slot("player", func() -> Node3D: return Player.new())
	Variations.register_item("coin", _coin)
	Variations.register_zone("meadow", _meadow)
	Variations.event.connect(_on_event)
	Variations.rule_changed.connect(func(key: String, _value: Variant) -> void:
		if key == "sky.time" and _sun != null:
			_apply_sky())


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"start":
			_build()
		"collected":
			if payload.get("item") == "coin":
				_collected += 1
				hud.set_count(_collected, _goal)
				if _collected == _goal:
					Variations.emit_event("hud.message", {"text": "You found them all"})
		"hud.message":
			hud.say(payload.get("text", ""))


## Runs once every layer has had its say.
func _build() -> void:
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	_light()
	for zone_name in Variations.zones():
		var zone: Node3D = Variations.zones()[zone_name].build.call()
		zone.name = zone_name
		world.add_child(zone)
	var player: Node3D = Variations.slot("player").build.call()
	world.add_child(player)
	# Whoever the player is, they carry a soft light, so the ground they
	# stand on is never lost in the dark.
	var carried := Jewel.new_lamp_light(Jewel.PEARL, 13.0, 1.1)
	carried.position = Vector3(0, 3.0, 0)
	player.add_child(carried)
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	_goal = get_tree().get_nodes_in_group("coin").size()
	hud.set_count(0, _goal)
	Variations.emit_event("world.ready", {"world": world, "player": player})


func _light() -> void:
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 120.0
	world.add_child(_sun)
	_fill = DirectionalLight3D.new()
	world.add_child(_fill)
	_sky = Jewel.new_sky_material(Variations.rule("sky.time", 14.0))
	var sky := Sky.new()
	sky.sky_material = _sky
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var holder := WorldEnvironment.new()
	holder.environment = _env
	world.add_child(holder)
	_apply_sky()


func _apply_sky() -> void:
	var hour: float = Variations.rule("sky.time", 14.0)
	var light := Jewel.light(hour)
	_sun.rotation = Vector3(-lerpf(0.9, 1.1, Jewel.daylight(hour)), (hour / 24.0) * TAU, 0)
	_sun.light_energy = light.sun_energy
	_sun.light_color = light.sun
	_fill.rotation = Vector3(-0.5, _sun.rotation.y + PI, 0)
	_fill.light_energy = light.fill_energy
	_fill.light_color = light.fill
	Jewel.set_sky_hour(_sky, hour)
	_env.ambient_light_color = light.ambient
	_env.ambient_light_energy = light.ambient_energy


func _meadow() -> Node3D:
	var zone := Node3D.new()
	zone.add_child(Kit.island(34.0, Vector3.ZERO))
	zone.add_child(Kit.island(9.0, Vector3(14, 2.5, 10), Kit.GRASS.lightened(0.12)))
	zone.add_child(Kit.box(Vector3(4, 1.2, 4), Kit.STONE, Vector3(6, 1.2, 4)))
	zone.add_child(Kit.box(Vector3(3, 1, 3), Kit.STONE, Vector3(-8, 1.0, -6)))
	zone.add_child(Kit.box(Vector3(3, 2.4, 3), Kit.STONE.darkened(0.12), Vector3(-11, 2.4, -8)))
	zone.add_child(Kit.box(Vector3(3, 3.8, 3), Kit.STONE.darkened(0.24), Vector3(-14, 3.8, -10)))
	for at in [Vector3(-18, 0, 12), Vector3(20, 0, -14), Vector3(-6, 0, 22), Vector3(16, 2.5, 12), Vector3(-24, 0, -4)]:
		zone.add_child(Kit.tree(at))
	var lamps := [Jewel.CITRINE, Jewel.AQUA, Jewel.RUBY, Jewel.AMETHYST, Jewel.AQUA]
	var posts := [Vector3(-4, 0, -11), Vector3(-16, 0, 6), Vector3(18, 0, -4), Vector3(-4, 0, 17), Vector3(12, 2.5, 13)]
	for i in posts.size():
		zone.add_child(Kit.lamp(posts[i], lamps[i]))
	for i in 8:
		var angle := TAU * i / 8.0
		_place(zone, "coin", Vector3(cos(angle) * 12.0, 1.2, sin(angle) * 12.0))
	_place(zone, "coin", Vector3(14, 3.7, 10))
	_place(zone, "coin", Vector3(-14, 5.0, -10))
	return zone


func _place(zone: Node3D, item_name: String, at: Vector3) -> void:
	var item := Variations.make_item(item_name)
	item.position = at
	zone.add_child(item)


func _coin() -> Node3D:
	var coin := Node3D.new()
	coin.add_to_group("coin")
	var disc := CylinderMesh.new()
	disc.top_radius = 0.45
	disc.bottom_radius = 0.45
	disc.height = 0.12
	var face := Kit.mesh(disc, Jewel.CITRINE, Vector3.ZERO, 1.2)
	face.rotation.x = PI / 2.0
	coin.add_child(face)
	coin.add_child(Kit.trigger(0.9, func() -> void:
		if coin.is_queued_for_deletion():
			return
		Variations.emit_event("collected", {"item": "coin"})
		coin.queue_free()))
	coin.tree_entered.connect(func() -> void:
		coin.create_tween().set_loops().tween_property(coin, "rotation:y", TAU, 2.0).from(0.0))
	return coin
