extends Node
## Ringroad Rally: a kart race built on Starter World. The meadow becomes a
## circuit and the player slot holds a kart. The parent's coins are left as
## they are and set out along the racing line, so the parent's counter still
## works beside this layer's own lap board.

const Kit := preload("res://layers/starter-world/kit.gd")
const Kart := preload("res://layers/ringroad-rally/kart.gd")
const Track := preload("res://layers/ringroad-rally/track.gd")

const RIVALS := [
	[Color("2fb5e8"), -2.5, 0.300],
	[Color("f2c230"), 2.5, 0.285],
	[Color("58c35a"), 0.0, 0.270],
]

var _player: CharacterBody3D
var _board: Label
var _rivals: Array[Dictionary] = []
var _turned := 0.0
var _last_angle := 0.0
var _clock := 0.0
var _racing := false
var _finished := false


func _ready() -> void:
	Variations.set_rule("player.speed", 27.0)
	Variations.set_rule("kart.auto_throttle", true)
	Variations.set_rule("kart.grass_drag", 0.45)
	Variations.set_rule("sky.time", 17.2)
	# Laps in a race.
	Variations.set_rule("rally.laps", 3)
	Variations.register_zone("meadow", _circuit)
	Variations.fill_slot("player", func() -> Node3D:
		var kart := Kart.new()
		kart.spawn = Track.point(0.0, 3.5) + Vector3(0, 1, 6)
		return kart)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "world.ready":
		_player = payload.player
		_last_angle = Track.angle_of(_player.position)
		for entry in RIVALS:
			var kart := Kart.build(entry[0])
			payload.world.add_child(kart)
			_rivals.append({"node": kart, "offset": entry[1], "pace": entry[2], "t": 0.04 * _rivals.size() + 0.03, "turned": 0.0})
		var layer := CanvasLayer.new()
		add_child(layer)
		_board = Label.new()
		_board.position = Vector2(28, 22)
		_board.add_theme_font_size_override("font_size", 30)
		_board.add_theme_color_override("font_outline_color", Color("141218"))
		_board.add_theme_constant_override("outline_size", 8)
		layer.add_child(_board)
		_racing = true
		Variations.emit_event("hud.message", {"text": "Three laps. Steer with the stick, pull back to brake"})


func _physics_process(delta: float) -> void:
	if not _racing:
		return
	for rival in _rivals:
		# Rivals ease off in the tight ends and push on the straights.
		var bend := absf(cos(rival.t))
		var step: float = rival.pace * (1.15 - 0.3 * bend) * delta
		rival.t -= step
		rival.turned += step
		var node: Node3D = rival.node
		var at := Track.point(rival.t, rival.offset)
		var ahead := Track.point(rival.t - 0.05, rival.offset)
		node.position = at
		node.look_at(ahead, Vector3.UP)
	var angle := Track.angle_of(_player.position)
	_turned -= wrapf(angle - _last_angle, -PI, PI)
	_last_angle = angle
	if _finished:
		return
	_clock += delta
	var lap := clampi(int(_turned / TAU) + 1, 1, int(Variations.rule("rally.laps")))
	var place := 1
	for rival in _rivals:
		if rival.turned > _turned:
			place += 1
	_board.text = "Lap %d of %d   %s   %s" % [lap, int(Variations.rule("rally.laps")), _time(_clock), _ordinal(place)]
	if _turned >= TAU * int(Variations.rule("rally.laps")):
		_finished = true
		_board.text = "Finished %s in %s" % [_ordinal(place), _time(_clock)]
		Variations.emit_event("race.finished", {"place": place, "seconds": _clock})
		Variations.emit_event("hud.message", {"text": "Chequered flag. %s place" % _ordinal(place)})


func _time(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


func _ordinal(place: int) -> String:
	return ["1st", "2nd", "3rd", "4th"][place - 1]


func _circuit() -> Node3D:
	var zone := Node3D.new()
	zone.add_child(Kit.box(Vector3(190, 1, 140), Kit.GRASS.darkened(0.2), Vector3.ZERO))
	var segments := 72
	for i in segments:
		var t := TAU * i / segments
		var at := Track.point(t)
		var next := Track.point(t + TAU / segments)
		var length := at.distance_to(next) + 0.6
		zone.add_child(_strip(Vector3(Track.HALF_WIDTH * 2.0, 0.06, length), Color("3a2f6e"), at.lerp(next, 0.5), next, 0.03))
		if i % 2 == 0:
			zone.add_child(_strip(Vector3(0.25, 0.04, length * 0.5), Color("d8d4c4"), at.lerp(next, 0.5), next, 0.08))
		for side in [-1.0, 1.0]:
			var edge := Track.point(t, side * (Track.HALF_WIDTH + 0.4))
			var kerb := Color("c0392b") if i % 2 == 0 else Color("d8d4c4")
			zone.add_child(_strip(Vector3(0.8, 0.12, length), kerb, edge, Track.point(t + TAU / segments, side * (Track.HALF_WIDTH + 0.4)), 0.06))
	# The start line, a gantry over it and a grandstand beside it.
	for i in 13:
		var tile := Color("d8d4c4") if i % 2 == 0 else Color("1b1c20")
		zone.add_child(_strip(Vector3(1.0, 0.05, 1.2), tile, Track.point(0.0, -6.0 + i), Track.point(0.0, -6.0 + i) + Vector3(0, 0, 1), 0.1))
	for side in [-1.0, 1.0]:
		zone.add_child(Kit.box(Vector3(0.6, 7, 0.6), Color("8a8f9c"), Track.point(0.0, side * 8.0) + Vector3(0, 7, 0)))
	zone.add_child(Kit.box(Vector3(17, 1.2, 1.0), Color("c0392b"), Track.point(0.0) + Vector3(0, 7.6, 0)))
	for step in 4:
		zone.add_child(Kit.box(Vector3(5, 1.2 + step * 1.2, 26), Color("6f7480").lightened(step * 0.08), Vector3(Track.A + 14.0 + step * 5.0, 1.2 + step * 1.2, 0)))
	# The infield keeps the parent's trees, and a lake.
	for at in [Vector3(-20, 0, 8), Vector3(14, 0, -10), Vector3(0, 0, 14), Vector3(30, 0, 6), Vector3(-34, 0, -8), Vector3(-80, 0, 30), Vector3(80, 0, -50), Vector3(-70, 0, -52)]:
		zone.add_child(Kit.tree(at, Kit.LEAVES))
	var water := CylinderMesh.new()
	water.top_radius = 12.0
	water.bottom_radius = 12.0
	water.height = 0.05
	zone.add_child(Kit.mesh(water, Color("3f7fa8"), Vector3(-4, 0.04, -6)))
	for i in 12:
		var coin := Variations.make_item("coin")
		coin.position = Track.point(-TAU * (i + 0.5) / 12.0, 3.0 * sin(i * 1.7)) + Vector3(0, 1.0, 0)
		zone.add_child(coin)
	return zone


## A flat strip lying on the ground, pointing from its centre towards `towards`.
func _strip(size: Vector3, colour: Color, centre: Vector3, towards: Vector3, height: float) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var strip := Kit.mesh(shape, colour, Vector3(centre.x, height, centre.z))
	strip.rotation.y = atan2(towards.x - centre.x, towards.z - centre.z)
	return strip
