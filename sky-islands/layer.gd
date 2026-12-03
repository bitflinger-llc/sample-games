extends Node
## Sky Islands, by Ana: floating islands above the meadow, and gliding to get
## between them. Hold jump while falling to glide. Ana seals gliding, so
## nobody building on this can change how it works.

const Kit := preload("res://layers/starter-world/kit.gd")


func _ready() -> void:
	Variations.set_rule("player.glide", true)
	Variations.set_rule("player.glide_fall", 1.8)
	# Each island as [radius, middle of its top], in metres. Not sealed: a game
	# built on this one can move them, or add more.
	Variations.set_rule("islands", [
		[5.0, Vector3(0, 5, -30)],
		[4.0, Vector3(10, 9, -42)],
		[8.0, Vector3(-6, 13, -58)],
		[4.5, Vector3(-24, 16, -66)],
		[10.0, Vector3(-44, 14, -52)],
	])
	Variations.register_zone("sky-islands", _build)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "player.physics" or not Variations.rule("player.glide", false):
		return
	var player: CharacterBody3D = payload.player
	var fall: float = Variations.rule("player.glide_fall", 1.8)
	if payload.jump_held and not player.is_on_floor() and player.velocity.y < -fall:
		player.velocity.y = -fall


func _build() -> Node3D:
	var zone := Node3D.new()
	# Steps from the meadow up to the first island.
	for i in 4:
		zone.add_child(Kit.box(Vector3(3, 0.6, 3), Color("d7dbe8"), Vector3(0, 1.2 + i * 1.1, -14.0 - i * 3.6)))
	for entry in Variations.rule("islands"):
		var at: Vector3 = entry[1]
		zone.add_child(Kit.island(entry[0], at, Color("7cc08a")))
		zone.add_child(Kit.lamp(at + Vector3(entry[0] * 0.5, 0, 0), Jewel.AQUA if zone.get_child_count() % 2 == 0 else Jewel.CITRINE))
		var coin := Variations.make_item("coin")
		coin.position = at + Vector3(0, 1.2, 0)
		zone.add_child(coin)
	zone.add_child(Kit.tree(Vector3(-8, 13, -60)))
	zone.add_child(Kit.tree(Vector3(-47, 14, -54)))
	for at in [Vector3(-20, 22, -30), Vector3(18, 20, -60), Vector3(-40, 26, -80)]:
		var cloud := SphereMesh.new()
		cloud.radius = 5.0
		cloud.height = 3.4
		zone.add_child(Kit.mesh(cloud, Color("f3f6ff"), at))
	return zone
